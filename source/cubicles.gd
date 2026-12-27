extends RefCounted
const PITCH:=1.86
const FIRST:=.58
const COUNT:=6

static func depth(bay:float)->float:return clampf(bay*.48,2.02,2.68)

static func obstacles(d:float,male:bool)->Array:
	var boxes:=[Rect2(13.65,0,1.3,1.37),Rect2(12.,0,.16,d-1.64),Rect2(12.4,d-.74,3.84,.74)]
	if male:boxes.append(Rect2(1.4,d-.69,8.51,.69))
	for i in range(COUNT+1):
		var x:=FIRST+i*PITCH
		boxes.append(Rect2(x-.04,0,.08,depth(d)))
		if i<COUNT:
			boxes.append(Rect2(x,depth(d)-.06,.42,.12))
			boxes.append(Rect2(x+1.44,depth(d)-.06,.42,.12))
	return boxes

static func draw(g:RefCounted)->void:
	var d:float=g.d
	var reach:=depth(d)
	g.box(12.08,1.52,(d-1.64)/2,.16,3.04,d-1.64,"ffffff")
	g.box(12.08,.65,(d-1.64)/2,.18,1.3,d-1.64,"6899bb")
	g.box(12.08,2.92,d-.82,.16,.96,1.64,"ffffff")
	g.box(12.08,1.24,d-1.64,.2,2.48,.1,"627678")
	for i in range(COUNT+1):
		var x:=FIRST+i*PITCH
		g.box(x,1.11,reach/2,.076,2.02,reach,"a7c9c9")
		for z in [.24,reach-.11]:g.box(x,.14,z,.079,.28,.079,"89959f")
		if i==COUNT:break
		for s in [-1,1]:
			g.box(x+.93+s*.72,1.11,reach,.42,2.02,.093,"91b5b8")
		g.box(x+.93,2.14,reach,1.86,.075,.11,"415e69")
		g.box(x+.93,.046,.98,.68,.1,1.26,"fafbf8")
		g.box(x+.93,.1,.98,.31,.022,.82,"819aa5")
		g.box(x+.93,.115,.98,.24,.012,.7,"405968")
		for s in [-1,1]:
			for j in range(7):g.box(x+.93+s*.25,.103,.7+j*.09,.106,.014,.022,"b6c4c4")
		g.box(x+.93,.66,.24,.055,1.18,.055,"9aadad")
		g.box(x+.93,1.13,.245,.21,.13,.14,"d8e3e5")
	for i in range(5):
		g.box(2.+i*3.12,3.26,d*.58,1.41,.09,.31,"fffbdc")
	for x in [13.,15.7]:
		g.box(x,1.36,.21,.53,.68,.24,"e6ebed")
		g.box(x,1.17,.34,.36,.12,.05,"405467")
		g.box(x,1.03,.34,.23,.22,.02,"f6f7fa")
