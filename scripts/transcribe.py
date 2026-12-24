#!/usr/bin/env python3
"""transcribe.py AUDIO [OUT_PREFIX] -> OUT_PREFIX.words.json + OUT_PREFIX.transcript.txt
Uses faster-whisper with word timestamps. Default OUT_PREFIX = voice (so voice.words.json)."""
import json, sys, os
from faster_whisper import WhisperModel

audio = sys.argv[1] if len(sys.argv) > 1 else "voice.wav"
prefix = sys.argv[2] if len(sys.argv) > 2 else "voice"
model_name = os.environ.get("WHISPER_MODEL", "small.en")
model = WhisperModel(model_name, device="cpu", compute_type="int8", cpu_threads=4)
segments, info = model.transcribe(audio, language="en", word_timestamps=True, beam_size=5, vad_filter=False)
words, lines = [], []
for seg in segments:
    text = seg.text.strip()
    lines.append(f"[{seg.start:6.2f} - {seg.end:6.2f}] {text}")
    for w in seg.words:
        word = w.word.strip()
        if word:
            words.append({"w": word, "s": round(float(w.start), 3), "e": round(float(w.end), 3)})
with open(prefix + ".words.json", "w", encoding="utf-8") as f:
    json.dump(words, f, ensure_ascii=False, indent=0)
with open(prefix + ".transcript.txt", "w", encoding="utf-8") as f:
    f.write("\n".join(lines) + "\n")
print("\n".join(lines))
print(f"\n{len(words)} words, ends at {words[-1]['e']:.2f} s" if words else "NO WORDS")
