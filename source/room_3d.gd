extends RefCounted
# World metres. Each row is shared verbatim with the WebView battle camera.
var parts:Array=[]
var width:float
var depth:float
var style:String
var wood:="946340"
var edge:="34454c"
var ivory:="eee2c6"
var book_colors:=["9f4338","29595e","c59b59","734f50","34456d"]

func box(x:float,y:float,z:float,w:float,h:float,d:float,color:String) -> void:
	parts.append([x,y,z,w,h,d,color])

func desk(x:float,z:float,w:float,d:float,seat:bool) -> void:
	box(x,.72,z,w,.09,d,wood)
	box(x,.58,z-d*.32,w*.91,.23,.05,edge)
	for s in [-1,1]:
		box(x+w*.41*s,.36,z,.056,.7,d*.78,edge)
	if seat:
		box(x,.4,z+d*.78,w*.55,.085,.38,"bb8757")
		box(x,.63,z+d*.78+.17,w*.55,.47,.065,"ae744b")
		for s in [-1,1]:box(x+w*.21*s,.21,z+d*.78,.05,.4,.33,edge)
		box(x-.08,.78,z,.26,.024,.18,ivory)

func shelf(x:float,z:float,w:float,d:float) -> void:
	var levels:=4
	box(x,1,z-d*.38,w,2.0,d*.16,wood)
	for side in [-1,1]:box(x+side*w*.47,1,z,w*.06,2.02,d,wood)
	for n in range(levels):
		box(x,n*.48+.08,z,w,.08,d,wood)
		for k in range(6):
			var h:=.27+.045*((n+k)%3)
			box(x+(k-2.5)*w*.143,n*.48+.12+h*.5,z,w*.134,h,d*.64,book_colors[(k+n)%5])
	box(x,2,z,w,.1,d,wood)

func window(x:float,z:float,w:float) -> void:
	box(x,1.82,z,w,1.64,.08,"88b9ce")
	box(x,.97,z,w+.16,.1,.28,ivory)
	box(x,1.9,z+.06,w,.05,.04,ivory)
	for s in [-1,0,1]:box(x+w*.49*s,1.82,z+.06,.055,1.7,.04,ivory)

func partition(a:float,b:float,z:float,wall:String,trim:String)->void:
	if b-a<.02:return
	var x:=(a+b)/2
	box(x,1.7,z,b-a,3.4,.15,wall)
	box(x,.5,z+.08,b-a,1,.055,trim)
	for y in [.08,1.02,3.26]:box(x,y,z,b-a,.09,.23,"5c4534")

func gallery(room:Node2D,wall:String,trim:String)->void:
	var stair:float=room.building.stairs_center_x/24
	var gaps:Array=[[stair,2.86]]
	for door:Dictionary in room.portals:
		if door.action!="room":continue
		var x:float=door.at.x/24
		gaps.append([x,.7])
		for sign in [-1,1]:box(x+sign*.73,1.24,3,.112,2.48,.26,wood)
		box(x,2.9,3,1.42,1,.16,wall)
		box(x,2.41,3,1.58,.12,.27,wood)
		box(x,2.79,3.1,1.28,.36,.06,"264941")
	gaps.sort_custom(func(a:Array,b:Array):return a[0]<b[0])
	var start:=0.0
	for gap:Array in gaps:
		partition(start,gap[0]-gap[1],3,wall,trim)
		start=gap[0]+gap[1]
	partition(start,width,3,wall,trim)
	box(width/2,3.37,3,width,.15,.29,trim)
	# Stair core, intermediate landing and two return flights.
	box(stair,.1,-2.15,5.8,6.6,.2,wall)
	box(stair,-2.18,.46,5.8,.24,5.36,trim)
	box(stair,2.41,-2.02,2.86,1.32,.08,"8baebe")
	for s in [-1,1]:
		box(stair+s*2.83,.1,.44,.18,6.6,5.12,wall)
		box(stair+s*1.28,.83,.6,.1,1.66,4.6,trim)
	box(stair,1.75,-1.47,5.55,.16,1.25,wood)
	for n in range(12):
		var y:=(n+1)*1.82/12
		box(stair,y-.09,2.86-n*.32,2.48,.18,.33,"a8987e")
		for s in [-1,1]:
			box(stair+s*1.21,y+.46,2.86-n*.32,.055,.92,.05,edge)
			box(stair+s*1.21,y+.92,2.86-n*.32,.09,.09,.35,wood)
			box(stair+s*2,-y if room.state.floor>1 else -.08,2.86-n*.32,1.46,.16,.34,"918675")
		box(stair,y+.006,3.01-n*.32,2.48,.02,.045,"dbc496")
	# Balcony looks out over the grounds. Leave the ground entrance open.
	var ground:bool=room.state.floor==1
	for side in [-1,1]:
		var a:float=0.0 if side<0 else stair+(1.85 if ground else 0)
		var b:float=stair-(1.85 if ground else 0) if side<0 else width
		box((a+b)/2,.3,7.59,b-a,.6,.2,trim)
		box((a+b)/2,1,7.59,b-a,.09,.19,wood)
		for i in range(ceili((b-a)/.52)):box(a+i*.52,.77,7.59,.045,.46,.045,edge)
	for i in range(0,int(width),4):
		if absf(stair-i)>2.2:box(i,1.67,7.59,.26,3.34,.29,wall)
	for z in [3.67,7.02]:
		box(width/2,.012,z,width,.012,.12,trim)
		box(width/2,.013,z+.12,width,.013,.035,"ba8651")
	if ground:
		box(stair,-.13,9.2,5,.24,3.3,"b7ac98")
		for s in [-1,1]:
			box(stair+s*2.12,1.7,7.65,.42,3.4,.52,wall)
			box(stair+s*2.12,.32,7.65,.64,.64,.7,trim)


func build(room:Node2D) -> Dictionary:
	parts=[]
	width=room.dimensions.x/24.0
	depth=room.dimensions.y/24.0
	var id:String=room.state.building
	style=room.life_layout
	if style.is_empty():
		if room.state.kind=="corridor":style="corridor"
		elif id=="STORY_HOUSE":style="house"
		elif id=="STORY_SEAL":style="seal"
		elif id=="B06":style="library"
		elif id=="B02":style="lab"
		elif id=="B15" and room.state.floor==4:style="ritual"
		elif room.is_office:style="office"
		else:style="class"
	var hall:=style=="corridor"
	if room.building.has("shafts"):
		var school:=preload("res://school_3d.gd").new()
		if hall:school.hall_plan(room)
		else:school.room_plan(room)
		return {"style":style,"width":width,"depth":depth,"parts":school.parts,"books":school.books}
	var dark:=style in ["seal","ritual"]
	var stone:=style in ["lab","corridor","print","cafeteria"]
	var floor_color:="344053" if dark else ("b2c3be" if stone else "c29462")
	var wall:="263244" if dark else ("b4714d" if style=="house" else "e6dbbf")
	var trim:="755539" if dark else ("56817b" if stone else "87634d")
	var single:bool=id in ["STORY_HOUSE","STORY_SEAL","B03","B09","B10"]
	var rear:=3.0 if hall else 0.0
	var front:=7.65 if hall else depth
	box(width/2,-.12,(front+rear)*.5,width,.24,front-rear,floor_color)
	for i in range(1,ceili(width)):
		box(i,.002,(front+rear)*.5,.014,.003,front-rear,"7b948f" if stone else "98724e")
	for i in range(int(rear)+1,ceili(front)):
		box(width/2,.003,i,width,.003,.014,"94a49b" if stone else "aa8054")
	if not hall:partition(0,width,0,wall,trim)
	for side in [0,width]:
		if not hall and not single and side==width:continue
		box(side,1.7,(rear+front)/2,.16,3.4,front-rear,wall)
		box(side,.48,(rear+front)/2,.21,.96,front-rear,trim)
		box(side,3.28,(rear+front)/2,.31,.19,front-rear,wood)
		for z in range(1,int(front-rear),3):
			box(side,1.6,rear+z,.23,3.2,.18,trim)
			if not hall and not dark:
				box(side+.13,1.94,z+1,.075,1.72,1.72,"91bccb")
				box(side+.19,1.05,z+1,.22,.12,1.95,ivory)
				box(side+.19,1.95,z+1,.08,1.8,.066,ivory)
				box(side+.19,1.96,z+1,.08,.055,1.8,ivory)
	if not hall:
		partition(0,width,front,wall,trim)
	if hall:
		gallery(room,wall,trim)
	elif dark:
		for i in range(9):
			box(width*.5+(i-4)*1.35,1.66,.19,.35,3.36,.46,"49526b")
			box(width*.5+(i-4)*1.35,2.12,.45,.13,1.64,.06,"9ddbe7")
		box(width*.5,.29,2.65,2.6,.58,.86,edge)
		box(width*.5,.63,2.65,2.8,.13,.95,"b89457")
		for i in range(24):
			var a:=TAU*i/24.0
			box(width*.5+cos(a)*2.44,.025,depth*.57+sin(a)*2.44,.22,.04,.22,"a1dcef")
	elif style=="house":
		desk(6.46,4.89,2.5,1,false)
		shelf(2,.58,2,.7)
		window(6,.16,3.3)
		box(9,1.6,.16,1.3,1.9,.06,"6a3645")
	else:
		window(1.8,.14,2.25)
		window(width-1.8,.14,2.25)
		if style in ["class","lab","office","library"]:
			box(width/2,1.76,.13,width*.43,1.75,.12,"865737")
			box(width/2,1.76,.21,width*.43-.18,1.57,.06,"244944")
			for i in range(5):box(width/2-1.3,2.25-.16*i,.25,1.8-i*.19,.025,.02,"c7d6c7")
		if style=="library":
			for x in [3.44,5.31,7.18]:shelf(x,2.62,1.58,.55)
		if style=="lab":
			for x in [2,4,6,8,10]:
				box(x,.55,.64,1.94,1,.75,"547779")
				box(x,1.08,.64,2,.08,.81,ivory)
				for i in range(3):box(x+i*.29-.3,1.26,.62,.15,.28,.16,book_colors[(i+x)%5])
		if style=="gym":
			for s in [-1,1]:
				box(width*.5+s*5.45,1.42,5.6,.12,2.85,.12,edge)
				box(width*.5+s*5.45,2.8,5.6,1.47,.88,.09,ivory)
				box(width*.5+s*5.45,2.52,5.9,.58,.07,.54,"b44c36")
	var boxes:Array=room.blockers if not room.life_layout.is_empty() else room.furniture_footprints
	for i in range(boxes.size()):
		var r:Rect2=boxes[i]
		var x:=r.get_center().x/24
		var z:=r.get_center().y/24
		var w:=r.size.x/24
		var d:=r.size.y/24
		match style:
			"dorm":
				if i<3:
					box(x,.3,z,w,.56,d,wood)
					box(x,.62,z,w,.13,d,ivory)
					box(x,.74,z-d*.33,w*.8,.13,.58,"fbf1e3")
					box(x,.74,z+d*.14,w,.14,d*.68,"587685")
				elif i<6:desk(x,z,w,d,true)
				else:box(x,1,z,w,2,d,"ac9167")
			"warehouse","equipment":
				if i==0:shelf(x,z,w,d)
				else:
					box(x,.58,z,w,1.16,d,"a2764c")
					box(x,.59,z,w+.02,.13,d+.02,edge)
					box(x,1.17,z,w*.1,.05,d,edge)
			"cafeteria":
				desk(x,z,w,d,false)
				if i>0:
					for s in [-1,1]:box(x,.25,z+s*d*.51,w*.9,.5,.25,"517977")
				else:
					for k in range(6):box(x-2.6+k, .82,z,.62,.12,.51,ivory)
			"print":
				box(x,.51,z,w,1.02,d,edge)
				box(x,1.12,z,w*.87,.21,d*.9,ivory)
				box(x,1.25,z,w*.45,.07,d*.48,"9ab4c0")
			"auditorium":
				box(x,.25,z,w,.5,d,wood if i==0 else "90443d")
				if i>2:box(x,.78,z+d*.44,w,.62,.12,"783746")
			"gym":box(x,.25,z,w,.5,d,wood)
			"office":desk(x,z,w,d,false)
			_:desk(x,z-d*.17,w*.96,d*.55,true)
	if single:
		for door:Dictionary in room.portals:
			var z:float=door.at.y/24
			box(width-.13,1.2,z,.14,2.4,1.44,wood)
			box(width-.22,1.75,z,.08,.6,.94,"9fc5cc")
			box(width-.25,1,z+.5,.12,.09,.09,"edc37b")
	return {"style":style,"width":width,"depth":depth,"parts":parts}