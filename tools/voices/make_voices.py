# Vertont alle Dialoge des Spiels auf Deutsch. Darf jederzeit erneut laufen: Es spricht nur, was neu oder geändert ist.
#
#   python tools/voices/make_voices.py            alles Fehlende sprechen, Überflüssiges löschen, Verzeichnis schreiben
#   python tools/voices/make_voices.py --check    nur zeigen, was fehlt (ohne Grafikkarte)
#   python tools/voices/make_voices.py --only npc_luca,npc_mia    nur diese Stimmen
#
# Neue Figur in data/npcs/? Einfach laufen lassen: Sie bekommt von selbst eine eigene Stimme, passend zu Alter und Geschlecht
# ihres Modells. Der Eintrag steht danach in data/voices/voices.json. Beschreibung dort ändern und nochmals laufen lassen =
# neue Stimme für alle ihre Sätze.
#
# Ablauf: 1. Godot sammelt alle Sätze (voice_lines.gd).  2. Jede neue Stimme wird aus ihrer Beschreibung entworfen, vier
# Vorschläge, der eigenständigste gewinnt; er liegt als Vorlage in reference/.  3. Alle Sätze werden mit der Vorlage gesprochen,
# gemessen und bei Auffälligkeiten wiederholt. Sätze mit Wörtern wie «Grüezi» lernt das Modell von einem vorgesprochenen Beispiel
# (pronunciation.py).  4. data/voices/index.json sagt dem Spiel, welche Datei zu welchem Satz gehört.
#
# Braucht gerade ein Spiel die Grafikkarte, wartet das Skript und macht danach weiter. Man darf es jederzeit abbrechen: Fertige Sätze
# bleiben, der nächste Lauf spricht den Rest.
#
# Die Sprachmodelle laufen auf diesem Computer (Ordner: Umgebungsvariable SCOUTGAME_VOICES). Einrichten: documentation/gameplay/stimmen.md.

import argparse
import dataclasses
import hashlib
import io
import json
import os
import re
import subprocess
import sys
import tempfile
import time
from pathlib import Path

from pronunciation import SoundCheck, Words, clean_example, likeness

ROOT = Path(__file__).resolve().parents[2]
MODELS = Path(os.environ.get('SCOUTGAME_VOICES', 'D:/scoutgame-stimmen'))
GODOT = os.environ.get('GODOT', r'D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe')
VOICES = ROOT / 'data/voices/voices.json'
INDEX = ROOT / 'data/voices/index.json'
AUDIO = ROOT / 'assets/audio/voices/de'
REFERENCE = ROOT / 'tools/voices/reference'
SOUND_CHECK = MODELS / 'modelle/Lauterkennung'
WORDS = Words(ROOT / 'data/voices/pronunciation.json', MODELS / 'vorsprechen')  # Wörter, die das Sprachmodell falsch ausspricht

RATE = 24000
TAKES = 4                       # Vorschläge pro neue Stimme
ROUNDS = 3                      # so oft gibt es neue Vorschläge, wenn keiner in der erwarteten Tonlage liegt
BATCH = 24                      # Sätze gleichzeitig (bei zu wenig Grafikspeicher von selbst weniger)
OTHERS_GB = 3.5                 # belegen andere Programme mehr Grafikspeicher, läuft wohl ein Spiel: warten
TRIES = 3                       # so oft wird ein auffälliger Satz höchstens gesprochen
LOUDNESS = 0.1                  # mittlere Lautstärke der gesprochenen Stellen (0–1)
WORD_TAKES = 8                  # Sätze mit einem vorgesprochenen Wort: so viele Versuche pro Runde …
WORD_ROUNDS = 6                 # … so viele Runden höchstens …
WORD_GOOD = 4                   # … und so viele gute Versuche genügen, der beste davon gewinnt
MIN_LIKENESS = 0.4              # so ähnlich muss ein Satz der Vorlage sein (1 = gleich, verschiedene Stimmen liegen um 0)
LOUD_END = 0.03                 # ist ein Satz am Schluss noch lauter, wurde er wohl abgeschnitten
# Übliche Tonhöhe in Hertz (von, bis)
PITCH = {'mann': (70, 170), 'jugend_m': (90, 220), 'frau': (145, 300), 'jugend_w': (165, 340), 'kind': (190, 430)}
STYLE = ' Natural conversational pace. Clear standard German.'

# Für neue Figuren ohne eigene Beschreibung
SPEAKERS = {'mann': 'Male', 'frau': 'Female', 'jugend_m': 'Teenage boy', 'jugend_w': 'Teenage girl', 'kind': 'Child'}
TRAITS = ['Warm, round and patient voice.', 'Dry, slightly hoarse voice with quiet humour.', 'Bright, quick and cheerful voice.',
          'Calm, velvety and thoughtful voice.', 'Rough, earthy and hearty voice.', 'Light, airy and friendly voice.',
          'Crisp, exact and dutiful voice.', 'Slightly nasal, chatty and curious voice.', 'Soft-spoken, shy and gentle voice.',
          'Resonant, confident and jolly voice.', 'Husky, relaxed and laconic voice.', 'Melodic, dreamy and slow voice.']

# Schweizer Rechtschreibung kennt kein ß. Das Sprachmodell liest «gross» sonst mit kurzem o.
SHARP_S = [(r'gross', 'groß'), (r'gröss', 'größ'), (r'heiss', 'heiß'), (r'weiss', 'weiß'), (r'\baussen', 'außen'), (r'draussen', 'draußen'),
           (r'\bausser', 'außer'), (r'strasse', 'straße'), (r'\bfuss', 'fuß'), (r'füss', 'füß'), (r'süss', 'süß'), (r'giess', 'gieß'),
           (r'schliess', 'schließ'), (r'schiess', 'schieß'), (r'fliess', 'fließ'), (r'geniess', 'genieß'), (r'spass\b', 'spaß'), (r'gruss', 'gruß'),
           (r'grüss', 'grüß'), (r'beiss', 'beiß'), (r'reiss', 'reiß'), (r'stoss', 'stoß'), (r'stöss', 'stöß'), (r'massstab', 'maßstab'),
           (r'mässig', 'mäßig'), (r'\bruss\b', 'ruß'), (r'bloss', 'bloß'), (r'fleiss', 'fleiß'), (r'\bfloss\b', 'floß'), (r'\bflösse', 'flöße'),
           (r'\bsass', 'saß'), (r'\bass\b', 'aß'), (r'vergass', 'vergaß'), (r'\bliess', 'ließ'), (r'\bhiess', 'hieß'), (r'strauss\b', 'strauß')]


def short_hash(data):
    return hashlib.md5(data if isinstance(data, bytes) else data.encode('utf-8')).hexdigest()[:8]


def read_json(path, default):
    return json.loads(path.read_text(encoding='utf-8')) if path.exists() else default


def write_json(path, data):
    path.write_text(json.dumps(data, ensure_ascii=False, indent=1) + '\n', encoding='utf-8', newline='\n')


def gpu_used():
    """Belegter Grafikspeicher aller Programme zusammen, in GB."""
    run = subprocess.run(['nvidia-smi', '--query-gpu=memory.used', '--format=csv,noheader,nounits'], capture_output=True, text=True)
    return float(run.stdout.split()[0]) / 1000


# ------------------------------------------------------------------------------------------------ Texte

def collect():
    """Godot sammelt Figuren und Sätze aus den Spieldaten."""
    with tempfile.TemporaryDirectory() as folder:
        out = Path(folder) / 'lines.json'
        env = dict(os.environ, APPDATA=folder)  # eigener Benutzerordner: das echte Profil bleibt unberührt
        run = subprocess.run([GODOT, '--headless', '--path', str(ROOT), 'res://tools/voices/collect_lines.tscn', '--', f'--out={out.as_posix()}'],
                             env=env, capture_output=True, text=True, encoding='utf-8', errors='replace', timeout=300)
        if not out.exists():
            sys.exit('Godot konnte die Sätze nicht sammeln:\n' + (run.stdout + run.stderr)[-3000:])
        data = json.loads(out.read_text(encoding='utf-8'))
    return data['figures'], data['lines']


def for_model(text):
    """Der Satz, wie ihn das Sprachmodell am besten liest."""
    for swiss, sharp in SHARP_S:
        def swap(found, sharp=sharp):
            return sharp[0].upper() + sharp[1:] if found[0][0].isupper() else sharp
        text = re.sub(swiss + ('' if swiss.endswith(r'\b') else '(?!ch)'), swap, text, flags=re.IGNORECASE)
    text = re.sub('[«»‹›]', '', text).replace(' · ', ', ').replace('\n', ' ')
    return re.sub(r'\s+', ' ', text).strip()


def file_name(spoken, fingerprint):
    words = re.sub('[^a-z0-9]+', '_', spoken.lower().replace('ä', 'ae').replace('ö', 'oe').replace('ü', 'ue')).strip('_')
    return f'{words[:36].strip("_")}_{short_hash(fingerprint + WORDS.pronounce(spoken))}.ogg'


# ------------------------------------------------------------------------------------------------ Stimmen

def add_new_voices(voices, figures):
    """Figuren ohne Eintrag bekommen eine Beschreibung aus Alter und Geschlecht ihres Modells."""
    sys.path.insert(0, str(ROOT / 'tools/blender/humans'))
    from people import FACES, PEOPLE
    added = []
    for figure in figures:
        if figure['id'] in voices:
            continue
        body = PEOPLE.get(figure['model']) or (FACES[int(figure['face'])] if 0 <= figure['face'] < len(FACES) else None)
        age, gender = (body.age, body.gender) if body else (0.6, 0.5)
        points = [(0.17, 8), (0.18, 9), (0.29, 15), (0.5, 25), (0.7, 50), (0.85, 72), (1.0, 85)]
        years = next((y0 + (y1 - y0) * (age - a0) / (a1 - a0) for (a0, y0), (a1, y1) in zip(points, points[1:]) if age <= a1), 85)
        kind = 'kind' if years < 13 else ('jugend_' if years < 24 else '') + (('m' if gender >= 0.5 else 'w') if years < 24
                                                                             else ('mann' if gender >= 0.5 else 'frau'))
        trait = TRAITS[int(short_hash(figure['id']), 16) % len(TRAITS)]
        voices[figure['id']] = {'name': figure['name'], 'type': kind, 'description': f'{SPEAKERS[kind]}, about {round(years)} years old. {trait}'}
        added.append(figure['id'])
        print(f"Neue Figur «{figure['name']}»: {voices[figure['id']]['description']}")
    return added


def reference_text(lines):
    """Ein bis drei eigene Sätze der Figur, zusammen etwa 6 bis 10 Sekunden."""
    text = ''
    for line in lines:
        if '*' not in line['text'] and len(text) < 70 and len(line['spoken']) < 170:
            text = f"{text} {line['spoken']}".strip()
    return text or lines[0]['spoken']


def missing_references(voices, lines_of):
    made = read_json(REFERENCE / 'references.json', {})
    return [voice for voice in lines_of if made.get(voice, {}).get('description') != voices[voice]['description']
            or not (REFERENCE / f'{voice}.flac').exists()]


def design_voices(todo, voices, lines_of, speech):
    """Entwirft jede Stimme mehrmals und behält den Vorschlag, der am besten passt und den anderen am wenigsten gleicht."""
    made = read_json(REFERENCE / 'references.json', {})
    texts = {voice: reference_text(lines_of[voice]) for voice in todo}
    takes = {voice: [] for voice in todo}

    def fits(voice):
        low, high = PITCH[voices[voice]['type']]
        return any(low <= speech.pitch(clip) <= high for clip in takes[voice])

    for _ in range(ROUNDS):
        jobs = [voice for voice in todo if not fits(voice) for _ in range(TAKES)]
        for start in range(0, len(jobs), BATCH):
            part = jobs[start:start + BATCH]
            clips = speech.design([for_model(WORDS.pronounce(texts[v])) for v in part], [voices[v]['description'] + STYLE for v in part])
            for voice, clip in zip(part, clips):
                takes[voice].append(clip)
            print(f'Stimmen entworfen: {min(start + BATCH, len(jobs))}/{len(jobs)}', flush=True)
    known = {v: speech.embed(speech.load(REFERENCE / f'{v}.flac')) for v in lines_of if v not in todo}
    for voice in todo:
        low, high = PITCH[voices[voice]['type']]

        def score(clip):
            pitch = speech.pitch(clip)
            off = max(low - pitch, pitch - high, 0) / low
            print_values.append(f'{pitch:.0f} Hz')
            own = speech.embed(clip)
            likeness = max([float((own * other).sum()) for other in known.values()] or [0])
            return -likeness - 2 * off - speech.trouble(clip, for_model(texts[voice]))
        print_values = []
        best = max(takes[voice], key=score)
        known[voice] = speech.embed(best)
        speech.save(REFERENCE / f'{voice}.flac', best)
        made[voice] = {'description': voices[voice]['description'], 'text': WORDS.pronounce(texts[voice])}
        write_json(REFERENCE / 'references.json', dict(sorted(made.items())))
        print(f"{voices[voice]['name']}: {speech.pitch(best):.0f} Hz (Vorschläge: {', '.join(print_values)})", flush=True)


# ------------------------------------------------------------------------------------------------ Sprechen

def other_recording(voice, lines_of, speech):
    """Die Aufnahme der Figur, die ihrer Vorlage am ähnlichsten ist und kein Wort aus der Ausspracheliste enthält. None, wenn es keine gibt."""
    own = REFERENCE / f'{voice}.flac'
    fingerprint, likeness, best = short_hash(own.read_bytes()), 0, None
    for spoken in sorted({line['spoken'] for line in lines_of[voice] if 45 <= len(line['spoken']) <= 150}):
        path = AUDIO / voice / file_name(spoken, fingerprint)
        if WORDS.pronounce(spoken) == spoken and path.exists():
            found = float((speech.embed(speech.load(path)) * speech.embed(speech.load(own))).sum())
            if found > likeness:
                likeness, best = found, (path, for_model(spoken))
    return best


def speak_lines(jobs, lines_of, speech):
    """Spricht alle fehlenden Sätze. jobs: Datei → (Stimme, Text)."""
    texts = read_json(REFERENCE / 'references.json', {})
    references = {voice: (REFERENCE / f'{voice}.flac', for_model(texts[voice]['text'])) for voice, _ in jobs.values()}
    others = {}

    def reference(path, attempt):
        """Kommt ein Wort der Ausspracheliste schon in der Vorlage vor, ahmt das Modell die alte, falsche Aussprache nach. Dann, und wenn ein
        Satz mit der Vorlage misslungen ist, dient eine andere Aufnahme der Figur als Vorlage."""
        voice, spoken = jobs[path]
        text = texts[voice]['text']
        if attempt == 0 and (WORDS.pronounce(spoken) == spoken or WORDS.pronounce(text) == text):
            return references[voice]
        if voice not in others:
            others[voice] = other_recording(voice, lines_of, speech)
        return others[voice] or references[voice]

    order = sorted(jobs, key=lambda path: len(jobs[path][1]))  # ähnlich lange Sätze zusammen: geht am schnellsten
    best, left = {}, order
    for attempt in range(TRIES):
        again = []
        for start in range(0, len(left), BATCH):
            part = left[start:start + BATCH]
            clips = speech.speak([for_model(WORDS.pronounce(jobs[p][1])) for p in part],
                                 [reference(p, attempt) for p in part])
            for path, clip in zip(part, clips):
                trouble = speech.trouble(clip, for_model(jobs[path][1]), REFERENCE / f'{jobs[path][0]}.flac')
                if path not in best or trouble < best[path]:
                    best[path] = trouble
                    path.parent.mkdir(parents=True, exist_ok=True)
                    speech.save(path, clip)
                if trouble > 0:
                    again.append(path)
            print(f'Durchgang {attempt + 1}: {min(start + BATCH, len(left))}/{len(left)} Sätze, {len(again)} auffällig', flush=True)
        left = again
        if not left:
            break
    for path in left:
        print(f'Bitte anhören ({best[path]:.2f}): {path.relative_to(ROOT).as_posix()}  «{jobs[path][1][:90]}»')


def speak_by_example(jobs, lines_of, speech):
    """Spricht Sätze mit einem Wort, das jemand vorgesprochen hat. Das Modell übernimmt daraus die Aussprache, die Stimme ist die der Figur.
    Das gelingt nicht jedes Mal. Darum gibt es viele Versuche, und der beste gewinnt: Die Laute stimmen, es klingt nach der Figur, und das
    Wort ist möglichst nahe am Vorgesprochenen."""
    check = SoundCheck(SOUND_CHECK, WORDS)
    examples = {path: WORDS.example_for(spoken) for path, (_, spoken) in jobs.items()}
    best, good, left = {}, dict.fromkeys(jobs, 0), sorted(jobs, key=lambda path: len(jobs[path][1]))

    def own_success(path):
        """Der ähnlichste Satz, in dem dieselbe Figur dasselbe Wort schon richtig sagt: (Datei, Text) oder None."""
        voice, spoken = jobs[path]
        fingerprint, found = short_hash((REFERENCE / f'{voice}.flac').read_bytes()), []
        for text in {line['spoken'] for line in lines_of[voice]} - {spoken}:
            other = AUDIO / voice / file_name(text, fingerprint)
            known = WORDS.example_for(text)
            if known and known[0] == examples[path][0] and other.exists() and good.get(other, 1):
                found.append((likeness(text, spoken), other, text))
        return max(found)[1:] if found else None

    def reference(path, take, own):
        """Gibt es schon eine gelungene Aufnahme der Figur, klappt es mit ihr am besten. Jeder vierte Versuch bleibt beim Vorgesprochenen."""
        if own and take % 4:
            return own[0], for_model(WORDS.pronounce(own[1], take // 2))
        example = examples[path][1]
        return WORDS.path(example), for_model(WORDS.pronounce(example['text'], take // 2)), REFERENCE / f'{jobs[path][0]}.flac'

    for turn in range(WORD_ROUNDS):
        owns = {path: own_success(path) for path in left}
        takes = [(path, take) for path in left for take in range(turn * WORD_TAKES, (turn + 1) * WORD_TAKES)]
        for start in range(0, len(takes), BATCH):
            part = takes[start:start + BATCH]
            clips = speech.speak([for_model(WORDS.pronounce(jobs[path][1], take // 2)) for path, take in part],
                                 [reference(path, take, owns[path]) for path, take in part])
            for (path, _), clip in zip(part, clips):
                voice, spoken = jobs[path]
                word, example = examples[path]
                right, distance, heard = check.compare(word, speech.compressed(clip))  # beim Komprimieren wird aus «f» manchmal «w»
                figure = speech.likeness(clip, REFERENCE / f'{voice}.flac')
                sounds_like_figure = figure > max(MIN_LIKENESS, speech.likeness(clip, WORDS.path(example)) + 0.1)
                fine = right and sounds_like_figure and speech.trouble(clip, for_model(spoken)) == 0
                good[path] += fine
                if path not in best or (fine, right, -distance) > best[path][0]:
                    best[path] = ((fine, right, -distance), clip, f'{distance:.2f} [{heard}]')
            print(f'Vorgesprochene Wörter, Runde {turn + 1}: {min(start + BATCH, len(takes))}/{len(takes)} Versuche', flush=True)
        for path in [path for path in left if good[path] >= WORD_GOOD or turn == WORD_ROUNDS - 1]:
            left.remove(path)
            path.parent.mkdir(parents=True, exist_ok=True)
            speech.save(path, best[path][1])
            print(f"{'Gut' if good[path] else 'Bitte anhören'}: {best[path][2]}  {path.relative_to(ROOT).as_posix()}", flush=True)
        print(f'Runde {turn + 1} fertig: {len(jobs) - len(left)}/{len(jobs)} Sätze fertig', flush=True)
        if not left:
            break


class Speech:
    """Die beiden Sprachmodelle (Qwen3-TTS): eines entwirft Stimmen, das andere spricht mit einer Vorlage."""

    def __init__(self):
        import librosa
        import numpy
        import soundfile
        import torch
        self.librosa, self.np, self.sf, self.torch = librosa, numpy, soundfile, torch
        self.models, self.prompts, self.embeds = {}, {}, {}
        self.average = None
        self.batch = BATCH
        torch.manual_seed(7)

    def wait_for_room(self):
        """Wartet, solange ein anderes Programm (meist ein Spiel) die Grafikkarte braucht."""
        reserved = self.torch.cuda.memory_reserved() / 1e9
        own = reserved + 0.6 if reserved else 0
        if gpu_used() - own < OTHERS_GB:
            return
        print('Die Grafikkarte ist besetzt, ich warte …', flush=True)
        self.models.clear()
        self.torch.cuda.empty_cache()
        while gpu_used() > OTHERS_GB:
            time.sleep(20)
        print('Die Grafikkarte ist frei, es geht weiter.', flush=True)

    def _in_parts(self, count, work):
        """Ruft work(von, bis) für alle Aufträge auf. Reicht der Speicher nicht, werden es weniger auf einmal."""
        clips, start = [], 0
        while start < count:
            self.wait_for_room()
            end = min(start + self.batch, count)
            try:
                clips += work(start, end)
                start = end
            except self.torch.cuda.OutOfMemoryError:
                if self.batch == 1:
                    raise
                self.batch = max(1, (end - start) // 2)
                print(f'Grafikspeicher knapp: ab jetzt {self.batch} auf einmal.', flush=True)
            if start < count:
                self.torch.cuda.empty_cache()
        return [self.clean(clip) for clip in clips]

    def model(self, name):
        if name not in self.models:
            from qwen_tts import Qwen3TTSModel
            self.models.clear()  # beide zusammen brauchen zu viel Grafikspeicher
            self.torch.cuda.empty_cache()
            # Lieber eine Fehlermeldung als langsames Auslagern in den Arbeitsspeicher
            free, total = self.torch.cuda.mem_get_info()
            self.torch.cuda.set_per_process_memory_fraction(min((free - 4e8) / total, 1.0))
            self.models[name] = Qwen3TTSModel.from_pretrained(str(MODELS / 'modelle' / name), device_map='cuda:0', dtype=self.torch.bfloat16)
            # Codes einzeln in Ton umrechnen: Alle auf einmal füllen den Grafikspeicher, und dann gehen nur noch wenige Sätze gleichzeitig
            tokenizer = self.models[name].model.speech_tokenizer
            decode = tokenizer.decode
            tokenizer.decode = lambda codes: ([decode([code])[0][0] for code in codes], RATE)
        return self.models[name]

    def _limit(self, texts):
        return int(max(map(len, texts)) / 7 * 12.5) + 40  # 12,5 Schritte pro Sekunde, langsamstes Sprechen 7 Zeichen pro Sekunde

    def design(self, texts, descriptions):
        def work(a, b):
            return self.model('Qwen3-TTS-VoiceDesign').generate_voice_design(
                text=texts[a:b], instruct=descriptions[a:b], language=['German'] * (b - a), max_new_tokens=self._limit(texts[a:b]))[0]
        return self._in_parts(len(texts), work)

    def speak(self, texts, references):
        """references: pro Satz (Aufnahme, ihr Text). Mit einer dritten Datei kommt nur die Aussprache aus der Aufnahme, die Stimme aus der Datei."""
        def work(a, b):
            model = self.model('Qwen3-TTS-Base')
            return model.generate_voice_clone(text=texts[a:b], language=['German'] * (b - a), max_new_tokens=self._limit(texts[a:b]),
                                              voice_clone_prompt=[self._prompt(model, *reference) for reference in references[a:b]])[0]
        return self._in_parts(len(texts), work)

    def _prompt(self, model, path, text, voice=None):
        key = (path, text, voice)
        if key not in self.prompts:
            prompt = model.create_voice_clone_prompt(ref_audio=(self.load(path), RATE), ref_text=text)[0]
            if voice:
                other = model.create_voice_clone_prompt(ref_audio=(self.load(voice), RATE), x_vector_only_mode=True)[0]
                prompt = dataclasses.replace(prompt, ref_spk_embedding=other.ref_spk_embedding)
            self.prompts[key] = prompt
        return self.prompts[key]

    def clean(self, clip):
        """Stille am Rand weg, gleiche Lautstärke, weiche Enden."""
        clip = self.np.asarray(clip, dtype=self.np.float32)
        if not len(clip) or abs(clip).max() < 0.01:
            return self.np.zeros(RATE // 10, dtype=self.np.float32)
        parts = self.librosa.effects.split(clip, top_db=38)
        clip = clip[max(parts[0][0] - RATE // 50, 0):parts[-1][1] + RATE // 8]
        level = self.np.sqrt(self.np.mean(self.np.concatenate([clip[a:b] for a, b in self.librosa.effects.split(clip, top_db=30)]) ** 2))
        clip = clip * min(LOUDNESS / level, 0.95 / abs(clip).max())
        edge = self.np.linspace(0, 1, RATE // 100, dtype=self.np.float32)
        clip[:len(edge)] *= edge
        clip[-len(edge):] *= edge[::-1]
        return clip

    def trouble(self, clip, text, reference=None):
        """0 = unauffällig. Sonst: zu schnell, zu langsam, lange Pause, abgeschnittenes Ende oder eine andere Stimme als die Vorlage."""
        seconds = len(clip) / RATE
        letters = len(re.sub(r'[^\w]', '', text))
        fast, slow = letters / 24 + 0.1, letters / 6.5 + 1.2
        result = max(fast - seconds, 0) + max(seconds - slow, 0)
        parts = self.librosa.effects.split(clip, top_db=35)
        result += max([(b[0] - a[1]) / RATE - 1.5 for a, b in zip(parts, parts[1:])] + [0])
        end = clip[-RATE // 50 - RATE // 100:-RATE // 100]  # die letzten 20 ms vor dem Ausblenden
        if len(end) and self.np.sqrt(self.np.mean(end ** 2)) > LOUD_END:
            result += 0.3
        if reference is not None and seconds > 2.0:
            result += max(MIN_LIKENESS - self.likeness(clip, reference), 0) * 2
        return result

    def likeness(self, clip, path):
        """Wie ähnlich ist die Stimme der Aufnahme path? 1 = gleich, verschiedene Stimmen liegen um 0."""
        if path not in self.embeds:
            self.embeds[path] = self.embed(self.load(path))
        return float((self.embed(clip) * self.embeds[path]).sum())

    def embed(self, clip):
        """Fingerabdruck der Stimme: Je ähnlicher zwei Stimmen, desto näher ist das Produkt bei 1. Roh gleichen sich alle Stimmen
        (0,87 bis 0,99). Erst der Abstand zum Durchschnitt aller Vorlagen unterscheidet sie."""
        if self.average is None:
            prints = [self._raw_embed(self.load(path)) for path in sorted(REFERENCE.glob('*.flac'))]
            self.average = sum(prints) / len(prints) if len(prints) > 5 else 0
        found = self._raw_embed(clip) - self.average
        return found / found.norm()

    def _raw_embed(self, clip):
        found = self.model('Qwen3-TTS-Base').model.extract_speaker_embedding(audio=clip, sr=RATE).float()
        return found / found.norm()

    def pitch(self, clip):
        values = self.librosa.yin(clip, fmin=60, fmax=500, sr=RATE)
        loud = self.librosa.feature.rms(y=clip)[0][:len(values)]
        return float(self.np.median(values[:len(loud)][loud > loud.max() * 0.25]))

    def load(self, path):
        if path.parent == WORDS.folder:
            return clean_example(path)
        return self.sf.read(str(path), dtype='float32')[0]

    def save(self, path, clip):
        if path.suffix == '.ogg':
            self._write_ogg(str(path), clip)
        else:
            self.sf.write(str(path), clip, RATE)

    def compressed(self, clip):
        """Der Ton, wie er im Spiel ankommt."""
        memory = io.BytesIO()
        self._write_ogg(memory, clip)
        memory.seek(0)
        return self.sf.read(memory, dtype='float32')[0]

    def _write_ogg(self, target, clip):
        self.sf.write(target, clip, RATE, format='OGG', subtype='VORBIS', compression_level=0.7)


# ------------------------------------------------------------------------------------------------ Verzeichnis

def plan(lines_of, voices):
    """Welche Datei gehört zu welchem Satz? Liefert das Verzeichnis fürs Spiel und die fehlenden Dateien."""
    index, jobs = {}, {}
    for voice, lines in lines_of.items():
        clip = REFERENCE / f'{voice}.flac'
        fingerprint = short_hash(clip.read_bytes()) if clip.exists() else voices[voice]['description']
        entry = index[voice] = {'name': voices[voice]['name'], 'lines': {}, 'patterns': {}}
        for line in lines:
            name = file_name(line['spoken'], fingerprint)
            entry['patterns' if '*' in line['text'] else 'lines'][line['text']] = name
            if not (AUDIO / voice / name).exists():
                jobs[AUDIO / voice / name] = (voice, line['spoken'])
    return index, jobs


def remove_unused(index):
    used = {AUDIO / voice / name for voice, entry in index.items() for name in [*entry['lines'].values(), *entry['patterns'].values()]}
    count = 0
    for path in AUDIO.rglob('*.ogg'):
        if path not in used:
            path.unlink()
            Path(f'{path}.import').unlink(missing_ok=True)
            count += 1
    return count


def main():
    parser = argparse.ArgumentParser(description='Vertont alle Dialoge des Spiels.')
    parser.add_argument('--check', action='store_true', help='nur zeigen, was fehlt')
    parser.add_argument('--only', default='', help='nur diese Stimmen, mit Komma getrennt')
    options = parser.parse_args()

    # Die Sprachmodelle brauchen ihr eigenes Python: Das Skript startet sich damit neu.
    own_python = MODELS / 'venv/Scripts/python.exe'
    if not options.check and Path(sys.executable).resolve() != own_python.resolve():
        if not own_python.exists():
            sys.exit(f'Die Sprachmodelle fehlen in {MODELS}. Einrichten: documentation/gameplay/stimmen.md')
        env = dict(os.environ, HF_HUB_OFFLINE='1', PYTHONUTF8='1', TRANSFORMERS_VERBOSITY='error')
        sys.exit(subprocess.run([str(own_python), '-u', __file__, *sys.argv[1:]], env=env).returncode)

    figures, lines = collect()
    voices = read_json(VOICES, {})
    if add_new_voices(voices, figures) and not options.check:
        write_json(VOICES, voices)
    lines_of = {}
    for line in lines:
        lines_of.setdefault(line['voice'], []).append(line)
    unknown = [voice for voice in lines_of if voice not in voices]
    if unknown:
        sys.exit(f'Diese Stimmen fehlen in {VOICES.name}: {", ".join(unknown)}')
    wanted = set(options.only.split(',')) if options.only else set(lines_of)

    todo = [voice for voice in missing_references(voices, lines_of) if voice in wanted]
    index, jobs = plan(lines_of, voices)
    jobs = {path: job for path, job in jobs.items() if job[0] in wanted}
    print(f'{len(lines_of)} Stimmen, {len(lines)} Sätze. Neu: {len(todo)} Stimmen, {len(jobs)} Sätze.', flush=True)
    if options.check:
        for path, (voice, spoken) in list(jobs.items())[:20]:
            print(f'  {voices[voice]["name"]}: «{spoken[:100]}»')
        sys.exit(1 if todo or jobs else 0)

    speech = Speech()
    if todo:
        design_voices(todo, voices, lines_of, speech)
        index, jobs = plan(lines_of, voices)
        jobs = {path: job for path, job in jobs.items() if job[0] in wanted}
    by_example = {path: job for path, job in jobs.items() if SOUND_CHECK.exists() and WORDS.example_for(job[1])}
    if by_example:
        speak_by_example(by_example, lines_of, speech)
    jobs = {path: job for path, job in jobs.items() if path not in by_example}
    if jobs:
        speak_lines(jobs, lines_of, speech)
    if not options.only:
        print(f'{remove_unused(index)} überflüssige Dateien gelöscht.')
        write_json(INDEX, index)
    print('Godot importiert die neuen Dateien …', flush=True)
    with tempfile.TemporaryDirectory() as folder:
        subprocess.run([GODOT, '--headless', '--path', str(ROOT), '--import'], env=dict(os.environ, APPDATA=folder),
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print('Fertig.')


if __name__ == '__main__':
    main()
