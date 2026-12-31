# Schweizer Wörter richtig aussprechen (gehört zu make_voices.py).
#
# Das Sprachmodell versteht keine Lautschrift und liest «Grüezi» hochdeutsch. Zwei Dinge helfen, beide stehen in data/voices/pronunciation.json:
#   spellings   Schreibweisen, die das Modell besser liest («Grützi»). Angezeigt wird im Spiel weiterhin das richtige Wort.
#   examples    Sätze, die ein Mensch vorgesprochen hat. Das Modell übernimmt daraus nur die Aussprache, die Stimme bleibt die der Figur.
# Weil das nicht jedes Mal gelingt, spricht make_voices.py solche Sätze viele Male. SoundCheck hört nach, welcher Versuch stimmt.
#
# Die vorgesprochenen Aufnahmen liegen nur auf dem Computer (Ordner «vorsprechen» neben den Sprachmodellen), nie im Projekt. Fehlen sie
# oder die Lauterkennung, bleibt die Schreibweise.

import difflib
import json
import re

RATE = 24000


class Words:
    """Die Einträge aus pronunciation.json."""

    def __init__(self, path, examples_folder):
        entries = json.loads(path.read_text(encoding='utf-8')) if path.exists() else {}
        # Längere zuerst: «Merci vielmal» vor «merci»
        self.entries = {word: entries[word] for word in sorted(entries, key=len, reverse=True)}
        self.folder = examples_folder

    def pronounce(self, text, attempt=0):
        """Ersetzt die Wörter durch eine Schreibweise, die richtig klingt. Jeder Versuch nimmt die nächste."""
        for word, entry in self.entries.items():
            spelling = entry['spellings'][attempt % len(entry['spellings'])]
            text = re.sub(rf'\b{re.escape(word)}\b', spelling, text)
        return text

    def example_for(self, text):
        """(Wort, ähnlichster vorgesprochener Satz) oder None, wenn für diesen Satz nichts vorgesprochen ist."""
        for word, entry in self.entries.items():
            if re.search(rf'\b{re.escape(word)}\b', text):
                ready = [example for example in entry.get('examples', []) if self.path(example).exists()]
                if ready:
                    return word, max(ready, key=lambda example: likeness(example['text'], text))
        return None

    def path(self, example):
        return self.folder / example['file']


def likeness(a, b):
    """Wie ähnlich sind zwei Sätze? 1 = gleich."""
    return difflib.SequenceMatcher(None, a, b, autojunk=False).ratio()


def clean_example(path):
    """Eine vorgesprochene Aufnahme: ohne Rauschen und ohne Stille am Rand, laut genug."""
    import librosa
    import numpy
    clip = librosa.load(str(path), sr=RATE)[0]
    sound = librosa.stft(clip, n_fft=1024, hop_length=256)
    noise = numpy.percentile(abs(sound), 12, axis=1, keepdims=True) * 1.6
    keep = numpy.clip(1 - (noise / (abs(sound) + 1e-9)) ** 2, 0.06, 1)
    clip = librosa.istft(sound * keep, hop_length=256, length=len(clip))
    parts = librosa.effects.split(clip, top_db=30)
    clip = clip[max(parts[0][0] - RATE // 10, 0):parts[-1][1] + RATE * 3 // 20]
    level = numpy.sqrt(numpy.mean(clip[abs(clip) > abs(clip).max() * 0.05] ** 2))
    return (clip * min(0.1 / level, 0.95 / abs(clip).max())).astype(numpy.float32)


class SoundCheck:
    """Hört nach, ob ein Wort so klingt wie vorgesprochen. Benutzt die Lauterkennung wav2vec2 (schreibt Laute statt Buchstaben)."""

    LAYERS = (12, 15, 18)  # mittlere Schichten: Sie beschreiben den Laut, kaum die Stimme
    STEP = 0.02            # Sekunden pro Schritt der Lauterkennung
    MARGIN = 0.2           # Stille vor und nach dem Satz, sonst fehlt der erste Laut

    def __init__(self, model_folder, words):
        import librosa
        import numpy
        import torch
        from transformers import Wav2Vec2ForCTC
        self.librosa, self.np, self.torch, self.words = librosa, numpy, torch, words
        self.names = {number: name for name, number in json.loads((model_folder / 'vocab.json').read_text(encoding='utf-8')).items()}
        self.model = Wav2Vec2ForCTC.from_pretrained(str(model_folder)).eval().to('cuda')
        self.spoken = {}

    def listen(self, clip, rate):
        """(Merkmale pro Schritt, [(Laut, Sekunde), …])"""
        clip = self.librosa.resample(clip, orig_sr=rate, target_sr=16000)
        edge = self.np.zeros(int(self.MARGIN * 16000), dtype=self.np.float32)
        clip = self.np.concatenate([edge, (clip - clip.mean()) / (clip.std() + 1e-7), edge]).astype(self.np.float32)
        with self.torch.inference_mode():
            result = self.model(self.torch.from_numpy(clip)[None].to('cuda'), output_hidden_states=True)
        layers = [result.hidden_states[number][0].float() for number in self.LAYERS]
        layers = [self.torch.nn.functional.normalize(layer - layer.mean(0), dim=1) for layer in layers]
        sounds, before = [], None
        for step, number in enumerate(result.logits[0].argmax(-1).tolist()):
            if number != before and not self.names[number].startswith('<'):
                sounds.append((self.names[number], step * self.STEP - self.MARGIN))
            before = number
        return self.torch.cat(layers, 1).cpu().numpy(), sounds

    def examples(self, word):
        """Die Merkmale des Worts aus allen vorgesprochenen Sätzen."""
        if word not in self.spoken:
            self.spoken[word] = []
            for example in self.words.entries[word]['examples']:
                if self.words.path(example).exists():
                    clip, rate = self.librosa.load(str(self.words.path(example)), sr=None)
                    start, end = (int((example[key] + self.MARGIN) / self.STEP) for key in ('from', 'to'))
                    self.spoken[word].append(self.listen(clip, rate)[0][start:end])
        return self.spoken[word]

    def compare(self, word, clip):
        """(stimmen die Laute?, Abstand zum Vorgesprochenen, gehörte Laute). Gleiche Person: Abstand etwa 0,1; hochdeutsch gelesen etwa 0,3."""
        features, sounds = self.listen(clip, RATE)
        found = []
        for example in self.examples(word):
            # Sucht im Satz die Stelle, die dem vorgesprochenen Wort am ähnlichsten ist (darf schneller oder langsamer sein)
            cost, way = self.librosa.sequence.dtw(C=1 - example @ features.T / len(self.LAYERS), subseq=True,
                                                  step_sizes_sigma=self.np.array([[1, 1], [1, 2], [2, 1]]))
            found.append((float(cost[-1].min()) / len(example), way[-1][1] * self.STEP - self.MARGIN, way[0][1] * self.STEP - self.MARGIN))
        found.sort()
        _, start, end = found[0]
        # Die Stelle beginnt manchmal etwas zu spät, darum gilt auch die Fassung mit dem Laut davor
        heard = [' '.join(name for name, second in sounds if start - early <= second <= end + 0.01) for early in (0.03, 0.07)]
        right = any(re.search(self.words.entries[word]['sounds'], text) for text in heard)
        return right, sum(distance for distance, _, _ in found[:3]) / len(found[:3]), heard[1]
