"""Cut the Formless trailer from bot-test recordings.

How it works (see tools/trailer/README.md for the full recipe):
  1. capture.sh records Godot test bots with Movie Maker (frames + game SFX, music muted).
  2. This script cuts the shot list (EDL) below out of those recordings,
     lays the game's own music under each world, and overlays the title cards.

Every shot length is given in *beats* of its section's music, so each cut lands
on the beat. That's the oldest trick in trailer editing: cut on the music, and
even simple footage feels intentional.

Usage: python3 tools/trailer/make_trailer.py <clips_dir> <cards_dir> <out.mp4>
"""
import subprocess
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
MUSIC = REPO / "audio" / "music"
FPS = 60

# ---------------------------------------------------------------- the edit
# Each section: one music track (with its tempo), where in that track to start,
# and its shots. A shot = (clip name, start second in the clip, length in beats,
# zoom). zoom > 1 punches in on (cx, cy), given as fractions of the frame.
SECTIONS = [
    {   # Cold open: the formless blob in Joy, patient title music.
        "music": "title", "bpm": 72, "music_start": 0.0,
        "cards": [("open.png", 0.5, 3.2, 0.6)],
        "shots": [
            ("BLACK", 0, 4, 1.0),
            ("test_hugger_teaches_swipe_and_blocks_break", 0.9, 6, 1.15, (0.55, 0.75)),
        ],
    },
    {   # JOY: the Reveler's carnival track, a cut every bar.
        "music": "joy_boss", "bpm": 144, "music_start": 0.0,
        "shots": [
            ("test_route_room5_full", 5.5, 4, 1.0),
            ("test_route_room5_full", 16.6, 4, 1.0),
            ("test_tantrum_hidden_behind_eyes", 6.5, 4, 1.3, (0.6, 0.72)),
            ("test_boss_fight_and_reward", 4.0, 4, 1.2, (0.7, 0.65)),
            ("test_boss_fight_and_reward", 6.0, 4, 1.3, (0.4, 0.72)),
            ("test_boss_fight_and_reward", 8.0, 4, 1.3, (0.6, 0.72)),
        ],
    },
    {   # ANGER: the Furnace's track.
        "music": "anger_boss", "bpm": 132, "music_start": 0.0,
        "shots": [
            ("test_charger_teaches_slam", 3.0, 4, 1.3, (0.4, 0.62)),
            ("test_a3_vents_climb", 4.0, 4, 1.0),
            ("test_a3_vents_climb", 11.5, 4, 1.0),
            ("test_slag_king", 5.0, 4, 1.2, (0.6, 0.65)),
            ("test_slag_king", 10.5, 4, 1.0),
            ("test_furnace_fight_and_reward", 8.2, 4, 1.0),
        ],
    },
    {   # SADNESS: slow; let shots breathe for two beats each.
        "music": "sadness_boss", "bpm": 58, "music_start": 0.0,
        "shots": [
            ("test_mirror_teaches_linger", 6.0, 2, 1.0),
            ("test_s3_plates_and_climb", 7.3, 2, 1.0),
            ("test_party_embrace", 8.3, 2, 1.6, (0.55, 0.72)),
            ("test_drowning_one", 12.5, 2, 1.0),
            ("test_drowning_one", 19.3, 2, 1.3, (0.65, 0.72)),
        ],
    },
    {   # FEAR: eyes everywhere, cuts get shorter, then the Unspoken itself.
        "music": "fear_boss", "bpm": 84, "music_start": 0.0,
        "shots": [
            ("test_watcher_teaches_unmake", 26.0, 2, 1.25, (0.45, 0.72)),
            ("test_f4_audience_crossing", 2.0, 4, 1.0),
            ("test_unspoken", 21.8, 2, 1.3, (0.65, 0.7)),
            ("test_unspoken", 42.8, 2, 1.3, (0.4, 0.72)),
            ("test_unspoken", 63.0, 2, 1.0),
            ("test_unspoken", 76.5, 4, 1.0),
        ],
    },
    {   # The ending, then the title on black. The music box resolves.
        "music": "ending", "bpm": 70, "music_start": 0.0, "fade_out": 1.5,
        "cards": [("title.png", 5.6, 11.6, 1.0), ("sub.png", 6.4, 11.6, 1.0)],
        "shots": [
            ("test_ending", 3.5, 6, 1.0),
            ("BLACK", 0, 8, 1.0),
        ],
    },
]

SFX_DB = -7.0     # game sounds sit under the music
END_BLACK = 1.0   # seconds of black after the last card


def sh(cmd):
    print("+", " ".join(str(c) for c in cmd)[:240])
    subprocess.run([str(c) for c in cmd], check=True)


def frames_for(beats, bpm):
    return round(beats * 60.0 / bpm * FPS)


def cut_shot(clips, shot, n_frames, out):
    """One shot -> 1920x1080/60 video + its SFX, exactly n_frames long."""
    name, start, _beats, zoom, *rest = shot
    cx, cy = rest[0] if rest else (0.5, 0.5)
    vf = "fps=60,scale=1920:1080:flags=lanczos"
    if zoom != 1.0:
        w, h = 1920 / zoom, 1080 / zoom
        x = min(max(cx * 1920 - w / 2, 0), 1920 - w)
        y = min(max(cy * 1080 - h / 2, 0), 1080 - h)
        vf += f",crop={w:.0f}:{h:.0f}:{x:.0f}:{y:.0f},scale=1920:1080:flags=lanczos"
    vf += ",setsar=1,format=yuv420p"
    dur = n_frames / FPS
    if name == "BLACK":
        sh(["ffmpeg", "-v", "error", "-y", "-f", "lavfi", "-i", f"color=c=0x0b0a12:s=1920x1080:r=60:d={dur:.4f}",
            "-f", "lavfi", "-i", f"anullsrc=r=48000:cl=stereo:d={dur:.4f}", "-frames:v", n_frames,
            "-vf", "setsar=1,format=yuv420p", "-c:v", "libx264", "-preset", "fast", "-crf", "14",
            "-c:a", "pcm_s16le", "-shortest", out])
        return
    sh(["ffmpeg", "-v", "error", "-y", "-ss", f"{start:.3f}", "-i", clips / f"{name}.avi",
        "-t", f"{dur:.4f}", "-vf", vf, "-frames:v", n_frames,
        "-af", f"aresample=48000,apad,atrim=0:{dur:.4f},afade=t=in:d=0.02,afade=t=out:st={max(dur - 0.03, 0):.4f}:d=0.03",
        "-ac", "2", "-c:v", "libx264", "-preset", "fast", "-crf", "14", "-c:a", "pcm_s16le", out])


def music_part(sec, dur, out, fade_out=0.08):
    sh(["ffmpeg", "-v", "error", "-y", "-ss", f"{sec['music_start']:.3f}", "-stream_loop", "-1",
        "-i", MUSIC / f"{sec['music']}.ogg", "-t", f"{dur:.4f}",
        "-af", f"aresample=48000,afade=t=in:d=0.01,afade=t=out:st={max(dur - fade_out, 0):.4f}:d={fade_out}",
        "-ac", "2", "-c:a", "pcm_s16le", out])


def main():
    clips, cards, out = Path(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3])
    work = Path("/tmp/trailer_work")
    work.mkdir(exist_ok=True)
    seg_list, mus_list = [], []
    t = 0.0
    cards_at = []   # (png, start s, end s, fade s) on the trailer's timeline
    for si, sec in enumerate(SECTIONS):
        for png, a, b, fade in sec.get("cards", []):
            cards_at.append((png, t + a, t + b, fade))
        sec_frames = 0
        for i, shot in enumerate(sec["shots"]):
            n = frames_for(shot[2], sec["bpm"])
            seg = work / f"s{si:02d}_{i:02d}.mkv"
            cut_shot(clips, shot, n, seg)
            seg_list.append(seg)
            sec_frames += n
        dur = sec_frames / FPS
        mp = work / f"m{si:02d}.wav"
        music_part(sec, dur, mp, sec.get("fade_out", 0.08))
        mus_list.append(mp)
        print(f"section {si} ({sec['music']}): {t:.2f}s -> {t + dur:.2f}s")
        t += dur
    total = t

    (work / "segs.txt").write_text("".join(f"file '{p}'\n" for p in seg_list))
    (work / "mus.txt").write_text("".join(f"file '{p}'\n" for p in mus_list))
    sh(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", work / "segs.txt", "-c", "copy", work / "picture.mkv"])
    sh(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", work / "mus.txt", "-c", "copy", work / "music.wav"])

    # Overlays + final mix.
    inputs = ["-i", work / "picture.mkv", "-i", work / "music.wav"]
    fc, last = [], "[0:v]"
    fc.append(f"{last}tpad=stop_mode=add:stop_duration={END_BLACK}:color=black[v0]")
    last = "[v0]"
    for k, (png, a, b, fade) in enumerate(cards_at):
        inputs += ["-loop", "1", "-t", f"{total + END_BLACK:.3f}", "-i", cards / png]
        idx = 2 + k
        fc.append(f"[{idx}:v]format=rgba,fade=t=in:st={a}:d={fade}:alpha=1,fade=t=out:st={b - fade}:d={fade}:alpha=1[c{k}]")
        fc.append(f"{last}[c{k}]overlay=enable='between(t,{a},{b})'[v{k + 1}]")
        last = f"[v{k + 1}]"
    fc.append(f"{last}fade=t=in:d=0.6,fade=t=out:st={total + END_BLACK - 0.4}:d=0.4,format=yuv420p[vout]")
    fc.append(f"[0:a]volume={SFX_DB}dB[sfx]")
    fc.append(f"[1:a]apad[mus]")
    fc.append(f"[mus][sfx]amix=inputs=2:normalize=0:duration=first,atrim=0:{total + END_BLACK},"
              f"loudnorm=I=-14:TP=-1.5:LRA=11,aresample=48000[aout]")
    sh(["ffmpeg", "-v", "error", "-y", *inputs, "-filter_complex", ";".join(fc),
        "-map", "[vout]", "-map", "[aout]", "-c:v", "libx264", "-preset", "slow", "-crf", "18",
        "-profile:v", "high", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "192k",
        "-movflags", "+faststart", out])
    print(f"done: {out} ({total + END_BLACK:.1f}s)")


if __name__ == "__main__":
    main()
