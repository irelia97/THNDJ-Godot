// Remaining chapter icons. Source coordinates use a 64-unit square.
const fs=require('node:fs')
process.chdir(__dirname+'/..')
const ink='#412836', cream='#fff9db', none='none'
const P=(d,f,s=ink,w=1.8)=>`<path d="${d}" fill="${f}" stroke="${s}" stroke-width="${w}"/>`
const F=(d,f)=>P(d,f,none), L=(d,s=cream,w=1.6)=>P(d,none,s,w)
const E=(x,y,a,b,c,s=none,w=1.6)=>`<ellipse cx="${x}" cy="${y}" rx="${a}" ry="${b}" fill="${c}" stroke="${s}" stroke-width="${w}"/>`
const C=(x,y,r,f,s=none,w=1.6)=>E(x,y,r,r,f,s,w)
const R=(x,y,w,h,r,f,s=ink,b=1.7)=>`<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="${f}" stroke="${s}" stroke-width="${b}"/>`
const G=(tr,b)=>`<g transform="${tr}">${b}</g>`
const A=(angle,b)=>G('rotate('+angle+' 32 32)',b)
const many=(n,fn)=>Array.from({length:n},(_,i)=>fn(i)).join('')
const star=(x,y,r)=>G('translate('+x+' '+y+') scale('+r/6+')',F('M0 -7Q1 -1 6 0Q1 1 0 7Q-1 1 -6 0Q-1 -1 0 -7',cream))
const colors={
 ivory:'fffef4 f5f4f4 bcb8be',rose:'fff7e7 ffc7d2 ef779a',badge:'fffce7 ffe698 fbc046',skill:'fff5c5 eac187 975831',
 brass:'fff9be dc9c37 8f441c ffea85',red:'ffb26e f43b36 ac102a 630f23',leaf:'dcff8e 6dc541 176742',violet:'ffbdea b365da 50227e',pink:'ffe9e9 fc8198 bc2550',brown:'ffdc9a d78546 833e21',wood:'e29549 8d3e21 441926',blue:'a7fcff 4ca2f6 243ea5',ice:'ffffff d6eaff 7485b4',black:'727082 37354b 171521',green:'edffc4 8ee88f 25997b',emblem:'753415 b55c0b ffad0d',ruby:'ffb4a2 ee302e 940426',orb:'ffffff e6e9f3 9c96bb',flame:'91f6ff 16aedb 27379b',gold:'ffffae f9b62a b5530a'
}
const defs=Object.entries(colors).map(([name,list])=>{
 const a=list.split(' '), round=['ruby','orb'].includes(name)
 const t=round?'radialGradient':'linearGradient'
 return '<'+t+' id="'+name+'" '+(round?'cx=".32" cy=".26" r=".78"':'x1=".32" y1="0" x2=".56" y2="1"')+'>'+a.map((v,i)=>`<stop offset="${i/(a.length-1)}" stop-color="#${v}"/>`).join('')+'</'+t+'>'
}).join('')
const u=k=>'url(#'+k+')'
const {brass,red,leaf,violet,pink,brown,wood,blue,ice,black,green,emblem,ruby,orb,flame,gold}=Object.fromEntries(Object.keys(colors).map(k=>[k,u(k)]))
const made=new Set()
function draw(name,art,style='ivory'){
 const badge=style==='badge',skill=style==='skill', size=badge?384:256
 const frame=skill?R(2,2,60,60,5,brass)+R(7,7,50,50,2,u(style),'#714122',2)+L('M9 54V9H54',cream,2):
 P('M11 2H53L62 11V53L53 62H11L2 53V11Z',brass,ink,2.2)+P('M12 5H52L59 12V52L52 59H12L5 52V12Z',u(style),'#865451',1)+L('M6 49V13L13 6H50','#fff',1.3)+L('M8 54L13 58H51L58 51V18','#805455',1)
 const key='i'+name
 if(!fs.existsSync('assets/'+key+'.png')||made.has(key))throw Error(key)
 made.add(key)
 const body=frame+(badge||skill?'':'<g opacity="0.22">'+E(33,51,18,3,'#452837')+'</g>')+art
 const svg=`<svg xmlns="http://www.w3.org/2000/svg" width="${size}" height="${size}" viewBox="0 0 64 64" stroke-linejoin="round" stroke-linecap="round"><defs>${defs}</defs>${body}</svg>`
 const used=svg.replace(/<(linearGradient|radialGradient) id="(\w+)"[^>]*>.*?<\/\1>/g,(m,_,id)=>body.includes(u(id))?m:'')
 fs.writeFileSync('art/ink/'+key+'.svg',used)
}
const food=(n,b)=>draw(n,b,'rose')
draw('合体技能',G('translate(5 4) scale(.84)',P('M7 26L18 13H44L57 26L32 52Z',blue,'#293575')+F('M7 26L32 13L20 26L32 52Z','#bcffff')+F('M44 13L42 26L32 52L57 26Z','#5625bd')+L('M8 26H55M20 26L32 14L42 26L32 50Z')+star(17,21,7)),'skill')
draw('灵-魔法',C(32,32,19,orb,'#998894')+E(26,23,7,5,'#ffffff')+L('M21 44Q35 54 46 36','#dae9ff',2),'skill')
for(const [k,a,b] of [['月',black,'#9694ae'],['水',flame,'#8fffff'],['金',gold,'#fff693']]){
 draw('物理-'+k,P('M12 50Q19 42 23 28C28 9 46 9 51 21Q48 20 43 23Q52 26 50 35Q46 30 41 32C36 41 24 49 12 50Z',a)+F('M17 47Q26 35 29 25Q32 16 43 17Q33 19 32 29Q29 40 17 47',b)+L('M24 44Q33 39 38 30Q41 26 46 29',b,1.3),'skill')
}
draw('丝绸',many(3,i=>G('translate('+(i*6-4)+' '+(i*10-11)+')',P('M15 29L27 22L45 29Q53 34 45 40L26 34L16 37Q11 36 15 29Z',violet)+F('M17 29L26 25L44 31L37 33Z','#f1dfff')+L('M15 32L25 29L44 36','#ffe495',2)+L('M29 24L33 35','#a35127',1.4))))
food('人参',A(33,L('M29 30Q22 18 25 10M32 26Q30 14 35 8M35 28Q45 21 43 12M24 39Q13 43 16 51M26 46Q29 49 22 55M39 42Q48 46 44 51',ink,4)+L('M29 30Q22 18 25 10M32 26Q30 14 35 8M35 28Q45 21 43 12M24 39Q13 43 16 51M26 46Q29 49 22 55M39 42Q48 46 44 51','#ffc97a',1.8)+P('M20 39Q21 35 26 33L26 23Q33 18 39 24L38 34Q47 34 43 43Q39 49 32 47Q22 51 20 39Z',brown)+L('M28 26L33 25M25 37L29 36M28 42L36 41')))
draw('六一式',A(24,R(15,9,34,46,7,green)+R(18,12,28,10,4,'#d7ffc0',none)+L('M17 25H47','#4f9974')+C(32,38,8,cream,'#53ab83')+L('M28 38H36M32 34V42','#42ad76',2.8)))
draw('天然气1',A(-27,R(13,19,43,26,9,black)+R(22,19,28,26,5,ice)+R(25,21,21,22,4,black,none)+L('M30 24L35 30L31 35L39 40M41 24L38 29',cream,2)+R(7,26,10,12,2,brown)+L('M9 32H15M14 23H19M14 41H19',cream,2)))
food('奶粉1',P('M13 18L27 10L43 12L52 22V46L40 54L13 48Z',ice)+P('M13 18L39 22L52 22L43 12L27 10Z',blue)+F('M40 24L50 23V45L40 51Z','#6585c6')+L('M15 29L38 32M15 44L38 48','#224c9c',3)+P('M27 29Q15 42 26 42Q35 41 27 29',cream,'#315ca1')+L('M43 29L48 27M43 34L48 32M43 39L48 37'))
food('寒月优昙花',L('M31 50L20 27M31 50L40 20M31 50L30 17','#25486e',3)+P('M31 53Q14 52 10 32Q26 38 31 53M32 53Q35 38 54 31Q51 50 32 53',flame)+[[19,26],[41,24],[30,15]].map(([x,y])=>G('translate('+x+' '+y+')',P('M0 10Q-9 6 -7 -4L-3 -2L0 -8L3 -2L8 -4Q8 6 0 10',ice,'#464779',1.4)+C(0,4,2,'#fbc664'))).join(''))


function flask(fill,cap,band){
 return P('M25 18H39V26C55 29 57 46 44 51Q32 56 20 51C7 46 9 29 25 26Z',ice)+P('M14 37Q23 33 32 37T50 36Q53 51 32 51Q12 51 14 37Z',fill,'#774057',1.2)+P('M21 18L25 10L32 7L40 11L43 18L35 21H27Z',cap)+L('M25 16L30 10L36 16')+R(22,20,20,6,2,band)+L('M17 40Q16 34 23 31M39 47Q46 46 47 41','#fff',2.5)+star(40,31,4)
}
food('怨念紫瓶',flask(violet,violet,pink)+C(28,43,2,'#e3c4ff')+C(34,40,1.6,'#eee0ff'))
food('香水',flask(pink,gold,brass))
food('新鲜草莓',P('M14 23C19 14 43 12 49 24C54 34 40 54 32 54C24 54 8 33 14 23Z',ruby)+P('M32 16L37 9L40 11L36 17Q46 14 51 20L40 20L43 26L32 21L22 27L24 20L12 20Q18 13 32 16Z',leaf,'#235c2b')+[[21,29],[32,27],[43,29],[25,36],[37,36],[31,44]].map(([x,y])=>E(x,y,1.4,2.3,'#ffdf8c')).join('')+star(23,25,4))
draw('猫盒',P('M10 26Q10 13 23 13H44L54 21V45L42 51H10Z',wood)+P('M11 25Q12 14 24 14H43Q36 17 37 29H11Z',gold)+R(10,29,30,21,2,brown)+P('M40 29L54 25V45L40 50Z','#7e451a')+L('M11 31H39L53 27M16 23V48M35 20V48','#ffd569',3)+P('M21 28L21 23L26 27L32 23L31 29Q35 39 26 39Q17 39 21 28Z',brass)+C(24,32,1.2,ink)+C(29,32,1.2,ink))
food('甜蜜蛋糕',E(32,47,24,6,brass,ink)+R(12,24,40,23,5,wood)+L('M13 38Q30 43 51 38','#efa977',3)+P('M12 24C13 13 51 13 52 24V32Q48 39 44 29Q38 28 37 35Q32 40 30 30Q22 28 19 34Q14 36 12 31Z',wood)+E(32,23,18,5,brown)+R(30,14,5,10,1,cream)+P('M32 15Q26 11 33 6Q40 13 32 15',gold,'#9e371a',1)+C(21,22,3.4,ruby)+C(43,22,3.4,ruby))
const tuber=P('M9 38Q17 37 19 28C22 20 42 18 50 26Q57 38 45 43Q20 49 9 38Z',brown)+L('M22 30Q27 24 36 25','#ffd9a1',2)+L('M18 38L21 37M33 35L35 34M42 29L44 30M40 40L43 38','#8d4031',1.7)
food('番薯1',G('translate(3 -6)',A(24,tuber))+G('translate(0 5)',A(-17,tuber)))
const badge=(k,b)=>draw('称号-'+k,b,'badge')
badge('ASSIST_ROLE_ID',P('M32 9C16 9 13 22 9 38Q8 44 16 45Q19 54 28 49L32 54L37 49Q46 54 49 45Q57 44 54 36C49 20 46 9 32 9Z',emblem,cream)+E(26,25,2.6,6,cream)+E(38,25,2.6,6,cream)+L('M18 35H23M41 35H46',cream,3))
badge('COMMON_EVENT',P('M25 9C55 11 60 46 36 53Q18 58 9 38C32 48 43 22 25 9Z',emblem,cream))
badge('GOLD',P('M11 14H28V20H24L32 28L40 20H36V14H53V20H48L39 30H48V35H36V39H44V44H36V47H43V52H21V47H28V44H20V39H28V35H16V30H25L16 20H11Z',emblem,cream,1.5))
badge('LEVEL_UP_POINT',P('M32 9L55 32H43V52H21V32H9Z',emblem,cream))
badge('RECIPE_ID',C(32,32,21,emblem,cream)+F('M32 11A21 21 0 0 0 32 53A10.5 10.5 0 0 0 32 32A10.5 10.5 0 0 1 32 11','#ffdf79')+C(32,21,3,'#ffe681')+C(32,43,3,'#914410'))
badge('TALENT_POINT',P('M32 55Q7 51 10 25L16 34Q11 16 23 10Q17 26 27 37Q25 17 32 8Q39 17 37 37Q47 26 41 10Q53 16 48 34L54 25Q57 51 32 55Z',emblem,cream,1.5)+star(32,34,11)+L('M15 39L25 46M49 39L39 46'))
draw('红色染料',P('M9 31H51Q47 53 29 53Q12 52 9 31Z',ice,'#80615b')+E(30,30,21,9,cream,'#916f69')+E(30,32,17,5,ruby)+P('M35 31L50 11Q56 8 55 16L40 33Z',brown)+L('M18 41L25 46','#fff',3))
draw('蓝火1',P('M32 54Q9 51 13 30L20 35Q13 20 30 9Q28 24 38 26L43 15Q54 26 47 34L53 30Q56 52 32 54Z',flame,'#21375e')+F('M33 51Q18 48 20 37L27 41Q23 31 29 24Q31 33 36 35L41 29Q46 44 33 51','#b3fcff')+F('M32 51Q26 48 31 36Q40 48 32 51','#fff'))
draw('蓬莱人形',C(32,32,23,cream,'#8b2738',2)+C(32,32,19,none,'#bf3042',1.2)+many(8,i=>A(i*45,P('M27 15L32 9L37 15L32 20Z',pink,'#952637',1.3)))+L('M32 16V49M18 23L46 41M18 41L46 23','#aa2239',2.7)+C(32,32,4,red,'#871326'))
function tin(side,body,mark){
 return P('M13 17L28 10H50V46L37 53H13Z',side)+R(13,17,25,36,2,body)+P('M13 17L28 10H50L38 17Z',brass)+L('M16 22H35M16 47H35','#fff1ad',2)+L('M42 23L47 20M42 28L47 25M42 39L47 36',cream,1.2)+mark
}
food('蔷薇调料',tin(leaf,wood,C(26,34,8,red,'#ffe576')+L('M21 35Q20 28 28 30Q34 34 27 38L24 34L28 33','#ffe279',1.6)))
food('高级洋酒1',P('M27 11H37V23L47 30V50Q32 56 17 50V30L27 23Z',wood)+R(25,8,14,7,2,brass)+R(26,15,12,6,1,black)+R(20,31,24,15,2,brass)+P('M32 29L39 38L32 47L25 38Z',red)+L('M21 30L28 24M22 48L29 50',cream,1.8))
draw('魂体',P('M32 54Q13 53 13 35Q13 24 9 18L21 24Q17 13 29 9Q26 19 37 20Q45 21 43 13Q55 20 50 32Q55 52 32 54Z',violet,'#422463')+C(32,36,14,'#391657','#c3b5ff',3)+C(32,36,8,'#220b36')+C(29,32,3.3,'#9554c5')+star(24,26,4))
food('鱼籽酱',R(14,23,36,29,9,wood)+E(32,24,18,7,brass,ink)+R(17,13,30,10,3,wood)+E(32,14,15,5,brown,ink)+R(18,31,28,15,3,'#771f19','#f5bb60')+many(5,i=>C(23+i*4.5,i%2?41:36,2.6,red,'#ffca7c',.9))+L('M22 14Q28 11 38 13M18 27L24 29'))
draw('黑暗魔导书',P('M14 14L22 9H51V46L45 53H14Z',black)+P('M14 14L22 9H51L45 15Z',cream)+R(12,14,34,40,3,violet)+R(18,18,24,31,2,'#631572','#ffca59',1.5)+L('M15 18V49M21 21H27M34 46H39','#ffd56f',2)+P('M30 24L33 31L39 34L33 37L30 44L27 37L21 34L27 31Z',brass)+C(30,34,3,ruby))
food('鼠儿果',P('M16 41Q9 23 27 17Q43 10 52 29Q59 48 41 53L33 49Q15 55 16 41Z',red)+P('M27 21Q15 39 9 32Q5 12 28 9Q42 8 35 19Z',leaf,'#1f5837')+L('M12 29L29 14','#dfff80')+L('M37 24Q44 25 46 32M23 44L28 42','#ffda8a',3)+C(37,39,2,'#ed7032'))
if(made.size!==32)throw Error(made.size)
console.log('Rendered',made.size,'item SVGs')


