#!/usr/bin/env python3
"""Offline concept preview: NOT Roblox rendering or animation timing.
Requires Pillow and ffmpeg. Same original SFX WAVs; no music.
"""
from PIL import Image, ImageDraw, ImageFont
import math, pathlib, subprocess, wave, tempfile, struct
ROOT=pathlib.Path(__file__).resolve().parents[1]
W,H,FPS=640,360,24
cases=[("SWORD / SWING","sword_swing","trail",(255,216,116)),
       ("FIST / SWING","fist_swing","trail",(220,232,245)),
       ("SWORD / HIT","sword_hit","hit",(255,216,116)),
       ("FIST / HIT","fist_hit","hit",(220,232,245)),
       ("HEAVY / HIT","heavy_hit","heavy",(255,216,116)),
       ("MISS / AIR ONLY","miss","miss",(166,192,207)),
       ("BLOCK / GUARD","block","block",(94,184,255)),
       ("PARRY / DEFLECT","parry","parry",(117,255,218)),
       ("OVERLAP / BUMP","overlap","overlap",(185,180,204)),
       ("EQUIP / LATCH","equip","equip",(170,223,255))]
duration=1.0
def font(n):
    try: return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",n)
    except OSError: return ImageFont.load_default()
def frame(label,style,color,t):
    im=Image.new("RGB",(W,H),(15,25,38)); d=ImageDraw.Draw(im)
    d.rounded_rectangle((24,24,616,336),radius=14,fill=(22,37,53),outline=(49,70,87))
    d.text((43,40),"LASTCORE  /  #83  R1",font=font(16),fill=(165,189,207))
    d.text((43,66),label,font=font(27),fill=(244,248,252))
    d.text((43,308),"OFFLINE CONCEPT  •  MOCK  •  NOT STUDIO",font=font(13),fill=(174,195,212))
    for x in range(82,600,44): d.line((x,110,x,289),fill=(28,45,61))
    for y in range(114,290,44): d.line((50,y,590,y),fill=(28,45,61))
    x,y=320,200; u=min(1,max(0,(t-.13)/.6)); fade=max(0,1-u)
    c=tuple(int(22+(v-22)*fade) for v in color)
    if t<.13: return im
    if style=="trail":
        d.arc((x-110,y-90,x+110,y+90),start=190+u*100,end=270+u*100,fill=c,width=8)
        d.arc((x-87,y-75,x+87,y+75),start=190+u*100,end=265+u*100,fill=(220,230,228),width=2)
    else:
        n={"hit":6,"heavy":6,"block":3,"parry":4,"miss":2,"overlap":2,"equip":2}[style]
        s=1.35 if style=="heavy" else 1
        for i in range(n):
            a=i*math.tau/n
            dx,dy=math.cos(a),math.sin(a); r=(12+44*u)*s; l=(30-15*u)*s
            px,py=x+dx*r,y+dy*r
            if style=="miss": px,py=x+u*48,y+(i-.5)*15; dx,dy=1,0;l=19
            elif style=="overlap": px,py=x+(i-.5)*23,y;dx,dy=0,1;l=19
            elif style=="equip":px,py=x,y+(i-.5)*25-u*20;dx,dy=1,0;l=17
            elif style=="block":l=44;r=24+7*u;px,py=x+dx*r,y+dy*r
            elif style=="parry":l=49
            d.line((px-dx*l/2,py-dy*l/2,px+dx*l/2,py+dy*l/2),fill=c,width=5 if style=="heavy" else 3)
    return im
with tempfile.TemporaryDirectory() as tmp:
    tmp=pathlib.Path(tmp)
    audio=bytearray()
    for j,(label,key,style,color) in enumerate(cases):
        for i in range(FPS):
            frame(label,style,color,i/FPS).save(tmp/f"{j*FPS+i:04d}.png")
        with wave.open(str(ROOT/"assets/sfx"/(key+".wav")),"rb") as f: snd=f.readframes(f.getnframes())
        leading=round(.13*44100)*2
        audio.extend(b"\x00"*leading+snd+b"\x00"*(88200-leading-len(snd)))
    with wave.open(str(tmp/"demo.wav"),"wb") as f:
        f.setnchannels(1);f.setsampwidth(2);f.setframerate(44100);f.writeframes(audio)
    subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-framerate",str(FPS),
       "-i",str(tmp/"%04d.png"),"-i",str(tmp/"demo.wav"),"-c:v","libx264","-pix_fmt","yuv420p",
       "-crf","23","-c:a","aac","-b:a","128k","-shortest",str(ROOT/"demo/Offline-Concept-MOCK.mp4")],check=True)
print("Generated offline concept preview; not Studio")
