const $=id=>document.getElementById(id), seq=(n,f)=>Array.from({length:n},(_,i)=>f(i)).join(''), pick=a=>a[Math.floor(Math.random()*a.length)]
function fit(){let k=Math.min(innerWidth/1440,innerHeight/850);Object.assign($('game').style,{transform:'scale('+k+')',left:(innerWidth-1440*k)/2+'px',top:(innerHeight-850*k)/2+'px'})}onresize=fit;fit()
