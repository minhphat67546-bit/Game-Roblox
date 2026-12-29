#!/usr/bin/env python3
"""Procedural original one-shot SFX, no samples, no music, seed 8301."""
import math, random, wave, struct, pathlib, json, hashlib
ROOT=pathlib.Path(__file__).resolve().parents[1]
OUT=ROOT/"assets/sfx"; OUT.mkdir(parents=True,exist_ok=True)
SR=44100
SPEC={
 "sword_swing":(.27,.50,"metallic air sweep"),
 "fist_swing":(.18,.43,"soft air shove"),
 "sword_hit":(.28,.58,"short bright steel contact"),
 "fist_hit":(.22,.54,"rounded muted impact"),
 "heavy_hit":(.39,.67,"low dense impact, no rumble loop"),
 "miss":(.16,.34,"thin tail of air, no contact transient"),
 "block":(.28,.51,"hollow shield clack"),
 "parry":(.32,.52,"crisp metallic deflection"),
 "overlap":(.19,.38,"soft cloth bump, no hit accent"),
 "equip":(.18,.39,"subtle gear latch"),
}
def env(t,a,d):
    return min(t/max(a,1e-6),1)*math.exp(-t/d)
def osc(t,f,decay):
    return math.sin(2*math.pi*f*t)*math.exp(-t/decay)
def chirp(t,f,s):
    return math.sin(2*math.pi*(f*t+s*t*t*.5))
def make(key,dur,peak,index):
    rng=random.Random(8301+index); low=mid=0.; out=[]
    for i in range(round(SR*dur)):
        t=i/SR; u=rng.uniform(-1,1)
        low+=.045*(u-low); mid+=.24*(u-mid)
        air=mid-low; high=u-mid
        if key=="sword_swing":
            v=(air*.8+high*.12+chirp(t,720,-1900)*.07)*math.sin(math.pi*t/dur)**2
        elif key=="fist_swing":
            v=(low*1.4+air*.65)*math.sin(math.pi*t/dur)**2
        elif key=="miss":
            v=(air*.85+high*.10)*math.sin(math.pi*t/dur)**2
        elif key=="sword_hit":
            v=.66*high*env(t,.002,.025)+.35*osc(t,1087,.055)+.16*osc(t,1763,.085)+.1*osc(t,2780,.037)
        elif key=="fist_hit":
            v=.68*chirp(t,125,-230)*env(t,.002,.055)+.6*low*env(t,.002,.042)+.18*air*env(t,.001,.018)
        elif key=="heavy_hit":
            v=.7*chirp(t,90,-100)*env(t,.003,.095)+.48*low*env(t,.002,.065)+.2*air*env(t,.002,.05)+.12*osc(t,510,.055)
        elif key=="block":
            v=.63*air*env(t,.002,.044)+.32*osc(t,470,.065)+.18*osc(t,823,.09)+.09*osc(t,1521,.04)
        elif key=="parry":
            v=.55*high*env(t,.001,.018)+.29*osc(t,1471,.10)+.16*osc(t,2303,.075)+.1*osc(t,3179,.035)
        elif key=="overlap":
            v=.77*low*env(t,.008,.05)+.35*air*env(t,.005,.024)
        else:
            k=max(0,t-.052)
            v=.7*air*env(t,.002,.021)+.24*osc(t,850,.03)
            if t>.052: v+=.37*high*env(k,.001,.014)+.18*osc(k,1150,.025)
        fade=min(1,t/.003,(dur-t)/.018)
        out.append(v*max(0,fade))
    scale=peak/max(abs(x) for x in out)
    data=[round(32767*x*scale) for x in out]
    path=OUT/(key+".wav")
    with wave.open(str(path),"wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR)
        f.writeframes(struct.pack("<"+"h"*len(data),*data))
    return {"key":key,"file":"assets/sfx/"+path.name,"source":"original procedural synthesis; tools/generate_sfx.py",
            "author":"GPT-6 project handoff","rights":"original project deliverable; no third-party sample or pack",
            "status":"LOCAL_WAV_ONLY; library/Roblox permission not verified","robloxSoundId":None,
            "sha256":hashlib.sha256(path.read_bytes()).hexdigest(),"durationSeconds":dur,
            "sampleRate":SR,"channels":1,"peakDbFS":round(20*math.log10(max(abs(x) for x in data)/32767),2),
            "description":SPEC[key][2]}
manifest=[make(key,dur,peak,i) for i,(key,(dur,peak,_)) in enumerate(SPEC.items())]
(OUT/"manifest.json").write_text(json.dumps(manifest,indent=2)+"\n")
print("generated",len(manifest),"original one-shots (mono PCM16 44100 Hz)")
