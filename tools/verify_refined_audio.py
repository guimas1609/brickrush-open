"""Verify audio assets/captures; does not certify subjective realism."""
import hashlib
import json
import wave
from pathlib import Path
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
BASE = ROOT/'assets/audio/user_f1'
REFINED = BASE/'refined'
SFX = ROOT/'assets/audio/refined'
manifest = json.loads((REFINED/'manifest.json').read_text())
failures = []
files = []


def read(path):
    with wave.open(str(path)) as source:
        assert source.getsampwidth()==2
        rate,channels = source.getframerate(),source.getnchannels()
        x = np.frombuffer(source.readframes(source.getnframes()),dtype='<i2').astype(float).reshape(-1,channels)/32768
    return x,rate


def signature(x,rate):
    x = x.mean(axis=1)
    frames = np.lib.stride_tricks.sliding_window_view(x,4096)[::4096]
    hz = np.fft.rfftfreq(4096,1/rate)
    power = np.mean(abs(np.fft.rfft(frames*np.hanning(4096),axis=1))**2,axis=0)
    bands = np.array([power[(hz>=lo)&(hz<hi)].sum() for lo,hi in [(250,600),(600,1600),(1600,4000),(4000,10000)]])
    return bands/bands.sum()


for path in [*REFINED.glob('*.wav'),*SFX.glob('*.wav'),
             *(ROOT/'build/audio_refinement'/name for name in ['approved_engine.wav','refined_engine.wav','tires.wav','impacts.wav']),
             ROOT/'build/refined_engine_driving_review.wav']:
    if not path.exists():
        failures.append('missing '+path.name)
        continue
    x,rate = read(path)
    block = int(rate*.02)
    levels = np.array([np.sqrt(np.mean(x[i:i+block]**2)) for i in range(0,len(x)-block+1,block)])
    row = dict(file=str(path.relative_to(ROOT)),seconds=len(x)/rate,rate=rate,peak=float(abs(x).max()),
               rms=float(np.sqrt(np.mean(x*x))),clipped_samples=int(np.sum(abs(x)>=.999)),
               silent_20ms_blocks=int(np.sum(levels<.0001)))
    if row['clipped_samples'] or row['rms']<.001:
        failures.append(path.name+' clipped or silent')
    if path.parent==REFINED:
        approved,base_rate = read(BASE/path.name)
        row['wrap_jump'] = float(abs(x[0]-x[-1]).max())
        row['approved_seconds'] = len(approved)/base_rate
        row['spectral_band_delta_db'] = (10*np.log10(np.maximum(signature(x,rate),1e-8)/np.maximum(signature(approved,base_rate),1e-8))).tolist()
        # The old cycle is now only part of a larger sequence, not the whole loop.
        shift = len(approved)
        a,b = x[:-shift,0],x[shift:,0]
        row['old_cycle_lag_correlation'] = float(np.dot(a,b)/(np.linalg.norm(a)*np.linalg.norm(b)))
        if len(x)<=3*len(approved) or row['wrap_jump']>1/32768 or row['silent_20ms_blocks']:
            failures.append(path.name+' loop integrity')
    files.append(row)

source_unchanged = hashlib.sha256((ROOT/'AUDIO F1.m4a').read_bytes()).hexdigest()==manifest['sha256']
if not source_unchanged:
    failures.append('source changed')
result = dict(source_unchanged=source_unchanged,files=files,failures=failures)
target = ROOT/'build/audio_refinement/signal_report.json'
target.parent.mkdir(parents=True,exist_ok=True)
target.write_text(json.dumps(result,indent=2),encoding='utf-8')
print(json.dumps(result,indent=2))
raise SystemExit(1 if failures else 0)
