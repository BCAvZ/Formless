# tools/trailer/

Makes the ~1-minute supercut trailer from the game's own bot tests. No hand-played footage.

1. **Record** each test the edit uses (they're listed in `make_trailer.py`):
   `tools/trailer/capture.sh test_unspoken` → `/tmp/clips/test_unspoken.avi`.
   Run several at once with `xargs -P 4`. On a 4-core cloud box all ~20 take about 25 minutes.
   Note: with several captures in parallel, `override.cfg` is shared — start them together.
2. **Cards**: `python3 tools/trailer/cards.py /tmp/cards` (title text, Inter font, Pillow).
3. **Cut**: `python3 tools/trailer/make_trailer.py /tmp/clips /tmp/cards trailer.mp4`.

The edit lives in `SECTIONS` in `make_trailer.py`: one section per world, each with the
world's boss music and a list of shots `(test, start second, length in beats, zoom, (x, y))`.
Shot lengths are in beats, so every cut lands on the music. If a room or bot route changes,
re-record and nudge the start seconds.

Needs Godot 4.6, `xvfb-run`, `ffmpeg`, Python 3 + Pillow.
