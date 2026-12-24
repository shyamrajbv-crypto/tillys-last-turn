# Tilly's Last Turn

A 9:16 vertical animated Short, drawn every frame by code with the
[film-director](https://github.com/nocodehack/film-director) skill.

**Logline:** A tiny clockwork mouse who winds the town clock must give up the
glowing key in her own back to restart the frozen gears before dawn.

- **Format:** 9:16 vertical, 24 fps, 1080x1920 final
- **Voice:** the director's own recording (see `script.txt`)
- **Final render:** GitHub Actions (`Render film` workflow), Mesa llvmpipe under Xvfb
- **Storyboard / checks:** on-device editing + GitHub stills workflow

## Recording the narration

1. Find a quiet room. Use the phone's Voice Recorder (WAV, M4A or MP3 is fine).
2. Read the lines in `script.txt` in order. Do **not** read the title.
3. Warm, unhurried storyteller voice. Leave about half a second between lines.
4. Start directly with "Every night..." and stop after "...ticks again."
5. Send the audio file here (or tell me its path on the phone).

## Pipeline notes

- `scripts/render.py` draws frames with Playwright. On this Android device the
  system Chromium's RGBA16F float framebuffer is incomplete, so rendered images
  are produced on GitHub's Ubuntu runners instead.
- GitHub runners have no GPU. The workflows run Chromium under `xvfb-run` with
  Mesa `llvmpipe` (`--use-angle=gl`), about 17x faster than SwiftShader.
- `Render stills` makes contact sheets for storyboard, audition, light, motion
  and camera checks. `Render film` fans frames out to parallel shards, then
  joins them with ffmpeg and `mix.wav`.
