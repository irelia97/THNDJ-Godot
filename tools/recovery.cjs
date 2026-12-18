// Four RPG directional rows. The glint crosses the orb during the idle cycle.
const fs = require("node:fs")
const gradient = (id, colors, radial=false) => {
  const tag = radial ? 'radialGradient' : 'linearGradient'
  const attrs = radial ? 'cx=".35" cy=".27" r=".79"' : 'x2=".55" y2="1"'
  return '<'+tag+' id="'+id+'" '+attrs+'>'+colors.map((color,i)=>'<stop offset="'+i/(colors.length-1)+'" stop-color="#'+color+'"/>').join('')+'</'+tag+'>'
}
const metal = gradient('rim',['fffddb','ffe785','b3651e','643016','f6b83e','fff1a1','9b4c1c'])
const gems = [
 ['6e4431','361f20','120f1c','070714'],
 ['efffff','85f7ff','1ea2cf','123559'],
 ['cde9ff','779fff','384dc2','1b1548'],
 ['ffe0ff','ff88e7','c02396','4d124c']
]
let atlas='<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 128 128"><defs>'+metal+gems.map((c,i)=>gradient('gem'+i,c,true)).join('')+'</defs>'
for(let y=0;y<4;y++) for(let x=0;x<4;x++){
 const shift=[0,2,4,2][x]
 atlas+='<g transform="translate('+32*x+' '+32*y+')">'+
 '<circle cx="16" cy="16.4" r="14" fill="url(#rim)" stroke="#4f291c" stroke-width=".9"/>'+
 '<circle cx="16" cy="15.7" r="11.5" fill="#472017" stroke="#fff1b5" stroke-width=".55"/>'+
 '<path d="M4 16A12 12 0 0 1 19 4" stroke="#fffad4" stroke-width="1.5" fill="none"/>'+
 '<circle cx="16" cy="15.7" r="9.8" fill="url(#gem'+y+')" stroke="#e8a640" stroke-width=".55"/>'+
 '<path d="M3 18Q17 30 27 7Q31 20 21 25Q10 30 3 18" fill="url(#rim)" stroke="#60311c" stroke-width=".5"/>'+
 '<path d="M5 20Q19 29 27 9" fill="none" stroke="#ffffc6" stroke-width=".8"/>'
 if(y){
  atlas+='<path d="M8 16L12 12L17 14L21 9L24 15L18 20L12 20Z" fill="#ffffff" opacity=".24"/>'+
   '<ellipse cx="'+(12+shift)+'" cy="10.7" rx="3" ry="1.55" fill="white" opacity=".92"/>'+
   '<path transform="translate('+(18+shift)+' 15)" d="M0 -4L.85 -1L3 0L.8 .7L0 4L-.85 1L-3 0L-.7 -.8Z" fill="#faffff"/>'
 }
 atlas+='</g>'
}
fs.writeFileSync(__dirname+'/../art/ink/c恢复装置.svg',atlas+'</svg>\n')
