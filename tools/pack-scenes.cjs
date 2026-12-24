// Pack a 2 by 2 painted background sheet as four 3.3.5a game textures.
// Run with Node.js and sharp. The small inset excludes the shared seams.
const sharp = require("sharp")
const fs = require("fs")
async function pack(input) {
  const {width, height} = await sharp(input).metadata()
  const w = Math.floor(width/2), h = Math.floor(height/2)
  for (const [i, name] of ["Ember", "Keep", "Grove", "Arcane"].entries()) {
    const b = await sharp(input).extract({left: w*(i%2)+3, top:h*Math.floor(i/2)+3, width:w-6, height:h-6})
      .resize(1024,512,{fit:"fill"}).removeAlpha().toColourspace("srgb").raw().toBuffer()
    const header = Buffer.alloc(18)
    header[2] = 2
    header.writeUInt16LE(1024,12)
    header.writeUInt16LE(512,14)
    header[16] = 24
    // WoW expects bottom-up BGR.
    const out = Buffer.alloc(b.length)
    for(let y=0;y<512;y++) for(let x=0;x<1024;x++){
      const a=(y*1024+x)*3, z=((511-y)*1024+x)*3
      out[z]=b[a+2]; out[z+1]=b[a+1]; out[z+2]=b[a]
    }
    fs.writeFileSync("AzerothRoutes/Scene"+name+".tga",Buffer.concat([header,out]))
  }
}

// Native vector artwork for the north arrow and a shaded route bead.
function compass(){
  const gold="#ecd09a", brass="#be8741", ink="#21191a"
  const around=(count,make)=>Array.from({length:count},(_,i)=>
    '<g transform="rotate('+i*360/count+')">'+make(i)+'</g>').join('')
  return '<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="-64 -64 128 128">'+
    '<circle r="51" fill="#0c0b0b" fill-opacity=".75" stroke="'+brass+'" stroke-width="2"/>'+
    '<circle r="47" fill="none" stroke="'+gold+'"/>'+
    around(32,i=>'<path d="M0 -46V-'+(i%4?42:36)+'" stroke="'+brass+'" stroke-width="2"/>')+
    '<circle r="36" fill="none" stroke="'+brass+'"/>'+
    around(8,i=>{
      const reach=i%2?33:46, a=i===0?"#fff1bd":gold, b=i===0?"#d4742f":brass
      return '<path d="M-9 -8L0 -'+reach+'L9 -8L0 0Z" fill="'+a+'" stroke="'+ink+'" stroke-width="2"/>'+
        '<path d="M0 -'+(reach-3)+'L7.5 -8L0 0Z" fill="'+b+'"/>'
    })+
    '<circle r="8" fill="'+ink+'" stroke="'+gold+'" stroke-width="2"/>'+
    '<circle r="4" fill="'+gold+'"/></svg>'
}
async function symbol(name,source,size){
  const {data,info:{width:w,height:h}}=await sharp(source,{density:288})
    .resize(size).ensureAlpha().raw().toBuffer({resolveWithObject:true})
  const b=Buffer.alloc(18+w*h*4)
  b[2]=2; b[16]=32; b[17]=8; b.writeUInt16LE(w,12); b.writeUInt16LE(h,14)
  for(let y=0;y<h;y++) for(let x=0;x<w;x++){
    const a=(y*w+x)*4, z=18+((h-y-1)*w+x)*4
    b[z]=data[a+2]; b[z+1]=data[a+1]; b[z+2]=data[a]; b[z+3]=data[a+3]
  }
  fs.writeFileSync("AzerothRoutes/"+name+".tga",b)
}
const bead='<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16">'+
  '<circle cx="8" cy="8" r="7.5" fill="#000" opacity=".42"/>'+
  '<circle cx="8" cy="8" r="6.5" fill="#111" opacity=".92"/>'+
  '<circle cx="8" cy="8" r="5" fill="#fff"/></svg>'

// Open stone arch with inset emerald light, a gold keystone and steps.
// The heavy outline and open silhouette also read at legend scale (25px).
const portal=Buffer.from(`<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64">
  <defs>
    <linearGradient id="metal" x2="0%" y2="100%">
      <stop stop-color="#fffbcf"/><stop offset=".38" stop-color="#e6b75b"/>
      <stop offset=".58" stop-color="#835524"/><stop offset="1" stop-color="#e8bd61"/>
    </linearGradient>
    <radialGradient id="light" cx=".48" cy=".92" r=".85">
      <stop stop-color="#ffffff"/><stop offset=".32" stop-color="#a0ffdb"/>
      <stop offset=".65" stop-color="#00e895"/><stop offset="1" stop-color="#007067"/>
    </radialGradient>
  </defs>
  <path d="M4 60V50L8 48V33L4 30V23H8Q9 9 32 2Q55 9 56 23H60V30L56 33V48L60 50V60Z" stroke="#120d0a" stroke-width="5" fill="#281a13" stroke-linejoin="round"/>
  <path d="M9 24Q12 10 32 4Q52 10 55 24H46Q43 16 32 12Q21 16 18 24Z" fill="url(#metal)" stroke="#ffefae" stroke-width="2"/>
  <path d="M14 15L21 19M50 15L43 19" stroke="#473220" stroke-width="2"/>
  <path d="M24 6L32 2L40 6L36 15L32 18L28 15Z" fill="#ffec98" stroke="#190e08" stroke-width="2"/>
  <path d="M32 4L36 7L32 14L28 7Z" fill="#15a174"/>
  <path d="M20 49V29Q20 21 32 16Q44 21 44 29V49Z" fill="url(#light)" stroke="#63ffbf" stroke-width="1.6"/>
  <path d="M32 20L34 30L41 32L34 34L32 44L30 34L23 32L30 30Z" fill="#fffeea"/>
  <path id="column" d="M6 25H20V29L17 31V47L20 49V54H6V49L9 47V31L6 29Z" fill="url(#metal)" stroke="#271608" stroke-width="1.5"/>
  <path d="M58 25H44V29L47 31V47L44 49V54H58V49L55 47V31L58 29Z" fill="url(#metal)" stroke="#271608" stroke-width="1.5"/>
  <path d="M7 26H19M45 26H57M11 32V46M49 32V46" stroke="#ffedaa" stroke-width="2"/>
  <path d="M20 48H44L56 59H8Z" fill="#573419"/>
  <path d="M20 49H44M15 54H49M6 59H58" stroke="#ffeaac" stroke-width="3"/>
</svg>`)
const markers = [symbol("Entrance",portal,64), symbol("Jergosh","tools/jergosh.png",128)]
if (process.argv[2]) markers.push(pack(process.argv[2]), symbol("Compass",Buffer.from(compass()),128), symbol("Trail",Buffer.from(bead),16))
Promise.all(markers).catch(err=>{console.error(err); process.exitCode = 1})
