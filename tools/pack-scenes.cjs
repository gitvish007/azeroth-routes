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
// Leave the middle 76% clear for the live title. A fixed seed keeps the
// worn fibres in the same places when the texture is rebuilt.
function scroll(){
  let seed=1847, grain=""
  const random = n => (seed = seed * 16807 % 2147483647) % n
  for (const ink of ["#ffda86","#250f05"]) {
    let marks=""
    for (let i=0;i<680;i++) {
      const x=48+random(416), y=6+random(45), r=1+random(5)
      marks += `M${x} ${y}l${r} -1 2 1 -${r} ${random(3)}Z`
    }
    grain += `<path d="${marks}" fill="${ink}" opacity=".065"/>`
  }
  return Buffer.from(`<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink"
        width="512" height="64" stroke-linejoin="round" stroke-linecap="round">
    <defs>
      <linearGradient id="vellum" x2="0%" y2="100%">
        <stop stop-color="#ffe59b"/><stop offset=".07" stop-color="#c78539"/>
        <stop offset=".20" stop-color="#8b4d1b"/><stop offset=".57" stop-color="#62300e"/>
        <stop offset=".84" stop-color="#794517"/><stop offset=".95" stop-color="#af702b"/>
        <stop offset="1" stop-color="#4d2109"/>
      </linearGradient>
      <linearGradient id="roll">
        <stop stop-color="#5a2b0e"/><stop offset=".18" stop-color="#b67228"/>
        <stop offset=".40" stop-color="#e7a74c"/><stop offset=".68" stop-color="#99501b"/>
        <stop offset="1" stop-color="#411d08"/>
      </linearGradient>
      <g id="tail">
        <path d="M48 16Q23 13 9 29L13 30 7 33Q0 47 17 59L28 60Q11 45 30 46L48 57Q63 65 69 48V15Z"
              fill="url(#roll)" stroke="#291505" stroke-width="3"/>
        <path d="M12 28Q25 15 45 18M8 34Q2 47 18 57L24 58" fill="none" stroke="#ffd27d" stroke-width="2"/>
        <path d="M21 54Q12 37 41 41L52 43 43 33Q9 30 21 54M45 50Q56 62 64 48Z" fill="#40200b"/>
        <path d="M16 42Q19 32 38 34M26 45L38 47 53 56" stroke="#ecab51" stroke-width="2" fill="none"/>
      </g>
      <g id="fold">
        <path d="M41 15Q41 5 60 6L57 45Q42 45 40 52Z" fill="url(#roll)"/>
        <path d="M43 21L44 12 51 9M43 44L45 27M51 46L55 45" stroke="#ffd478" fill="none" stroke-width="2"/>
        <path d="M49 19L60 16 53 20ZM55 40L62 37 57 42Z" fill="#5c2c0d"/>
      </g>
    </defs>
    <use xlink:href="#tail"/><use xlink:href="#tail" transform="translate(512) scale(-1 1)"/>
    <path d="M39 54L40 30 38 26 40 23 40 13Q41 4 61 5L94 6 103 5 105 7 111 5
             191 6 214 5 256 6 309 5 311 7 316 6 392 5 394 7 398 5 451 5Q472 4 472 13
             L472 29 470 32 473 33 473 54Q465 49 449 50L404 49 378 51 369 49 340 50
             294 49 290 47 288 50 248 49 192 51 116 49 112 47 109 50 64 50Q46 49 39 54Z"
          fill="url(#vellum)" stroke="#281205" stroke-width="3"/>
    ${grain}
    <use xlink:href="#fold"/><use xlink:href="#fold" transform="translate(512) scale(-1 1)"/>
    <path d="M56 10L91 11 105 10 149 10M157 10L203 11 259 10M264 10L313 11 372 10 393 11 456 10
             M58 45L111 44 115 45 144 45M151 45L192 46 259 44 309 45M315 45L370 44 380 46 451 45"
          stroke="#edb759" stroke-width="1.4" opacity=".64" fill="none"/>
  </svg>`)
}

const input = process.argv[2]
const markers = []
if (input !== "--scroll-only") {
  markers.push(symbol("Entrance",portal,64), symbol("Jergosh","tools/jergosh.png",128))
  if (input) markers.push(pack(input), symbol("Trail",Buffer.from(bead),16))
}
if (input) markers.push(symbol("Scroll",scroll(),512))
Promise.all(markers).catch(err=>{console.error(err); process.exitCode = 1})
