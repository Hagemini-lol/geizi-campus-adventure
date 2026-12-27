// Run after tools/build_campus.py. Shared Blender primitives for Godot and WebGL.
const fs=require('fs'),path=require('path')
const file=path.resolve(__dirname,'../卡牌战斗/world/campus-model.js')
const d=JSON.parse(fs.readFileSync(file,'utf8').replace(/^const campusModel=/,''))
const g=d.groups,m=d.meshes
if(d.castRig===2)process.exit()
function mesh(kind,color){
 let key=kind+color
 if(!m[key])m[key]=m[Object.keys(m).find(k=>k.startsWith(kind))].map(([,v])=>[color,v])
 return key
}
const part=(c,x,y,z,w,t,h,k='box')=>[mesh(k,c),[w,0,0,x,0,t,0,-y,0,0,h,z,0,0,0,1]]
// Height, shoulder and waist, complexion, spectacles
const profiles={
 zhao_mugei:[.955,.87,1.04,'eabd99','square'],lao_li:[.944,.792,.94,'c38b68','square'],
 lao_chou:[1.018,.635,.73,'e4b290','thin'],lao_ao:[.897,.62,.73,'f6d6b9'],
 lao_shuo:[.992,.86,.98,'daac87'],lao_dong:[.995,.742,.83,'ebc4a9'],
 la_jiao:[1.004,.615,.73,'eebd9e','flat'],gou_ga:[.883,.825,.95,'f6ccb2','round'],
 yang_zi:[.975,.706,.793,'c89070'],fei_yan:[.944,.816,.954,'b57a58'],wr:[.948,.682,.79,'edc3ae']
}
for(const [id,p] of Object.entries(d.profiles)){
 const [height,width,depth,skin,glasses]=profiles[id]||[p.height*.957,.71,.845,'e7af90',p.glasses?'square':'']
 Object.assign(p,{height,width,depth,glasses:!!glasses})
 const body=g['student_'+id]=g['student_'+id].filter(([key,a])=>key!=='box111628'&&!(key==='box182237'&&Math.abs(a[11]-1.65)<.001))
 const multi=(...args)=>body.push(part(...args))
 const headX=(id==='lao_chou'?.46:id==='la_jiao'?.49:id==='lao_shuo'?.636:.575)/width
 const headY=.635/depth, face=skin, ink='2e242a'
 for(const pair of body){
   let [k,a]=pair
   if(k.endsWith('f1ba92'))pair[0]=mesh(k.slice(0,-6),face)
   if(a[11]===1.46){a[0]*=.74;a[5]*=.77;a[10]*=.57;a[11]-=.032}
   if(a[11]>1.50){
     for(let j=0;j<4;j++){a[j]*=headX;a[j+4]*=headY;a[j+8]*=id==='la_jiao'?.75:.685}
     a[11]+=1.464*(1-(id==='la_jiao'?.75:.685))
   }
 }
 const f=1.584
 const detail=(c,x,y,z,w,t,h,k)=>multi(c,x*headX,y*headY,z,w*headX,t*headY,h,k)
 for(const s of [-1,1]){
   detail(ink,s*.076,.199,f+.037,.073,.014,.009)
   detail('fff1dd',s*.073,.212,f+.001,.008,.008,.009,'ball')
   if(glasses==='round'){
     for(let i=0;i<20;i++){let a=Math.PI*i/10;detail('362e3b',s*.083+Math.sin(a)*.072,.215,f+Math.cos(a)*.048,.018,.012,.012,'ball')}
   }else if(glasses){
     const h=glasses==='flat'?.019:.029
     for(const t of [-1,1]){
       detail(ink,s*.084,.214,f+t*h,.144,.013,.006)
       detail(ink,s*.084+t*.07,.214,f,.008,.012,h*2)
     }
   }
   if(glasses)detail(ink,s*.157,.107,f+.01,.012,.207,.007)
   if(['lao_dong','yang_zi','zhao_mugei'].includes(id))detail('884336',s*.036,.185,1.516,.013,.011,.009)
 }
 if(glasses)detail(ink,0,.217,f+.008,.034,.014,.008)
 detail('cf9178',0,.202,f-.027,.025,.025,.024,'ball')
 if(id==='lao_shuo')detail(skin,0,.01,1.536,.309,.254,.126)
 if(id==='la_jiao')detail(p.hair,0,-.194,1.61,.16,.128,.31,'ball')
 if(id==='lao_li')multi('8cb5c5',-.171,.171,1.064,.079,.025,.12)
 if(id==='yang_zi')multi('f0b755',-.221,.157,1.324,.058,.027,.128)
 if(id==='fei_yan'){
   multi('182f3d',0,-.15,1.142,.505,.113,.44)
   multi('253848',0,.171,1.138,.482,.115,.453)
   for(const s of [-1,1]){
     multi('394859',s*.167,.166,1.34,.089,.102,.222)
     multi('0c1b2c',s*.131,.249,1.056,.196,.06,.145)
     multi('536273',s*.131,.284,1.084,.183,.025,.052)
     multi('bd9c66',s*.131,.302,1.061,.028,.021,.036)
   }
   multi('131e26',0,0,.879,.525,.377,.074)
   multi('cfb27b',0,.2,.884,.082,.038,.052)
   detail('836147',-.093,.145,1.664,.199,.159,.126,'ball')
   multi('50cad3',.127,.232,1.245,.062,.015,.082,'ball')
   multi('bf9c59',-.133,.234,1.218,.133,.014,.028)
 }
 for(const side of [-1,1]){
   g['hand'+side+'_'+id]=g['grip'+side].map(([key,a])=>[mesh('ball',skin),a])
 }
}
for(const s of [-1,1]){
 let x=.12*s
 const thigh=[part('1d2a41',x,0,.625,.206,.237,.423),part('a2b3c1',x+s*.102,0,.63,.009,.018,.375)]
 const shin=[part('1b273e',x,0,.274,.187,.213,.377),part('1b273e',x,0,.438,.196,.218,.147,'ball'),part('a2b3c1',x+s*.096,0,.283,.007,.017,.328),part('f5f0de',x,.04,.082,.205,.324,.135),part('354363',x,.04,.022,.215,.33,.035)]
 g['thigh'+s]=thigh;g['shin'+s]=shin;g['leg'+s]=[...thigh,...shin]
}
d.castRig=2
fs.writeFileSync(file,'const campusModel='+JSON.stringify(d))
