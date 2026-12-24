// 32px inventory sprites. Each drawing is composed back-to-front in integer pixels.
module.exports = ({begin, dot, poly, star, save, bitmap}) => {
  const ink='101831', white='fffbdc', gold='ffb52d', shine='ffec85', brass='bc6127', shade='6b3242'
  const rect=(x,y,w,h,c)=>poly(c,[x,y,x+w,y,x+w,y+h,x,y+h])
  function disc(x,y,r,c) {
    for(let j=-r;j<=r;j++) {
      const dx=Math.floor(Math.sqrt((r+.32)**2-j*j))
      rect(x-dx,y+j,2*dx+1,1,c)
    }
  }
  function mirror(c,points) {
    poly(c,points)
    poly(c,points.map((v,i)=>i%2?v:32-v))
  }
  function finish(i) {
    save('Shared/relic'+i+'.png')
    // Cold forged silhouettes retain the facets when viewed at 16pt.
    const data=bitmap()
    const steel=['17233e','283956','394e70','506787','7189ac']
    for(let y=0;y<32;y++) for(let x=0;x<32;x++) {
      const k=y*129+1+x*4
      if(data[k+3]) dot(x,y,steel[Math.floor((data[k]*.3+data[k+1]*.6+data[k+2]*.1)/52)])
    }
    save('Shared/relic'+i+'Locked.png')
  }

  // First Rep — knurled steel handle, bevelled copper plates.
  begin(32,32)
  for(let y=0;y<32;y++) for(let x=0;x<32;x++){
    const u=Math.abs(x-y), v=x+y-31
    let c
    if(u<=29 && Math.abs(v)<=4) c=['384865','7186a2','d3f2ff','f7ffff','a6ccdf','708ba6','475676','26304f','19203e'][v+4]
    if(u<10 && (x%3===0) && Math.abs(v)<3)c='6486a3'
    for(const [lo,hi,r] of [[10,17,12],[18,24,8]]) {
      if(u<lo||u>hi||Math.abs(v)>r)continue
      c= v < -r+3 ? 'ffdc99' : v < -3 ? 'ff9e50' : v < 4 ? 'de6132' : '933642'
      if(u>=hi-1)c='582540'
      if(u===lo||u===lo+1)c=v<0?'fff2c2':'ff9456'
    }
    if(c)dot(x,y,c)
  }
  star(6,6,'ffbd6e',2);star(24,24,'ffe4ac')
  finish(0)

  // On Target — enamel bullseye with a gold-fletched arrow.
  begin(32,32)
  disc(14,18,12,'712049')
  for(const [r,c] of [[12,'ff5362'],[10,'fff3d9'],[8,'ed294c'],[6,'ffe7d0'],[4,'fa3756'],[2,'851641']])disc(13,17,r,c)
  rect(7,7,5,1,white);rect(3,12,1,5,white)
  poly(ink,[11,20,14,12,16,14,26,4,29,7,19,17,21,19])
  poly(brass,[21,9,21,6,27,0,27,5,32,5,26,11,22,11])
  poly(gold,[21,10,21,6,26,1,26,6,31,6,27,10])
  poly(shine,[12,19,15,13,16,15,26,5,27,6,17,16,19,17])
  dot(14,17,white);star(5,4,'ff9692')
  finish(1)

  // Momentum — a jade running boot with swept feather vanes.
  begin(32,32)
  poly('14415c',[4,10,17,8,19,17,28,20,31,24,29,28,12,28,5,25,3,20,9,18])
  poly('0c9287',[6,11,17,9,19,18,28,20,30,24,24,26,12,25,5,21,11,18])
  poly('29e6a7',[9,14,16,10,17,18,23,21,29,21,26,23,18,22,13,18])
  poly('b4ffcc',[16,24,24,24,30,23,28,26,13,26,5,23,5,21])
  for(let i=0;i<3;i++)rect(16+i*2,16+i*2,3,1,ink)
  for(let i=2;i>=0;i--){
    const x=1+i,y=2+5*i
    poly('369da2',[x,y,14,y+6,13,y+11,x+3,y+6])
    poly('82f5e4',[x,y,15,y+5,13,y+9,x+3,y+5])
    poly('eefff5',[x,y,13,y+4,11,y+5,x+2,y+3])
  }
  disc(12,16,4,'175269');disc(12,16,3,gold);star(12,16,white)
  star(23,8,'83ffdc',2);rect(0,25,6,1,'1edfb6')
  finish(2)

  // Quarter Century — struck amethyst medal with an inset 25.
  begin(32,32)
  mirror('6129a3',[4,1,12,1,18,11,10,13])
  mirror('c17aff',[5,1,10,1,16,10,12,10])
  mirror(shine,[6,1,8,1,13,9,11,9])
  disc(16,19,12,shade);disc(16,18,12,brass);disc(16,17,11,gold)
  disc(16,17,10,shine);disc(16,17,9,'592578');disc(16,18,8,'8a45c5')
  for(let j=0;j<5;j++){
    const row=['1110111','0010100','1110111','1000001','1110111'][j]
    for(let k=0;k<7;k++)if(row[k]==='1')rect(9+k*2,13+j*2,2,2,j<3?white:shine)
  }
  star(7,10,white,2);star(26,24,white)
  finish(3)

  // Knightfall — polished cobalt great helm, swept sapphire plume.
  begin(32,32)
  poly('3334aa',[12,10,16,3,23,1,29,4,31,11,28,8,29,14,23,8,18,9])
  poly('298bff',[12,9,16,2,23,1,29,4,31,8,25,5,27,9,21,6])
  poly('85efff',[14,7,16,2,23,1,26,3,20,3])
  mirror('395386',[4,16,7,10,16,6,16,31,7,26])
  poly('75b3ed',[4,16,8,10,16,6,16,30,7,25])
  mirror('abdfff',[5,16,8,10,16,6,14,9,10,11,8,17])
  poly('e1ffff',[7,15,10,10,14,9,11,16])
  mirror(ink,[4,14,16,18,16,25,7,20])
  mirror('2cadef',[7,17,14,19,14,21,9,19])
  mirror('d6f8ff',[3,12,14,16,16,19,4,15])
  mirror('577cbd',[5,20,16,23,16,31,7,26])
  poly('a1d4ff',[5,19,16,23,16,31,7,25])
  for(const x of [9,12,19,22])rect(x,23,1,x===12||x===19?4:2,'24335e')
  mirror(gold,[15,7,16,5,16,30,14,24,14,16])
  star(15,15,white);star(4,6,'94ecff')
  finish(4)

  // Centurion — winged imperial chalice set with a scarlet gemstone.
  begin(32,32)
  for(let j=2;j>=0;j--){
    const y=2+j*5
    mirror(brass,[j,y,10,y+4,13,y+10,3+j,y+6])
    mirror(gold,[j,y,10,y+4,12,y+8,3+j,y+5])
    mirror(shine,[j,y,10,y+3,10,y+5,2+j,y+3])
  }
  rect(13,17,6,9,brass);rect(14,20,3,6,shine)
  poly(shade,[6,6,26,6,24,16,18,22,14,22,8,16])
  poly(gold,[7,6,25,6,23,16,17,21,14,21,9,16])
  poly(brass,[19,6,24,6,22,16,17,20])
  rect(6,5,20,4,gold);rect(6,5,20,2,shine);rect(9,8,2,6,white)
  poly(shade,[16,6,22,12,16,20,10,12])
  poly('f72852',[16,7,21,12,16,18,11,12])
  poly('ff9191',[11,12,16,7,16,12]);star(16,11,white)
  rect(10,24,12,3,gold);rect(8,26,16,4,brass);rect(9,26,14,2,shine)
  rect(11,27,10,2,shade);rect(14,27,4,2,gold)
  star(16,2,white);star(5,22,shine);star(26,21,shine)
  finish(5)
}
