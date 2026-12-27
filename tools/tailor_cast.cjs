// Bevel the exported uniform and give sleeves and legs a tapered cross-section.
const fs=require('fs'),path=require('path')
const file=path.resolve(__dirname,'../卡牌战斗/world/campus-model.js')
const d=JSON.parse(fs.readFileSync(file,'utf8').replace(/^const campusModel=/,''))
if(d.tailored)return
const g=d.groups
const rings={
 jacket:[[-.5,.94,.94],[-.45,.98,1],[-.15,.94,.99],[.29,1.02,1],[.42,1,.98],[.52,.72,.86]],
 sleeve:[[-.51,.92,.88],[-.27,1,1],[.26,1,1],[.44,.91,.88],[.56,.49,.63],[.61,.12,.32]],
 cuff:[[-.52,.84,.85],[-.32,.94,1],[.32,1,1],[.53,.91,.94]],
 thigh:[[-.51,.85,.89],[.06,.99,1],[.47,1,1],[.57,.76,.81]],
 shin:[[-.54,.87,.94],[-.28,1,1],[.16,.93,.95],[.48,.91,.93]],
 boot:[[-.48,1,1],[.13,.99,.99],[.5,.82,.75]]
}
function bevel(item,kind){
 const col=item[0].slice(-6),key=kind+col
 item[0]=key
 if(d.meshes[key])return
 const mesh=d.meshes[key]=[],n=16
 function triangle(...pts){mesh.push([col,pts.flat().map(x=>+x.toFixed(5))])}
 function ring([h,rx,ry]){
   const e=kind==='jacket'?.43:.66
   const f=v=>Math.sign(v)*Math.pow(Math.abs(v),e)
   return Array.from({length:n},(_,i)=>[.5*rx*f(Math.cos(i*Math.PI/8)),.5*ry*f(Math.sin(i*Math.PI/8)),h])
 }
 const levels=rings[kind].map(ring)
 for(let i=0;i<n;i++){
   let j=(i+1)%n
   for(let k=1;k<levels.length;k++){
     const a=levels[k-1],b=levels[k]
     triangle(a[i],a[j],b[j]);triangle(a[i],b[j],b[i])
   }
   const bottom=levels[0],top=levels.at(-1)
   triangle([0,0,bottom[i][2]],bottom[j],bottom[i])
   triangle([0,0,top[i][2]],top[i],top[j])
 }
}
for(const [id,p] of Object.entries(d.profiles)){
 const torso=g['student_'+id]
 bevel(torso[0],'jacket')
 for(const s of [-1,1]){
   bevel(g['upper'+s+'_'+id][0],'sleeve')
   bevel(g['lower'+s+'_'+id][0],'cuff')
 }
 if(id==='fei_yan'){
   // Keep the mentor's side part clear of his field jacket.
   g.student_fei_yan=torso.filter(([key,m])=>!(key==='ball946c46'&&m[7]>.09&&m[11]<1.57))
 }
}
for(const s of [-1,1]){
 bevel(g['thigh'+s][0],'thigh')
 bevel(g['shin'+s][0],'shin')
 bevel(g['shin'+s][3],'boot')
 g['leg'+s]=g['thigh'+s].concat(g['shin'+s])
}
d.tailored=true
fs.writeFileSync(file,'const campusModel='+JSON.stringify(d))
