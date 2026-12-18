"""Original, periodic V12-inspired exhaust tones; no third-party recordings."""
import math
import struct
import wave
from pathlib import Path

RATE = 44100
DESTINATION = Path(__file__).resolve().parents[1] / "assets" / "audio"
for name, loaded in [("v12_load", True), ("v12_coast", False)]:
    values = []
    for i in range(RATE * 2):
        t = i / RATE
        # 9000 rpm, six firing events per revolution; all frequencies close
        # exactly over two seconds so the sample loops without a seam.
        phase = 2 * math.pi * 900 * t + 0.10 * math.sin(2 * math.pi * 150 * t)
        tone = sum(math.sin(phase * h + h * 0.23) / h ** (1.15 if loaded else 1.8)
                   for h in range(1, 9))
        tone += 0.32 * math.sin(2 * math.pi * 150 * t)
        tone += 0.14 * math.sin(2 * math.pi * 450 * t)
        tone *= 0.9 + 0.1 * math.sin(2 * math.pi * 75 * t)
        values.append(math.tanh(tone * (1.4 if loaded else 0.8)))
    gain = 0.84 / max(abs(v) for v in values)
    with wave.open(str(DESTINATION / (name + ".wav")), "wb") as output:
        output.setnchannels(1)
        output.setsampwidth(2)
        output.setframerate(RATE)
        output.writeframes(b"".join(struct.pack("<h", round(v * gain * 32767)) for v in values))
    print(name, "peak=0.84, 44100 Hz, 2 seconds")
