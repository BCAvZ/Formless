"""Generates all of Formless's music and sound effects — original, synthesized
from scratch with numpy (no samples, no third-party audio).
Run from the repo root: python3 tools/generate_audio.py   (needs numpy + ffmpeg)

Output: audio/music/*.ogg (seamless loops) and audio/sfx/*.ogg.

How the music works (in plain words): each track is a few bars of chords
(a soft pad), a bass note per bar, and a little melody/arpeggio on top,
rendered note by note into a numpy buffer. The reverb tail that runs past
the end is folded back onto the start, so the loop has no seam."""
import pathlib, subprocess, tempfile, wave
import numpy as np

SR = 32000
ROOT = pathlib.Path(__file__).resolve().parent.parent / "audio"
rng = np.random.default_rng(7)

NOTE = {n: i for i, n in enumerate(["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"])}


def hz(name):
    """'A4' -> 440.0, 'C#3' -> ..."""
    pitch, octave = name[:-1], int(name[-1])
    return 440.0 * 2 ** ((NOTE[pitch] + 12 * (octave + 1) - 69) / 12)


# ---------------------------------------------------------------- building blocks
def t_axis(dur):
    return np.arange(int(dur * SR)) / SR


def osc(kind, f, dur, detune=0.0):
    t = t_axis(dur)
    ph = 2 * np.pi * f * (1 + detune) * t
    if kind == "sine":
        return np.sin(ph)
    if kind == "tri":
        return 2 / np.pi * np.arcsin(np.sin(ph))
    if kind == "saw":       # band-limited-ish: a few harmonics
        return sum(np.sin(ph * k) / k for k in range(1, 9)) * 0.6
    if kind == "square":
        return sum(np.sin(ph * k) / k for k in range(1, 12, 2)) * 0.8
    if kind == "bell":      # inharmonic partials, music-box feel
        return np.sin(ph) + 0.4 * np.sin(ph * 2.76) + 0.2 * np.sin(ph * 5.4)
    raise ValueError(kind)


def env(n, a=0.01, d=0.1, s=0.7, r=0.2):
    """ADSR over n samples (r is taken from the end)."""
    e = np.ones(n) * s
    A, D, R = int(a * SR), int(d * SR), int(r * SR)
    A = min(A, n); e[:A] = np.linspace(0, 1, A, endpoint=False)
    D = min(D, max(0, n - A)); e[A:A + D] = np.linspace(1, s, D, endpoint=False)
    R = min(R, n); e[n - R:] *= np.linspace(1, 0, R)
    return e


def lowpass_fast(x, cutoff):
    """A soft one-pole low-pass (its impulse response, applied by FFT convolution)."""
    a = np.exp(-2 * np.pi * cutoff / SR)
    n = len(x)
    k = np.arange(min(n, int(SR * 0.5)))
    h = (1 - a) * a ** k
    size = 1 << int(np.ceil(np.log2(n + len(h))))
    return np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(h, size), size)[:n]


def reverb(x, mix=0.3, length=2.2):
    """Cheap convolution reverb: exponentially decaying filtered noise."""
    n = int(length * SR)
    ir = rng.standard_normal(n) * np.exp(-np.linspace(0, 7, n))
    ir = lowpass_fast(ir, 3500)
    ir /= np.sqrt(np.sum(ir ** 2))
    size = 1 << int(np.ceil(np.log2(len(x) + n)))
    wet = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(ir, size), size)[:len(x) + n]
    out = np.zeros(len(x) + n)
    out[:len(x)] += x * (1 - mix)
    out += wet * mix
    return out


def noise(dur):
    return rng.standard_normal(int(dur * SR))


def place(buf, sig, at):
    i = int(at * SR)
    j = min(len(buf), i + len(sig))
    if i < len(buf):
        buf[i:j] += sig[:j - i]


def norm(x, peak=0.85):
    m = np.max(np.abs(x)) or 1.0
    return x / m * peak


def write_ogg(path, x, loop=False):
    path = ROOT / path
    path.parent.mkdir(parents=True, exist_ok=True)
    pcm = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        with wave.open(tmp.name, "wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
            w.writeframes(pcm.tobytes())
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", tmp.name, "-c:a", "libvorbis", "-q:a", "3",
                        str(path)], check=True)
    print("wrote", path.relative_to(ROOT.parent), f"{len(x) / SR:.1f}s")


# ---------------------------------------------------------------- music
def song(bpm, bars, chords, bass_kind, pad_kind, lead, lead_kind, pad_cut=1800, extra=None,
         verb=0.35, pad_gain=0.22, bass_gain=0.35, lead_gain=0.28, beats=4):
    """chords: list of note-name lists (one per bar, cycled).
    lead: list of (beat_offset_in_loop, note_name_or_None, length_beats)."""
    beat = 60.0 / bpm
    loop = bars * beats * beat
    buf = np.zeros(int(loop * SR))
    for b in range(bars):
        ch = chords[b % len(chords)]
        start = b * beats * beat
        bar_len = beats * beat
        # Pad: the chord, softly, whole bar.
        pad = sum(osc(pad_kind, hz(n), bar_len + 0.3, detune=d)
                  for n in ch for d in (-0.003, 0.003)) / (len(ch) * 2)
        pad *= env(len(pad), a=0.35, d=0.4, s=0.8, r=0.5)
        place(buf, lowpass_fast(pad, pad_cut) * pad_gain, start)
        # Bass: the chord's root, an octave or two down.
        root = ch[0][:-1] + str(max(1, int(ch[0][-1]) - 2))
        bs = osc(bass_kind, hz(root), bar_len * 0.95)
        bs *= env(len(bs), a=0.02, d=0.3, s=0.6, r=0.3)
        place(buf, lowpass_fast(bs, 600) * bass_gain, start)
    for (off, note, ln) in lead:
        if note is None:
            continue
        s = osc(lead_kind, hz(note), ln * beat + 0.2)
        s *= env(len(s), a=0.005, d=0.15, s=0.35, r=0.25)
        place(buf, s * lead_gain, off * beat)
    if extra:
        extra(buf, beat)
    wet = reverb(buf, mix=verb)
    # Fold the tail back onto the start: seamless loop.
    out = wet[:len(buf)].copy()
    tail = wet[len(buf):]
    out[:len(tail)] += tail[:len(out)]
    # Match loudness across tracks (RMS about -17 dB), never clipping.
    out *= 10 ** (-17 / 20) / (np.sqrt(np.mean(out ** 2)) + 1e-9)
    return out / max(1.0, np.max(np.abs(out)) / 0.95)


def arp(chords, bars, pattern, beats=4, step=0.5, octave_up=1):
    """Arpeggiate each bar's chord with `pattern` (indexes into the chord)."""
    notes = []
    for b in range(bars):
        ch = chords[b % len(chords)]
        n = int(beats / step)
        for k in range(n):
            idx = pattern[k % len(pattern)]
            name = ch[idx % len(ch)]
            name = name[:-1] + str(int(name[-1]) + octave_up + idx // len(ch))
            notes.append((b * beats + k * step, name, step * 0.9))
    return notes


def drums(kick_beats=(0, 2), snare_beats=(1, 3), hat=0.5, kick_gain=0.5, snare_gain=0.25, hat_gain=0.06, bars=8, beats=4):
    def add(buf, beat):
        k = osc("sine", 55, 0.35) * np.exp(-np.linspace(0, 9, int(0.35 * SR)))
        sweep = np.sin(2 * np.pi * np.cumsum(np.linspace(140, 45, int(0.35 * SR))) / SR) * np.exp(-np.linspace(0, 8, int(0.35 * SR)))
        kick = (k + sweep) * kick_gain
        sn = lowpass_fast(noise(0.2), 4000) * np.exp(-np.linspace(0, 10, int(0.2 * SR))) * snare_gain
        ht = (noise(0.05) - lowpass_fast(noise(0.05), 6000)) * np.exp(-np.linspace(0, 12, int(0.05 * SR))) * hat_gain
        for b in range(bars):
            for kb in kick_beats:
                place(buf, kick, (b * beats + kb) * beat)
            for sb in snare_beats:
                place(buf, sn, (b * beats + sb) * beat)
            if hat:
                for h in np.arange(0, beats, hat):
                    place(buf, ht, (b * beats + h) * beat)
    return add


def rain(buf, beat):
    r = lowpass_fast(noise(len(buf) / SR), 2500) - lowpass_fast(noise(len(buf) / SR), 300)
    buf += r * 0.03


def heartbeat(gain=0.5, every=2):
    def add(buf, beat):
        thump = osc("sine", 48, 0.25) * np.exp(-np.linspace(0, 10, int(0.25 * SR))) * gain
        n = int(len(buf) / SR / beat)
        for b in range(0, n, every):
            place(buf, thump, b * beat)
            place(buf, thump * 0.6, b * beat + 0.28)
    return add


def both(*fs):
    def add(buf, beat):
        for f in fs:
            f(buf, beat)
    return add


def build_music():
    # Title — lilac, patient. Cmaj7 / Am7 / Fmaj7 / G
    ch = [["C4", "E4", "G4", "B4"], ["A3", "C4", "E4", "G4"], ["F3", "A3", "C4", "E4"], ["G3", "B3", "D4", "F#4"]]
    lead = [(i * 4 + 0, n, 3) for i, n in enumerate(["E5", "C5", "A4", "B4", "G5", "E5", "C5", "D5"])]
    write_ogg("music/title.ogg", song(72, 8, ch, "sine", "tri", lead, "bell", pad_cut=1400, verb=0.45, lead_gain=0.18))

    # Joy — bright, bouncy. I–V–vi–IV in D.
    ch = [["D4", "F#4", "A4"], ["A3", "C#4", "E4"], ["B3", "D4", "F#4"], ["G3", "B3", "D4"]]
    lead = arp(ch, 8, [0, 1, 2, 3, 2, 1, 0, 2], step=0.5)
    write_ogg("music/joy.ogg", song(116, 8, ch, "tri", "saw", lead, "tri", pad_cut=1600, verb=0.25, lead_gain=0.16,
                                    extra=drums(hat=0.5, kick_gain=0.35, snare_gain=0.16, hat_gain=0.04)))
    # The Reveler — a carnival that's too loud.
    lead = arp(ch, 8, [0, 2, 1, 3, 0, 2, 3, 1], step=0.25)
    write_ogg("music/joy_boss.ogg", song(144, 8, ch, "square", "saw", lead, "square", pad_cut=2200, verb=0.2,
                                         lead_gain=0.12, extra=drums(kick_beats=(0, 1, 2, 3), hat=0.25)))

    # Anger — low, heavy, minor. E minor riffing.
    ch = [["E3", "G3", "B3"], ["E3", "G3", "B3"], ["C3", "E3", "G3"], ["D3", "F#3", "A3"]]
    riff = [(b * 4 + o, n, 0.4) for b in range(8) for (o, n) in
            [(0, "E3"), (0.5, "E3"), (1.5, "G3"), (2, "E3"), (2.75, "A#3"), (3.25, "B3")]]
    write_ogg("music/anger.ogg", song(96, 8, ch, "saw", "saw", riff, "saw", pad_cut=900, verb=0.2, lead_gain=0.2,
                                      extra=drums(kick_beats=(0, 1.5, 2), snare_beats=(1, 3), hat=0, kick_gain=0.6)))
    riff = [(b * 4 + o, n, 0.3) for b in range(8) for (o, n) in
            [(0, "E3"), (0.25, "E3"), (0.5, "E4"), (1, "E3"), (1.5, "G3"), (2, "E3"), (2.5, "A#3"), (3, "B3"), (3.5, "D4")]]
    write_ogg("music/anger_boss.ogg", song(132, 8, ch, "saw", "saw", riff, "square", pad_cut=1200, verb=0.15,
                                           lead_gain=0.16, extra=drums(kick_beats=(0, 0.5, 2, 2.5), hat=0.5, kick_gain=0.6)))

    # Sadness — slow piano-ish notes in the rain. A minor.
    ch = [["A3", "C4", "E4"], ["F3", "A3", "C4"], ["C3", "E3", "G3"], ["G3", "B3", "D4"]]
    mel = ["E5", None, "C5", "B4", "A4", None, "G4", None, "A4", "C5", "B4", None, "E4", None, "G4", "A4"]
    lead = [(i * 2, n, 1.8) for i, n in enumerate(mel)]
    write_ogg("music/sadness.ogg", song(66, 8, ch, "sine", "tri", lead, "bell", pad_cut=1100, verb=0.5,
                                        lead_gain=0.2, extra=rain))
    lead = [(i * 2, n, 2.0) for i, n in enumerate(["A4", None, "G4", None, "F4", None, "E4", None] * 2)]
    write_ogg("music/sadness_boss.ogg", song(58, 8, [["A2", "C3", "E3"], ["F2", "A2", "C3"], ["D3", "F3", "A3"], ["E3", "G#3", "B3"]],
                                             "sine", "saw", lead, "tri", pad_cut=800, verb=0.55, lead_gain=0.2,
                                             extra=both(rain, heartbeat(0.25, 4))))

    # Fear — sparse, dissonant, something breathing. Tritones and seconds.
    ch = [["C3", "F#3", "B3"], ["C#3", "G3", "C4"], ["C3", "D#3", "F#3"], ["B2", "F3", "A#3"]]
    mel = [(1.5, "F#5", 0.5), (6, "G5", 0.3), (6.5, "F#5", 1), (13, "C6", 0.4), (19.5, "B5", 0.5), (20, "C6", 2),
           (27, "F#5", 0.5), (29.5, "D#5", 1)]
    write_ogg("music/fear.ogg", song(60, 8, ch, "sine", "tri", mel, "bell", pad_cut=700, verb=0.6, pad_gain=0.3,
                                     lead_gain=0.14, extra=heartbeat(0.2, 4)))
    mel = [(b * 4 + o, n, 0.25) for b in range(8) for (o, n) in [(0, "C5"), (0.5, "F#5"), (2, "C#5"), (3, "G5")]]
    write_ogg("music/fear_boss.ogg", song(84, 8, ch, "saw", "saw", mel, "bell", pad_cut=900, verb=0.45, pad_gain=0.28,
                                          lead_gain=0.14, extra=heartbeat(0.45, 1)))

    # The ending — a music box. It resolves.
    ch = [["F3", "A3", "C4"], ["C3", "E3", "G3"], ["D3", "F3", "A3"], ["A#2", "D3", "F3"],
          ["F3", "A3", "C4"], ["C3", "E3", "G3"], ["A#2", "D3", "F3"], ["F3", "A3", "C4"]]
    lead = arp(ch, 8, [0, 1, 2, 3, 2, 1], beats=4, step=2 / 3, octave_up=2)
    write_ogg("music/ending.ogg", song(70, 8, ch, "sine", "tri", lead, "bell", pad_cut=1200, verb=0.5, lead_gain=0.14))


# ---------------------------------------------------------------- sfx
def sweep(f0, f1, dur, kind="sine"):
    f = np.linspace(f0, f1, int(dur * SR))
    ph = 2 * np.pi * np.cumsum(f) / SR
    if kind == "sine":
        return np.sin(ph)
    if kind == "tri":
        return 2 / np.pi * np.arcsin(np.sin(ph))
    return np.sign(np.sin(ph)) * 0.5


def decay(n, rate):
    return np.exp(-np.linspace(0, rate, n))


def sfx(name, x, verb=0.0, peak=0.8):
    if verb:
        x = reverb(x, mix=verb, length=0.9)
    fade = min(len(x), int(0.012 * SR))          # no click at the end
    x = x.copy(); x[-fade:] *= np.linspace(1, 0, fade)
    write_ogg(f"sfx/{name}.ogg", norm(x, peak))


def build_sfx():
    sfx("hop", sweep(300, 620, 0.12) * env(int(0.12 * SR), 0.005, 0.05, 0.4, 0.06), peak=0.45)
    sfx("jump", sweep(220, 700, 0.18, "tri") * env(int(0.18 * SR), 0.005, 0.08, 0.4, 0.08), peak=0.45)
    n = int(0.12 * SR)
    sfx("land", lowpass_fast(noise(0.12), 500) * decay(n, 8) + osc("sine", 70, 0.12) * decay(n, 10) * 0.6, peak=0.5)
    n = int(0.18 * SR)
    whoosh = (lowpass_fast(noise(0.18), 3000) - lowpass_fast(noise(0.18), 600)) * np.sin(np.linspace(0, np.pi, n))
    sfx("swipe", whoosh, peak=0.55)
    n = int(0.3 * SR)
    sfx("slam", (lowpass_fast(noise(0.3), 1200) * decay(n, 4) + sweep(180, 60, 0.3) * decay(n, 5)), peak=0.75)
    n = int(0.16 * SR)
    sfx("strike", (noise(0.16) * decay(n, 18) * 0.5 + sweep(500, 120, 0.16, "tri") * decay(n, 9)), peak=0.7)
    n = int(0.35 * SR)
    sfx("strike_heavy", (lowpass_fast(noise(0.35), 2000) * decay(n, 6) + sweep(300, 50, 0.35) * decay(n, 4)), verb=0.15, peak=0.85)
    n = int(0.1 * SR)
    sfx("hit", (noise(0.1) * decay(n, 25) * 0.6 + osc("square", 160, 0.1) * decay(n, 20) * 0.4), peak=0.6)
    n = int(0.3 * SR)
    sfx("hurt", sweep(520, 160, 0.3, "square") * decay(n, 5) * 0.6 + lowpass_fast(noise(0.3), 900) * decay(n, 9), peak=0.7)
    pick = np.concatenate([osc("bell", hz("E6"), 0.07) * decay(int(0.07 * SR), 4), osc("bell", hz("B6"), 0.25) * decay(int(0.25 * SR), 6)])
    sfx("pickup", pick, verb=0.2, peak=0.5)
    heal = np.zeros(int(0.6 * SR))
    for i, nm in enumerate(["C5", "E5", "G5", "C6"]):
        place(heal, osc("sine", hz(nm), 0.3) * decay(int(0.3 * SR), 5), i * 0.08)
    sfx("heal", heal, verb=0.3, peak=0.55)
    gl = np.zeros(int(1.4 * SR))
    for i, nm in enumerate(["G5", "D6", "G6", "B6", "D7"]):
        place(gl, osc("bell", hz(nm), 0.8) * decay(int(0.8 * SR), 4), i * 0.09)
    sfx("glyph", gl, verb=0.5, peak=0.55)
    ab = np.zeros(int(2.2 * SR))
    for i, ch in enumerate([["C4", "G4", "E5"], ["F4", "C5", "A5"], ["G4", "D5", "B5"], ["C5", "G5", "E6"]]):
        for nm in ch:
            place(ab, osc("tri", hz(nm), 0.9) * env(int(0.9 * SR), 0.05, 0.2, 0.5, 0.4) / 3, i * 0.35)
    sfx("ability", ab, verb=0.5, peak=0.6)
    sp = sum(osc("sine", hz(nm), 2.0) for nm in ["C4", "G4", "E5", "B5"]) * env(int(2.0 * SR), 0.6, 0.5, 0.6, 0.9)
    sfx("still_point", sp, verb=0.6, peak=0.45)
    n = int(0.45 * SR)
    sfx("unmake_in", sweep(900, 200, 0.45) * decay(n, 3) * np.linspace(0.2, 1, n) + lowpass_fast(noise(0.45), 1500) * decay(n, 4) * 0.4,
        verb=0.4, peak=0.45)
    sfx("unmake_out", sweep(200, 700, 0.25) * decay(int(0.25 * SR), 4), verb=0.2, peak=0.45)
    # Voice: a soft, vowel-ish "hm" — two formants over a low hum.
    n = int(0.8 * SR)
    base = osc("saw", 160, 0.8) * env(n, 0.08, 0.2, 0.7, 0.35)
    vowel = lowpass_fast(base, 900) - lowpass_fast(base, 300) * 0.6
    sfx("voice", vowel, verb=0.35, peak=0.6)
    n = int(0.5 * SR)
    sfx("door", lowpass_fast(noise(0.5), 300) * decay(n, 4) + osc("sine", 50, 0.5) * decay(n, 5), peak=0.7)
    n = int(1.2 * SR)
    sfx("death", sweep(400, 60, 1.2, "tri") * decay(n, 3) + lowpass_fast(noise(1.2), 600) * decay(n, 3) * 0.5, verb=0.4, peak=0.6)
    n = int(0.5 * SR)
    sfx("boss_hit", lowpass_fast(noise(0.5), 1500) * decay(n, 5) + sweep(120, 40, 0.5) * decay(n, 3), verb=0.25, peak=0.85)
    n = int(0.25 * SR)
    sfx("echo", osc("bell", hz("A5"), 0.25) * decay(n, 6) * 0.6 + osc("bell", hz("E6"), 0.25) * decay(n, 8) * 0.3, verb=0.5, peak=0.4)
    n = int(0.15 * SR)
    sfx("ui_move", osc("sine", hz("A5"), 0.15) * decay(n, 10), peak=0.3)
    sfx("ui_select", np.concatenate([osc("sine", hz("E5"), 0.07) * decay(int(0.07 * SR), 5),
                                     osc("sine", hz("A5"), 0.2) * decay(int(0.2 * SR), 6)]), peak=0.4)


def build_collectible_sfx():
    """Collectibles (Pulse shards, keepsakes, the Hoarder). Separate so it can be
    run on its own without re-rolling every other sound:
    python3 tools/generate_audio.py collectibles"""
    # Pulse shard: one soft heartbeat, "lub-dub".
    n = int(0.25 * SR)
    thump = osc("sine", 52, 0.25) * decay(n, 10)
    beat = np.zeros(int(0.7 * SR))
    place(beat, thump, 0.0)
    place(beat, thump * 0.6, 0.28)
    place(beat, osc("bell", hz("C6"), 0.3) * decay(int(0.3 * SR), 8) * 0.25, 0.0)
    sfx("pulse", beat, verb=0.2, peak=0.6)
    # A new pip grows: one strong heartbeat under a warm rising chord.
    grow = np.zeros(int(1.6 * SR))
    place(grow, thump * 1.6, 0.0)
    place(grow, thump * 1.0, 0.28)
    for i, nm in enumerate(["A3", "E4", "A4", "C#5"]):
        place(grow, osc("tri", hz(nm), 1.0) * env(int(1.0 * SR), 0.1, 0.3, 0.5, 0.5) * 0.3, 0.3 + i * 0.07)
    sfx("pulse_grow", grow, verb=0.45, peak=0.7)
    # Keepsake: a single soft music-box note, left to ring.
    n = int(1.6 * SR)
    sfx("keepsake", osc("bell", hz("E5"), 1.6) * decay(n, 3) + osc("sine", hz("E6"), 1.6) * decay(n, 5) * 0.2,
        verb=0.55, peak=0.45)
    # Fragments flowing into the Hoarder: a low gulp.
    n = int(0.35 * SR)
    sfx("hoarder", sweep(220, 90, 0.35) * decay(n, 4) + lowpass_fast(noise(0.35), 400) * decay(n, 6) * 0.5,
        verb=0.2, peak=0.6)


if __name__ == "__main__":
    import sys
    if "collectibles" in sys.argv:
        build_collectible_sfx()
    else:
        build_sfx()
        build_collectible_sfx()
        build_music()
