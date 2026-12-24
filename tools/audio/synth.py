# Bausteine für selbst erzeugte Geräusche (numpy, läuft mit dem Python von Blender). Ein Geräusch ist ein Feld von Werten
# zwischen −1 und 1 mit RATE Werten pro Sekunde. Benutzt von make_sounds.py.

import math
import struct
import wave
from pathlib import Path

import numpy as np

RATE = 32000


def times(seconds: float) -> np.ndarray:
    return np.arange(int(seconds * RATE)) / RATE


def noise(rng: np.random.Generator, seconds: float) -> np.ndarray:
    return rng.uniform(-1, 1, int(seconds * RATE))


def band(signal: np.ndarray, low: float, high: float, soft: float = 0.35) -> np.ndarray:
    """Lässt nur Töne zwischen low und high (Hertz) durch. soft: Breite der weichen Kanten in Oktaven."""
    spectrum = np.fft.rfft(signal)
    octave = np.log2(np.maximum(np.fft.rfftfreq(len(signal), 1 / RATE), 1.0))
    gain = np.clip((octave - math.log2(low)) / soft + 1, 0, 1) * np.clip((math.log2(high) - octave) / soft + 1, 0, 1)
    return np.fft.irfft(spectrum * gain * gain, len(signal))


def decay(seconds: float, half_life: float, attack: float = 0.002) -> np.ndarray:
    """Hüllkurve: schneller Anfang, dann ausklingen (nach half_life noch halb so laut)."""
    t = times(seconds)
    return np.minimum(t / max(attack, 1e-5), 1) * 0.5 ** (t / half_life) * fade_out(seconds, min(0.03, seconds / 4))


def fade_out(seconds: float, length: float) -> np.ndarray:
    t = times(seconds)
    return np.clip((seconds - t) / length, 0, 1)


def swell(seconds: float, power: float = 1.0) -> np.ndarray:
    """Hüllkurve: an- und wieder abschwellen."""
    return np.sin(np.pi * times(seconds) / seconds) ** power


def tone(pitch, seconds: float, shift: float = 0.0) -> np.ndarray:
    """Sinuston. pitch: Hertz als Zahl oder als Verlauf (ein Wert pro Abtastpunkt)."""
    curve = np.broadcast_to(np.asarray(pitch, dtype=float), (int(seconds * RATE),))
    return np.sin(2 * np.pi * (np.cumsum(curve) / RATE + shift))


def glide(start: float, end: float, seconds: float, power: float = 1.0) -> np.ndarray:
    share = (times(seconds) / seconds) ** power
    return start * (end / start) ** share


def modes(partials: list[tuple[float, float, float]], seconds: float) -> np.ndarray:
    """Angeschlagener Körper: (Hertz, Lautstärke, Halbwertszeit) für jede Eigenschwingung."""
    return sum(gain * tone(pitch, seconds) * decay(seconds, half) for pitch, gain, half in partials)


def pluck(pitch: float, seconds: float, rng: np.random.Generator, brightness: float = 0.5, damping: float = 0.996) -> np.ndarray:
    """Gezupfte Saite (Karplus-Strong)."""
    period = int(RATE / pitch)
    string = band(rng.uniform(-1, 1, period * 8), 60, 800 + 7000 * brightness)[:period]
    result = np.zeros(int(seconds * RATE))
    for start in range(0, len(result), period):
        piece = result[start:start + period]
        piece[:] = string[:len(piece)]
        string = damping * (0.5 * string + 0.5 * np.roll(string, 1))
    return result * fade_out(seconds, 0.15)


def put(target: np.ndarray, sound: np.ndarray, at: float, gain: float = 1.0) -> None:
    """Mischt ein Geräusch ab der Sekunde «at» dazu; was hinten übersteht, fällt weg."""
    start = int(at * RATE)
    part = sound[:max(len(target) - start, 0)]
    target[start:start + len(part)] += part * gain


def put_around(target: np.ndarray, sound: np.ndarray, at: float, gain: float = 1.0) -> None:
    """Wie put, aber was übersteht, kommt an den Anfang: So bleibt eine Schleife ohne Naht."""
    index = (np.arange(len(sound)) + int(at * RATE)) % len(target)
    np.add.at(target, index, sound * gain)


def loop_noise(rng: np.random.Generator, seconds: float, low: float, high: float) -> np.ndarray:
    """Rauschen, das ohne Naht wiederholt werden kann (das Filter arbeitet im Kreis)."""
    return level(band(noise(rng, seconds), low, high), 1.0)


def loop_wave(seconds: float, parts: list[tuple[int, float, float]], base: float = 1.0) -> np.ndarray:
    """Langsames Auf und Ab für Schleifen: (ganze Schwingungen pro Schleife, Stärke, Versatz)."""
    share = times(seconds) / seconds
    return base + sum(gain * np.sin(2 * np.pi * (count * share + shift)) for count, gain, shift in parts)


def level(signal: np.ndarray, peak: float) -> np.ndarray:
    return signal * (peak / max(float(np.max(np.abs(signal))), 1e-9))


def save(path: Path, signal: np.ndarray, loops: bool = False) -> None:
    """Schreibt eine WAV-Datei (16 Bit, mono). loops: mit Schleifen-Marke, die Godot beim Import erkennt."""
    data = (np.clip(signal, -1, 1) * 32767).astype('<i2')
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), 'wb') as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(data.tobytes())
    if loops:
        chunk = struct.pack('<9I', 0, 0, int(1e9 / RATE), 60, 0, 0, 0, 1, 0) + struct.pack('<6I', 0, 0, 0, len(data) - 1, 0, 0)
        with open(path, 'r+b') as file:
            file.seek(0, 2)
            file.write(b'smpl' + struct.pack('<I', len(chunk)) + chunk)
            size = file.tell()
            file.seek(4)
            file.write(struct.pack('<I', size - 8))
