// The blade and hilt land independently on the same stone plane.
const brokenSword=`<svg class="fallen" aria-hidden="true" viewBox="0 0 1000 390">
<defs>
 <linearGradient id="blade" x2="0" y2="1"><stop stop-color="#f0e6cf"/><stop offset=".16" stop-color="#b5ac9f"/><stop offset=".43" stop-color="#575964"/><stop offset=".5" stop-color="#262936"/><stop offset=".54" stop-color="#848695"/><stop offset=".9" stop-color="#393745"/><stop offset="1" stop-color="#c27861"/></linearGradient>
 <linearGradient id="bronze" x2=".4" y2="1"><stop stop-color="#3b271e"/><stop offset=".23" stop-color="#d9b77f"/><stop offset=".37" stop-color="#885e40"/><stop offset=".59" stop-color="#f5ce8d"/><stop offset=".84" stop-color="#643c30"/><stop offset="1" stop-color="#271919"/></linearGradient>
 <radialGradient id="ruby" cx=".35" cy=".26"><stop stop-color="#fff4d9"/><stop offset=".24" stop-color="#db6254"/><stop offset=".68" stop-color="#84242c"/><stop offset="1" stop-color="#370e17"/></radialGradient>
 <radialGradient id="floor"><stop stop-color="#75342c" stop-opacity=".55"/><stop offset="1" stop-color="#582822" stop-opacity="0"/></radialGradient>
 <radialGradient id="shade"><stop stop-color="#010104"/><stop offset="1" stop-color="#010104" stop-opacity="0"/></radialGradient>
 <path id="guard" d="M-17 0L-13 -47 -38 -83 -29 -103 -21 -86 7 -66 14 -41 30 -29 18 -13 25 0Z"/>
</defs>
<ellipse cx="500" cy="274" rx="497" ry="103" fill="url(#floor)"/>
<g id="floor-marks" stroke="#0b090a" stroke-width="3" fill="none">
<path d="M94 280L313 263 452 293 711 279 859 295M313 263L301 287 251 301 217 322M452 293L430 307 549 318 572 341M711 279L742 308 723 318 834 347"/>
<path stroke="#c0715655" stroke-width="1" d="M89 282L313 265 452 295 711 281 859 297M310 287L254 303 216 324M433 309L549 320 572 343"/>
<ellipse cx="500" cy="263" rx="393" ry="37" fill="url(#shade)" stroke="none"/>
</g>
<g id="sword-hilt"><g transform="translate(331 185) rotate(12)">
<path d="M3 -26L87 -23 111 -28 123 -21 220 -20 202 -7 229 0 194 6 206 19 122 22 110 29 84 22 3 26Z" fill="url(#blade)" stroke="#281d21" stroke-width="2"/>
<path d="M36 -21L96 -19 111 -25 126 -18 211 -17M39 20L87 18 110 25 127 19 203 16" stroke="#e7cfa9" fill="none"/>
<path d="M33 0L74 -11 95 0 74 11Z M102 0L112 -6 122 0 112 6Z" fill="#1a1923" stroke="#c28f54"/>
<path d="M201 -7L168 -11 178 -5 142 2M195 6L181 15" stroke="#21191d" fill="none" stroke-width="2"/>
<path d="M-171 -14H-10V14H-171Z" fill="#361d21" stroke="#080507" stroke-width="4"/>
${seq(11,i=>'<path d="M'+(-159+12*i)+' -14l-10 28" stroke="#815343" stroke-width="5"/>')}
<g fill="url(#bronze)" stroke="#261710" stroke-width="2">
<path d="M-205 0L-181 -25 -156 -16V16L-181 25Z"/><path d="M-158 -18H-146V18H-158Z M-43 -18H-23V18H-43Z"/>
<use href="#guard"/><use href="#guard" transform="scale(1 -1)"/>
<path d="M-41 0L-1 -36 49 0 -1 36Z"/>
</g>
<path d="M-25 0L0 -23 30 0 0 23Z" fill="#211416" stroke="#edc68b" stroke-width="3"/>
<path d="M-16 0L0 -16 18 0 0 16Z" fill="url(#ruby)"/>
<circle cx="-181" r="11" fill="url(#ruby)" stroke="#271716" stroke-width="3"/>
</g></g>
<g id="sword-tip"><g transform="translate(588 268) rotate(-5)">
<path d="M18 -19L213 -12 305 0 209 13 2 20 12 9 -7 4 31 -4 6 -10Z" fill="url(#blade)" stroke="#29232b" stroke-width="2"/>
<path d="M24 -17L213 -10 300 0M14 18L209 11" stroke="#e3c8a4" fill="none"/>
<path d="M30 -4L45 -9 51 -5 88 -14M11 9L54 4" fill="none" stroke="#261c20" stroke-width="2"/>
</g></g>
<g id="chips" fill="url(#blade)"><path d="M545 276L572 254 564 280Z M576 294L586 285 593 291Z M524 297L540 286 545 300Z M606 304L618 301 620 308Z"/></g>
${seq(29,i=>'<circle class="ember" cx="'+(501+i*5)+'" cy="270" r="'+(1+i%3*.55)+'" fill="#ffa465" style="--dx:'+((i*59)%383-190)+'px;--dy:-'+(28+i*67%118)+'px"/>')}
</svg>`
