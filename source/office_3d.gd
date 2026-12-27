extends RefCounted
# Rectangles are in metres. Both navigation and furniture use this plan.
static func plan(w:float,d:float,chief:bool,entry:=-10.)->Array:
	var list:=[]
	if chief:
		list.append(["desk",Rect2(2.35,.64,2.65,1.)])
		list.append(["sofa",Rect2(7.3,.19,3.36,.88)])
		list.append(["tea",Rect2(8.,1.44,1.91,.61)])
		list.append(["sofa",Rect2(12.7,.19,2.45,.88)])
		for x in [1.1,2.55,4.,5.45,11.5,12.95,14.4]:list.append(["files",Rect2(x,d-.57,1.4,.46)])
	else:
		for i in range(5 if w<20 else 6):
			var x:=1.25+i*2.84
			list.append(["desk",Rect2(x,.67,2.05,.86)])
			if d>5.45:list.append(["desk",Rect2(x,d-2.76,2.05,.86)])
		for i in range(int((w-3.)/1.47)):
			list.append(["files",Rect2(.8+i*1.47,d-.57,1.4,.46)])
	return list.filter(func(item:Array)->bool:
		var r:Rect2=item[1]
		return r.end.y<d-3.5 or r.end.x<entry-1.48 or r.position.x>entry+1.48)

static func draw(g:RefCounted)->void:
	var chief:bool=g.spec.director
	for item:Array in plan(g.w,g.d,chief,g.spec.entry_at if g.spec.end else -10.):
		var r:Rect2=item[1]
		var x:=r.get_center().x
		var z:=r.get_center().y
		var w:=r.size.x
		var d:=r.size.y
		match item[0]:
			"desk","tea":
				var h:=.47 if item[0]=="tea" else .8
				g.box(x,h,z,w,.09,d,"804528" if chief else "c48b54")
				g.box(x,h-.065,z,w-.03,.04,d-.04,"563428")
				for s in [-1,1]:
					var a:float=x+s*(w*.5-.27)
					g.box(a,h*.46,z,.44,h*.92,d-.12,"79543c")
					for n in range(3):
						g.box(a,.16+n*.207,z+d*.5-.052,.4,.18,.033,"9e6f4c")
						g.box(a,.18+n*.207,z+d*.5-.021,.136,.026,.035,"d7c193")
				if h<.6:
					for i in range(3):g.box(x-.3+i*.36,.58,z,.1,.14,.1,"eee4cd")
					continue
				g.box(x,.86,z,.31,.05,.23,"344750")
				g.box(x,1.02,z,.07,.33,.07,"405467")
				g.box(x,1.25,z,.72,.44,.06,"202e3a")
				g.box(x,1.25,z+.035,.68,.39,.016,"557684")
				g.box(x,.86,z+.28,.48,.024,.15,"344451")
				for i in range(3):
					g.box(x+.68,.88+i*.074,z,.38,.071,.28,"f6f2dd")
					g.box(x+.68,.916+i*.074,z,.39,.009,.29,"bb8053")
				g.box(x-.65,.97,z,.15,.25,.15,"355664")
				for i in range(4):g.box(x-.7+i*.034,1.1+i*.018,z,.022,.23,.025,"e0ab56")
				g.box(x,.46,z+.77,.61,.14,.55,"273a42")
				g.box(x,.93,z+1.,.61,.91,.12,"31454b")
				g.box(x,.23,z+.77,.09,.46,.09,"78878e")
				g.box(x,.055,z+.77,.58,.07,.48,"384853")
			"files":
				g.box(x,1.12,z+.2,w,2.24,.06,"778789")
				for s in [-1,1]:g.box(x+s*.68,1.12,z,.055,2.24,d,"728587")
				for j in range(6):
					var y:=.1+j*.412
					g.box(x,y,z,w,.046,d,"9caaaa")
					if j==5:break
					for k in range(3):
						var a:=x+(k-1)*.422
						var h:=.19+.043*((k*3+j+int(x))%4)
						g.box(a,y+.024+h/2,z,.376,h,.376,"f4efd9")
						for l in range(1,4):g.box(a,y+.024+h*l/4,z-.192,.38,.009,.014,"b7ac94")
						g.box(a,y+.035+h,z,.39,.018,.39,["588299","c49055","9c6357"][(j+k)%3])
						g.box(a,y+.024+h/2,z-.2,.043,h,.012,"d9c9a6")
			"sofa":
				g.box(x,.26,z,w,.4,d,"402d27")
				for s in [-1,1]:g.box(x+s*(w/2-.1),.47,z,.2,.64,d,"614338")
				for i in range(3):
					var a:=x+(i-1)*(w-.43)/3
					g.box(a,.47,z+.09,(w-.47)/3,.16,.68,"885e46")
					g.box(a,.78,z-.31,(w-.47)/3,.76,.19,"704839")
				# Framed landscape with layered hills and a sunset.
				g.box(x,2.11,.13,2.28,1.21,.07,"563727")
				g.box(x,2.11,.174,2.18,1.11,.025,"dcc79a")
				g.box(x,2.11,.194,2.06,1.,.021,"aed2d3")
				g.box(x+.52,2.34,.213,.25,.25,.015,"f9cb80")
				for j in range(22):
					var h:=.42+.12*sin(j*.47)+.08*cos(j*.8)
					g.box(x+(j-10.5)*.093,1.61+h/2,.226,.094,h,.01,"71969c")
					h=.19+.08*cos(j*.39)
					g.box(x+(j-10.5)*.093,1.61+h/2,.237,.094,h,.01,"365d62")
	for i in range(5):
		g.box(2.+i*3.12,3.27,g.d*.5,1.55,.08,.32,"839095")
		g.box(2.+i*3.12,3.2,g.d*.5,1.46,.06,.25,"fffbdc")
