"""Signal checks, not subjective listening approval."""
from pathlib import Path
import hashlib
import json
import wave
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
FOLDER = ROOT / 'assets/audio/user_f1'
manifest = json.loads((FOLDER / 'manifest.json').read_text(encoding='utf-8'))
failures = []
report = {'source_unchanged': hashlib.sha256((ROOT / 'AUDIO F1.m4a').read_bytes()).hexdigest() == manifest['sha256'], 'files': []}
if not report['source_unchanged']:
    failures.append('source hash')

for path in [*(FOLDER / name for name in ['low.wav', 'mid.wav', 'high.wav']),
             *(ROOT / 'build/reference_audio' / name for name in ['previous.wav', 'reference.wav']),
             ROOT / 'build/reference_engine_driving_review.wav']:
    if not path.exists():
        failures.append('missing ' + path.name)
        continue
    with wave.open(str(path)) as file:
        rate, channels, width = file.getframerate(), file.getnchannels(), file.getsampwidth()
        assert width == 2, path
        x = np.frombuffer(file.readframes(file.getnframes()), dtype='<i2').astype(float).reshape(-1, channels) / 32768
    block = max(1, int(rate*.02))
    levels = np.array([np.sqrt(np.mean(x[i:i+block]**2)) for i in range(0,len(x)-block+1,block)])
    item = dict(file=str(path.relative_to(ROOT)), seconds=len(x)/rate, rate=rate, channels=channels,
                peak=float(abs(x).max()), rms=float(np.sqrt(np.mean(x*x))),
                clipped_samples=int(np.sum(abs(x)>=.999)), silent_20ms_blocks=int(np.sum(levels<.0001)),
                wrap_jump=float(abs(x[-1]-x[0]).max()))
    if item['clipped_samples'] or item['peak'] > .99 or item['rms'] < .001:
        failures.append(path.name + ' headroom/silence')
    if path.parent == FOLDER:
        if item['wrap_jump'] > 1/32768 or item['silent_20ms_blocks']:
            failures.append(path.name + ' loop continuity')
        layer = next(layer for layer in manifest['layers'] if layer['file'] == path.name)
        if layer['pitch_drift'] > .06:
            failures.append(path.name + ' source drift')
    report['files'].append(item)

report['failures'] = failures
output = ROOT / 'build/reference_audio/signal_report.json'
output.parent.mkdir(parents=True, exist_ok=True)
output.write_text(json.dumps(report, indent=2), encoding='utf-8')
print(json.dumps(report, indent=2))
raise SystemExit(1 if failures else 0)
