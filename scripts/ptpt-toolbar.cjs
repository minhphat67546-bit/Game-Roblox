// Rebuild the original Ptpt V4 labelled toolbar, not the later icon-only override.
// Development only: Node 24, playwright, sharp. No network or user browser profile.
// Run from repo root: node scripts/ptpt-toolbar.cjs <output.png> [--write]
const fs = require("node:fs");
const {execFileSync} = require("node:child_process");
const {zstdCompressSync} = require("node:zlib");
const {chromium} = require("playwright");
const sharp = require("sharp");
const assert = require("node:assert/strict");
const ref = "a9dd03be1913539fbb858101083c290d2eaeac58:docs/Ark-City-HUD-v4.html";
const git = (...args) => execFileSync("git",args,{encoding:"utf8"});
assert.equal(git("rev-parse",ref).trim(),"178649f6c7eefae4051dd59a29b36cd461ec56b3");
const html = git("show",ref);
const cut = html.indexOf("#v.m .safe .left {top:0;gap:8px}");
assert(cut>0);
const css = html.slice(0,cut).split("<style>").slice(1).map(s=>s.split("</style>")[0]).join("\n");
const keys=["bag","book","prefs"];
const buttons=keys.map(k=>{
    const path=html.match(new RegExp(" "+k+":'([^']+)'"))[1];
    assert.match(path,/^<(path|rect) /);
    const title=html.split("artIcon('"+k+"')+' ")[1].split("'")[0];
    assert.match(title,/^[\p{Letter} ]+$/u);
    return '<button class="'+k+'"><svg class="art" viewBox="0 0 64 64">'+path+'</svg>'+title+'</button>';
});
async function main(){
    const browser=await chromium.launch({channel: process.env.BROWSER_CHANNEL || "chrome",headless:true});
    let png;
    try {
        const p=await browser.newPage({viewport:{width:119,height:138},deviceScaleFactor:3,javaScriptEnabled:false});
        await p.route("**/*",r=>r.abort());
        // Preserve V4 gradients, shadows, strokes, SVG paths, rotation, flex padding
        // and captions. Pack each 44px face with its own 2px downward shadow.
        await p.setContent('<meta charset="utf-8"><style>'+css+
            'body,#v{background:transparent} #v:before{content:none} #v,.safe{inset:0} #v.m .safe .left{top:0;gap:2px}'+
            // Keep the last glyph and its stroke inside the edge with Arial fallback.
            '#v.m .safe .left button.prefs{font-size:14px;gap:5px}'+
            '</style><div id="v" class="m"><div class="safe"><div class="left">'+buttons.join("")+'</div></div></div>');
        for(const [i,b] of (await p.locator("button").all()).entries()){
            assert.deepEqual(await b.boundingBox(),{x:0,y:i*46,width:119,height:44});
        }
        png=await p.screenshot({omitBackground:true,animations:"disabled",path:process.argv[2]});
    }finally{await browser.close()}
    const data=await sharp(png).ensureAlpha().raw().toBuffer();
    assert.equal(data.length,357*414*4);
    for(const y of [0,138,276]){
        assert.equal(data[y*357*4+3],0,"remove the page vignette");
    }
    console.log("RGBA sha256",require("node:crypto").createHash("sha256").update(data).digest("hex"));
    const encoded=zstdCompressSync(data).toString("base64");
    const target="src/client/FlightHUD.luau";
    // A small second rendering of the same vectors for devices without EditableImage.
    const icons=[];
    for (const button of buttons){
        const svg=button.match(/<svg .*?<\/svg>/)[0].replace('class="art"',
            'xmlns="http://www.w3.org/2000/svg" width="16" height="16" fill="none" stroke="#1c1234" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"');
        const colors=[...new Set([...svg.matchAll(/(?:fill|stroke)="#(\w{6})"/g)].map(m=>m[1]))];
        const bytes=await sharp(Buffer.from(svg)).ensureAlpha().raw().toBuffer();
        const pixels=[];
        for(let i=0;i<bytes.length;i+=4){
            if(bytes[i+3]<85){pixels.push(".");continue}
            const dist=colors.map(c=>[0,1,2].reduce((s,k)=>s+(parseInt(c.slice(k*2,k*2+2),16)-bytes[i+k])**2,0));
            pixels.push(dist.indexOf(Math.min(...dist))+1);
        }
        icons.push('    {{'+colors.map(c=>'"'+c+'"').join(',')+'},"'+pixels.join('')+'"},');
    }
    if(process.argv.includes("--write")){
        const source=fs.readFileSync(target,"utf8");
        const slot=/local ptptAtlas="[A-Za-z0-9+/=]*"/;
        assert(slot.test(source));
        const iconSlot=/local ptptIcons=\{[\s\S]*?\n\}(?=\nlocal function ptptFallback)/;
        assert(iconSlot.test(source));
        fs.writeFileSync(target,source.replace(slot,'local ptptAtlas="'+encoded+'"')
            .replace(iconSlot,'local ptptIcons={\n'+icons.join('\n')+'\n}'));
    }
    console.log(ref,encoded.length);
}
main().catch(e=>{console.error(e);process.exitCode=1});
