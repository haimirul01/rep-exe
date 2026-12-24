// Original 64px flame cels and parallax-style landscape. Run with Node 22.
const { deflateSync, crc32 } = require('node:zlib')
const fs = require('node:fs')
process.chdir(__dirname + '/..')
let pixels, width, height
function begin(w,h) {
  width=w; height=h; pixels=Buffer.alloc((w*4+1)*h)
}
function dot(x,y,c) {
  x=Math.round(x); y=Math.round(y)
  if(x<0||x>=width||y<0||y>=height)return
  pixels.writeUInt32BE(parseInt(c+'ff',16),y*(width*4+1)+1+x*4)
}
function poly(c,points) {
  for(let y=0;y<height;y++){
    const intersections=[]
    for(let i=0;i<points.length;i+=2){
      const j=(i+2)%points.length
      const a=points[i+1], b=points[j+1]
      if((a<=y)!=(b<=y)) intersections.push(points[i]+(points[j]-points[i])*(y-a)/(b-a))
    }
    intersections.sort((a,b)=>a-b)
    for(let i=0;i<intersections.length;i+=2)
      for(let x=Math.ceil(intersections[i]);x<intersections[i+1];x++)dot(x,y,c)
  }
}
function star(x,y,c,n=1){
  for(let i=-n;i<=n;i++){dot(x+i,y,c);dot(x,y+i,c)}
  dot(x,y+n+1,c);dot(x,y-n-1,c)
}
function uint(n){ const b=Buffer.alloc(4);b.writeUInt32BE(n);return b }
function chunk(name,data){
  const bytes=Buffer.concat([Buffer.from(name),data])
  return Buffer.concat([uint(data.length),bytes,uint(crc32(bytes))])
}
function save(name){
  fs.writeFileSync(name,Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),
    chunk('IHDR',Buffer.concat([uint(width),uint(height),Buffer.from([8,6,0,0,0])])),
    chunk('IDAT',deflateSync(pixels)),chunk('IEND',Buffer.alloc(0))]))
}
const palettes=[
  'b33934 f25b32 ff9141 ffc45e fff3aa',
  'bb2240 ff4531 ff8125 ffc83d fff7bf',
  '940f50 ed1645 ff5129 ffa233 fff5be',
  'ce4a14 ff8821 ffc628 fff07b fffff0',
  '393ac9 245bff 20afff 58f4ff efffff',
  '7124cd b54cff ff97f6 7bffff ffffff'
].map(s=>s.split(' '))
const outlines=[
 [32,10,42,21,44,32,49,28,51,43,46,54,36,61,25,60,15,52,12,42,17,30,18,38,23,29,22,21,27,26,33,19],
 [38,5,36,15,43,24,42,34,49,26,48,18,55,33,54,46,47,56,35,61,23,59,12,51,9,40,14,25,16,36,23,29,21,17,27,22,28,15],
 [29,2,42,14,45,24,42,32,50,26,51,13,57,24,55,38,60,33,56,47,49,55,36,61,22,59,9,51,4,39,11,44,8,29,16,18,15,30,22,35,20,23,31,12],
 [35,1,33,10,41,18,39,29,47,21,46,9,54,18,52,32,60,23,57,42,48,55,33,61,18,57,7,45,3,26,12,35,10,18,19,10,17,22,24,28,24,15],
 [41,2,35,14,45,24,42,34,52,26,56,13,57,29,51,38,61,33,56,45,44,57,29,61,15,54,7,43,5,28,13,37,11,21,18,14,17,27,24,32,23,21,30,10],
 [32,3,40,18,39,26,47,20,49,8,52,20,47,34,57,27,62,16,60,36,52,45,60,42,51,53,32,61,13,53,4,42,12,45,4,36,2,16,7,27,17,34,12,20,15,8,17,20,25,26,24,18]
]
function flame(stage,frame) {
  begin(64,64)
  const colors=palettes[stage], scale=[.67,.82,.91,.96,.97,1][stage]
  const wave=[0,1,2,1,0,-1,-2,-1]
  function layer(index,points,shrink=1){
    const p=[]
    for(let i=0;i<points.length;i+=2){
      const y=points[i+1]
      const wind=wave[(frame+Math.floor(y/9)+index)%8]*(61-y)/43
      p.push(Math.round(32+scale*((points[i]-32)*shrink+wind)),Math.round(59+scale*(y-60)*shrink))
    }
    poly(colors[index],p)
  }
  layer(0,outlines[stage])
  layer(1,outlines[stage],.9)
  layer(2,[34,14,38,27,35,34,39,39,47,31,45,42,51,38,48,49,39,57,31,60,19,55,13,42,21,46,20,32,25,38,28,30,27,25])
  layer(3,[30,25,37,35,35,43,41,40,43,36,44,48,38,57,29,59,21,54,18,46,24,49,24,41,32,34])
  layer(4,[34,36,35,46,39,45,38,53,32,58,26,54,25,49,29,51,29,44])
  if(stage>=3)for(const d of [-1,1]){
    const x=32+d*(stage===5?25:23),y=17+wave[frame]
    star(x,y,colors[3],stage===5?2:1)
    if(stage===5)poly(colors[4],[x,29,x+1,34,x-5*d,41,x-3*d,34])
  }
  if(stage===5)star(32,4,colors[4],2)
  for(let i=0;i<10+stage*2;i++){
    const t=(i*13+frame)%8,x=32+(i%2?1:-1)*(10+(i*7)%20),y=10+(i*17)%45-t
    if(t===7)continue
    dot(x,y,colors[i%4]);if(t<5)dot(x,y+1,colors[(i+1)%4])
  }
}
for(let i=0;i<6;i++)for(let j=0;j<8;j++){
  flame(i,j);save('Shared/fire'+i+'_'+j+'.png')
}
let seed=431
function random(){seed=seed*16807%2147483647;return seed/2147483647}
begin(240,112)
for(let i=0;i<105;i++) {
  const x=random()*240,y=random()*81
  if(i%17===0)star(x,y,'85baff')
  else dot(x,y,i%4?'456696':'c5ddff')
}
for(const [base,amplitude,c,lit] of [[74,19,'183665','21487e'],[83,14,'10264c','193763'],[97,12,'0b1934','122748']]){
  let y=base
  for(let x=0;x<240;x++){
    const ridge=base-amplitude*(Math.cos(x/38)+.45*Math.sin(x/8)+.24*Math.cos(x/3))
    y=Math.round(y+(ridge-y)*.48+random()*3-1.5)
    for(let j=y;j<112;j++)dot(x,j,j<y+random()*4&&x%24<12?lit:c)
  }
}
for(const [floor,c] of [[102,'0c1b38'],[110,'080f21']]){
  for(let x=0;x<240;x+=2+random()*5){
    const h=(7+random()*31)*Math.pow(Math.abs(x-120)/120,.85)+4
    for(let i=0;i<h+7;i++){
      const w=Math.floor((1+(i%6))*i/h*.8)
      for(let j=-w;j<=w;j++)dot(x+j,floor-h+i,c)
    }
  }
}
poly('080f21',[0,102,60,103,99,96,138,97,186,102,240,101,240,112,0,112])
for(let i=0;i<3;i++){
  const w=32-6*i,y=101-4*i
  poly('142446',[120-w,y,120+w,y,122+w,y+4,119-w,y+4])
  for(let x=120-w;x<=120+w;x++)dot(x,y,i===2?'639dfb':'294881')
  for(let x=122-w;x<120+w;x+=9)dot(x,y+2,'4277c2')
}
// Light the same terrain for each stage. Keep the outer sky dark for widget text.
const terrain = pixels
const night = '080f21'
const scenes = [
  // Sky, horizon, reflected light, strength
  ['182f58', 'd06836', 'ffac65', .22], // Ember
  ['392343', 'f45b1b', 'ff993e', .68], // Ignited
  ['561433', 'ec133c', 'ff4658', .86], // Blaze
  ['543044', 'ff9925', 'ffe482', .97], // Inferno
  ['103c89', '00cafa', '6dfffa', .84], // Spiritfire
  ['411b80', '9851ff', 'efa5ff', .95]  // Eternal
]
function mix(a,b,amount) {
  const t = Math.max(0,Math.min(1,amount))
  let result = ''
  for(let i=0;i<6;i+=2) {
    const v = parseInt(a.slice(i,i+2),16), w = parseInt(b.slice(i,i+2),16)
    result += Math.round(v+(w-v)*t).toString(16).padStart(2,'0')
  }
  return result
}
const bell = x => Math.exp(-x*x)
function environment([sky,horizon,light,power],stage) {
  begin(240,112)
  for(let x=0;x<width;x++) {
    const dx = x-120
    const falloff = bell(dx/76)
    const curtain = 37 + 9*Math.sin(x/23) + 4*Math.sin(x/11)
    for(let y=0;y<height;y++) {
      const i = y*(width*4+1)+1+x*4
      const base = terrain.toString('hex',i,i+3)
      let c = base
      if(!terrain[i+3]) {
        c = mix(night,sky,falloff*bell((y-62)/48))
        let glow = power*falloff*bell((y-79)/31)
        if(stage===3) {
          // Faceted shafts spread out behind the golden flame.
          const angle = Math.atan2(dx,95-y)
          glow += .15*falloff*bell((y-60)/32)*Math.max(0,Math.cos(17*angle))**4
        }
        c = mix(c,horizon,glow)
        if(stage===4) {
          const mist = y-64-3*Math.cos(x/17)
          c = mix(c,light,.16*falloff*(bell(mist/2)+bell((mist+9)/1.5)))
        }
        if(stage===5) {
          // Folded curtains with a narrow luminous edge and a diffuse upper veil.
          const edge = curtain-y
          const ripple = .7+.17*Math.sin(x/3)+.13*Math.sin(x*2)
          const veil = bell((Math.abs(dx)-58)/34)*ripple
          c = mix(c,'aa71ff',veil*.5*bell((edge-5)/14))
          c = mix(c,'62f5ee',veil*(.55*bell(edge/2)+.32*bell((edge-4)/6)))
        }
      } else if(base==='639dfb' || base==='294881' || base==='4277c2') {
        c = mix(c,light,power*bell(dx/26)*(base==='639dfb'?1:.54))
      } else if(base!==night && y>42) {
        // Pick out the existing lit facets without washing out the forest.
        const strength = { '21487e':.78,'183665':.42,'193763':.44,'10264c':.25,
          '122748':.25,'0b1934':.12,'0c1b38':.09,'142446':.24 }[base] || 0
        c = mix(c,base==='21487e'?light:horizon,strength*power*falloff)
      }
      dot(x,y,c)
    }
  }
  if(stage===5) {
    for(const [x,y] of [[57,35],[74,51],[163,20],[182,43],[197,33]]) star(x,y,'dbbaff')
  }
  save('Shared/ridge'+(stage || '')+'.png')
}
scenes.forEach(environment)

flame(4,1)
const src=pixels
begin(1024,1024)
for(let y=0;y<1024;y++)for(let x=0;x<1024;x++){
  const ix=Math.floor((x-128)/12),iy=Math.floor((y-128)/12)
  const i=iy*257+1+ix*4
  dot(x,y,ix>=0&&iy>=0&&ix<64&&iy<64&&src[i+3]?src.toString('hex',i,i+3):'0b1630')
}
save('REP/Assets.xcassets/AppIcon.appiconset/Flame.png')

// Collectibles share the same pixel grid primitives and PNG encoder.
require('./collectibles')({begin, dot, poly, star, save, bitmap: () => pixels})
