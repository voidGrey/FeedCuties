"""Oyunun bütün seslerini ve müziğini üretir. Hazır kayıt veya örnek kullanmaz.

Gerekenler: Python 3, numpy, ffmpeg (libvorbis).
Kullanım: python tools/audio/make_audio.py
"""
import subprocess
import wave
from pathlib import Path

import numpy as np

RATE = 44100
OUT = Path(__file__).resolve().parents[2] / "art" / "audio"
rng = np.random.default_rng(39)


def hz(note):
    return 440.0 * 2 ** ((note - 69) / 12)


def span(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def fade(signal, attack=0.003, release=0.02):
    a, r = int(attack * RATE), int(release * RATE)
    signal[:a] *= np.linspace(0, 1, a)
    signal[-r:] *= np.linspace(1, 0, r)
    return signal


def glide(start, end, seconds, curve=1.0):
    """Frekansı start'tan end'e kayan sinüs."""
    t = span(seconds)
    f = start + (end - start) * (t / seconds) ** curve
    return np.sin(2 * np.pi * np.cumsum(f) / RATE)


def bell(note, seconds, decay=5.0):
    """Kalimba benzeri yumuşak vuruş."""
    t = span(seconds)
    f = hz(note)
    return fade(np.sin(2 * np.pi * f * t) * np.exp(-decay * t)
                + 0.28 * np.sin(2 * np.pi * 2 * f * t) * np.exp(-decay * 1.8 * t)
                + 0.12 * np.sin(2 * np.pi * 5.4 * f * t) * np.exp(-decay * 7 * t))


def noise(seconds, low, high):
    """Bant geçiren gürültü."""
    n = int(seconds * RATE)
    spectrum = np.fft.rfft(rng.standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / RATE)
    spectrum *= 1 / (1 + (low / np.maximum(f, 1)) ** 4) / (1 + (f / high) ** 4)
    out = np.fft.irfft(spectrum, n)
    return out / np.abs(out).max()


def mix(*parts):
    """(başlangıç saniyesi, ses, seviye) parçalarını toplar."""
    size = max(int(at * RATE) + len(s) for at, s, _ in parts)
    out = np.zeros(size)
    for at, s, level in parts:
        i = int(at * RATE)
        out[i:i + len(s)] += s * level
    return out


def save(name, signal, peak):
    signal = fade(signal * peak / np.abs(signal).max(), 0.001, 0.01)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes((signal * 32767).astype("<i2").tobytes())


def effects():
    def decay(seconds, k):
        return np.exp(-k * span(seconds))

    save("tap", glide(620, 880, 0.07) * decay(0.07, 45), 0.4)
    save("select", mix((0, glide(300, 720, 0.13, 0.6) * decay(0.13, 14), 1),
                       (0, noise(0.12, 900, 4000) * decay(0.12, 30), 0.25)), 0.5)
    save("land", mix((0, glide(210, 95, 0.16, 0.5) * decay(0.16, 24), 1),
                     (0, noise(0.05, 300, 1800) * decay(0.05, 70), 0.35)), 0.6)
    # Sık çaldığı için kısa ve hafif. Perdesini oyun değiştirir.
    save("collect", bell(79, 0.16, 26), 0.3)
    save("deliver", glide(420, 190, 0.1, 0.6) * decay(0.1, 28), 0.3)
    save("clear", mix((0, bell(76, 0.4, 9), 0.8), (0.07, bell(83, 0.45, 8), 0.8)), 0.42)
    save("deny", mix((0, glide(190, 170, 0.08) * decay(0.08, 18), 1),
                     (0.09, glide(160, 140, 0.1) * decay(0.1, 18), 1)), 0.5)
    knock = mix((0, glide(330, 170, 0.12, 0.4) * decay(0.12, 34), 1),
                (0, noise(0.06, 700, 5000) * decay(0.06, 75), 0.7))
    save("strike", knock, 0.7)
    save("break", mix((0, knock, 1), *[(0.03 + 0.035 * i, noise(0.09, 500 + 260 * i, 4200) * decay(0.09, 48), 0.65 - 0.09 * i)
                                       for i in range(5)]), 0.7)
    save("unlock", mix(*[(0.055 * i, bell(n, 0.5, 8), 0.8) for i, n in enumerate([79, 84, 88, 91])]), 0.45)
    save("refill", mix((0, glide(260, 640, 0.12) * decay(0.12, 12), 1),
                       (0.1, bell(84, 0.2, 18), 0.5)), 0.32)
    save("coin", mix((0, bell(88, 0.12, 12), 0.7), (0.06, bell(93, 0.4, 9), 1)), 0.4)
    # Resim geri gelirken yükselen dizi.
    scale = [65, 67, 69, 72, 74, 77, 79, 81, 84, 86, 89, 91]
    save("reveal", mix(*[(0.075 * i, bell(n, 0.5, 9), 0.5 + 0.03 * i) for i, n in enumerate(scale)]), 0.5)
    chord = [(0.0, 65), (0.0, 69), (0.13, 72), (0.26, 77), (0.44, 81), (0.44, 84), (0.44, 77), (0.44, 65)]
    save("win", mix(*[(at, bell(n, 1.5, 2.6), 0.7) for at, n in chord],
                    *[(0.62 + 0.07 * i, bell(n, 0.7, 6), 0.25) for i, n in enumerate([89, 93, 96, 101])]), 0.62)
    save("lose", mix(*[(0.2 * i, bell(n, 0.9, 4), 0.8) for i, n in enumerate([72, 69, 65, 62])]), 0.45)


def music():
    beat = 60 / 92
    bars = 24
    size = int(bars * 4 * beat * RATE)
    left, right = np.zeros(size), np.zeros(size)

    def add(at, signal, level, pan=0.0):
        # Sondan taşan kuyruk başa eklenir. Böylece döngü kesintisiz olur.
        index = (int(at * beat * RATE) + np.arange(len(signal))) % size
        np.add.at(left, index, signal * level * (1 - pan) / 2 * 1.4)
        np.add.at(right, index, signal * level * (1 + pan) / 2 * 1.4)

    chords = {"F": (41, [57, 60, 65]), "Am": (45, [57, 60, 64]), "Bb": (46, [58, 62, 65]), "C": (48, [55, 60, 64]),
              "Dm": (38, [57, 62, 65]), "Gm": (43, [58, 62, 67])}
    part_a = ["F", "Am", "Bb", "C", "F", "Dm", "Gm", "C"]
    part_b = ["Bb", "C", "Am", "Dm", "Bb", "C", "F", "C"]
    # Ölçü başına (vuruş, nota).
    tune_a = [[(0, 72), (1, 77), (2.5, 76), (3, 72)], [(0, 74), (0.5, 72), (2, 69)],
              [(0, 70), (1, 74), (2.5, 72), (3, 70)], [(0, 72), (2, 67)],
              [(0, 69), (1, 72), (2, 77), (3, 79)], [(0, 81), (1.5, 79), (2, 77)],
              [(0, 74), (1, 77), (2.5, 74), (3, 70)], [(0, 72), (1.5, 74), (3, 76)]]
    tune_b = [[(0, 82), (1.5, 81), (2, 77)], [(0, 79), (1.5, 77), (2, 76)],
              [(0, 76), (1, 72), (2, 76), (3, 81)], [(0, 77), (2, 74)],
              [(0, 74), (0.5, 77), (1, 82), (2.5, 81)], [(0, 79), (1, 76), (2, 72)],
              [(0, 77), (1, 72), (2, 69), (3, 72)], [(0, 72), (2, 67), (3, 70)]]
    for bar in range(bars):
        part = bar // 8
        names, tune = (part_b, tune_b) if part == 1 else (part_a, tune_a)
        bass, notes = chords[names[bar % 8]]
        at = bar * 4
        t = span(4.6 * beat)
        for i, note in enumerate(notes):
            f = hz(note)
            swell = np.minimum(t / 0.7, 1) * np.minimum((t[-1] - t) / 0.7, 1)
            pad = (np.sin(2 * np.pi * f * 1.002 * t) + np.sin(2 * np.pi * f * 0.998 * t)
                   + 0.3 * np.sin(4 * np.pi * f * t)) * swell
            add(at, pad, 0.045, [-0.5, 0.0, 0.5][i])
        for when, note in [(0, bass), (2.5, bass + (7 if bar % 2 else 0))]:
            t = span(1.4 * beat)
            f = hz(note)
            add(at + when, fade((np.sin(2 * np.pi * f * t) + 0.35 * np.sin(4 * np.pi * f * t)) * np.exp(-2.2 * t), 0.01, 0.1), 0.26)
        arp = [notes[0], notes[1], notes[2], notes[1]]
        for i in range(8):
            add(at + i * 0.5, bell(arp[i % 4], 0.9, 6), 0.07 if i % 2 else 0.095, 0.45 if i % 2 else -0.45)
        for when, note in tune[bar % 8]:
            add(at + when, bell(note, 1.8, 3.2), 0.24, 0.1)
            if part == 2:
                add(at + when + 0.02, bell(note + 12, 1.0, 5), 0.05, -0.3)
        for i in range(8):
            t = span(0.06)
            add(at + i * 0.5, noise(0.06, 5000, 11000) * np.exp(-70 * t), 0.022 if i % 2 else 0.01, 0.25)
    # Döngüsel yankı da başa sarar.
    out = []
    for channel in (left, right):
        t = span(1.6)
        room = rng.standard_normal(len(t)) * np.exp(-4.2 * t)
        room = np.convolve(room, np.ones(6) / 6, "same")
        room /= np.sqrt((room ** 2).sum())
        wet = np.fft.irfft(np.fft.rfft(channel) * np.fft.rfft(room, size), size)
        out.append(channel + 0.22 * wet)
    stereo = np.stack(out, 1)
    stereo *= 0.7 / np.abs(stereo).max()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "3", "-map_metadata", "-1", str(OUT / "music.ogg")],
                   input=stereo.astype("<f4").tobytes(), check=True)


def luck():
    """Şans makinesinin sesleri. Rastgele diziyi değiştirmemek için en sonda üretilir."""
    def decay(seconds, k):
        return np.exp(-k * span(seconds))

    save("lever", mix((0, glide(240, 520, 0.16, 0.7) * decay(0.16, 10), 0.8),
                      (0.12, glide(260, 120, 0.14, 0.4) * decay(0.14, 26), 1),
                      (0.12, noise(0.07, 600, 4500) * decay(0.07, 60), 0.5)), 0.5)
    save("reel", mix((0, glide(520, 300, 0.09, 0.5) * decay(0.09, 34), 1), (0, bell(72, 0.22, 16), 0.6),
                     (0, noise(0.04, 900, 5000) * decay(0.04, 80), 0.3)), 0.42)
    save("tick", mix((0, glide(900, 640, 0.035) * decay(0.035, 90), 1)), 0.16)
    # Gizli birleşim: aşağıdan yukarı parıltı.
    save("combo", mix(*[(0.05 * i, bell(n, 0.7, 6), 0.7) for i, n in enumerate([72, 76, 79, 84, 88])],
                      (0.28, bell(96, 0.6, 7), 0.35)), 0.5)
    save("jackpot", mix(*[(0.06 * i, bell(n, 0.8, 5), 0.6) for i, n in enumerate([65, 69, 72, 77, 81, 84, 89, 93, 96])],
                        *[(0.6 + 0.09 * i, bell(n, 0.5, 8), 0.3) for i, n in enumerate([96, 93, 96, 101, 96, 101, 105])]), 0.6)
    save("level", mix((0, bell(67, 0.5, 6), 0.7), (0.12, bell(72, 0.5, 6), 0.7), (0.24, bell(76, 0.5, 6), 0.7),
                      *[(0.38, bell(n, 1.4, 3), 0.6) for n in (72, 79, 84, 88)]), 0.55)
    save("chest", mix((0, noise(0.2, 200, 1400) * decay(0.2, 14), 0.35), (0, glide(140, 260, 0.22) * decay(0.22, 8), 0.7),
                      *[(0.2 + 0.05 * i, bell(n, 0.9, 4), 0.55) for i, n in enumerate([77, 81, 84, 89, 93])]), 0.55)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    effects()
    music()
    luck()
