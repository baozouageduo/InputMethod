"""Generate a tiny, dependency-free WAV used for optional key feedback."""

from __future__ import annotations

import argparse
import math
import struct
import wave
from pathlib import Path


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--output",
        type=Path,
        default=Path("entry/src/main/resources/rawfile/key_click.wav"),
    )
    args = parser.parse_args()
    args.output.parent.mkdir(parents=True, exist_ok=True)
    sample_rate = 22050
    duration_seconds = 0.028
    frame_count = int(sample_rate * duration_seconds)
    frames = bytearray()
    for index in range(frame_count):
        progress = index / frame_count
        envelope = (1.0 - progress) ** 3
        value = int(32767 * 0.18 * envelope * math.sin(2.0 * math.pi * 1300 * index / sample_rate))
        frames.extend(struct.pack("<h", value))
    with wave.open(str(args.output), "wb") as audio_file:
        audio_file.setnchannels(1)
        audio_file.setsampwidth(2)
        audio_file.setframerate(sample_rate)
        audio_file.writeframes(bytes(frames))
    print(f"Wrote {args.output} ({args.output.stat().st_size} bytes)")


if __name__ == "__main__":
    main()

