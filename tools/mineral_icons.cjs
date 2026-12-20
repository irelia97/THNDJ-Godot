// Vector miniatures in the same 64-unit space as ink_icons.cjs.
const fs = require('node:fs')
process.chdir(__dirname+'/..')
const ink='#332938', paper='#fffde9'
const path=(d,fill,stroke='none',w=1.2)=>`<path d="${d}" fill="${fill}" stroke="${stroke}" stroke-width="${w}"/>`
const line=(d,c=paper,w=1.3)=>path(d,'none',c,w)
const poly=(pts,fill,stroke='none',w=1.2)=>path('M'+pts+'Z',fill,stroke,w)
const oval=(x,y,a,b,fill)=>`<ellipse cx="${x}" cy="${y}" rx="${a}" ry="${b}" fill="${fill}"/>`
const shine=(x,y,r)=>`<g transform="translate(${x} ${y}) scale(${r/6})">`+path('M0 -7 Q1 -1 6 0 Q1 1 0 7 Q-1 1 -6 0 Q-1 -1 0 -7',paper)+'</g>'
const grad=(id,colors,radial=false)=>{
 const tag=radial?'radialGradient':'linearGradient'
 return '<'+tag+' id="'+id+'" '+(radial?'cx=".34" cy=".26" r=".78"':'x1=".2" y1="0" x2=".78" y2="1"')+'>'+colors.map((c,i)=>`<stop offset="${i/(colors.length-1)}" stop-color="${c}"/>`).join('')+'</'+tag+'>'
}
const defs=grad('ceramic',['#fffdf1','#f3f2ef','#d9d9dc','#a6a3a9'])+grad('rim',['#fff9cb','#a38364','#fff2bb','#775849'])+grad('amethyst',['#fff2fc','#eeaef7','#9851ab'])+grad('steel',['#fff7da','#a9b6bd','#526375','#273548'])+grad('quartz',['#ffffff','#f0f8ff','#9bacca','#435372'])+grad('gold',['#fffac3','#ffcc40','#e67716','#913622'])+grad('pearl',['#ffffff','#fff9d6','#bcd8ee','#aa85af','#fff4d1'],true)+grad('sky',['#edffff','#52eaff','#0566d6','#322076','#76def3'],true)
function icon(name,art){
 const frame='M11 2H53L62 11V53L53 62H11L2 53V11Z'
 const svg='<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 64 64" stroke-linejoin="round" stroke-linecap="round"><defs>'+defs+'</defs>'+
 path(frame,'url(#rim)',ink,2.2)+path('M12 5H52L59 12V52L52 59H12L5 52V12Z',name==='境界石'?'url(#amethyst)':'url(#ceramic)','#7c665e',1)+
 line('M6 49V13L13 6H50','#ffffff',1.3)+line('M8 54L13 58H51L58 51V18','#8f8083',1)+
 '<g opacity=".24">'+oval(33,49,21,3.6,'#443454')+'</g>'+art+'</svg>'
 fs.writeFileSync('art/ink/i'+name+'.svg',svg)
}
function facets(shape,fill,planes,edges){
 return poly(shape,fill)+planes.map(([c,p])=>poly(p,c)).join('')+line(edges)+line('M'+shape+'Z',ink,2.1)
}
icon('铁矿石',facets('10 35 15 23 26 14 39 13 48 20 50 29 55 35 51 45 39 50 22 48 12 43','url(#steel)',[
 ['#99543b','10 35 15 23 26 14 38 13 31 22 23 26 20 37 12 43'],
 ['#d9854b','15 23 26 14 37 14 28 20 22 28 12 33'],
 ['#f6bc79','26 14 39 13 32 18 19 22'],
 ['#526877','22 29 31 20 40 16 47 21 42 30 33 34'],
 ['#e1e7de','24 28 31 20 40 16 36 23 33 34'],
 ['#91a9b8','36 23 47 21 42 30 33 34'],
 ['#394655','20 37 24 29 33 34 41 42 39 50 22 48'],
 ['#778697','20 37 24 29 31 37 35 46 26 43'],
 ['#b7663d','12 43 20 37 25 43 22 48'],
 ['#dd965f','42 30 50 29 55 35 47 34 41 42 35 37'],
 ['#cdd5ce','43 39 48 34 54 36 49 41 41 44'],
 ['#232b40','39 50 41 44 49 41 51 45']
 ],'M16 25L26 16L36 14M24 28L32 21L40 17M25 30L33 35L38 40M43 39L48 35')+
 line('M12 35L20 32L24 26M21 22L26 23M40 19L37 24L38 27M27 42L30 45M44 30L40 34',ink,1.1)+shine(34,22,3.3))
function ore(silver){
 const p=silver?['#ffffff','#e5f5fa','#c3d7e3','#8ba1bf','#52678b','#354261']:['#fffdeb','#fce4af','#ddc79b','#b69d7c','#876953','#503e42']
 return facets('9 40 15 32 16 24 26 19 31 10 42 11 46 18 52 22 50 32 56 39 53 47 42 51 34 47 26 49 17 45',p[2],[
 [p[0],'16 24 26 19 31 10 42 11 34 23 24 32 15 32'],
 [p[1],'15 32 24 32 34 23 42 11 38 29 23 37 9 40'],
 [p[3],'42 11 46 18 52 22 44 25 38 29'],
 [p[4],'38 29 44 25 52 22 50 32 39 38 29 41'],
 [p[3],'9 40 23 37 38 29 30 40 26 49 17 45'],
 [p[5],'26 49 30 40 39 38 34 47'],
 [p[0],'34 41 42 34 50 32 56 39 44 42'],
 [p[3],'34 41 44 42 42 51 34 47'],
 [p[4],'44 42 56 39 53 47 42 51']
 ],'M15 36L24 33L36 23M23 37L38 29L44 25M35 41L44 42L52 39')+
 line('M20 26L26 24L31 16M17 42L23 40M33 44L35 40L42 34L50 32',p[4],1.4)+
 poly('7 47 10 43 16 46 15 51 9 51',p[1],ink,1.6)+(silver?shine(42,17,5)+shine(24,32,3):'')
}
icon('银矿石',ore(true))
icon('矿石',ore(false))
function lump(x,y,s,p){
 return `<g transform="translate(${x} ${y}) scale(${s})">`+facets('0 15 4 5 13 0 22 4 26 14 21 21 9 23 2 20',p[2],[[p[0],'4 5 13 0 22 4 14 9'],[p[1],'4 5 14 9 10 15 0 15'],[p[3],'14 9 22 4 26 14 18 16'],[p[4],'0 15 10 15 18 16 26 14 21 21 9 23 2 20']],'M5 6L14 9L21 5M3 14L10 13')+'</g>'
}
const lime=['#fff2cf','#caba99','#878271','#655f63','#393847'],gold=['#fffbd0','#ffce41','#f6a225','#ce6223','#943927']
icon('石灰石1',lump(22,13,1.16,lime)+lump(8,26,.97,lime)+lump(32,31,.9,lime))
icon('黄金1',lump(14,10,1.12,gold)+lump(30,20,1,gold)+lump(8,25,.75,gold)+lump(18,29,1.05,gold)+shine(25,16,5)+shine(42,29,4))
icon('黑曜石板1',facets('9 45 10 32 20 17 41 10 51 14 55 38 47 47 30 53 15 50','#211d34',[
 ['#59496c','10 32 20 17 41 10 51 14 39 24 23 30'],['#a994b1','20 17 41 10 32 16 15 25'],['#362e50','10 32 24 32 40 26 51 17 53 26 39 35 20 40 10 38'],['#796789','11 34 24 32 39 27 34 32 19 37'],['#504567','10 42 23 45 39 39 54 30 55 38 47 47 30 53 15 50'],['#998eae','24 45 39 39 48 34 46 38 30 47']],'M21 19L36 14M31 29L40 26M12 42L22 44')+shine(39,26,4))
function gem(blue){
 const p=blue?['#e3ffff','#8cf7ff','#34cfff','#157fe2','#3b39b9','#21286f']:['#fff','#ebfbff','#c1e1fb','#83abd6','#8493bb','#445974']
 return facets('7 26 18 13 44 13 57 26 32 52',p[1],[
 [p[0],'7 26 18 13 23 26'],[p[2],'18 13 28 13 23 26'],[p[0],'23 26 32 14 42 26'],
 [p[2],'32 14 44 13 42 26'],[p[3],'42 26 44 13 57 26'],[p[3],'7 26 23 26 32 52'],
 [p[0],'12 29 23 26 26 37'],[p[2],'23 26 42 26 32 52'],[p[4],'42 26 57 26 32 52'],
 [p[1],'23 26 35 28 32 52'],[p[5],'40 35 54 28 32 52']
 ],'M9 26H55M18 14L23 26L32 49L42 26L44 14M23 26L32 14L42 26')+line('M11 26H21M40 26H54M23 27L28 39',p[4],1)+shine(16,21,6)
}
icon('钻石1',gem(false))
icon('境界石',gem(true))
function crystal(x,y,r,s,p){
 return `<g transform="translate(${x} ${y}) rotate(${r}) scale(${s})">`+facets('-8 -1 -9 -28 -2 -40 8 -30 7 -4 2 0',p[1],[
 [p[0],'-9 -28 -2 -40 0 -25'],[p[2],'-2 -40 8 -30 0 -25'],[p[3],'0 -25 8 -30 7 -4 2 0'],[p[2],'-8 -1 -9 -28 2 0']
 ],'M-8 -28L0 -25L7 -30M-5 -25L-4 -15')+'</g>'
}
const green=['#eefff5','#96fce2','#20b599','#075255'],purple=['#f7f4ff','#c0c1fb','#7e77c5','#4c3a88']
icon('绿宝石1',crystal(29,48,-16,1,green)+crystal(33,49,23,.91,green)+crystal(23,49,-50,.52,green)+crystal(39,50,47,.5,green)+shine(21,20,4))
icon('神秘水晶',crystal(30,50,-32,.79,purple)+crystal(34,50,15,1.08,purple)+crystal(36,51,48,.64,purple)+crystal(26,51,-63,.47,purple)+shine(38,22,4))
icon('珍珠1',path('M9 34Q3 23 15 18Q16 8 29 11Q39 6 46 16Q60 18 54 33L50 44L23 46Z','url(#quartz)',ink,2)+line('M12 22L30 37L22 13M35 13L32 36L49 18','#8f91b3',1.8)+path('M10 34Q31 22 54 33Q51 54 32 54Q12 52 10 34Z','#716488',ink,2)+oval(32,32,13,13,ink)+oval(32,32,11.6,11.6,'url(#pearl)')+path('M9 34Q26 53 55 33Q52 54 31 54Q11 53 9 34Z','url(#quartz)',ink,1.8)+line('M15 40Q30 52 49 40')+shine(27,26,4))
icon('星界琉璃','<g transform="rotate(-32 32 32)">'+oval(32,32,26,19,ink)+oval(32,32,24,17,'url(#sky)')+path('M12 35Q26 48 52 31Q37 54 12 35','#96f2ff')+oval(25,24,7,2.6,paper)+line('M14 29Q20 17 39 18')+'</g>'+shine(37,28,4)+shine(22,36,2.8))
icon('德布罗意残片',facets('14 14 25 8 47 44 47 55 36 48','#df2727',[
 ['#ffaf70','14 14 25 8 26 16 19 20'],['#ff7246','19 20 26 16 40 39 37 46'],['#a30b31','25 8 47 44 47 55 40 39'],['#ffc56b','37 46 40 39 47 55']
 ],'M18 16L24 13M26 22L36 38')+shine(28,24,3.5))
