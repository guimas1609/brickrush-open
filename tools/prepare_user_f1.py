"""Analyze and prepare Paulo's authorized reference; no external upload.

The source is not identified as an authenticated car/year or calibrated RPM.
Run --analyze to inspect candidate stable bands before generating assets.
Requires NumPy and ffmpeg only during preparation.
"""
from pathlib import Path
import argparse
import hashlib
import json
import subprocess
import wave
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
RATE = 44100
SOURCE = ROOT / 'AUDIO F1.m4a'
OUT = ROOT / 'assets/audio/user_f1'


def decode():
    result = subprocess.run(['ffmpeg', '-v', 'error', '-i', str(SOURCE), '-f',
                             'f32le', '-ac', '1', '-ar', str(RATE), 'pipe:1'],
                            check=True, capture_output=True)
    return np.frombuffer(result.stdout, dtype='<f4').astype(np.float64)


def measure(x):
    frames = np.lib.stride_tricks.sliding_window_view(x, 4096)[::2048]
    spectrum = abs(np.fft.rfft(frames * np.hanning(4096), axis=1))
    hz = np.fft.rfftfreq(4096, 1 / RATE)
    band = (hz >= 250) & (hz <= 1800)
    peaks = hz[band][np.argmax(spectrum[:, band], axis=1)]
    rms = np.sqrt(np.mean(frames * frames, axis=1))
    peak = float(np.median(peaks))
    return peak, float(np.std(peaks) / max(peak, 1)), float(np.mean(rms)), float(np.std(rms) / max(np.mean(rms), 1e-6))


def candidates(audio):
    result = []
    for duration in [2.0, 1.25, .75]:
        for start in np.arange(.5, len(audio) / RATE - duration - .1, .125):
            x = audio[int(start * RATE):int((start + duration) * RATE)]
            hz, drift, rms, envelope = measure(x)
            if rms > .015:
                result.append(dict(start=float(start), length=duration, hz=hz, drift=drift, rms=rms,
                                   envelope=envelope, score=drift + .12 * envelope + .001 / rms + .025*(2-duration)))
    return result


def write_wav(path, x):
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), 'wb') as file:
        file.setparams((1, 2, RATE, 0, 'NONE', 'not compressed'))
        file.writeframes(np.rint(np.clip(x, -.999, .999) * 32767).astype('<i2').tobytes())


def make_loop(audio, item):
    x = audio[int(item['start'] * RATE):int((item['start'] + item['length']) * RATE)].copy()
    x -= x.mean()
    spectrum = np.fft.rfft(x)
    hz = np.fft.rfftfreq(len(x), 1 / RATE)
    # Gentle rumble removal, not harmonic synthesis or a new engine identity.
    spectrum *= np.clip((hz - 70) / 90, 0, 1)
    x = np.fft.irfft(spectrum, n=len(x))
    block = int(RATE * .02)
    centres = np.arange(0, len(x), block)
    envelope = np.array([np.sqrt(np.mean(x[i:i+block]**2)) for i in centres])
    envelope = np.convolve(np.pad(envelope, (5, 5), mode='wrap'), np.ones(11)/11, mode='valid')
    gain = np.clip(np.median(envelope) / np.maximum(envelope, 1e-5), .65, 1.5)
    x *= np.interp(np.arange(len(x)), centres, gain)
    # Match a correlated section of the head to the tail before crossfading.
    fade = int(.12 * RATE)
    tail = x[-fade:]
    scores = []
    for offset in range(0, int(.08 * RATE), 8):
        head = x[offset:offset+fade]
        scores.append((float(np.dot(head, tail) / (np.linalg.norm(head)*np.linalg.norm(tail)+1e-12)), offset))
    offset = max(scores)[1]
    x = x[offset:]
    t = .5 - .5*np.cos(np.linspace(0, np.pi, fade))
    blend = x[-fade:]*(1-t) + x[:fade]*t
    x = np.concatenate([x[fade:-fade], blend])
    n = int(.003 * RATE)
    x[-n:] -= (x[-1]-x[0])*(.5-.5*np.cos(np.linspace(0, np.pi, n)))
    # Comparable loudness across layers, with conservative digital headroom.
    x *= min(.20/max(np.sqrt(np.mean(x*x)), 1e-6), .85/max(abs(x)))
    return x


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--analyze', action='store_true')
    args = parser.parse_args()
    audio = decode()
    rows = candidates(audio)
    if args.analyze:
        print('PEAK_PERCENTILES', np.percentile([r['hz'] for r in rows], [0,10,25,50,75,90,100]).tolist())
        for t in range(0, int(len(audio)/RATE)-2, 5):
            print('TIMELINE', t, measure(audio[t*RATE:(t+2)*RATE]))
    # Relative ranges actually present in this recording, not assumed V10 RPM.
    groups = [('low', 280, 390), ('mid', 390, 470), ('high', 470, 650)]
    selected = []
    for name, lo, hi in groups:
        options = sorted([r for r in rows if lo <= r['hz'] < hi], key=lambda r: r['score'])
        print(name, json.dumps(options[:8], indent=2))
        if not options:
            if args.analyze:
                continue
            raise RuntimeError('No usable reference candidates in band ' + name)
        if options[0]['drift'] > .06:
            raise RuntimeError('Candidate too unstable for an engine loop: ' + name)
        selected.append((name, options[0]))
    if args.analyze:
        return
    manifest = dict(source='AUDIO F1.m4a', sha256=hashlib.sha256(SOURCE.read_bytes()).hexdigest(),
                    authorization='User explicitly authorized local use and asserted rights in this conversation.',
                    duration_seconds=len(audio)/RATE, mix_rate=RATE, layers=[])
    for name, item in selected:
        x = make_loop(audio, item)
        write_wav(OUT / f'{name}.wav', x)
        quantized = np.rint(x*32767).astype('<i2').astype(float)/32767
        levels = np.array([np.sqrt(np.mean(part*part)) for part in np.array_split(quantized, 80)])
        manifest['layers'].append(dict(name=name, file=f'{name}.wav', source_start_seconds=item['start'],
            source_length_seconds=item['length'], anchor_hz=item['hz'], pitch_drift=item['drift'],
            duration_seconds=len(x)/RATE, rms=float(np.sqrt(np.mean(quantized**2))),
            peak=float(max(abs(quantized))), wrap_jump=float(abs(quantized[-1]-quantized[0])),
            silent_blocks=int(np.sum(levels<.001)),
            changes='Mono downmix, DC/rumble removal, bounded slow envelope leveling, correlation-aligned wrap crossfade, endpoint correction, loudness/headroom normalization.'))
    (OUT / 'manifest.json').write_text(json.dumps(manifest, indent=2), encoding='utf-8')
    print(json.dumps(manifest, indent=2))


if __name__ == '__main__':
    main()
