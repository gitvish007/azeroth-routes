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
async function symbol(name,svg){
  const {data,info:{width:w,height:h}}=await sharp(Buffer.from(svg),{density:288})
    .resize(name==="Compass"?128:16).ensureAlpha().raw().toBuffer({resolveWithObject:true})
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

Promise.all([pack(process.argv[2]), symbol("Compass",compass()), symbol("Trail",bead)]).catch(err=>{console.error(err); process.exitCode = 1})
