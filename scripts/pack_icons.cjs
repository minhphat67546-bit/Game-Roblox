// Regenerate the backpack atlas after changing assets/ui/Pack.svg.
// Requires @napi-rs/canvas, Python 3 and zstandard. Normal builds use Pack.zst.
const { createCanvas, loadImage } = require('@napi-rs/canvas')
const fs = require('node:fs')
const { execFileSync } = require('node:child_process')
const dir = require('node:path').join(__dirname, '../assets/ui/')
async function bake() {
  const canvas = createCanvas(512,320)
  const ctx = canvas.getContext('2d')
  const svg = await loadImage(fs.readFileSync(dir+'Pack.svg'))
  ctx.drawImage(svg,0,0)
  const raw = ctx.getImageData(0,0,512,320).data
  const zst = execFileSync('python3',['-c',
    'import sys,zstandard;sys.stdout.buffer.write(zstandard.ZstdCompressor(level=12).compress(sys.stdin.buffer.read()))'
  ], {input: Buffer.from(raw)})
  fs.writeFileSync(dir+'Pack.zst',zst)
  if(process.argv[2]) fs.writeFileSync(process.argv[2],canvas.toBuffer('image/png'))
}
bake()
