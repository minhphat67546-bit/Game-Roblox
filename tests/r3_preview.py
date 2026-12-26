import os
from playwright.sync_api import sync_playwright
from pathlib import Path
pfile=Path(__file__).resolve().parents[1]/'docs'/'Ark-City-R3.html'
assert pfile.exists(), "missing R3 prototype"
with sync_playwright() as s:
 b=s.chromium.launch(executable_path=os.getenv('CHROMIUM'))
 p=b.new_page(viewport={'width':1440,'height':1060})
 errors=[]
 p.on("pageerror",lambda e:errors.append(str(e)))
 p.goto(pfile.resolve().as_uri())
 ev=p.evaluate
 for d,f in [(0,0),(1,0),(1,1),(2,0),(2,1)]:
  p.click('#d'+str(d))
  if f:p.click('#flip')
  for i in range(4):
   p.click('#c'+str(i))
   if i==3:
    assert ev('card.hidden && !card.textContent.trim()');continue
   assert ev('''()=>{const rect=e=>e.getBoundingClientRect(),r=rect(card),a=rect($('safe'));return !card.hidden&&r.left>=a.left&&r.top>=a.top&&r.right<=a.right&&r.bottom<a.bottom&&card.scrollWidth<=card.clientWidth&&['aim','map','stick','rail'].every(id=>{const q=rect($(id));return r.bottom<=q.top||r.left>=q.right||r.right<=q.left})}''')
   if i==0:assert ev("card.textContent.includes('00:35')&&!card.textContent.includes('Bệnh viện')")
   if i==2:
    p.click('#take')
    assert ev("!card.textContent.includes('Bệnh viện')&&card.textContent.includes('Nhà máy điện')")
  print('PASS layout',d,f)
 ev("demo(0);sync();sync()")
 assert ev("count===1")
 ev("jump(35)")
 assert ev("card.hidden")
 ev("receive({id:2,phase:'active',areas:['Cảng hàng'],endsAt:720,notify:true});sync()")
 assert ev("count===2&&card.textContent.includes('02:00')")
 ev("jump(120)")
 assert ev('card.hidden&&!card.textContent')
 ev('demo(4);sync()')
 assert ev("count===0&&card.textContent.includes('01:12')")
 ev('receive(null)')
 assert ev("card.hidden&&!card.textContent")
 ev('demo(2);jump(300)')
 assert ev("card.hidden&&!card.textContent")
 assert not errors,errors
 print('PASS repeat, delayed active, expiry, late join, absent snapshot')
