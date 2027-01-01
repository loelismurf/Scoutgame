# Erzeugt alle Geräusche des Spiels als WAV-Dateien in assets/audio/ – ohne fremde Aufnahmen, alles ist gerechnet.
# Aufruf im Projektordner (numpy kommt mit Blender):
#   D:\Programme\Blender\blender.exe --background --factory-startup --python tools/audio/make_sounds.py -- [Name …]
#
# Neues Geräusch: Funktion schreiben, die ein Feld zurückgibt, und unten in SOUNDS eintragen: Name → (Funktion, Anzahl
# Varianten, Spitzenpegel). Namen in LOOPS laufen im Spiel endlos. Lautstärke, Tonhöhe und Reichweite stehen in data/sounds/.

import sys
import zlib
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import numpy as np
from synth import (RATE, band, decay, fade_out, glide, level, loop_noise, loop_wave, modes, noise, pluck, put, put_around, save,
                   swell, times, tone)

OUTPUT = Path('assets/audio')


# ------------------------------------------------------------------------------------------------ Schritte

def step(rng, low, high, half, thump, crunch=0):
    out = np.zeros(int(0.32 * RATE))
    put(out, band(noise(rng, 0.2), low, high) * decay(0.2, half, 0.006), 0.0, 1.0)              # Ferse
    put(out, band(noise(rng, 0.2), low * 1.3, high) * decay(0.2, half * 0.8, 0.012), rng.uniform(0.07, 0.10), 0.55)   # Ballen
    put(out, tone(glide(thump * 1.6, thump, 0.12), 0.12) * decay(0.12, 0.022), 0.0, 0.35)
    for _ in range(crunch):                                                                       # Steinchen
        put(out, band(noise(rng, 0.03), 1800, 9000) * decay(0.03, 0.004, 0.0005), rng.uniform(0, 0.16), rng.uniform(0.3, 1.0))
    return out


def step_grass(rng): return step(rng, 500, 4200, 0.030, 75)
def step_gravel(rng): return step(rng, 900, 7000, 0.026, 85, 16)


def step_wood(rng):
    out = np.zeros(int(0.35 * RATE))
    base = rng.uniform(130, 165)
    knock = modes([(base, 1, 0.028), (base * 2.3, 0.45, 0.016), (base * 4.1, 0.2, 0.008)], 0.25)
    put(out, knock, 0)
    put(out, knock, 0.085, 0.4)
    put(out, band(noise(rng, 0.06), 600, 3500) * decay(0.06, 0.008), 0, 0.5)
    return out


def hoof_soft(rng):
    """Huf auf Gras und Erde: dumpf, mit etwas aufgeworfener Erde."""
    out = np.zeros(int(0.34 * RATE))
    base = rng.uniform(62, 78)
    put(out, modes([(base, 1, 0.045), (base * 1.9, 0.5, 0.024)], 0.25), 0)
    put(out, band(noise(rng, 0.2), 180, 1500) * decay(0.2, 0.022), 0.004, 0.5)
    put(out, band(noise(rng, 0.2), 900, 4200) * decay(0.2, 0.03, 0.01), 0.03, 0.10)
    return out


def hoof_hard(rng):
    """Huf auf Kies, Stein oder Holz: ein helles Klappern."""
    out = np.zeros(int(0.3 * RATE))
    base = rng.uniform(430, 560)
    put(out, modes([(base, 1, 0.014), (base * 2.1, 0.55, 0.009), (base * 3.6, 0.25, 0.005), (base * 0.42, 0.7, 0.022)], 0.2), 0)
    put(out, band(noise(rng, 0.1), 700, 5200) * decay(0.1, 0.008), 0, 0.35)
    return out


def horse_snort(rng):
    """Schnauben durch flatternde Nüstern."""
    seconds = 0.85
    flutter = 0.55 + 0.45 * np.sign(np.sin(2 * np.pi * np.cumsum(np.linspace(34, 19, int(seconds * RATE))) / RATE))
    flutter = np.convolve(flutter, np.ones(160) / 160, mode="same")
    return band(noise(rng, seconds), 160, 2600) * decay(seconds, 0.16, 0.05)[:len(flutter)] * flutter


def step_water(rng):
    out = band(noise(rng, 0.5), 350, 3800) * decay(0.5, 0.07, 0.02)
    for _ in range(9):
        put(out, drop(rng, rng.uniform(420, 1300)), rng.uniform(0.02, 0.3), rng.uniform(0.15, 0.5))
    return out


def drop(rng, pitch):
    seconds = 0.07
    return tone(glide(pitch, pitch * rng.uniform(1.5, 2.2), seconds, 1.4), seconds) * decay(seconds, 0.014, 0.003)


# ------------------------------------------------------------------------------------------------ Arbeit

def chop_wood(rng):
    base = rng.uniform(165, 215)
    out = np.zeros(int(0.45 * RATE))
    put(out, modes([(base, 1, 0.035), (base * 2.1, 0.6, 0.022), (base * 3.7, 0.4, 0.013), (base * 6.2, 0.25, 0.007)], 0.35), 0)
    put(out, band(noise(rng, 0.12), 700, 6500) * decay(0.12, 0.010, 0.0008), 0, 1.6)
    for _ in range(5):                                                                            # Splitter
        put(out, band(noise(rng, 0.03), 1800, 8000) * decay(0.03, 0.004, 0.0005), rng.uniform(0.02, 0.18), rng.uniform(0.1, 0.35))
    return out


def tree_fall(rng):
    out = np.zeros(int(2.6 * RATE))
    at = 0.0
    while at < 0.95:                                                                              # Knarren, immer schneller
        put(out, band(noise(rng, 0.05), 350, 3200) * decay(0.05, 0.007, 0.0006), at, 0.35 + 0.5 * at)
        put(out, modes([(rng.uniform(240, 420), 0.6, 0.02)], 0.1), at, 0.5)
        at += rng.uniform(0.03, 0.17) * (1.15 - at)
    put(out, band(noise(rng, 1.1), 900, 6500) * swell(1.1, 1.6), 0.35, 0.55)                       # Rauschen der Krone
    put(out, band(noise(rng, 1.2), 45, 260) * decay(1.2, 0.13, 0.006), 1.1, 3.2)                   # Aufprall
    put(out, tone(glide(75, 38, 0.6), 0.6) * decay(0.6, 0.12), 1.1, 1.0)
    put(out, band(noise(rng, 1.2), 700, 6000) * decay(1.2, 0.17, 0.01), 1.12, 0.8)
    return out


def wood_creak(rng):
    """Ein Stämmchen biegt sich: knarrende Fasern, immer dichter, dazu rauscht die kleine Krone."""
    out = np.zeros(int(0.75 * RATE))
    at = 0.0
    while at < 0.5:
        put(out, modes([(rng.uniform(260, 520), 0.7, 0.010), (rng.uniform(700, 1100), 0.3, 0.005)], 0.06), at, 0.35 + at)
        at += rng.uniform(0.018, 0.075) * (1.1 - at)
    put(out, band(noise(rng, 0.6), 1500, 7500) * swell(0.6, 1.4), 0.05, 0.35)
    return out


def wood_snap(rng):
    """Das Stämmchen bricht: ein trockener Knall, danach reissen einzelne Fasern, zuletzt raschelt es am Boden."""
    out = np.zeros(int(1.3 * RATE))
    for at, gain in ((0.0, 1.0), (rng.uniform(0.03, 0.05), 0.8), (rng.uniform(0.09, 0.13), 0.45)):
        put(out, band(noise(rng, 0.12), 600, 9000) * decay(0.12, 0.008, 0.0005), at, 1.7 * gain)
        base = rng.uniform(240, 330)
        put(out, modes([(base, 1, 0.024), (base * 2.7, 0.5, 0.012), (base * 5.1, 0.3, 0.006)], 0.2), at, gain)
    for _ in range(12):
        put(out, band(noise(rng, 0.03), 1300, 8000) * decay(0.03, 0.004, 0.0004), rng.uniform(0.08, 0.5), rng.uniform(0.1, 0.45))
    put(out, band(noise(rng, 0.6), 900, 6500) * decay(0.6, 0.11, 0.02), 0.52, 0.5)
    put(out, band(noise(rng, 0.3), 70, 320) * decay(0.3, 0.05, 0.005), 0.52, 0.9)
    return out


def clipper(rng):
    """Schermaschine: Der Motor surrt, in der Wolle klingt er tiefer und rauer."""
    seconds = 1.05
    share = times(seconds) / seconds
    load = np.sin(np.pi * np.clip(share / 0.7, 0, 1))
    phase = np.cumsum(rng.uniform(112, 118) - 9 * load) / RATE * 2 * np.pi
    hum = np.sign(np.sin(phase)) * 0.35 + 0.4 * np.sin(2 * phase) + 0.25 * np.sin(5 * phase)
    teeth = band(noise(rng, seconds), 1800, 8500) * (0.45 + 0.55 * np.abs(np.sin(phase))) * (0.35 + 0.65 * load)
    return (0.55 * band(hum, 90, 2600) + 0.8 * teeth) * np.minimum(1, 14 * np.minimum(share, 1 - share))


def snip(rng):
    """Klinge durch Halme: ein kurzer Zug, das Metall klingt leise nach."""
    out = np.zeros(int(0.4 * RATE))
    put(out, band(noise(rng, 0.16), 2200, 10000) * swell(0.16, 1.2), 0, 0.9)
    for _ in range(7):
        put(out, band(noise(rng, 0.02), 1500, 7000) * decay(0.02, 0.003, 0.0004), rng.uniform(0.02, 0.15), rng.uniform(0.3, 0.9))
    put(out, modes([(rng.uniform(3300, 3900), 0.25, 0.03), (5200, 0.12, 0.02)], 0.2), 0.12, 0.6)
    return out


def milk_squirt(rng):
    """Zwei Strahlen Milch in den Eimer, für jede Hand einer."""
    out = np.zeros(int(0.8 * RATE))
    for at in (0.0, 0.40):
        put(out, band(noise(rng, 0.2), 1400, 6500) * swell(0.2, 0.8), at, 0.8)
        put(out, modes([(rng.uniform(420, 520), 0.5, 0.03), (rng.uniform(900, 1100), 0.3, 0.02)], 0.2), at + 0.02, 0.5)
        for _ in range(4):
            put(out, drop(rng, rng.uniform(500, 1200)), at + rng.uniform(0.08, 0.25), rng.uniform(0.1, 0.3))
    return out


def brush_stroke(rng):
    """Bürste oder Rechen: ein langer, weicher Strich."""
    return band(noise(rng, 0.55), 900, 5200) * swell(0.55, 1.1)


def stone_hit(rng):
    base = rng.uniform(1500, 2100)
    out = np.zeros(int(0.4 * RATE))
    put(out, modes([(base, 0.8, 0.020), (base * 1.51, 0.6, 0.026), (base * 2.37, 0.4, 0.014), (base * 0.31, 0.7, 0.018)], 0.35), 0)
    put(out, band(noise(rng, 0.05), 1500, 11000) * decay(0.05, 0.005, 0.0004), 0, 1.2)
    for _ in range(4):
        put(out, modes([(rng.uniform(1800, 3600), 0.5, 0.006)], 0.06), rng.uniform(0.05, 0.28), rng.uniform(0.1, 0.4))
    return out


def stone_break(rng):
    out = np.zeros(int(1.0 * RATE))
    put(out, band(noise(rng, 0.4), 120, 1600) * decay(0.4, 0.05), 0, 1.4)
    for _ in range(26):
        at = rng.uniform(0, 1) ** 1.8 * 0.8
        put(out, modes([(rng.uniform(700, 2800), 0.6, 0.010), (rng.uniform(300, 700), 0.6, 0.014)], 0.1), at, (1 - at) * rng.uniform(0.3, 0.9))
    return out


def saw_stroke(rng):
    seconds = 0.33
    teeth = 0.55 + 0.45 * np.sign(tone(glide(70, 125, seconds), seconds))
    return band(noise(rng, seconds) * teeth, 700, 5200) * swell(seconds, 0.7) + 0.25 * tone(glide(190, 240, seconds), seconds) * teeth * swell(seconds)


def hammer_hit(rng):
    out = np.zeros(int(0.35 * RATE))
    put(out, modes([(rng.uniform(280, 330), 1, 0.02), (rng.uniform(900, 1050), 0.5, 0.012)], 0.2), 0)
    put(out, modes([(3150, 0.25, 0.03), (4700, 0.18, 0.024)], 0.3), 0)                            # Nagel klingt
    put(out, band(noise(rng, 0.04), 900, 8000) * decay(0.04, 0.005, 0.0004), 0, 1.0)
    return out


def rustle(rng):
    out = np.zeros(int(0.6 * RATE))
    for _ in range(4):
        length = rng.uniform(0.12, 0.26)
        put(out, band(noise(rng, length), 1400, 8500) * swell(length, 1.4), rng.uniform(0, 0.32), rng.uniform(0.4, 1))
    return out


def pick_up(rng):
    out = np.zeros(int(0.3 * RATE))
    put(out, band(noise(rng, 0.12), 700, 4200) * swell(0.12), 0, 0.5)
    put(out, modes([(520, 0.7, 0.025), (780, 0.3, 0.02)], 0.2), 0.05, 0.8)
    return out


def craft_done(rng):
    out = np.zeros(int(0.9 * RATE))
    put(out, hammer_hit(rng), 0, 0.8)
    put(out, hammer_hit(rng), 0.17, 0.6)
    for index, pitch in enumerate((659.3, 987.8)):
        put(out, bell(pitch, 0.5), 0.36 + 0.09 * index, 0.5)
    return out


def coins(rng):
    out = np.zeros(int(0.6 * RATE))
    for index in range(4):
        base = rng.uniform(3000, 4300)
        put(out, modes([(base, 1, 0.045), (base * 1.42, 0.7, 0.035), (base * 1.93, 0.4, 0.02)], 0.35), index * rng.uniform(0.05, 0.08), rng.uniform(0.5, 1))
    return out


def eat(rng):
    out = np.zeros(int(0.7 * RATE))
    for index in range(3):
        for _ in range(9):
            put(out, band(noise(rng, 0.03), 700, 5000) * decay(0.03, 0.004, 0.0008), 0.2 * index + rng.uniform(0, 0.08), rng.uniform(0.3, 1))
    return out


def door(rng):
    out = np.zeros(int(0.9 * RATE))
    creak = tone(glide(210, 330, 0.5) * (1 + 0.05 * tone(31, 0.5)), 0.5)
    put(out, band(np.sign(creak) * 0.4 + creak * 0.4, 250, 2600) * swell(0.5, 0.8), 0, 0.35)
    put(out, modes([(120, 1, 0.04), (260, 0.6, 0.025), (610, 0.3, 0.012)], 0.3), 0.52)
    return out


def doorbell(rng):
    """Alte Hausglocke am Draht: ein heller, schnell nachschlagender Ton."""
    out = np.zeros(int(1.6 * RATE))
    base = rng.uniform(1480, 1560)
    ring = modes([(base, 1, 0.16), (base * 2.02, 0.45, 0.09), (base * 3.3, 0.22, 0.04)], 1.0)
    at = 0.0
    for index in range(9):
        put(out, ring, at, (0.5 + 0.5 * rng.random()) * 0.88 ** index)
        at += 0.055 + 0.012 * index + rng.uniform(0, 0.01)
    return out


def toothpaste(rng):
    """Tube ausdrücken: ein weiches, feuchtes Schmatzen."""
    out = np.zeros(int(0.7 * RATE))
    put(out, band(noise(rng, 0.5), 500, 2600) * swell(0.5, 1.4), 0, 0.5)
    for _ in range(7):
        put(out, band(noise(rng, 0.05), 700, 3800) * decay(0.05, 0.008, 0.004), rng.uniform(0.05, 0.5), rng.uniform(0.3, 0.9))
    return out


def cone_spill(rng):
    """Ein Sack Tannzapfen kippt auf eine Steinschwelle: viele trockene, hölzerne Schläge, die ausrollen."""
    out = np.zeros(int(1.5 * RATE))
    for index in range(34):
        base = rng.uniform(380, 900)
        knock = modes([(base, 1, 0.012), (base * 2.4, 0.5, 0.007), (base * 4.3, 0.25, 0.004)], 0.1)
        put(out, knock, abs(rng.normal(0.22, 0.2)) + 0.012 * index, rng.uniform(0.2, 1.0) * 0.965 ** index)
    put(out, band(noise(rng, 0.6), 900, 5200) * swell(0.6, 1.3), 0.02, 0.18)
    return out


# ------------------------------------------------------------------------------------------------ Wasser

def splash(rng):
    out = np.zeros(int(1.2 * RATE))
    put(out, band(noise(rng, 1.1), 250, 5500) * decay(1.1, 0.13, 0.015), 0, 1.0)
    put(out, tone(glide(150, 70, 0.2), 0.2) * decay(0.2, 0.05), 0, 0.5)
    for _ in range(24):
        put(out, drop(rng, rng.uniform(380, 1700)), 0.08 + rng.uniform(0, 0.8), rng.uniform(0.08, 0.35))
    return out


def swim_stroke(rng):
    out = band(noise(rng, 0.8), 260, 2300) * swell(0.8, 1.7)
    for _ in range(8):
        put(out, drop(rng, rng.uniform(350, 900)), rng.uniform(0.2, 0.7), rng.uniform(0.1, 0.35))
    return out


def bubbles(rng):
    out = np.zeros(int(1.0 * RATE))
    for _ in range(16):
        pitch = rng.uniform(220, 620)
        put(out, tone(glide(pitch, pitch * 1.7, 0.09), 0.09) * decay(0.09, 0.022, 0.006), rng.uniform(0, 0.85), rng.uniform(0.3, 1))
    return out


# ------------------------------------------------------------------------------------------------ Freizeit

def line_cast(rng):
    out = np.zeros(int(0.9 * RATE))
    whoosh = noise(rng, 0.45)
    share = times(0.45) / 0.45
    put(out, (band(whoosh, 500, 2200) * (1 - share) + band(whoosh, 1500, 6000) * share) * swell(0.45, 2), 0, 1.2)
    for index in range(26):                                                                       # Rolle läuft aus
        put(out, modes([(2300, 0.5, 0.003)], 0.02), 0.3 + 0.5 * (index / 26) ** 1.3, 0.35)
    return out


def float_plop(rng):
    out = np.zeros(int(0.5 * RATE))
    put(out, tone(glide(330, 760, 0.12, 1.5), 0.12) * decay(0.12, 0.03, 0.004), 0)
    put(out, band(noise(rng, 0.3), 700, 4000) * decay(0.3, 0.04, 0.01), 0.01, 0.35)
    return out


def fish_bite(rng):
    out = splash(rng)[:int(0.8 * RATE)] * fade_out(0.8, 0.3) * 0.8
    put(out, float_plop(rng), 0.0, 1.0)
    put(out, bell(1318.5, 0.35), 0.0, 0.35)                                                       # Glöcklein an der Rute
    put(out, bell(1318.5, 0.35), 0.11, 0.35)
    return out


def reel_turn(rng):
    out = np.zeros(int(0.5 * RATE))
    for index in range(12):
        put(out, modes([(rng.uniform(1900, 2300), 0.7, 0.004), (850, 0.4, 0.006)], 0.03), index * 0.5 / 12, rng.uniform(0.6, 1))
    return out


def bow_draw(rng):
    out = np.zeros(int(0.7 * RATE))
    at = 0.0
    while at < 0.6:
        put(out, modes([(rng.uniform(350, 700), 0.6, 0.008)], 0.05), at, 0.3 + at)
        at += rng.uniform(0.02, 0.06)
    return out


def bow_release(rng):
    out = np.zeros(int(0.5 * RATE))
    put(out, pluck(98, 0.4, rng, 0.35, 0.93), 0, 1.0)
    put(out, band(noise(rng, 0.25), 1500, 7000) * decay(0.25, 0.04, 0.01), 0.01, 0.6)
    return out


def arrow_hit(rng):
    out = np.zeros(int(0.45 * RATE))
    put(out, band(noise(rng, 0.2), 150, 1400) * decay(0.2, 0.024), 0, 1.4)
    put(out, tone(glide(135, 85, 0.15), 0.15) * decay(0.15, 0.03), 0, 1.0)
    put(out, tone(58, 0.35) * tone(9, 0.35) * decay(0.35, 0.07), 0.03, 0.3)                       # Pfeil zittert
    return out


def guitar(pitch):
    def play(rng):
        body = pluck(pitch, 2.6, rng, 0.45, 0.9975 if pitch < 200 else 0.9985)
        return body + 0.5 * band(body, 90, 240)
    return play


def guitar_buzz(rng):
    """Vergriffen: Die Saite schlägt gegen den Bund, schnarrt und ist gleich wieder still."""
    seconds = 0.5
    string = pluck(130.0, seconds, rng, 0.6, 0.985)
    rattle = 0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 65.0 * times(seconds)))
    metal = band(noise(rng, seconds), 1200, 5200) * rattle[:int(seconds * RATE)] * decay(seconds, 0.05, 0.002)
    size = min(len(string), len(metal))
    clipped = np.clip(string[:size] * 3.0, -0.6, 0.6)
    return (clipped + 0.45 * metal[:size]) * decay(seconds, 0.09)[:size]


def bell(pitch, seconds):
    """Weicher, warmer Glockenton (Glockenspiel) für Melodien."""
    return modes([(pitch, 1, seconds * 0.22), (pitch * 2, 0.35, seconds * 0.14), (pitch * 3.01, 0.16, seconds * 0.07)], seconds)


def melody(notes, step_seconds, tail=1.0):
    """Kurze Tonfolge aus Glockenton und Saite: (Hertz oder Liste, Anfang in Schritten, Lautstärke)."""
    def play(rng):
        out = np.zeros(int((max(n[1] for n in notes) * step_seconds + tail) * RATE))
        for pitch, start, gain in notes:
            put(out, bell(pitch, tail), start * step_seconds, gain * 0.7)
            put(out, pluck(pitch / 2, tail, rng, 0.4), start * step_seconds, gain * 0.6)
        return out
    return play


C, D, E, G, A, C2, D2, E2, G2 = 523.3, 587.3, 659.3, 784.0, 880.0, 1046.5, 1174.7, 1318.5, 1568.0


# ------------------------------------------------------------------------------------------------ Fenster

def ui_click(rng): return modes([(900, 1, 0.010), (1700, 0.35, 0.006)], 0.08)
def ui_open(rng): return band(noise(rng, 0.22), 900, 5200) * swell(0.22, 1.6)
def ui_close(rng): return band(noise(rng, 0.18), 600, 3400) * swell(0.18, 1.6)
def ui_refused(rng): return modes([(196, 1, 0.05), (185, 0.7, 0.05)], 0.3)
def camera(rng):
    """Verschluss einer Kamera: zweimal ein kurzes, trockenes Klicken."""
    out = np.zeros(int(RATE * 0.22))
    for start, loud in ((0.0, 1.0), (0.075, 0.7)):
        click = band(noise(rng, 0.03), 1200, 7000) * np.exp(-times(0.03) / 0.006)
        at = int(RATE * start)
        out[at:at + len(click)] += click * loud
    return out


def notice(rng): return modes([(740, 1, 0.05), (1110, 0.4, 0.035)], 0.3)


# ------------------------------------------------------------------------------------------------ Natur

def bird(kind):
    def tit(rng):                                                                                 # Meise: zi-da zi-da
        out = np.zeros(int(1.4 * RATE))
        high, low = rng.uniform(4700, 5200), rng.uniform(3500, 3900)
        for index in range(rng.integers(2, 4)):
            put(out, tone(high, 0.12) * swell(0.12, 0.6), index * 0.34, 0.9)
            put(out, tone(low, 0.15) * swell(0.15, 0.6), index * 0.34 + 0.14, 1.0)
        return out

    def finch(rng):                                                                               # Buchfink: fallende Reihe, Schnörkel
        out = np.zeros(int(2.0 * RATE))
        at, pitch = 0.0, rng.uniform(4900, 5400)
        for index in range(12):
            put(out, tone(glide(pitch * 1.12, pitch * 0.86, 0.07), 0.07) * swell(0.07, 0.8), at, 0.5 + 0.05 * index)
            at += 0.105 - 0.003 * index
            pitch *= 0.955
        put(out, tone(np.concatenate([glide(2600, 4300, 0.1), glide(4300, 3000, 0.1)]), 0.2) * swell(0.2, 0.6), at, 1.1)
        return out

    def blackbird(rng):                                                                           # Amsel: ruhige Flötentöne
        out = np.zeros(int(2.4 * RATE))
        at = 0.0
        for _ in range(rng.integers(4, 7)):
            length = rng.uniform(0.14, 0.32)
            start = rng.uniform(1700, 2700)
            put(out, tone(glide(start, start * rng.uniform(0.8, 1.3), length) * (1 + 0.012 * tone(24, length)), length) * swell(length, 0.7), at, rng.uniform(0.6, 1))
            at += length + rng.uniform(0.02, 0.1)
        return out

    def cuckoo(rng):
        out = np.zeros(int(1.0 * RATE))
        for at, pitch, length in ((0, 667, 0.2), (0.36, 540, 0.3)):
            put(out, (tone(pitch, length) + 0.15 * tone(pitch * 2, length)) * swell(length, 0.6), at)
        return out
    return {'tit': tit, 'finch': finch, 'blackbird': blackbird, 'cuckoo': cuckoo}[kind]


def owl(rng):
    out = np.zeros(int(2.8 * RATE))
    for at, length in ((0, 0.5), (1.3, 0.16), (1.6, 0.8)):
        pitch = glide(400, 370, length) * (1 + 0.012 * tone(13, length))
        put(out, (tone(pitch, length) + 0.12 * tone(pitch * 2, length)) * swell(length, 0.7), at)
    return out


def cowbell(rng):
    base = rng.uniform(560, 720)
    ring = modes([(base, 1, 0.13), (base * 1.52, 0.8, 0.10), (base * 2.61, 0.5, 0.06), (base * 3.9, 0.3, 0.03)], 0.9)
    out = np.zeros(int(1.3 * RATE))
    put(out, ring, 0)
    put(out, ring, rng.uniform(0.18, 0.4), rng.uniform(0.3, 0.6))
    return out


def thunder(rng):
    seconds = 5.0
    out = band(noise(rng, seconds), 28, 190) * decay(seconds, 1.1, 0.08)
    for _ in range(7):
        put(out, band(noise(rng, 1.4), 35, 420) * decay(1.4, 0.22, 0.03), rng.uniform(0, 2.4), rng.uniform(0.3, 1.0))
    return out


def church_bell(rng):
    base = 233.0
    return modes([(base, 1, 0.9), (base * 0.5, 0.6, 1.3), (base * 1.2, 0.7, 0.7), (base * 1.5, 0.4, 0.5), (base * 2, 0.8, 0.45),
                  (base * 2.74, 0.35, 0.25), (base * 4.1, 0.25, 0.12)], 5.0) * fade_out(5.0, 1.0)


# ------------------------------------------------------------------------------------------------ Schleifen

def wind_loop(rng):
    seconds = 16.0
    out = loop_noise(rng, seconds, 90, 520) * loop_wave(seconds, [(2, 0.25, 0.1), (3, 0.2, 0.6), (7, 0.1, 0.3)], 0.7)
    return out + 0.22 * loop_noise(rng, seconds, 700, 3800) * loop_wave(seconds, [(3, 0.4, 0.55), (5, 0.25, 0.2)], 0.65)


def crickets_loop(rng):
    out = np.zeros(int(8.0 * RATE))
    for pitch, period, gain, shift in ((4350, 0.8, 1.0, 0.0), (4720, 1.0, 0.6, 0.35), (4080, 0.5, 0.35, 0.2)):
        for index in range(int(8.0 / period)):
            for pulse in range(3):
                put_around(out, tone(pitch, 0.045) * swell(0.045), shift + index * period + pulse * 0.055, gain)
    return out + 0.02 * loop_noise(rng, 8.0, 3000, 8000)


def rain_loop(rng):
    out = 0.55 * loop_noise(rng, 8.0, 900, 9500) + 0.2 * loop_noise(rng, 8.0, 250, 900)
    for _ in range(900):
        put_around(out, band(noise(rng, 0.02), 1500, 9000) * decay(0.02, 0.002, 0.0004), rng.uniform(0, 8), rng.uniform(0.1, 0.8))
    return out


def stream_loop(rng):
    out = 0.35 * loop_noise(rng, 9.0, 300, 2400) * loop_wave(9.0, [(5, 0.15, 0), (8, 0.12, 0.4)])
    for _ in range(420):
        put_around(out, drop(rng, rng.uniform(320, 1500)), rng.uniform(0, 9), rng.uniform(0.08, 0.5))
    return out


def lake_loop(rng):
    out = np.zeros(int(12.0 * RATE))
    for index in range(5):                                                                        # kleine Wellen am Ufer
        length = rng.uniform(1.6, 2.2)
        put_around(out, band(noise(rng, length), 250, 2200) * swell(length, 2.2), index * 2.4 + rng.uniform(0, 0.4), rng.uniform(0.5, 1))
    for _ in range(40):
        put_around(out, drop(rng, rng.uniform(300, 800)), rng.uniform(0, 12), rng.uniform(0.05, 0.2))
    return out


def waterfall_loop(rng):
    return 0.7 * loop_noise(rng, 8.0, 140, 1300) + 0.45 * loop_noise(rng, 8.0, 1300, 8000) * loop_wave(8.0, [(9, 0.08, 0), (14, 0.06, 0.3)])


def fire_loop(rng):
    out = 0.12 * loop_noise(rng, 8.0, 90, 700) * loop_wave(8.0, [(6, 0.3, 0), (11, 0.2, 0.4)])
    for _ in range(150):
        put_around(out, band(noise(rng, 0.03), 900, 7500) * decay(0.03, rng.uniform(0.002, 0.007), 0.0004), rng.uniform(0, 8), rng.uniform(0.05, 1) ** 2)
    return out


def underwater_loop(rng):
    out = loop_noise(rng, 10.0, 45, 260) * loop_wave(10.0, [(3, 0.3, 0), (5, 0.15, 0.5)], 0.7)
    for _ in range(22):
        pitch = rng.uniform(160, 420)
        put_around(out, tone(glide(pitch, pitch * 1.6, 0.1), 0.1) * decay(0.1, 0.03, 0.008), rng.uniform(0, 10), rng.uniform(0.05, 0.3))
    return out


# ------------------------------------------------------------------------------------------------ Geländespiele

def drum(pitch, skin):
    """Handtrommel: ein tiefer Ton, der beim Anschlag kurz höher ist, und das Klatschen auf dem Fell."""
    def make(rng):
        out = np.zeros(int(0.7 * RATE))
        base = pitch * rng.uniform(0.97, 1.03)
        put(out, tone(glide(base * 1.7, base, 0.6, 0.25), 0.6) * decay(0.6, 0.085, 0.002), 0, 1.0)
        put(out, modes([(base * 1.59, 0.35, 0.05), (base * 2.3, 0.18, 0.03)], 0.3), 0)
        put(out, band(noise(rng, 0.1), 500, 3200) * decay(0.1, 0.008, 0.0008), 0, skin)
        return out
    return make


def heartbeat(rng):
    """Zwei dumpfe Schläge kurz nacheinander."""
    out = np.zeros(int(0.55 * RATE))
    for at, pitch, gain in ((0.0, 58, 1.0), (0.17, 48, 0.7)):
        put(out, tone(glide(pitch * 1.5, pitch, 0.25, 0.4), 0.25) * decay(0.25, 0.05, 0.008), at, gain)
    return out + 0.05 * band(noise(rng, 0.55), 60, 240) * decay(0.55, 0.08, 0.01)


def whistle(rng):
    """Trillerpfeife: zwei nahe Töne, von der Kugel zerhackt."""
    seconds = 0.75
    flutter = 0.6 + 0.4 * np.sin(2 * np.pi * rng.uniform(26, 31) * times(seconds))
    call = tone(glide(2350, 2480, seconds, 0.3), seconds) + 0.7 * tone(glide(2620, 2760, seconds, 0.3), seconds)
    return (call * flutter + 0.12 * band(noise(rng, seconds), 2000, 7000)) * swell(seconds, 0.35)


def band_rip(rng):
    """Das Bändeli reisst ab."""
    out = np.zeros(int(0.35 * RATE))
    for index in range(14):
        put(out, band(noise(rng, 0.03), 1200, 8500) * decay(0.03, 0.005, 0.0006), index * 0.012 * rng.uniform(0.8, 1.2), rng.uniform(0.4, 1.0))
    put(out, modes([(310, 1, 0.02), (620, 0.4, 0.012)], 0.15), 0.17, 0.6)
    return out


def rush_loop(rng):
    """Fahrtwind im Ohr beim Rennen."""
    seconds = 6.0
    out = loop_noise(rng, seconds, 220, 1500) * loop_wave(seconds, [(5, 0.2, 0.1), (9, 0.14, 0.4), (17, 0.08, 0.7)], 0.75)
    return out + 0.18 * loop_noise(rng, seconds, 1800, 6000) * loop_wave(seconds, [(7, 0.3, 0.2), (13, 0.2, 0.5)], 0.6)


# Name → (Funktion, Anzahl Varianten, Spitzenpegel)
SOUNDS = {
    'step_grass': (step_grass, 5, 0.5), 'step_gravel': (step_gravel, 5, 0.55), 'step_wood': (step_wood, 4, 0.6), 'step_water': (step_water, 4, 0.6),
    'hoof_soft': (hoof_soft, 5, 0.75), 'hoof_hard': (hoof_hard, 5, 0.6), 'horse_snort': (horse_snort, 3, 0.6),
    'chop_wood': (chop_wood, 5, 0.9), 'tree_fall': (tree_fall, 2, 0.95), 'stone_hit': (stone_hit, 5, 0.8), 'stone_break': (stone_break, 2, 0.85),
    'wood_creak': (wood_creak, 3, 0.6), 'wood_snap': (wood_snap, 3, 0.9),
    'clipper': (clipper, 3, 0.45), 'snip': (snip, 4, 0.5), 'milk_squirt': (milk_squirt, 3, 0.5), 'brush_stroke': (brush_stroke, 3, 0.4),
    'saw': (saw_stroke, 4, 0.6), 'hammer': (hammer_hit, 4, 0.8), 'rustle': (rustle, 4, 0.55), 'pick_up': (pick_up, 3, 0.5),
    'craft_done': (craft_done, 1, 0.7), 'coins': (coins, 3, 0.5), 'eat': (eat, 2, 0.5), 'door': (door, 1, 0.7),
    'splash': (splash, 3, 0.8), 'swim': (swim_stroke, 4, 0.5), 'bubbles': (bubbles, 3, 0.5),
    'line_cast': (line_cast, 2, 0.6), 'float_plop': (float_plop, 2, 0.6), 'fish_bite': (fish_bite, 1, 0.8), 'reel': (reel_turn, 2, 0.5),
    'bow_draw': (bow_draw, 1, 0.5), 'bow_release': (bow_release, 2, 0.8), 'arrow_hit': (arrow_hit, 3, 0.8),
    'guitar_g': (guitar(98.0), 1, 0.8), 'guitar_d': (guitar(146.8), 1, 0.8), 'guitar_a': (guitar(220.0), 1, 0.8), 'guitar_e': (guitar(329.6), 1, 0.8),
    # Mit Griffen: sechs Saiten wie auf einer echten Gitarre; d und e hat schon der einfache Modus.
    'guitar_low_e': (guitar(82.4), 1, 0.8), 'guitar_low_a': (guitar(110.0), 1, 0.8), 'guitar_mid_g': (guitar(196.0), 1, 0.8), 'guitar_mid_h': (guitar(246.9), 1, 0.8),
    'guitar_buzz': (guitar_buzz, 3, 0.7),
    'ui_click': (ui_click, 1, 0.4), 'ui_open': (ui_open, 1, 0.35), 'ui_close': (ui_close, 1, 0.3), 'ui_refused': (ui_refused, 1, 0.5), 'notice': (notice, 1, 0.4), 'camera': (camera, 1, 0.45),
    'quest_new': (melody([(G, 0, 0.8), (C2, 1, 1)], 0.16), 1, 0.6),
    'quest_done': (melody([(C, 0, 0.8), (E, 1, 0.8), (G, 2, 0.9), (C2, 3, 1)], 0.13, 1.4), 1, 0.7),
    'badge': (melody([(G, 0, 0.8), (G, 1, 0.8), (C2, 2, 1), (E2, 3, 1), (G2, 5, 1), (E2, 5, 0.6), (C2, 5, 0.6)], 0.14, 1.9), 1, 0.75),
    'discovery': (melody([(D, 0, 0.7), (A, 1, 0.9), (D2, 2, 1), (E2, 4, 0.8)], 0.18, 1.8), 1, 0.65),
    'chapter': (melody([(C, 0, 0.8), (E, 0, 0.6), (G, 2, 0.8), (A, 3, 0.8), (G, 4, 0.8), (E, 6, 0.8), (D, 7, 0.7), (C, 8, 1), (G, 8, 0.6), (C2, 8, 0.8)], 0.21, 2.6), 1, 0.75),
    'bird_tit': (bird('tit'), 3, 0.5), 'bird_finch': (bird('finch'), 2, 0.5), 'bird_blackbird': (bird('blackbird'), 4, 0.5), 'bird_cuckoo': (bird('cuckoo'), 1, 0.5),
    'owl': (owl, 1, 0.5), 'cowbell': (cowbell, 4, 0.6), 'thunder': (thunder, 2, 0.95), 'church_bell': (church_bell, 1, 0.8),
    'wind_loop': (wind_loop, 1, 0.6), 'crickets_loop': (crickets_loop, 1, 0.5), 'rain_loop': (rain_loop, 1, 0.6), 'stream_loop': (stream_loop, 1, 0.6),
    'lake_loop': (lake_loop, 1, 0.5), 'waterfall_loop': (waterfall_loop, 1, 0.7), 'fire_loop': (fire_loop, 1, 0.7), 'underwater_loop': (underwater_loop, 1, 0.6),
    'drum_low': (drum(72, 0.25), 3, 0.9), 'drum_high': (drum(128, 0.5), 3, 0.8), 'heartbeat': (heartbeat, 1, 0.9), 'whistle': (whistle, 2, 0.5),
    'band_rip': (band_rip, 2, 0.7), 'rush_loop': (rush_loop, 1, 0.6),
    'doorbell': (doorbell, 2, 0.6), 'toothpaste': (toothpaste, 2, 0.5), 'cone_spill': (cone_spill, 2, 0.8),
}


def main() -> None:
    wanted = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    for name, (make, count, peak) in SOUNDS.items():
        if wanted and name not in wanted:
            continue
        for index in range(count):
            rng = np.random.default_rng(zlib.crc32(f'{name}{index}'.encode()))                    # immer dasselbe Ergebnis
            sound = make(rng)
            sound = sound - np.mean(sound)
            path = OUTPUT / (f'{name}_{index + 1}.wav' if count > 1 else f'{name}.wav')
            save(path, level(sound, peak), name.endswith('_loop'))
    print(f'Fertig: {len(wanted) or len(SOUNDS)} Geräusche in {OUTPUT}')


main()
