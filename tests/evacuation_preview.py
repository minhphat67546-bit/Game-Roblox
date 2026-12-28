from pathlib import Path
from playwright.sync_api import sync_playwright
import os

with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path=os.getenv('CHROMIUM'))
    page = browser.new_page(viewport={'width':1400,'height':1050})
    failures = []
    page.on('pageerror',lambda e: failures.append(str(e)))
    page.goto((Path(__file__).resolve().parents[1]/'docs/ui/final-evacuation.html').as_uri())
    for i in range(3):
        page.select_option('#device',index=i)
        for side in range(2):
            page.click('#flip')
            page.select_option('#state',index=0)
            for mode in ('lobby','raid','chest'):
                page.click('nav [data-mode='+mode+']')
                assert page.locator('#stations').count()==int(mode=='lobby')
                if mode=='raid':
                    assert page.locator('#crew button').all_inner_texts()==['Ba lô','Index','Tùy chọn']
                assert page.evaluate("""()=>{
                    const a=document.querySelector('#safe').getBoundingClientRect()
                    return [...document.querySelectorAll('#safe button,article,section')].every(e=>{
                        const b=e.getBoundingClientRect()
                        return b.left>=a.left && b.right<=a.right && b.top>=a.top && b.bottom<=a.bottom
                            && b.height>=44 && b.width>=44 && e.scrollWidth<=e.clientWidth+1
                    })
                }"""),(i,side,mode)
            page.click('[data-id="0"]')
            assert 'Dây đồng' in page.inner_text('#detail')
            page.click('.mask')
            assert 'Dây đồng' not in page.inner_text('#detail')
            page.click('#scan')
            assert page.inner_text('[data-id="5"]')=='Đỏ'
            for state in range(1,6):
                page.select_option('#state',index=state)
                assert page.inner_text('#status')
            page.select_option('#state',index=0)
            for t,label in [(0,'06:00'),(90,'04:30'),(150,'03:30'),(180,'03:00'),(360,'00:00')]:
                page.click(f'[data-at="{t}"]')
                assert page.inner_text('time')==label
            print('PASS',i,side)
    page.click('[data-at="150"]')
    assert 'điểm tàu' not in page.inner_text('#safe')
    page.click('[data-at="180"]')
    for a,b in zip("ABCD","CDAB"):
        page.select_option('#squad',a)
        assert page.inner_text('#clock p')=='Tới điểm tàu '+b
    assert not failures,failures
    browser.close()
