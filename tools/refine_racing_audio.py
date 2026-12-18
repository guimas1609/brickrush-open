"""Longer engine sequences from the same authorized source; original bank untouched.

Also creates original procedural wet scrub and composite/plastic impact effects.
NumPy + ffmpeg required only for preparation, not for running the game.
"""
from pathlib import Path
import hashlib
import json
import subprocess
import wave
import numpy as np
from prepare_user_f1 import ROOT, RATE, SOURCE, decode, candidates, make_loop, write_wav

OUT = ROOT / 'assets/audio/user_f1/refined'
SFX = ROOT / 'assets/audio/refined'


def read_wav(path):
    with wave.open(str(path)) as source:
        return np.frombuffer(source.readframes(source.getnframes()), dtype='<i2').astype(float)/32768


def tune(x, ratio):
    if abs(ratio-1) < 1e-5:
        return x
    result = subprocess.run(['ffmpeg', '-v', 'error', '-f', 'f32le', '-ar', str(RATE), '-ac', '1',
        '-i', 'pipe:0', '-af', f'asetrate={RATE*ratio:.6f},aresample={RATE}:resampler=soxr',
        '-f', 'f32le', 'pipe:1'], input=x.astype('<f4').tobytes(), capture_output=True, check=True)
    return np.frombuffer(result.stdout, dtype='<f4').astype(float)


def splice(a, b):
    fade = int(.065*RATE)
    tail = a[-fade:]
    scores = [(np.dot(tail,b[o:o+fade])/(np.linalg.norm(tail)*np.linalg.norm(b[o:o+fade])+1e-10),o)
              for o in range(0,int(.05*RATE),12)]
    b = b[max(scores)[1]:]
    t = .5-.5*np.cos(np.linspace(0,np.pi,fade))
    return np.concatenate([a[:-fade], a[-fade:]*(1-t)+b[:fade]*t, b[fade:]])


def close_loop(x):
    fade = int(.08*RATE)
    t = .5-.5*np.cos(np.linspace(0,np.pi,fade))
    x = np.concatenate([x[fade:-fade],x[-fade:]*(1-t)+x[:fade]*t])
    n = int(.003*RATE)
    x[-n:] -= (x[-1]-x[0])*(.5-.5*np.cos(np.linspace(0,np.pi,n)))
    x *= min(.20/np.sqrt(np.mean(x*x)), .82/max(abs(x)))
    return x


def shaped_noise(rng, seconds, low, high):
    count = int(seconds*RATE)
    hz = np.fft.rfftfreq(count,1/RATE)
    spectrum = np.fft.rfft(rng.normal(size=count))
    shape = np.clip(hz/max(low,1),0,1)**2 / np.sqrt(1+(hz/high)**6)
    x = np.fft.irfft(spectrum*shape,n=count)
    return x/max(np.sqrt(np.mean(x*x)),1e-9)


def main():
    approved_path = ROOT / 'assets/audio/user_f1'
    approved = json.loads((approved_path/'manifest.json').read_text())
    if hashlib.sha256(SOURCE.read_bytes()).hexdigest() != approved['sha256']:
        raise RuntimeError('Reference changed; do not silently replace the approved sound.')
    audio = decode()
    rows = candidates(audio)
    report = {'source': approved['source'], 'sha256': approved['sha256'],
              'approved_bank_preserved': True, 'layers': []}
    for layer in approved['layers']:
        name, anchor = layer['name'],layer['anchor_hz']
        selected = []
        options = sorted([r for r in rows if abs(r['hz']/anchor-1)<.11 and r['drift']<.05
                          and r['rms']>.12 and r['envelope']<.13],key=lambda r:r['score'])
        taken = [(layer['source_start_seconds'],layer['source_length_seconds'])]
        for item in options:
            if all(item['start']+item['length']<=start or item['start']>=start+length for start,length in taken):
                selected.append(item)
                taken.append((item['start'],item['length']))
                if len(selected)==4:
                    break
        if len(selected)<2:
            raise RuntimeError('Insufficient distinct stable source segments: '+name)
        bank = [read_wav(approved_path/(name+'.wav'))]
        for item in selected:
            bank.append(tune(make_loop(audio,item),anchor/item['hz']))
        order = [0,1,0,2,1,2,0,1] if len(bank)==3 else [0,1,2,0,3,1,len(bank)-1,0]
        x = bank[order[0]]
        for index in order[1:]:
            x = splice(x,bank[index])
        x = close_loop(x)
        write_wav(OUT/(name+'.wav'),x)
        report['layers'].append(dict(name=name,file=name+'.wav',anchor_hz=anchor,
            duration_seconds=len(x)/RATE,source_segments=selected,sequence=order,
            approved_start_seconds=layer['source_start_seconds'],peak=float(max(abs(x))),
            rms=float(np.sqrt(np.mean(x*x))),wrap_jump=float(abs(x[-1]-x[0])),
            changes='Approved take plus distinct nearby-pitch takes from same source, fixed pitch alignment with soxr, correlation-aligned 65ms splices, 80ms wrap crossfade; no random runtime pitch modulation.'))
    OUT.mkdir(parents=True,exist_ok=True)
    (OUT/'manifest.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
    rng = np.random.default_rng(20261020)
    # Broadband wet rubber scrub: no pitched steering-lock squeal.
    x = shaped_noise(rng,4,450,4500)
    t = np.arange(len(x))/RATE
    x *= 1+.08*np.sin(2*np.pi*.75*t)+.04*np.sin(2*np.pi*1.25*t)
    x = close_loop(x)
    write_wav(SFX/'wet_scrub.wav',x)
    effects = []
    for name,decay,body_gain,snap_gain in [('light',34,.25,.10),('medium',22,.40,.18),('heavy',16,.50,.24)]:
        duration = .45 if name!='heavy' else .65
        body = shaped_noise(rng,duration,70,650)
        snap = shaped_noise(rng,duration,1800,9000)
        debris = shaped_noise(rng,duration,700,4500)
        t = np.arange(len(body))/RATE
        envelope = np.minimum(t/.0015,1)*np.minimum((duration-t)/.025,1)
        x = body_gain*body*np.exp(-decay*t)+snap_gain*snap*np.exp(-90*t)
        # Two quiet, irregular debris taps, not a sustained metal note.
        for delay,gain in [(.043,.045),(.103,.025)]:
            tail = np.maximum(0,t-delay)
            x += gain*debris*np.exp(-65*tail)*(t>=delay)
        x *= envelope
        x *= .70/max(abs(x))
        write_wav(SFX/('impact_'+name+'.wav'),x)
        effects.append(dict(file='impact_'+name+'.wav',seconds=duration,peak=float(max(abs(x)))))
    (SFX/'manifest.json').write_text(json.dumps({'seed':20261020,'original_procedural':True,
        'description':'Filtered broadband wet scrub and short composite/plastic body/debris impacts; not field recordings.',
        'effects':effects},indent=2),encoding='utf-8')
    print(json.dumps(report,indent=2))


if __name__=='__main__':
    main()
