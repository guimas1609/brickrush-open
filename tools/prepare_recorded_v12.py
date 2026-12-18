"""Transform small public-preview excerpts, not a copy of the whole recording.

V12 Formula One Engine.mp3, monsteruno, Freesound 67893, CC Sampling+ 1.0.
See assets/audio/RECORDED_V12.md for source, attribution and conditions.
"""
from pathlib import Path
import json
import wave
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
with wave.open(str(ROOT / 'tools/audio_source/v12_source.wav')) as source:
    rate = source.getframerate()
    audio = np.frombuffer(source.readframes(source.getnframes()), dtype='<i2').astype(float) / 32768

def dominant(x):
    spectrum = abs(np.fft.rfft(x * np.hanning(len(x))))
    hz = np.fft.rfftfreq(len(x), 1 / rate)
    band = (hz >= 350) & (hz <= 1600)
    return hz[band][spectrum[band].argmax()]

manifest = []
for name, lower, upper in [('low', 350, 650), ('mid', 650, 1050), ('high', 1050, 1600)]:
    candidates = []
    for start in np.arange(5, len(audio) / rate - 3.1, .25):
        x = audio[int(start * rate):int((start + 3) * rate)]
        rms = np.sqrt(np.mean(x*x))
        if rms < .08:
            continue
        peaks = np.array([dominant(part) for part in np.array_split(x, 12)])
        centre = np.median(peaks)
        if lower <= centre < upper:
            envelopes = np.array([np.sqrt(np.mean(part*part)) for part in np.array_split(x, 30)])
            score = np.std(peaks) / centre + .15*np.std(envelopes)/envelopes.mean() + .012 / rms
            candidates.append((score, float(start), float(centre)))
    _, start, hz = min(candidates)
    x = audio[int(start*rate):int((start+3)*rate)].copy()
    x -= x.mean()
    # Remove subsonic rumble and crossfade the wrap to avoid a click.
    spectrum = np.fft.rfft(x)
    spectrum[np.fft.rfftfreq(len(x), 1/rate) < 80] = 0
    x = np.fft.irfft(spectrum, n=len(x))
    fade = int(round(.15*hz))*int(round(rate/hz))
    t = np.linspace(0, 1, fade)
    blend = x[-fade:] * (1-t) + x[:fade] * t
    x = np.concatenate([x[fade:-fade], blend])
    # Slow envelope correction preserves texture without a repeating loud/quiet pulse.
    block = int(rate*.02)
    centres = np.arange(0,len(x),block)
    levels = np.array([np.sqrt(np.mean(x[i:i+block]**2)) for i in centres])
    levels = np.convolve(np.pad(levels,(5,5),mode="wrap"),np.ones(11)/11,mode="valid")
    gain = np.clip(.22/np.maximum(levels,.04),.5,2.5)
    x *= np.interp(np.arange(len(x)),centres,gain)
    # Remove residual endpoint mismatch over a short cosine blend.
    correction = x[-1]-x[0]
    n = int(rate*.003)
    x[-n:] -= correction*(.5-.5*np.cos(np.linspace(0,np.pi,n)))
    x *= .82 / max(abs(x))
    target = ROOT / f'assets/audio/f1_recorded_{name}.wav'
    with wave.open(str(target), 'wb') as output:
        output.setnchannels(1)
        output.setsampwidth(2)
        output.setframerate(rate)
        output.writeframes(np.rint(x*32767).astype('<i2').tobytes())
    manifest.append({'file': target.name, 'source_start_seconds': start,
                     'source_length_seconds': 3, 'dominant_hz': hz, 'loop_seconds': len(x)/rate, 'wrap_jump': float(abs(x[-1]-x[0])),
                     'changes': '3-second excerpt, DC/sub-80Hz removal, ordered wrap crossfade, slow envelope correction, endpoint correction, normalization; continuous RPM/load playback'})
(ROOT/'assets/audio/recorded_v12_manifest.json').write_text(json.dumps(manifest, indent=2))
print(json.dumps(manifest, indent=2))

