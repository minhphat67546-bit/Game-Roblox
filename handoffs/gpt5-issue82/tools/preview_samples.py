"""Silent diagnostic video of Blender-exported joint samples. NOT artistic/render/Studio proof."""
import argparse, math, subprocess, sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
from contracts import read
p=argparse.ArgumentParser(); p.add_argument("--demo",required=True); p.add_argument("--out",required=True)
a=p.parse_args(); root=Path(a.demo); manifest=read(root/"DEMO_manifest.json"); report=read(root/"exports/export_report.json")
W,H=960,540
proc=subprocess.Popen(["ffmpeg","-v","error","-n","-f","rawvideo","-pixel_format","rgb24","-video_size",f"{W}x{H}","-framerate","60","-i","-","-an","-c:v","libx264","-pix_fmt","yuv420p","-movflags","+faststart",a.out],stdin=subprocess.PIPE)
try:
    title=ImageFont.truetype("DejaVuSans.ttf",29); small=ImageFont.truetype("DejaVuSans.ttf",17)
except OSError:
    title=small=ImageFont.load_default()
hier=manifest["rig"]["hierarchy"]
for clip,record in zip(manifest["clips"],report["records"]):
    poses=read(root/"exports"/record["samples"]); n=len(poses)-1
    for f,pose in enumerate(poses):
        im=Image.new("RGB",(W,H),(15,23,39)); d=ImageDraw.Draw(im)
        d.text((30,18),"ISSUE #82 | SYNTHETIC DEMO - NOT R15",font=title,fill="#d8ecff")
        d.text((32,62),f"{clip['id'].upper()}  |  sample {f}/{n}  |  {f/60:.3f} s",font=small,fill="#a8c2dc")
        for j,(label,az) in enumerate([("FRONT / X-Z",0),("OBLIQUE / X-Y-Z",math.pi/3)]):
            cx=240+480*j; floor=455; scale=176
            d.rounded_rectangle((22+j*480,100,458+j*480,485),radius=12,outline="#314459",width=2)
            d.text((42+j*480,113),label,font=small,fill="#8ebbd7")
            d.line((45+j*480,floor,435+j*480,floor),fill="#4a617b",width=2)
            def xy(v):
                x,y,z=v; return (cx+scale*(x*math.cos(az)+y*math.sin(az)),floor-scale*z)
            for name,parent in hier.items():
                if parent is None: continue
                a1=xy(pose[parent]["head"]); a2=xy(pose[name]["head"])
                color="#9adee9" if not name.endswith("_R") else "#ffcf83"
                d.line((a1,a2),fill=color,width=6)
            for name,pv in pose.items():
                x,y=xy(pv["head"]); d.ellipse((x-4,y-4,x+4,y+4),fill="#e7f0f6")
        cue=clip["demo_cues"][0]["frame_60"]
        d.rectangle((32,510,928,520),fill="#25394d")
        d.rectangle((32,510,32+896*f/n,520),fill="#5ec0cc")
        x=32+896*cue/n; d.line((x,503,x,526),fill="#ffcf83",width=3)
        if abs(f-cue)<=4: d.text((680,62),"DEMO POSE NOTE",font=small,fill="#ffcf83")
        proc.stdin.write(im.tobytes())
proc.stdin.close(); rc=proc.wait()
if rc: raise SystemExit(rc)
