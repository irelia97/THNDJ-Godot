// Source for the first-chapter enamel miniatures. Run with node tools/ink_icons.cjs.
const fs=require('node:fs'),files=require('./icon_names.json')
process.chdir(__dirname+'/..')
const ink='#3c2532',white='#fffbe5',gold='url(#gold)',silver='url(#silver)',t='url(#tint)',glass='url(#glass)'
const path=(d,f=t,s=ink,w=1.7)=>'<path d="'+d+'" fill="'+f+'" stroke="'+s+'" stroke-width="'+w+'"/>'
const l=(d,s=ink,w=1.8)=>path(d,'none',s,w)
const c=(x,y,r,f=t,s=ink,w=1.6)=>'<circle cx="'+x+'" cy="'+y+'" r="'+r+'" fill="'+f+'" stroke="'+s+'" stroke-width="'+w+'"/>'
const box=(x,y,w,h,r,f=t,s=ink,b=1.6)=>'<rect x="'+x+'" y="'+y+'" width="'+w+'" height="'+h+'" rx="'+r+'" fill="'+f+'" stroke="'+s+'" stroke-width="'+b+'"/>'
const g=(tr,body)=>'<g transform="'+tr+'">'+body+'</g>'
const rot=(a,b)=>g('rotate('+a+' 32 32)',b)
const at=(x,y,r,b)=>g('translate('+x+' '+y+') scale('+r+') translate(-32 -32)',b)
const radial=(n,fn)=>Array.from({length:n},(_,j)=>rot(360*j/n,fn(j))).join('')
const star=(x,y,r=5,f=white)=>at(x,y,r/10,path('M32 20 Q33 31 41 32 Q33 33 32 44 Q31 33 23 32 Q31 31 32 20',f,'none'))
const tones=['f34537','f49524','42be77','26aec7','fcce34','716986','9b5be0','ed649b','6984cf','a35c38','efe8d5','6f8394','9db942','88352e','dd954f','4c467c']
function paint(i,v=0){
 const hue=tones[v], rgb=hue.match(/../g).map(x=>parseInt(x,16))
 const shade=(n)=>'#'+rgb.map(x=>Math.round(n<0?x*(1+n):x+(255-x)*n).toString(16).padStart(2,'0')).join('')
 const gradient=(id,palette,round=false)=>{
  const kind=round?'radialGradient':'linearGradient'
  return '<'+kind+' id="'+id+'" '+(round?'cx=".37" cy=".28" r=".75"':'x1=".2" y1="0" x2=".8" y2="1"')+'>'+palette.map((color,j)=>'<stop offset="'+(j/(palette.length-1))+'" stop-color="'+color+'"/>').join('')+'</'+kind+'>'
 }
 return '<defs>'+gradient('gold',['#fffbd1','#fcd46b','#a65216','#ffde83','#905320'])+gradient('silver',['#ffffff','#e1f9ff','#7793b7','#d1ecff','#405479'])+gradient('tint',[shade(.67),shade(.14),shade(-.08),shade(-.49)])+gradient('glass',[shade(.88),shade(.25),shade(-.08),shade(-.56)],true)+gradient('base',[['#fff1fa','#eaadbd'],['#fff6ca','#f0b64d'],['#dbfaff','#7fc5ed'],['#e2fcbd','#78cb64'],['#ffffff','#b0ac9b'],['#ffecad','#bd8141']][i])+'</defs>'
}
const result=new Map()
const products=process.argv.includes('--products')
function icon(id,tone,art,base=2){
 if(result.has(id))throw Error('Duplicate '+id)
 const frame=box(2,2,60,60,8,'url(#base)','#462437',2.5)+box(4,4,56,56,6,'none','#fff6ca',1)+l('M5 54Q6 59 12 59H53Q59 59 59 52V12','#7c502d',1.4)
 const svg='<svg width="256" height="256" viewBox="0 0 64 64" xmlns="http://www.w3.org/2000/svg" stroke-linejoin="round" stroke-linecap="round">'+paint(base,tone)+(products?'':frame)+art+'</svg>'
 if(!products)fs.writeFileSync('art/ink/'+files[id].slice(0,-4)+'.svg',svg)
 result.set(id,svg)
}
const fireArt=(x,y)=>path('M11 52C23 45 13 31 27 19Q39 7 55 12L48 17Q55 17 56 25L50 22Q47 38 29 39L34 34Q28 44 11 52Z')+path('M17 47Q30 39 30 25L33 30Q42 26 46 19Q43 32 25 37Z','#ffb536','none')+c(x,y,1.8,ink,white,.65)+l('M21 34Q26 18 39 15',white,1.5)
const fire=fireArt(45,16.5)
const sword=path('M27 40L27 13L32 6L37 13V40Z',silver)+path('M32 8V39H28V14Z',white,'none')+l('M32 11V39','#5d81a4',1)+box(29,40,6,14,1,'#733727')+path('M18 44L20 38L32 40L44 38L46 44L32 43Z',gold)+c(32,41,3,glass)+c(32,54,3,gold)
icon(168,0,fireArt(22.5,38.5),5);icon(169,3,rot(-45,sword),5)
const seals={
 5:[0,'M21 41Q16 34 26 24L27 30Q35 22 32 14Q51 31 42 42M29 45Q25 42 34 30Q34 36 39 40'],
 9:[1,'M19 36L24 24H40L45 36L32 46ZM19 36H45M32 46L28 36L32 24L36 36Z'],
 16:[2,'M21 40Q16 23 45 20Q43 47 25 40M18 47L38 27M29 36V29M32 33H38'],
 18:[10,'M32 18V23M32 41V46M18 32H23M41 32H46M25 32A7 7 0 1 0 39 32A7 7 0 1 0 25 32'],
 104:[3,'M32 17Q51 39 32 45Q13 42 32 17M26 36Q28 41 33 40'],
 106:[4,'M17 41L28 22L37 36L41 31L48 41ZM25 28L30 30L32 28'],
 109:[8,'M18 32L32 18L46 32L32 46ZM25 32L32 25L39 32L32 39Z'],
 186:[5,'M38 19A14 14 0 1 0 45 37A13 13 0 0 1 38 19Z']
}
for(const [n,[tone,d]] of Object.entries(seals)){
 const id=+n
 icon(id,tone,c(32,32,24,gold)+c(32,32,21,glass,ink,1.3)+l(d,ink,3.3)+l(d,id===18?'#cb8526':white,2)+l('M14 29Q16 18 28 14',white,2.4)+star(45,44,4),5)
}
icon(4,0,c(32,32,23,glass)+path('M32 9A23 23 0 0 0 32 55Q21 43 32 32T32 9','#423762')+path('M29 15A9 9 0 1 0 26 32Q17 24 29 15',white,'none')+at(39,38,.47,fire)+star(45,20),5)

const batch=(rows,base=2)=>rows.forEach(([i,h,a])=>icon(i,h,a,base))
const leaf=path('M15 47Q7 15 51 10Q50 55 15 47Z')+l('M10 55L43 19M23 40L22 27M30 33L42 32M31 32L31 21M21 42L32 41','#385226')
const clover=n=>l('M33 31Q38 49 20 55',ink,3)+radial(n,()=>path('M32 34C11 24 18 6 32 14C46 6 53 24 32 34Z',glass)+l('M32 32V20',white,1))
const flower=(n,r=9)=>radial(n,()=>path('M32 36Q14 18 32 7Q50 18 32 36',t)+l('M32 28V17',white,1))+c(32,32,r,gold)+star(30,30)
const gem=path('M20 9H44L54 21V43L44 55H20L10 43V21Z',glass)+path('M22 20H42V44H22Z')+l('M11 21L22 20L20 10M43 10L42 20L54 21M11 43L22 44L20 54M44 54L42 44L53 43',white,1.4)+star(22,20,7)
const robe=path('M22 10Q32 17 42 10L55 21L51 39L44 36L49 53Q32 58 15 53L20 36L13 39L9 21Z')+path('M20 11L32 32L44 11L39 10L32 22L25 10Z',white)+box(19,31,26,6,1,gold)+l('M24 38L22 51M39 38L42 51',white)
const boot=path('M17 10H39L36 35Q55 38 53 51L18 53Q14 43 20 36Z')+box(15,10,27,8,2)+l('M18 47H52M29 20L36 27H29L36 34H29',gold,3)
const vial=shape=>box(24,8,16,10,2,gold)+path(['M23 16H41V24Q56 29 52 49Q51 56 43 56H21Q10 56 11 42Q11 29 23 24Z','M24 16H40V27Q46 29 46 39V49Q46 54 40 54H24Q18 54 18 49V39Q18 29 24 27Z','M22 16H42V24L51 32V49L44 55H20L13 49V32L22 24Z'][shape],silver)+box(shape===1?21:16,34,shape===1?22:32,17,6,glass,ink,1)+l('M27 20V26L23 30M24 38H33',white,3)+star(40,44,4)
const jar=path('M19 17L17 24Q6 34 12 49Q32 62 52 49Q58 34 47 24L45 17Z',glass)+box(18,10,28,9,3,gold)+l('M24 12V17M32 12V17M40 12V17M14 28Q32 33 50 28M11 43Q32 50 53 43')+star(23,34,6)
const bowl=path('M8 31Q32 18 56 31Q55 52 32 54Q10 52 8 31',silver)+path('M8 31Q29 6 56 31Q32 48 8 31',glass)+l('M15 41Q32 52 49 41',white,2)
batch([[1,15,robe],[10,14,robe+path('M16 17L32 25L48 17L44 36L32 44L20 36Z',silver)+c(32,31,5,glass)],[13,2,path('M11 34Q10 12 33 12Q54 12 53 35L56 44Q34 57 8 40Z')+l('M12 31Q34 41 53 32',gold,5)+at(45,36,.39,flower(5))],[17,9,at(23,27,.8,boot)+at(39,37,.83,boot)],[105,9,l('M11 49C4 0 60 0 53 49',ink,7)+l('M11 49C4 0 60 0 53 49',gold,4)+star(44,17)],[170,0,path('M40 9Q26 30 6 28L11 43L7 52Q26 60 48 36L45 48Q62 26 48 9Z')+l('M12 40Q29 40 40 23',white,2)+c(44,15,7,gold)],[171,14,rot(25,boot)],[182,10,robe+c(32,34,4,glass)]],1)
batch([[0,0,path('M8 38Q8 20 25 14L50 20Q61 32 54 42Q28 59 9 49Z',white)+path('M9 37Q10 8 34 14Q62 15 51 34L20 45Z')+l('M15 27L25 39M22 20L35 36M33 18L45 31',white,2)],[2,9,jar+path('M16 20H48Q54 36 42 32Q37 44 33 29Q24 38 24 26Q11 33 16 20',gold)],[3,10,vial(1)+c(32,41,7,gold)],[8,9,c(37,28,18,glass)+c(24,40,15,glass)+l('M13 42Q17 22 32 42L27 51M29 15Q40 10 51 25',gold,3)],[11,9,bowl+l('M19 30L27 25M33 32L41 29','#deb889',2)],[12,3,vial(2)+l('M18 42H46M24 10H40',white,3)],[14,10,rot(25,path('M12 18L44 11L53 19V46L19 52L12 45Z')+l('M13 19L20 25L53 19M20 25V51M26 31L46 27M26 39L42 36'))],[15,14,rot(52,box(20,8,24,48,11)+l('M23 23L39 16M23 34L41 26M25 44L41 37',white,4))],[107,0,rot(-32,path('M9 39Q10 13 38 17Q57 19 55 38L42 46H13Z')+l('M17 41Q22 22 33 19M28 42Q34 20 43 23M40 42L49 30',white,3))],[108,8,bowl+l('M43 27C44 9 15 11 20 27C22 35 38 35 36 24Q32 17 28 25',ink,3)],[172,14,path('M9 48L12 23L18 25L20 13L29 18L39 10L43 19L55 15L52 39Q32 59 9 48',glass)+l('M16 42L38 27',white,3)],[173,10,rot(30,box(12,15,40,36,3)+l('M15 23H49M15 31H49M15 40H49M21 17V50M31 17V50M41 17V50','#af855d',2))],[183,14,[[-10,3,.7],[10,8,.55],[3,-7,.75]].map(([x,y,s])=>at(x+32,y+32,s,box(25,31,14,24,5,white)+path('M10 34C9 0 55 0 54 34Q32 43 10 34',glass)+c(24,20,4,white))).join('')],[184,11,rot(45,path('M32 56Q11 44 28 21L20 9L32 14L44 9L36 21Q52 46 32 56',silver)+c(35,44,2,ink)+l('M24 37Q32 42 40 37M29 29L24 25'))],[185,4,rot(-40,box(19,8,26,46,12)+l('M21 20H43M21 28H43M21 36H43M28 12V42M36 12V42','#ae5415')+path('M32 54Q10 48 12 22L32 45L52 27Q50 50 32 54','#57ac50'))]],0)
batch([[174,12,leaf+star(30,24,7)],[175,4,vial(0)],[176,7,vial(0)],[177,7,vial(1)],[178,7,vial(2)],[179,8,vial(0)],[180,8,vial(1)],[181,8,vial(2)]],3)
batch([[6,0,flower(7)+at(32,32,.65,rot(24,flower(6)))],[7,6,box(21,8,22,48,6,silver)+box(24,16,16,32,3,glass)+star(31,27,9)],[19,2,clover(3)]],4)

const shield=path('M32 7L53 15L50 37Q47 48 32 57Q17 48 14 37L11 15Z',silver)+path('M32 13L47 19L44 36L32 49L20 36L17 19Z')+l('M32 14V49M19 26H45',white,3)+c(32,28,5,gold)
const orb=c(32,32,22,silver)+c(32,32,19,glass)+star(24,22,7)+l('M37 47Q47 43 47 35',white)
const dial=c(32,32,23,gold)+c(32,32,19,glass)+radial(12,()=>l('M32 14V17',white,2))
const wings=path('M32 44Q21 49 11 34L18 35Q7 30 8 12Q30 19 32 33Q34 19 56 12Q57 30 46 35L53 34Q43 49 32 44')+l('M14 22L27 34M50 22L37 34M19 30L26 39M45 30L38 39',white)
const med=path('M17 8H47V24L32 34L17 24Z')+l('M23 9V25M41 9V25',gold,3)+c(32,39,16,gold)+c(32,39,12,glass)+star(32,39,10)
const book=rot(-12,box(14,10,36,44,3,white)+box(14,9,36,40,2)+l('M20 10V48M24 17H45M24 41H45',gold,2))
const heart=path('M32 53C-14 19 24 1 32 22C40 1 78 19 32 53Z',glass)+star(20,23)
const staff=rot(40,l('M32 19V58',ink,6)+l('M32 19V58',gold,3)+c(32,17,11,gold)+c(32,17,8,glass)+star(30,14))
const bell=path('M10 43Q16 39 17 28C18 8 46 8 47 28Q48 39 54 43Z',gold)+box(10,42,44,5,2,gold)+c(32,51,4,glass)+c(32,12,4,gold)+star(24,25)
const umbrella=rot(-32,l('M32 7V48Q33 60 43 50',ink,3)+path('M7 30Q32 -9 57 30Q48 25 44 32Q32 26 20 32Q16 26 7 30Z')+l('M20 31Q22 16 32 11Q42 16 44 30',white))
const seal=rot(12,box(18,8,28,48,1,white)+box(21,11,22,42,1,'none','#c13844')+l('M25 17H39L29 32H38L25 46M32 14V49M25 24H39','#bd282f',2.6))
const fist=path('M16 52L11 29L14 16L22 11L37 8L48 13L52 26L47 41L46 54Z')+l('M21 15L22 26M30 12V24M39 12V24M14 27L40 24L50 28M17 44L46 43',ink,2)+path('M49 27L24 27L25 33L37 37L40 44H48Z')+l('M18 18L19 22M26 15V20M35 14V19',white,3)
const ring=c(32,32,18,'none',ink,10)+c(32,32,18,'none',gold,7)+star(19,18,6)
const coil=l('M32 33C44 20 48 46 31 46C7 46 10 11 34 11Q65 14 47 46',ink,8)+l('M32 33C44 20 48 46 31 46C7 46 10 11 34 11Q65 14 47 46',t,5)
const ribbon=path('M9 15Q18 8 32 25Q46 8 55 15V42L40 35L46 54L32 43L18 54L24 35L9 42Z')+c(32,29,7,gold)
batch([
[20,14,rot(18,path('M20 9H44L55 21V43L44 55H20L9 43V21Z',gold)+radial(8,i=>l(i%2?'M25 15H39M25 19H39':'M25 15H30M34 15H39M25 19H39'))+c(32,32,9,glass))],
[21,10,umbrella+at(40,31,.36,ribbon)],[22,0,wings+c(32,32,12,glass)+star(32,32,8)],[23,7,at(20,36,.53,flower(6))+at(42,40,.6,flower(4))+at(33,20,.58,flower(5))],
[24,10,shield+at(32,30,.57,fire)],[25,3,rot(32,gem)+star(40,22,8)],[26,0,ring+at(20,17,.5,flower(5))],[27,4,at(32,37,.84,med)+path('M19 26Q3 14 20 12Q32 3 44 12Q61 14 45 26Z',white)],
[28,1,fire+star(32,25,10)],[29,2,rot(42,path('M28 55V27L18 12L23 10L31 20L32 6H37L36 21L45 11L49 14L36 29V55Z')+path('M28 31L36 34V55H28Z',white))],
[30,2,rot(20,path('M9 15L43 8L53 18L45 55L12 39Z',glass)+l('M10 16L27 25L44 10M27 25L45 54M27 25L13 39',white))],[31,0,path('M10 23L24 35L38 7L39 32L55 24L42 42L52 48L24 53Z')+star(32,38,7)],[32,8,wings+at(32,36,.53,shield)],
[33,7,rot(-32,gem)+star(24,25,8)],[34,10,rot(-43,l('M32 9V58',ink,4)+path('M16 10H48L43 19L49 26L39 39L34 34L40 27L32 19L23 26L28 34L19 39L12 26L19 19Z'))],
[35,13,at(32,32,.75,gem)+star(29,29,9)],[36,2,dial+path('M12 32Q32 13 52 32Q32 51 12 32',white)+c(32,32,8,glass)+c(32,32,3,ink)],[37,4,rot(55,med)],[38,0,med],[39,8,at(32,32,.97,gem)+l('M32 12V52',white,3)],
[40,4,orb+radial(4,()=>path('M28 20L32 6L36 20Z',gold))+star(32,32,9)],[41,4,rot(41,bell)],[42,0,c(32,32,21,gold)+at(32,33,.84,heart)],[43,11,rot(40,fist)+at(36,37,.35,gem)],[44,11,rot(-15,shield)+l('M22 34H42M24 39H40',white,3)],
[45,4,l('M19 16Q1 10 18 34H46Q63 10 45 16',ink,4)+path('M15 11H49Q49 33 35 38V46L47 51V54H17V51L29 46V38Q15 33 15 11',gold)+star(25,21)],[46,4,dial+at(32,32,.54,flower(6))],
[47,14,dial+l('M32 18V33L43 39',ink,4)+c(32,32,3,white)],[48,0,radial(10,()=>path('M26 26L32 7L38 26Z'))+c(32,32,10,white)+star(32,32,7,ink)],
[49,0,box(15,27,17,27,2,gold)+path('M19 27V9L29 15V27Z')+rot(21,box(41,26,13,24,3,gold))],[50,7,l('M14 51C55 36 -6 26 23 13S67 42 36 50',t,7)+star(22,15)+star(36,50)],
[51,14,shield],[52,1,dial+path('M32 16L48 41H16Z',gold)+c(32,33,4,glass)],[53,11,l('M12 12Q18 42 32 36Q46 42 52 12',ink,3)+at(32,40,.6,bell)],[54,9,box(13,9,38,46,1)+l('M18 14H45V32H18ZM18 37H45V50H18ZM31 14V32')+c(44,35,3,gold)],
[55,3,radial(6,()=>path('M32 32L24 17L32 7L38 20Z'))+c(32,32,10,glass)],[56,8,orb+l('M15 38Q24 35 32 39T49 39M21 43H43',white)],[57,5,rot(45,c(32,19,10,'none',ink,7)+l('M32 28V54H43M33 45H41',ink,6)+c(32,19,4,glass))],
[58,6,at(32,28,.88,orb)+path('M12 42Q32 51 52 42L45 54H19Z',gold)],[59,2,book+star(35,29,8)],[60,11,box(11,15,42,39,6)+box(17,30,30,18,3,silver)+l('M21 15V10H43V15M12 23H52',ink,3)+star(32,38,6,ink)],[61,7,shield+at(32,29,.44,gem)],
[62,0,ring+at(32,32,.73,fire)],[63,0,at(32,28,.83,orb)+rot(-16,box(7,31,50,10,5)+c(18,36,2,white)+c(31,36,2,white)+c(44,36,2,white))],[64,9,rot(33,path('M32 55L12 24Q24 2 52 18Z')+l('M18 31L46 23M22 38L40 32M27 44L36 41',gold,3))],
[65,1,coil+c(46,43,7,glass)+c(44,41,2,ink)],[66,2,rot(49,vial(1))+star(21,34)],[67,0,book+l('M34 19V39M26 26H42',gold,4)],[68,12,leaf],[69,2,c(22,26,11,glass)+c(42,19,10,glass)+c(38,41,9,glass)+c(22,49,5,glass)],
[70,3,gem+path('M32 21Q47 42 32 42Q17 42 32 21',white)],[71,2,rot(45,clover(4))],[72,15,shield+c(32,27,6,silver)],[73,7,rot(43,ring+heart)],[74,0,path('M29 56V40L8 34L17 29L9 16L24 22L32 7L40 22L55 16L47 29L56 34L35 40V56Z')+l('M32 17V39M17 24L32 36L47 24',gold)],
[75,11,bowl+l('M14 35Q32 40 50 35',gold,4)],[76,9,rot(42,sword)],[77,14,robe+at(32,36,.4,ribbon)],[78,0,seal],[79,7,at(26,25,.77,orb)+at(43,44,.5,orb)],[80,4,path('M18 39V10L49 19V47Q38 58 33 49Q31 41 43 41V27L24 21V41Q9 55 8 42Q8 36 18 39Z',gold)],
[81,6,shield+star(32,25,11)],[82,8,path('M32 7Q73 53 32 55Q-9 53 32 7Z',glass)+star(27,31,8)],[83,15,dial+path('M37 15A17 17 0 1 0 49 37Q27 42 37 15',gold)+star(40,24)],
[84,11,box(8,24,20,16,5,silver)+box(36,24,20,16,5,silver)+l('M28 29H36M9 25L16 15M55 25L48 15',ink,3)],[85,3,wings+at(32,40,.52,rot(180,wings))+l('M32 24V48',ink,4)],[86,12,l('M32 55V20M16 25L32 38L47 24',ink,5)+[16,32,48].map(x=>c(x,x===32?16:26,9,gold)).join('')],
[87,13,dial+at(32,32,.77,coil)],[88,6,rot(32,c(32,21,11,glass)+c(32,40,16,glass)+box(25,7,14,6,2,gold)+l('M23 27H41',gold,4))],[89,4,box(10,15,44,38,4,gold)+l('M11 29H53M21 15V53M43 15V53')+box(27,25,10,12,2)],
[90,0,box(10,32,44,20,4)+rot(-15,box(15,12,39,20,3,silver))+star(31,30,10)],[91,13,path('M32 9C14 9 1 55 32 55C63 55 50 9 32 9',glass)+path('M11 39L24 46L33 37L41 46L53 37L48 55H16Z',silver)],[92,9,rot(45,gem)+star(32,32,11,ink)],
[93,6,rot(45,path('M12 12H52L32 55Z')+path('M12 12L32 32L52 12Z','#fc6236')+star(32,25,7))],[94,0,rot(-28,med)+at(34,38,.5,fire)],[95,14,path('M15 12H49Q48 26 36 32Q48 38 49 52H15Q16 38 28 32Q16 26 15 12',silver)+path('M21 21H43L32 31ZM20 50L32 40L44 50Z',gold)+l('M13 10H51M13 54H51',ink,4)],
[96,5,rot(32,box(20,8,24,48,4)+box(23,12,18,30,1,silver)+c(32,49,3,gold))],[97,7,gem],[98,2,orb+rot(39,box(25,12,14,40,6,white))],[99,0,rot(26,med)],[100,8,flower(5)+star(32,32,11)],
[101,9,rot(28,box(25,9,14,46,2)+l('M26 16H38M26 44H38',gold,3))],[102,9,ring+at(24,43,.34,seal)+at(42,43,.34,seal)],[103,7,dial+radial(6,()=>c(32,18,4,white))+c(32,32,8,gold)]])

const branch=rot(42,l('M32 58V10M32 29L18 20V14M32 37L46 25V18',ink,5)+l('M32 58V10M32 29L18 20V14M32 37L46 25V18',t,2))
const scroll=rot(17,box(16,9,32,46,3)+box(14,10,8,45,3,gold)+l('M28 16V43M34 18V37M40 16V46',white,2))
const claw=rot(-35,[-1,0,1].map(i=>at(32+i*11,29+3*Math.abs(i),.78,path('M25 41L26 24Q27 12 41 6Q34 21 37 39Z'))).join('')+box(14,34,36,16,5)+c(32,42,5,gold))
const lance=rot(44,l('M32 22V60',ink,4)+path('M32 4L41 25L32 32L23 25Z')+l('M32 9V25',white))
const camera=box(18,14,21,10,3)+box(8,19,48,32,4)+c(36,35,13,silver)+c(36,35,9,glass)+box(12,23,8,5,1,white)+star(33,32)
const spool=rot(35,box(19,14,26,33,3)+box(14,10,36,6,2,gold)+box(14,47,36,6,2,gold)+l('M20 22L44 18M20 29L44 23M20 36L44 31M20 43L44 37',white))
const bow=rot(42,l('M11 16L32 51L53 16',ink)+l('M10 16Q21 33 32 28Q43 33 54 16',ink,6)+l('M10 16Q21 33 32 28Q43 33 54 16',t,3)+l('M32 12V55',ink,3)+path('M32 6L39 18H25Z'))
const ray=rot(-44,path('M22 9H42L45 34L37 43H27L19 34Z')+box(20,8,24,7,2,silver)+l('M25 20V31M32 20V31M39 20V31',white)+box(27,42,10,13,2)+c(32,39,6,glass))
const comet=rot(-40,path('M19 11H47L51 35H37L32 52H18L23 34H14V21Z')+l('M17 23H44M23 30H39',silver,3)+c(29,32,5,glass))
const drill=rot(-44,path('M32 5L50 40H14Z')+l('M24 22L37 17M20 31L41 23M17 39L45 29',white,2)+box(13,39,38,8,2,silver)+box(24,47,16,7,1))
const cross=a=>rot(45,a)+rot(-45,a)
const fan=radial(4,()=>path('M32 8L37 26L32 32L27 26Z'))+c(32,32,5,gold)
const pair=(i,a,b,art,extra=star(48,15,7)+star(17,44,4))=>{icon(i,a,art,1);icon(i+1,b,art+extra,1)}
pair(110,6,0,spool,l('M11 27Q48 51 54 23','#ed3139',3))
pair(113,0,13,claw)
pair(116,7,13,at(27,34,.87,shield)+rot(43,sword))
pair(118,9,6,branch,c(23,14,4,glass)+c(47,20,4,glass))
pair(121,10,13,scroll)
pair(124,11,3,cross(sword))
pair(126,8,7,lance,at(43,20,.4,fan))
pair(128,9,5,ray)
pair(131,8,6,at(24,33,.86,seal)+at(41,32,.86,seal),star(45,18,6))
pair(133,0,11,ray,c(23,22,5,'#df2932'))
pair(135,9,3,comet)
pair(137,1,0,ring,c(32,13,7,glass))
pair(139,14,0,rot(38,fist),at(25,42,.4,fire))
pair(142,11,3,at(22,31,.7,comet)+at(40,35,.7,comet))
pair(144,11,6,rot(45,fan),fan)
pair(146,2,6,staff,at(43,20,.44,flower(5)))
pair(148,10,0,rot(-44,path('M20 42V19L32 5L44 19V42Z')+l('M32 10V40M22 20L32 27L42 20',white)+box(16,40,32,5,2,gold)+box(28,45,8,12,1)))
pair(151,3,6,at(30,30,.86,rot(45,sword)))
pair(153,6,0,rot(-43,sword))
pair(155,9,5,camera,c(36,36,4,'#f54237'))
pair(157,9,6,rot(45,sword),l('M20 44L47 17','#a648e8',3))
pair(159,11,15,drill)
pair(161,11,3,bow)
pair(163,0,11,umbrella,at(27,20,.37,flower(4)))
pair(165,3,2,rot(43,sword)+at(30,34,.45,fan))
batch([[112,6,rot(45,sword)+star(41,21,10)+star(27,30,6)],[115,11,ray+star(30,34,8)],[120,9,branch+c(29,15,4,'#90e276')+c(48,17,5,'#ff6272')+c(52,32,4,'#60caff')],[123,6,rot(45,gem)],[130,12,ray+l('M26 14L35 30','#619329',4)],[141,1,rot(38,fist)+at(32,32,.54,fire)],[150,10,path('M10 48V31L17 16H47L54 31V48Z')+path('M16 30L21 20H43L48 30Z',silver)+box(13,46,9,6,1,ink)+box(42,46,9,6,1,ink)+c(18,38,4,gold)+c(46,38,4,gold)+box(25,38,14,5,1,ink)],[167,7,coil+star(45,20,7)]],1)
if(result.size!==files.length)throw Error(files.map((v,i)=>result.has(i)?'':i+v).filter(Boolean).join(','))
console.log(result.size,new Set(result.values()).size)

// Drops with no source miniature. Kept separate from the HD pack's 187 entries.
const loot=[
 ['幻想花',6,at(40,42,.64,leaf)+rot(29,l('M30 55Q38 40 30 25','#367445',3))+at(28,27,.86,flower(7,7))+at(28,27,.5,radial(5,()=>path('M32 34Q15 15 32 8Q49 15 32 34','#f8bcff','#863aa5'))+c(32,32,9,gold))+star(46,12,6)+star(13,42)],
 ['彩虹石',8,rot(-24,path('M7 34Q7 13 32 11Q55 10 56 31Q57 50 34 53Q9 53 7 34Z',glass)+['#ed5685','#ffad49','#fff39b','#63edb6','#6fdcff','#a37df9'].map((color,i)=>l('M10 '+(26+i*3.3)+'Q25 '+(38+i*3.3)+' 38 '+(23+i*3.3)+'T53 '+(23+i*3.3),color,3.6)).join('')+l('M15 22Q20 15 34 16',white,2.8))+star(43,18,8)+star(23,40,4)],
 ['温热的内裤',7,path('M7 17Q32 24 57 17L54 28Q42 29 37 47H27Q22 29 10 28Z')+l('M9 22Q32 29 55 22M13 26Q25 30 29 44M51 26Q39 30 35 44',white,2)+path('M32 24Q17 13 23 29L32 25Q47 34 41 19Z','#fff0ed')+c(32,24,2,gold)],
 ['看似无用的魔兽骨头',10,rot(43,path('M25 19C6 18 17 1 32 11C47 1 58 18 39 19V45C58 46 47 63 32 53C17 63 6 46 25 45Z')+l('M28 20V44M21 13L25 12',white,2)+l('M38 28L32 31L36 34',ink,1.4))],
 ['原始黑曜石',15,path('M10 46L15 21L34 7L48 16L55 43L35 55Z')+path('M15 21L32 24L35 55L10 46Z','#292240')+l('M15 21L34 8L32 24L48 16M32 24L55 43',silver,1.5)+star(30,20)],
 ['五彩石',6,gem+['#ef5859','#ffce46','#7dd762','#57d8ef','#b384fa'].map((v,j)=>rot(j*72,path('M32 32L23 19L41 19Z',v,white,.7))).join('')+star(32,32)],
 ['以太凝霜',3,bowl+path('M10 31Q12 26 22 25Q17 22 31 18Q38 16 34 10Q47 15 43 22Q55 24 52 31Q32 43 10 31',silver)+l('M19 31L42 24',white,2)+star(18,16)],
 ['宝石铃兰',2,at(23,39,.65,leaf)+l('M21 55Q19 6 38 10Q46 11 48 22M22 29Q31 14 36 28',ink,3)+at(46,24,.49,bell)+at(34,35,.5,bell)+star(42,14)],
 ['冰结晶',3,radial(6,()=>path('M32 32L26 19L32 7L38 19Z',glass)+l('M32 29V12',white,1.4))+c(32,32,7,silver)+star(31,31)],
 ['谜之魂体',6,path('M15 47Q7 30 26 23Q40 17 35 7Q55 16 45 31L54 25Q55 56 30 55Q20 55 15 47Z',glass)+c(30,38,10,'#ddd1ff',white)+star(30,38,7)+star(15,18)]
]
// Menu-only emblems use the same enamel palette and transparent margins.
const aim=c(32,32,21,glass)+c(32,32,13,white)+c(32,32,7,t)+l('M32 32L52 12',ink,4)+path('M42 22L43 13L53 6L52 13L59 12L51 21Z',gold)
const mana=path('M32 6C29 20 12 30 14 41A18 17 0 0 0 50 41C52 30 35 20 32 6Z',glass)+l('M21 36Q18 47 31 51',white,3)+star(36,30,9)
const tome=book+rot(-12,path('M35 18L38 25L45 26L40 31L42 38L35 34L28 38L30 31L25 26L32 25Z',gold)+path('M37 46V57L42 53L46 57V46Z','#dc3952'))
for(const [name,h,art,base] of [
 ['英雄之书',15,tome,1],['体质',2,shield,3],['力量',0,rot(42,sword),0],
 ['灵巧',1,aim,1],['速度',3,at(32,31,.82,boot)+at(21,32,.55,wings),2],
 ['魔力',6,orb+star(32,33,15),0],['体力',0,heart+l('M13 32H24L28 24L34 40L38 32H51',white,2.5),0],['灵力',8,mana,2]
])icon(files.push('i界面-'+name+'.png')-1,h,art,base)
const lootIcons={}
for(const [name,h,art] of loot){
 const id=files.push('i掉落-'+name+'.png')-1
 icon(id,h,art,4)
 lootIcons[name]=files[id]
}
if(products){
 fs.writeFileSync('art/ink/products.json',JSON.stringify(Object.fromEntries([...result].map(([i,svg])=>[files[i],svg]))))
 process.exit(0)
}
fs.writeFileSync('art/ink/loot.json',JSON.stringify(lootIcons,null,2))
// Rejected sprite style. Drafts stay outside the game asset path.
if(!process.argv.includes("--drafts"))process.exit(0)
fs.mkdirSync("tools/drafts",{recursive:true})
// Battle cutouts have no frames. Keep the native aspect and a transparent gutter.
const foeNames=require('./foe_names.json'), sizes=require('../hd_ch1/index.json')
const cuts={}
function foe(i,h,a,width=64,height=64){
 cuts[i]=a
 const name=foeNames[i], [,w,y]=sizes[name]
 const s=Math.ceil(460/Math.max(w,y))
 const svg='<svg width="'+w*s+'" height="'+y*s+'" viewBox="0 0 '+width+' '+height+'" xmlns="http://www.w3.org/2000/svg" stroke-linejoin="round" stroke-linecap="round">'+paint(2,h)+a+'</svg>'
 fs.writeFileSync('tools/drafts/'+name.slice(0,-4)+'.svg',svg)
}
const flip=a=>g('translate(64 0) scale(-1 1)',a)
const both=a=>a+flip(a)
const eye=(x,y,color=ink,r=3)=>c(x,y,r,color,ink,1)+c(x-r*.24,y-r*.4,r*.36,white,'none')
const fin=path('M30 34Q12 40 2 31Q7 19 4 8Q21 11 30 34Z',silver)+l('M28 33L7 12M27 33L5 25M24 34L7 32','#6487a5',1)
const insect=(queen)=>g('rotate(-32 32 32)',path('M8 39L1 41L8 44Q20 57 36 43L30 30Q13 25 8 39',glass)+l('M12 34Q19 39 16 47M22 31Q30 36 25 48',ink,4)+l('M31 41L25 52L20 53M38 41L33 54L39 56M44 38L43 47L49 46',ink,2.6)+c(35,34,10,ink)+at(36,28,.78,fin)+at(42,28,.77,flip(fin))+l('M46 26Q39 15 44 13M52 25Q56 14 60 22')+c(47,33,11,glass)+eye(51,32,queen?'#c82059':'#4d2136',5)+(queen?path('M40 23L36 14L43 17L47 9L50 17L56 14L53 24Z',gold):''))
foe(6,1,insect(false));foe(14,3,insect(true))
foe(2,8,path('M3 50C4 39 15 44 17 23C20 -1 43 2 45 20C48 44 57 31 61 46Q62 57 51 54Q47 63 35 56Q23 65 19 55Q10 61 3 50Z',glass)+l('M11 50Q21 48 24 37M34 49Q40 51 45 43M24 22Q26 10 34 12',white,3)+eye(33,26)+eye(42,24)+star(21,33))
foe(5,10,path('M4 49Q12 44 13 25Q16 3 33 4Q52 4 54 21Q53 40 61 49L51 45L49 56L41 51L34 61L28 54L21 58L17 49Z',silver)+eye(40,23,'#c37600')+eye(49,23,'#c37600')+star(20,18,6))
const batWing=path('M29 36Q20 7 3 12Q7 31 2 51Q14 37 18 47Q19 34 29 43Z')+l('M5 15L18 44M5 15L7 43','#38305a',2)
foe(15,15,both(batWing)+c(32,37,16,glass)+both(path('M19 33L16 18L28 28Z')+eye(25,35,'#d38a34',4)+path('M26 43L28 49L30 43',white,ink,1)))
foe(11,13,both(batWing)+c(32,32,23,glass)+c(35,31,15,white)+eye(38,31,'#65133a',11)+c(39,32,6,ink)+star(34,26))
foe(12,10,path('M9 45L2 40L7 34L3 27L10 24L9 16L16 15L19 8L26 10L31 3L36 8L46 6L46 13L55 14L53 22L61 28L57 34L61 43L54 46L53 55L44 54L34 61L27 56L17 58L16 53L7 52Z',glass)+eye(31,23,white,7)+eye(48,21,white,6)+c(33,24,2,ink)+c(50,22,2,ink)+path('M33 33Q49 27 48 36L43 49H32Z','#772435')+l('M34 45L41 43','#ffadb5',3))
foe(13,7,path('M18 53L25 24H40L47 54Q34 63 18 53',white)+both(c(17,50,8,glass)+c(22,54,5,white))+eye(34,36)+eye(41,35)+path('M3 24Q29 -16 61 22Q42 37 3 24Z',glass)+c(18,18,4,white)+c(34,10,4,white)+c(48,20,5,white)+path('M29 43L49 36L53 45L35 50Z','#cf3444'))
foe(17,5,rot(-45,path('M27 41V11L32 3L37 11V41Z')+l('M32 9V39',silver,2)+path('M15 37L32 41L49 37L44 45H20Z',ink)+box(29,44,6,14,2,ink)+c(32,41,4,glass)+c(32,58,3,gold)))
foe(10,9,box(4,32,32,26,2)+path('M4 32V18Q20 -9 36 18V32Z',gold)+l('M5 27Q20 16 35 27M5 19Q20 8 35 19M10 37V57M30 37V57M5 48H35',ink,2)+box(4,30,32,6,1,gold)+box(16,29,8,11,2,gold)+c(20,34,1,ink),40)
foe(18,0,path('M21 32L3 15L8 33L3 50Z',silver)+path('M22 21L24 5L31 12L38 4L42 20M24 47L37 61L41 46',gold)+path('M12 34Q27 6 51 19Q65 38 49 48Q27 58 12 34Z',glass)+path('M33 34L14 26L16 44Z',white)+eye(46,26,white,7)+eye(47,26,ink,2)+c(56,38,5,gold)+l('M55 38Q47 39 45 54',gold,2))
foe(3,14,path('M11 36L3 46L20 47L27 36L37 48L53 46L45 33Q49 4 19 19Z',ink)+path('M2 37L7 19L22 10L44 13L56 30L40 29L33 39L18 32Z',glass)+l('M7 33L15 20L23 12M16 30L27 18L40 15M28 33L41 19',gold,3)+path('M38 17L39 6L47 15L56 10L54 22L62 36L52 40L41 30Z')+eye(51,25,'#d34619'),64,52)
for(const i of [0,8]){
 const fang=i===8?'#e04147':'#4cd4ff'
 foe(i,i===8?5:3,path('M38 31Q53 18 46 3Q59 10 61 22Q51 20 48 35Z')+path('M21 31Q38 6 32 16L27 25L43 19L40 28L49 24Q56 32 55 43L62 52L60 58L48 49L39 36Q28 42 16 36L3 43L10 34L2 36Z',glass)+path('M36 29Q10 18 3 51Q19 39 21 49Q28 34 36 29Z')+l('M7 46L25 30L20 45M43 29L50 34',i===8?'#b6a9c2':white,1)+path('M32 37L26 48L18 50L25 41M40 37L41 47L37 52L35 42Z')+eye(53,43,fang,2)+l('M49 47L59 55',white,1))
}

function chibi(i,h,hair,coat,trim,head){
 const skin='#ffe0c3'
 const sprite=both(box(22,70,8,13,3,white)+path('M22 80Q32 78 34 86H21Z',ink))+
 path('M21 43L40 41L46 71Q29 79 15 71Z',coat)+
 path('M20 43L39 43L41 56L20 57Z',coat)+path('M21 43L39 43L36 50Z',white)+
 box(19,54,22,5,1,trim)+l('M18 68L42 68',trim,2)+
 c(24,61,4,skin)+path('M21 43Q12 46 19 60L30 58L28 47Z',coat)+l('M19 55L28 53',trim,3)+
 path('M11 30C5 -2 53 -2 51 24L45 41L17 45Z',hair)+
 path('M21 20H49Q53 48 34 44Q20 43 21 20',skin)+
 g('translate(0 -1)',eye(35,33,trim,3.9)+eye(46,32,trim,3.4))+
 l('M31 28L38 29M44 28L48 27M40 40H43',ink,1.3)+
 path('M10 31Q5 5 30 5Q51 5 53 28L43 19L41 26L34 19L28 29L25 22L21 42L13 38Z',hair)+
 l('M16 18L19 13M22 15L25 11M30 13L32 10',white,2)+head
 foe(i,h,g('translate(-6 -1) scale(1.18 1.04)',sprite),64,90)
}
for(const i of [1,9])chibi(i,i===1?9:8,t,white,i===1?'#8f4333':'#31487d',l('M16 53L10 82',ink,4)+l('M16 53L10 82',gold,2)+box(9,50,14,4,1,gold))
chibi(4,11,silver,'#246456','#2e2542',at(17,11,.46,ribbon)+l('M4 23L16 72',ink,5)+l('M4 23L16 72',white,2))
chibi(7,7,t,'#397fd3','#b22f69',path('M12 31Q17 43 10 53Q23 51 24 28Z')+path('M6 20Q8 2 28 5Q46 -1 54 17L46 15L38 19L29 15L17 21Z','#cde8ff')+path('M26 15L37 3L47 15Z',white)+l('M42 51Q35 58 48 81M23 64L20 71',white,3)+at(24,51,.26,ribbon))
chibi(16,10,silver,'#923653','#464192',at(32,48,.32,ribbon)+c(22,18,4,gold))
chibi(19,5,t,'#312b39','#a53856',path('M7 28L15 4L38 2L56 13L50 26L38 18L26 29L20 44L9 40Z')+path('M23 33L50 36L44 45L20 42Z',ink)+l('M26 40L39 42','#6a5774',1))

const sheets=[]
function sheet(key,h,draw){
 const name='c'+key+'.png', [,w,y]=sizes[name], fw=w/4, fh=y/4, scale=w>1024?2:4
 let body=''
 for(let r=0;r<4;r++)for(let j=0;j<4;j++){
  const sprite=draw(r,j,fw,fh)
  body+=g('translate('+(fw*j)+' '+(fh*r)+')',sprite)
 }
 fs.writeFileSync('tools/drafts/'+name.slice(0,-4)+'.svg','<svg width="'+w*scale+'" height="'+y*scale+'" viewBox="0 0 '+w+' '+y+'" xmlns="http://www.w3.org/2000/svg" stroke-linejoin="round" stroke-linecap="round">'+paint(2,h)+body+'</svg>')
 sheets.push(name)
}
const place=(x,y,scale,b)=>g('translate('+x+' '+y+') scale('+scale+')',b)
const ln=(d,s=ink,w=.75)=>l(d,s,w)
const rect=(x,y,w,h,f,r=0)=>box(x,y,w,h,r,f,ink,.8)
const wood='#af6333',grain='#693519',pine='#ffd491'
function boards(x,y,w,h,n=4,b=t){
 let a=rect(x,y,w,h,b)
 for(let k=0;k<n;k++){
  const v=y+k*h/n
  a+=ln('M'+x+' '+v+'h'+w,grain)+ln('M'+(x+1)+' '+(v+1)+'h'+(w-2),pine,.45)+ln('M'+(x+w*.18+k%2*3)+' '+(v+2.5)+'h'+w*.35,grain,.35)
 }
 return a
}
for(let k=0;k<3;k++)sheet(['174-Chest01','175-Chest02','176-Chest03'][k],14,(r,j)=>{
 const metal=[gold,silver,gold,gold][j],body=[wood,'#935124','#b81630','#2549b6'][j]
 const x=j?2:4,w=32-2*x,top=32
 let base=rect(x,top,w,13,body,1)+rect(x,32,w,3,metal)+rect(x,40,w,2,metal)+rect(x,32,3,14,metal)+rect(29-x,32,3,14,metal)
 if(j>=2)base+=ln('M7 37L15 42L25 37',gold,1.3)
 const lid=k?(j?path('M4 31V22C4 10 28 10 28 22V31Z',body,ink,1)+ln('M5 30V23C6 12 26 12 27 23V30',metal,2.5)+ln('M9 27Q16 19 23 27',gold):boards(5,18,22,14,4)):boards(x,19,w,14,4,body)+rect(x,18,3,15,metal)+rect(29-x,18,3,15,metal)
 const hinge=k===0?(r===3?'':g('translate(0 '+(r*4.5)+') scale(1 '+(1-r*.22)+')',lid)):g('translate('+(k===1?1:31)+' 31) skewY('+((k===1?1:-1)*r*12)+') scale('+(1-r*.265)+' 1) translate('+(k===1?-1:-31)+' -31)',lid)
 return base+(r?rect(x+2,k?31:32-3*r,w-4,k?5:4+r*3,ink):'')+hinge+rect(13,r?36:33,6,5,metal,1)+c(16,r?38:35,1,ink,'none')
})
sheet('179-Switch02',11,(r,j)=>{
 const a=[-43,0,43,0][r]
 if(j===3)return rect(13,1,6,30,wood,2)+g('rotate('+r*45+' 16 11)',rect(16,9,14,4,t,2))+c(16,11,3,gold)
 if(j===2)return rect(7,6,18,19,silver)+rect(10,9,3,13,ink)+rect(19,9,3,13,ink)+rect(8,9+r*3,16,3,'#b5253e')
 return rect(5,18,22,13,j?wood:silver,3)+g('rotate('+a+' 16 23)',rect(15,11,2,12,ink)+c(16,11,2.4,'#f42342',ink,.7))+ln('M9 29Q15 21 24 24',ink,2)
})
for(let n of ['274-Door05','隙间门'])sheet(n,9,(r,j)=>{
 const a=[1,.8,.43,.09][r], end=2+28*a
 const panel=rect(2,11,28,52,t)+ln('M9 12V62M16 12V62M23 12V62',grain)+rect(3,11,26,3,wood)+rect(3,59,26,3,wood)+(j===2?c(16,27,8,'none',gold,2)+ln('M16 19V35M8 27H24',gold,2):'')+(j===3?c(18,42,5,'none',gold,2)+c(18,37,2,gold):c(25,39,1.5,gold))
 return (j<2?rect(1,11,30,52,'#160f17'):'')+g('translate(2 63) skewY('+(-r*10)+') scale('+a+' 1) translate(-2 -63)',panel)+ln('M'+end+' '+(11-a*r*5)+'v51',pine,1)
})
sheet('186-Bulletin01',14,(r,j)=>{
 const sign=rect(13,12,6,35,t)
 if(r===0&&j>1)return ''
 if(r===0||r===1&&j===0)return rect(5,7,4,40,t)+rect(24,7,4,40,t)+boards(1,12,30,27,6)+(j?rect(4,15,11,19,white)+rect(17,16,10,13,white)+ln('M6 19H13M6 23H11M19 20H25M19 24H24'):'')
 if(r===1)return sign+boards(j===1?2:11,12,j===1?28:10,18)
 if(r===2)return sign+[boards(1,11,30,21),boards(1,16,30,10),g('rotate(28 16 18)',boards(2,14,28,8)),rect(14,7,4,39,t)][j]
 return sign+[boards(2,14,28,7)+boards(2,25,28,7),path('M9 29V13Q16 6 23 13V29Z','#b73732'),rect(5,17,22,6,silver),at(16,16,.45,flower(7))][j]
})
sheet('鱼',8,(r,j)=>g('rotate('+[0,90,-90,180][r]+' 16 22)',g('rotate('+[-18,0,18,0][j]+' 16 20)',path('M16 20L12 15L16 16L20 15Z',silver,ink,.7))+path('M16 30Q9 25 16 18Q23 25 16 30',glass,ink,.7)+c(17,27,.8,ink,'none')+ln('M14 25L16 22',white)))
sheet('相机拍摄点',11,(r,j)=>r?'':at(16,16,.48,camera))
sheet('恢复装置',8,(r,j)=>c(16,16,14,gold,ink,1)+c(16,16,10,ink,gold,1)+c(16,16,7,[ink,'#47daf6','#7055ff','#ed6bee'][r],silver,1)+star(13+j,12,[2,4,6,4][j]))
sheet('185-Light02',1,(r,j)=>{
 const h=[0,3,1,5][j]
 if(!r)return Array.from({length:16},(_,v)=>'<g opacity="'+(.04+v*.009)+'">'+c(16,47,15.8-v,'#fff68a','none')+'</g>').join('')+c(16,47,2+j*.25,white,'none')
 const flame=path('M7 50Q3 42 11 34L12 40Q18 36 17 '+(26-h)+'Q32 46 23 51Q16 57 7 50Z',t,'#ce3920',1)+path('M11 48L17 37L20 49Z',white,'none')
 return r===3?place(5,25,.67,flame):rect(14,47,4,16,ink)+path('M5 44Q16 50 27 44Q16 68 5 44',silver)+place(2,r===2?12:0,r===2?.65:.88,flame)
})


const pose=(r,body)=>r===1?g('translate(32 0) scale(-1 1)',body):body
const drift=[0,-1,0,1]
sheet('史莱姆',8,(r,j)=>{
 const dy=[0,4,8,5][j],x=r===1?-4:r===2?4:0
 return place(0,dy,.75,path('M6 49Q12 40 16 22Q24 -5 45 9Q52 18 53 39Q54 45 61 48Q60 57 50 54Q46 63 37 55Q27 63 22 55Q8 60 6 49Z',glass)+l('M22 21Q24 12 35 12M18 40Q19 48 11 49M37 44Q42 54 48 50',white,3)+(r===3?'':eye(26+x*3,24)+eye(37+x*3,24))).replace('scale(0.75)','scale(.75 '+(.75-dy/64)+')')
})
sheet('小幽灵',10,(r,j)=>pose(r,at(16,26+drift[j],.49,path('M4 49Q12 44 13 25Q16 3 33 4Q52 4 54 21Q53 40 61 49L51 45L49 56L41 51L34 61L28 54L21 58L17 49Z',silver)+(r===3?'':eye(r?43:25,23,'#d9830c')+eye(r?50:39,23,'#d9830c'))+star(20,18,6))))
sheet('毛玉',10,(r,j)=>pose(r,at(16,29+drift[j]*3,.52,rot(drift[j]*13,r===3?c(32,32,28,glass):r?cuts[12]:g('translate(-3 0)',cuts[12])))))
for(let q=0;q<2;q++)sheet(q?'蜂后':'小蜜蜂',q?3:1,(r,j)=>{
 const y=(q?17:23)+drift[j]*2
 const wing=g('translate(0 28) scale(1 '+[.8,.32,1,.32][j]+') translate(0 -28)',both(fin))
 return pose(r,at(16,y,.49,rot(r===1||r===2?44:0,wing+path('M32 58Q7 31 32 21Q57 31 32 58',glass)+l('M20 35Q32 40 44 35M23 44Q32 48 41 44',ink,4)+c(32,23,13,glass)+(r===3?'':eye(27,22)+eye(38,22))+(q?path('M21 14L17 6L29 10L32 3L37 10L47 6L43 15Z',gold):''))))
})
sheet('蝙蝠',15,(r,j)=>pose(r,at(16,20+drift[j],.51,rot(r===1||r===2?24:0,both(rot([-23,4,30,6][j],batWing))+c(32,34,13,glass)+both(path('M21 30L18 16L30 26Z')+(r===3?'':eye(26,32,'#edac3a')))))))
sheet('暗影之眼',13,(r,j)=>pose(r,at(r===1||r===2?28:32,22+drift[j]*3,.84,both(rot([-20,12,24,0][j],batWing))+c(32,32,21,glass)+(r<3?eye(r?43:32,32,white,10)+eye(r?45:32,32,ink,5):c(32,32,12,ink)))))
sheet('魔剑',5,(r,j)=>at(16,22+drift[j],.48,rot([0,42,85,90][r]+(r===1||r===2?j*8:0),cuts[17])))
sheet('拟态魔',4,(r,j)=>pose(r,place(6,5,.56,cuts[10])+(r===0?rect(6,17,20,11,ink)+[0,1,2,3,4].map(k=>g('translate('+k*4+' 0)',path('M6 17L8 22L10 17M6 28L8 23L10 28',white,ink,.55))).join(''):'')))
sheet('蘑菇',7,(r,j)=>pose(r,at(16,26+drift[j],.53,r===3?path('M18 53L25 24H40L47 54Q34 63 18 53',white)+path('M3 24Q29 -16 61 22Q42 37 3 24Z',glass):rot(5*drift[j],cuts[13]))))
sheet('坚甲兽',14,(r,j)=>pose(r,g('translate(0 '+(drift[j]+1)+')',r===0||r===3?place(9,2,.56,path('M8 56L12 19Q32 0 52 19L56 56H40L32 42L24 56Z',glass)+(r===0?c(32,29,14,t)+eye(25,28)+eye(39,28):l('M32 17V45',gold,4))):place(3,1,.72,cuts[3]))))
for(const i of [0,8])sheet(i===0?'冰霜巨龙':'影牙巨龙',i===0?3:5,(r,j)=>g('translate(48 '+(49+drift[j]*2)+') scale('+(r===1?-1.13:1.13)+' 1.15) rotate('+([32,0,0,-58][r]+drift[j]*5)+') translate(-32 -32)',cuts[i]))
sheet('165-Small07',10,(r,j)=>at(16,16,.45,rot(r===1?-40:r===2?40:0,both(rot(drift[j]*29,fin))+c(32,32,7,silver))))

// Each four-row walking sheet uses down, left, right, back. Outfit details remain
// attached to the torso as the legs alternate and the head bobs.
const walk=[
 ['妹红',8,'#eee8ff','#f5a040','#f9eee0','#b72137','bow tail shorts'],
 ['妹红-幻想乡',8,'#f5f1ff','#fff9ee','#cd2335','#c91d35','bow tail trousers'],
 ['辉夜',15,'#272333','#fff9ee','#2b2536','#bb2339','long tie sword shorts'],
 ['辉夜-幻想乡（2）',15,'#272333','#f9b3c4','#813039','#af2041','long bell gown'],
 ['妖梦',11,'#dbdeec','#315c43','#42654b','#3f3151','darkbow sword'],
 ['幽幽子',7,'#f388b7','#448ce5','#2572d3','#ad294c','cap gown'],
 ['八云紫',4,'#fec368','#fff4eb','#602c82','#992349','cap long gown'],
 ['剑道馆弟子1',9,'#a95627',white,'#e9e1db','#7a3622','tail dojo'],
 ['剑道馆弟子2',7,'#f354a9',white,'#e9e1db','#974372','bun dojo'],
 ['剑道馆弟子3',9,'#6e342c',white,'#e9e1db','#ae283b','bun dojo'],
 ['剑道馆弟子鞘子',7,'#ef52ba',white,'#e9e1db','#97204b','long dojo'],
 ['拟态门徒',8,'#1545a7','#b4b5db','#949bba','#1764a0','tail dojo'],
 ['室江镇村长',11,'#e9e7de','#38404b','#cfc2b3','#814235','beard cape trousers'],
 ['日系-妹抖',2,'#62ac4d','#4047a7','#3b55a2','#853552','maid gown'],
 ['日系-鞘子',7,'#ef6abb','#4047a7','#3b55a2','#853552','maid long gown'],
 ['日系-御姐',0,'#cd3526','#ffb973','#aa2532','#bc3544','tie gown'],
 ['日系-路人丁',9,'#573424','#eeab39','#79372a','#be4532','band shorts'],
 ['日系-路人乙',5,'#343041','#c68268','#4863a3','#5445a6','shorts'],
 ['日系-路人甲',9,'#4e3428','#ae7c58','#4863a3','#69452e','hat shorts'],
 ['日系-路人丙',11,'#55556a','#836244','#5770b2','#6152ae','shorts'],
 ['通用-正太',14,'#ab653e','#57cdec','#328c93','#356687','shorts'],
 ['朱鹭子',11,'#f3f1ff','#8e6ca4','#472366','#7044ae','wings tie'],
 ['芙兰朵露',4,'#efbf43','#ba2432','#c53530','#982337','cap wings'],
 ['蕾米莉亚',8,'#7792ce','#ffdee0','#fecdd9','#ca3043','cap wings gown'],
 ['贵族-LOLI3',10,'#f0d6ae','#372e43','#5b516d','#34764b','tie tail'],
 ['香霖子',11,'#d3d0e2','#624d92','#63465f','#bd3b25','tail shorts'],
 ['黑衣人1',5,'#242431','#292333','#302d34','#8f4683','hood cape'],
 ['黑衣人2',5,'#242431','#292333','#302d34','#9f282c','hood cape'],
 ['H',11,'#99949b','#272331','#251d1e','#72332b','maid gown'],
 ['怪物-森罗巫女',14,'#c89353','#47315a','#2e2932','#72459b','darkbow long tie']
]
function doll(config,r,j){
 const [key,h,hair,top,bottom,accent,tags]=config
 const has=s=>tags.split(' ').includes(s),side=r===1||r===2,back=r===3,pace=drift[j],bob=pace?-.85:0
 const x=side?19:16,skin='#ffe0c6',contrast='#52364a',line='#281d30'
 const lr=(a)=>a+g('translate(32 0) scale(-1 1)',a)
 const pupil=(x,y)=>c(x,y,1.95,line,'none')+c(x,y+.5,1.44,accent,'none')+c(x-.6,y-.85,.68,white,'none')+ln('M'+(x-2)+' '+(y-1.7)+'q2 -1 3.7 0',line,.85)
 const fringe=path('M6 15Q4 2 16 3Q27 3 26 15L23 13L22 8L21 13L17 13L16 8L15 13L11 13L10 10L9 18Z',hair,line,.8)
 const backhair=path('M6 14Q4 3 16 3Q29 3 26 16L25 23L22 22L20 24L17 23L13 24L10 22L7 23Z',hair,line,.85)
 const long=has('long')||has('tail')
 const cascade=path('M6 12Q13 4 25 11L26 32L28 39L22 38L19 40L16 38L12 40L5 38L6 32Z',hair,line,1)+ln('M8 17L8 35M12 19L11 38M23 19L24 36',contrast,.55)
 const flow=has('long')?g('translate('+(side?-3:0)+' 0)',cascade):has('tail')?g('translate('+(side?-4:0)+' 0)',path('M12 9Q5 13 8 28L6 35L12 33L13 37L16 29L20 16Z',hair,line,.9)+ln('M10 15L10 29M13 20L12 31',contrast,.6)):''
 let face=back?backhair:(path('M7 13Q5 4 16 4Q27 4 26 15L25 19Q23 23 16 23Q7 23 7 13Z',skin,line,1)+pupil(side?19:11.5,16.7)+pupil(side?24:20.5,16.7)+ln('M'+(side?21:15)+' 20h2',contrast,.65)+fringe)
 if(side)face+=path('M7 18Q3 10 10 6L17 9L16 19L13 22L10 19Z',hair,line,.6)+c(14.5,18,1.55,skin,line,.5)
 face+=ln('M8 10L10 7M12 8L13 6M16 7L17 6M20 7L22 9',has('long')?'#716981':white,1.2)
 if(has('bun'))face=lr(c(5,8,4,glass,ink,.8))+face
 if(key.startsWith('妹红'))face+=ln('M8 8L10 13M23 8L22 13M14 9L15 12','#b7a4e5',.85)
 if(has('bow')||has('darkbow'))face+=g('translate('+(side?-5:0)+' 0)',lr(path('M16 4L6 1L8 7L16 5Z',has('darkbow')?ink:white,has('darkbow')?ink:accent,1))+c(16,4,1.8,accent,ink,.7))
 if(has('cap'))face+=path('M4 9Q6 2 11 4Q18 -1 23 4Q27 3 29 9L24 8L19 10L12 8L7 10Z',white,ink,.8)+path('M12 8L17 2L22 8Z',white,accent,.8)
 if(has('maid'))face+=ln('M7 10Q15 -1 25 10',white,3)+ln('M7 12Q15 2 25 12',accent,.55)
 if(has('band'))face+=ln('M7 9Q16 6 26 10',gold,2)
 if(has('hat'))face+=path('M2 11L14 2H19L30 11Q15 17 2 11',gold,ink,.8)
 if(has('beard')&&!back)face+=path('M10 19L16 20L22 19L17 26Z',silver,ink,.6)
 if(has('hood'))face=path('M3 19L7 6L16 2L25 5L29 16L24 24H7Z',t,ink,1)+(back?'':path('M6 18L16 11L26 17L23 24H9Z',line)+ln('M10 19L14 20M19 20L23 19',accent,1))
 const leg=(d)=>{
   const dx=side?(pace?pace*d*4:d):d*3,dy=pace===d&&!side?-2:0
   return g('translate('+dx+' '+dy+')',rect(14,33,4,11,has('shorts')?skin:bottom,1)+rect(13.5,42,side?6.5:5,4,ink,1.5)+ln('M15 43H17',white))
 }
 let torso=path('M10 22H22L21 32L11 33Z',top,line,.95)+rect(10,29,12,3,accent)
 if(!back)torso+=path('M11 22L16 28L21 22Z',white,ink,.6)+(has('bell')?c(x,26,2.4,gold,ink,.6):c(x,25,1.35,accent,ink,.5))
 const hem=has('gown')?44:has('shorts')?36:41
 torso+=path('M10 32H22L'+(has('gown')?28:24)+' '+(hem-1)+'Q16 '+(hem+2)+' '+(has('gown')?4:8)+' '+(hem-1)+'Z',bottom,line,.85)+ln('M12 33L11 '+(hem-2)+'M20 33L21 '+(hem-2),contrast,.5)
 if(has('maid'))torso+=path('M11 32H21L23 39Q16 42 9 39Z','#749ada',white,.6)
 if(has('trousers'))torso+=lr(ln('M12 34L14 36M11 37L13 39',white,1.4))
 if(has('sword')||has('dojo'))torso=ln('M23 25L29 42',line,2.3)+ln('M23 25L29 42',has('dojo')?wood:silver,1.1)+torso
 if(has('wings'))torso=at(16,24,.51,wings)+torso
 const sleeve=path('M10 23Q5 24 6 32L11 33L13 26Z',top,line,.9)+c(8.5,33,2.1,skin,ink,.65)+ln('M6 30L11 31',accent,1.2)
 torso+=side?g('translate('+(6+pace*3)+' 0)',sleeve):lr(sleeve)
 if(has('cape'))torso+=path('M7 21H23L26 38L16 35L5 38Z',t,ink,.9)+ln('M7 25L24 30M8 29L22 34',contrast)
 if(has('trousers'))torso+=lr(path('M9 33H16V42H8Z',bottom,line,.7)+ln('M10 34L13 37M10 38L13 41',white,1.4))
 if(has('gown'))torso+=ln('M7 42Q16 46 25 42',accent,1.2)
 return pose(r,leg(-1)+leg(1)+g('translate(0 '+bob+')',(back?'':flow)+torso+(back?flow:'')+face))
}
for(const cfg of walk)sheet(cfg[0],cfg[1],(r,j)=>doll(cfg,r,j))


function npc(key,r,j){return doll(walk.find(a=>a[0]===key),r,j)}
sheet('幽幽子动作',7,(r,j)=>npc('幽幽子',r,j))
sheet('妹红动作1',8,(r,j)=>{
 if(r===1&&j===1||r===1&&j===2)return npc('辉夜',j,0)
 if(j===3&&(r===1||r===2))return npc('八云紫',0,r)
 const seat=r===2&&j<2
 return place(0,seat?11:5,seat?.77:.91,npc('妹红',seat?j+1:0,j))+g('translate(16 37)',[-1,1].map(d=>g('translate('+(d*3)+' 0) rotate('+(seat?-60:-16*d)+')',rect(-3,-4,6,12,wood,2)+rect(-3,4,7,5,ink,1))).join(''))
})
sheet('剑道馆少女对战',10,(r,j)=>{
 if(!r||r===3)return ''
 const x=12+j%2*2
 return place(x,54,.88,npc('剑道馆弟子1',2,j))+place(47-x*.25,54,.88,npc(r===1?'剑道馆弟子3':'妖梦',1,j))+ln('M28 79L51 '+(68+j*3)+'M53 79L28 '+(71+j*2),wood,1.7)
})
sheet('射命丸文动作',15,(r,j)=>{
 const d=doll(['文',15,'#292131',white,'#383046','#b12022','shorts'],r,j)+rect(12,2,8,5,'#a12831')+at(16,28,.25,camera)
 return j===2?place(10,16,.41,d):d
})
sheet('扫地妹抖',2,(r,j)=>npc('日系-妹抖',r,j)+g('translate(16 30) rotate('+(r===1?35:r===2?-35:20*drift[j])+')',rect(-1,-9,2,24,wood)+path('M-2 10L-6 18H6L2 10Z',gold,ink,.6)))
sheet('日系-枪兵',9,(r,j)=>place(16,0,1,npc('日系-路人甲',r,j))+g('translate(32 30) rotate('+(r===1?90:r===2?-90:0)+')',ln('M0 -19V19',ink,2)+path('M0 -28L-3 -18H3Z',silver,ink,.7)))
const tub=rect(3,22,26,21,t,4)+ln('M4 28H28M4 37H28',ink,2.8)+ln('M4 28H28M4 37H28',silver,1.3)+ln('M9 25V42M16 25V43M23 25V42',ink,.6)
sheet('通用-洗衣',9,(r,j)=>(r===3?'':npc('日系-路人乙',0,j))+tub+(r===3&&!j?'':rect(5,23,22,4,'#8fcfff',2)))
sheet('桶子',9,(r,j)=>place(3,2,.8,tub)+place(3,4,.72,doll(['桶',3,'#186f69',white,'#479480','#702534','bun'],r,j))+place(3,5,.8,tub))
sheet('钓鱼人',8,(r,j)=>place(25,7,.65,doll(['钓鱼人',8,'#4d6aab','#ece7de','#a24029','#736799','band'],r,0))+ln('M32 31Q20 '+(drift[j]*10+2)+' 1 38',ink,1.4))
sheet('辉夜动作1',11,(r,j)=>{
 const n=r*4+j
 if(n===1||n===12)return place(15,7,.71,npc('辉夜',n===1?0:2,0))+path('M13 37L27 28L43 37L34 42Z',n===1?'#9d4434':silver)
 if(n===5||n===6)return place(6,5,.82,npc('妖梦',2,0))+g('translate(59 29) rotate(90) scale(.72)',npc('幽幽子',1,0))
 if(n===10)return place(15,4,.84,npc('日系-路人丁',2,1))
 if(n===11)return rect(9,23,46,25,'#941831')+c(41,34,10,glass)
 const name=['辉夜-幻想乡（2）','','辉夜','妹红','幽幽子','','','妹红-幻想乡','八云紫','日系-路人甲','','','','黑衣人1','黑衣人2','妖梦'][n]
 return g('translate(32 32) rotate('+(n===3||n===4||n===8?-90:90)+') translate(-16 -24)',npc(name,n===0||n===2?3:1,0))
})
sheet('室江镇 门',14,(r,j)=>{
 const w=15*(1-r/3)
 const door=rect(0,0,32,64,j<2?'#302928':'#e9d8b6')
 if(!w)return door
 const panel=rect(0,1,w,62,gold)+ln('M'+w*.33+' 2v60M'+w*.66+' 2v60',grain,1)
 return door+panel+g('translate(32 0) scale(-1 1)',panel)
})
for(const key of ['古代素材事件图','古代素材事件图 (3)'])sheet(key,9,(r,j)=>{
 const w=[25,19,9,3][r]
 const side=rect(7,7,w,55,t)+rect(8,10,Math.max(1,w-2),48,'none')+(w>10?rect(10,13,w-6,41,j>1?'#7d3640':grain)+ln('M12 48V18H'+(w+1)+'V48Z',gold):'')
 return (j%2?rect(7,4,50,58,'#24151f'):'')+side+flip(side)+rect(5,2,54,5,t)+(key.endsWith(')')?rect(0,48,64,14,gold)+ln('M0 58H64',ink,2):'')
})
sheet('KN_HoK科技风格 (82)',3,(r,j)=>r?'':path('M1 1H95L87 31H9Z',['#31dbe1','#22adb4','#247b86','#245d63'][j])+rect(24,5,48,14,'#336c80')+ln('M13 21H83M15 25H81M7 7H18M9 11H20M77 7H89M77 11H87',silver))
sheet('281-桌面物品2',9,(r,j)=>[
 [at(10,13,.28,gem)+at(20,19,.29,ring),at(16,20,.31,ring),at(16,20,.42,staff),at(16,18,.26,gem)],
 [rect(6,1,10,30,t)+rect(17,1,10,30,t),ln('M16 5V30M3 7L29 15M3 15L29 7',wood,4),rect(15,9,3,21,t)+boards(5,3,22,13),at(16,16,.4,flower(5))],
 [at(16,18,.4,jar),at(10,16,.34,vial(1))+at(23,18,.29,vial(2)),at(16,18,.44,coil),at(10,18,.4,book)+at(23,18,.4,book)],
 [rect(4,7,24,20,t),at(16,17,.44,vial(1)),at(16,17,.41,leaf),at(17,19,.43,jar)]
][r][j])
sheet('食物1-小',14,(r,j)=>{
 const n=r*4+j
 if(n===12)return at(12,14,.53,bowl)+at(24,24,.3,bowl)
 if(n===13)return at(16,16,.58,leaf)
 if(n>=14)return rect(5,9,22,16,t)+ln('M7 15H25M7 21H25',ink)
 return at(16,18,.52,bowl)+at(16,13,.29,[flower(5),leaf,jar,clover(3),heart][n%5])+c(11,14,3,['#ff9077','#76ab3d','#ab5436'][n%3],ink,.6)
})
sheet('四种光',8,(r,j)=>j?'':Array.from({length:24},(_,k)=>'<g opacity=".085">'+c(48,48,(r?46:29)*(1-k/24),k>10?white:['#868dc5','#edeafa','#4055b4','#fc8145'][r],'none')+'</g>').join('')+star(48,48,10))
sheet('幻想学院-窗2',5,(r,j)=>{
 if(r===0)return rect(0,3,96,70,silver)+[3,49].map(x=>rect(x,6,43,17,ink)+rect(x,30,43,35,ink)).join('')+(j===1?at(70,54,.32,cuts[19]):j===2?at(48,32,.78,cuts[19]):'')
 if(r===1)return j===3?at(48,38,.86,cuts[12]):''
 if(r===2)return [at(48,48,1.42,orb),'',at(40,50,.96,jar),''][j]
 return [boards(32,14,30,74),rect(32,14,30,80,t)+ln('M32 25H62M32 46H62M32 67H62',gold,4),rect(38,30,22,34,'#bf5846'),rect(38,50,22,15,'#bf5846')][j]
})


const type=require('./sign_type.json')
function letters(s,x,y,color=ink){
 return Array.from(s,(z,j)=>place(x+j*11,y,1,path(type[z].replace(/\.\d+/g,n=>n.slice(0,4)),color,color,.45))).join('')
}
sheet('牌子',14,(r,j)=>{
 const msg=['妹红 辉夜','白玉楼','吉原 旧都','有顶天','守矢 神社','地灵殿','文文 新闻','寺子屋','永远亭','花映塚','星莲船'][r*4+j]||''
 const a=msg.split(' ')
 return rect(19,3,7,58,t,1)+boards(1,9,43,31,3,'#e3b989')+(a.length===2?letters(a[0],4,10)+letters(a[1],18,23):letters(msg,5,15))
})
sheet('酒武药杂',3,(r,j)=>g('translate(15 2) skewX('+(drift[j]*4)+') translate(-15 -2)',path('M4 3H27V27L23 24L17 30L11 24L4 28Z',['#fded87','#abdbfc','#b8f977','#8cde9d'][r],ink,.7)+ln('M2 2H29',wood,2)+place(6,5,1.5,letters('酒武药杂'[r],0,0,['#ce301b','#163b76','#135622',ink][r]))))
sheet('火焰效果',1,(r,j)=>{
 if(r)return ''
 let a=''
 for(let k=0;k<28;k++){
  const x=62+(k*97)%310,y=85+(k*53+j*13)%168
  a+='<g opacity=".14">'+c(x,y,35+13*Math.sin(k),'#3d3640','none')+'</g>'
 }
 for(let k=0;k<31;k++){
  const x=50+k*11,y=392+15*Math.sin(k),height=92+70*Math.sin(k*21+j)+80*Math.sin(k*.11)
  a+='<g opacity=".76" transform="translate('+x+' '+y+') scale(1 '+height/150+')">'+path('M0 0Q-36 -22 -12 -80Q3 -98 0 -150Q39 -54 22 -30Q18 1 0 0',t,'none')+path('M0 0Q-16 -18 -2 -70Q18 -16 0 0','#fff366','none')+'</g>'
 }
 return a
})
fs.writeFileSync('tools/sheet_names.json',JSON.stringify(sheets,null,2))
