// Record exact coverage without classifying upscale-only assets as illustrated.
const fs=require('node:fs')
process.chdir(__dirname+'/..')
const hd=require('../hd_ch1/index.json'), bg=require('../art/battle/layout.json').backgrounds
const records=['资源,原宽,原高,分类,底图处理,重绘文件']
for(const [name,[,w,h,,method]] of Object.entries(hd)){
 const svg='art/ink/'+name.replace(/\.png$/,'.svg')
 const file=bg[name]?.path.slice(6) || (name.startsWith('i')&&fs.existsSync(svg)?svg:'')
 if(file&&!fs.existsSync(file))throw Error(file)
 const status=file?(file.endsWith('svg')?'矢量重绘':bg[name].stage==='dojo'?'已有剑道馆背景':'场景重绘'):'未核实重绘'
 records.push([name,w,h,status,method,file].join(','))
}
fs.writeFileSync('verification/reports/第一章重绘清单.csv','\ufeff'+records.join('\r\n')+'\r\n')
console.log(records.length-1,records.filter(a=>a.includes('未核实重绘')).length)
