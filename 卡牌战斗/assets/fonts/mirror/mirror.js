(()=>{
const glyph={
0:'M30 0Q58 6 58 50Q58 94 30 100Q2 94 2 50Q2 6 30 0M30 6Q17 10 17 50Q17 90 30 94Q43 90 43 50Q43 10 30 6',
1:'M6 24L37 0H40V87L54 97V99H8V97L25 87V19L8 28Z',
2:'M3 26Q5 3 30 0Q58 1 56 27Q55 44 35 61L13 83H43L57 71L53 98H3V89L27 59Q43 38 40 20Q39 4 25 6Q14 7 13 19L21 26L12 36Z',
3:'M5 16Q15 0 33 0Q56 2 53 23Q52 36 32 46Q58 46 58 69Q57 95 28 100Q11 100 1 86L10 76L20 86L16 91Q26 98 36 88Q44 80 42 65Q41 49 18 52L18 47Q44 36 38 16Q31 0 8 20Z',
4:'M33 0H47V65H51L59 58V72H47V88L57 98H18L32 88V72H1V65ZM32 16L8 65H32Z',
5:'M11 2H46L56 0L49 16H15L12 39Q49 27 57 56Q63 90 30 100Q13 102 2 87L12 77L21 86L17 92Q39 101 42 70Q46 38 5 48Z',
6:'M51 1Q21 18 18 48Q35 32 50 48Q70 70 46 94Q26 108 9 88Q-4 69 7 38Q18 10 50 0ZM18 55Q13 86 29 95Q44 93 43 67Q42 37 18 55',
7:'M6 0L14 3H58V10Q29 60 31 93L22 100L14 92Q18 61 48 18H16L2 32Z',
8:'M19 48Q2 38 6 19Q10 3 30 0Q54 2 55 23Q55 37 40 46Q65 62 55 84Q48 100 29 100Q3 98 2 76Q2 59 19 48M35 43Q53 19 36 7Q20 1 17 18Q15 31 35 43M24 52Q5 78 24 93Q41 99 45 82Q48 67 24 52',
9:'M9 99Q39 82 42 52Q25 68 10 52Q-10 30 14 6Q34 -8 51 12Q64 31 53 62Q42 90 10 100ZM42 45Q47 14 31 5Q16 7 17 33Q18 63 42 45',
S:'M53 4L53 30Q43 6 28 7Q16 7 15 19Q14 29 35 40Q60 53 58 72Q56 96 30 100L6 96L3 68Q15 94 31 93Q45 92 45 79Q46 68 22 55Q0 42 3 25Q5 3 29 0Z',
H:'M0 2H35L25 11V45H58V11L48 2H83L73 11V89L83 99H48L58 89V52H25V89L35 99H0L10 89V11Z',
'-':'M4 46H56V55H4Z',
A:'M39 0L46 7L76 90L85 99H48L59 89L52 69H21L14 90L25 99H0L8 89ZM37 22L23 63H50Z',
P:'M0 2H38Q73 2 70 30Q68 58 26 56V88L41 99H0L11 89V12ZM26 8V50Q55 52 54 27Q54 5 26 8',
'/':'M37 0H45L8 100H0Z','+':'M26 16H34V46H60V54H34V84H26V54H0V46H26Z'}

let title=document.createElement('div')
title.innerHTML='<svg width="290" height="145" viewBox="0 0 290 145" fill="currentColor"><path d="M22 10L37 17H99L108 8L123 20L116 26V122Q116 136 96 139Q94 130 74 124L75 121L99 123Q103 123 103 118V22H36V72Q36 119 4 138L2 136Q23 113 23 69ZM31 51H78L87 42L99 54L97 56H31ZM31 85H78L87 76L99 88L97 90H31Z"/><path d="M173 4L191 8L185 14V55Q185 66 171 68Q170 61 157 57V55H174ZM148 21H192L199 13L208 23L206 25H151ZM148 43Q179 39 205 31L206 34L155 53ZM212 12L223 17Q251 12 261 4L274 14L223 21V31H267L275 22L287 33L285 35H259V60L248 64V35H223Q222 56 194 67L193 65Q214 49 212 29ZM206 55L216 48L228 60L219 68ZM151 68H266L274 60L286 70L284 72H153ZM177 79H245L252 73L262 81L260 83H179ZM177 90H245L252 84L262 92L260 94H179ZM174 98L188 103H248L255 96L269 105L263 110V136L251 140V133H186V136L174 140ZM186 107V129H251V107Z" fill-rule="evenodd"/></svg>'
let word=title.querySelector('path:nth-child(2)'),parts=word.getAttribute('d').split('M').slice(1),hole=parts.pop();word.outerHTML=parts.map((v,i)=>'<path fill-rule="evenodd" d="M'+v+(i===parts.length-1?'M'+hole:'')+'"/>').join('')


function draw(c,host){
let el=document.createElementNS('http://www.w3.org/2000/svg','svg')
el.setAttribute('viewBox','-2 -1 '+(({A:85,H:83,P:71,'/':45}[c]||60)+4)+' 102')
el.setAttribute('aria-hidden','true')
el.innerHTML='<path fill-rule="evenodd" d="'+glyph[c]+'"/>'
return el
}
window.moonGlyph=draw
function format(node){
let host=node.parentElement,t=node.nodeValue
if(!host||!t.trim()||host.closest('svg,moon-type,script,style'))return
let field=document.createElement('moon-type')
field.setAttribute('aria-label',t.trim())
for(let x of t.split(/(月誓|AP|HP|SP|[0-9+\/-])/g)){
if(!x)continue
if(x==='AP'||x==='HP'||x==='SP'){let pair=document.createElement('moon-'+x.toLowerCase());pair.style.whiteSpace='nowrap';pair.style.display='inline-block';pair.append(draw(x[0],host),draw('P',host));field.append(pair)}else if(x==='月誓'&&host.matches('#book h2'))field.append(title.firstChild.cloneNode(true))
else if(glyph[x])for(let c of x)field.append(draw(c,host))
else field.append(x)
}
node.replaceWith(field)
}
function scan(root){
if(root.nodeType===3)return format(root)
if(root.nodeType!==1||root.closest('svg,moon-type'))return
let walk=document.createTreeWalker(root,NodeFilter.SHOW_TEXT),nodes=[]
while(walk.nextNode())nodes.push(walk.currentNode)
nodes.forEach(format)
}
let root=document.getElementById('game')
scan(root)
new MutationObserver(changes=>{for(let m of changes)for(let n of m.addedNodes)if(n.isConnected)scan(n)}).observe(root,{childList:true,subtree:true})
})()



