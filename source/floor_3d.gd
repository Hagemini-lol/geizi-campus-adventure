extends RefCounted
# A floor is one metre-based coordinate space. Only the occupied room runs NPC logic.
const JOIN:=3.0
const STANDALONE:=["STORY_SEAL","STORY_HOUSE","B03","B09","B10"]
var chunks:Dictionary={}
var active:=-1
var origin:=Vector2.ZERO
var scale2:=Vector2.ONE
var level_key:=""
var openings:Array=[]
var panels:Array=[]
var near_cell:=-9999
var camera_shift:=Vector3.ZERO
var room_style:=""
var cover:Node3D
var hall_width:=0.0

func configure(game:Node2D)->void:
	# Author doors once, using the same normalised location as the room-side trigger.
	for entry:Dictionary in game.interior_info.entrances:
		if entry.id in STANDALONE:continue
		var building:Dictionary=game.interior_info.buildings[entry.id]
		for row:Dictionary in building.floors:
			for spec:Dictionary in row.rooms:
				var use: String=spec.get("life_layout","")
				if row.rooms.size()==1:
					spec.span=[float(building.stairs_center_x)/24-21.8,float(building.stairs_center_x)/24-3.4]
				var a:float=spec.span[0]
				var b:float=spec.span[1]
				var front:=265.0/912 if spec.class10 else (352.0 if use.is_empty() else 350.0)/1024
				var rear:=(900.0 if use.is_empty() else 885.0)/1024
				# Converted classrooms may have inherited a single-door template.
				spec.front_door_x=null if use in ["warehouse","dorm"] else lerpf(a,b,front)
				spec.rear_door_x=null if spec.class10 else lerpf(a,b,rear)
		preload("res://school_plan.gd").arrange(building,entry.id)
	var lab:Dictionary=game.interior_info.buildings.B02.floors[0].rooms[int(game.story_system.data.lab_room)]
	game.story_system.observed_door_x=lab.front_door_x*24

func point(p:Vector2)->Vector2:
	return p if active<0 else origin+Vector2(p.y,p.x)*scale2

func inverse(p:Vector2)->Vector2:
	if active<0:return p
	var q:=(p-origin)/scale2
	return Vector2(q.y,q.x)

func frame(spec:Dictionary,w:float,d:float)->Array:
	var left:float=spec.span[0]
	var size:float=spec.span[1]-left
	# Keep each room inside its wall bay. Larger halls use the entire wing.
	var deep:float=spec.get("deep",clampf(w,11,16))
	if spec.get("end",0)!=0:
		if spec.end>0:left+=size;size=-size
		return [Vector2(left,7.65-deep),Vector2(size/d,deep/w)]
	return [Vector2(left,JOIN-deep),Vector2(size/d,deep/w)]

func clear()->void:
	for node:Node in chunks.values():node.queue_free()
	chunks.clear()
	panels.clear()
	openings.clear()
	near_cell=-9999
	level_key=""
	active=-1
	camera_shift=Vector3.ZERO

func enter(host:Node3D,room:Node2D,layout:Dictionary)->void:
	var state:Dictionary=room.state
	var key:String=state.building+"/"+str(state.floor)
	var same:=key==level_key
	if not same:clear()
	level_key=key
	if not chunks.has("roof"):
		var single:bool=state.building in STANDALONE
		var w:float=layout.width if single else room.building.width_pixels/24
		var d:float=layout.depth if single else 21.0
		var start:float=0 if single else -13.0
		var ceiling:Array=[[w/2,3.54,start+d/2,w,.28,d,"f0f2ef"]]
		if room.building.has("shafts"):
			ceiling=[[w/2,3.54,5.5,w,.28,5,"f0f2ef"]]
			var edge:=0.0
			for x:float in room.building.shafts:
				ceiling.append([(edge+x-2.2)/2,3.54,-5.,x-2.2-edge,.28,16,"f0f2ef"])
				edge=x+2.2
			ceiling.append([(edge+w)/2,3.54,-5.,w-edge,.28,16,"f0f2ef"])
		for x in range(2,int(w),4):
			if room.building.has("shafts") and room.building.shafts.any(func(v:float):return absf(x-v)<3.6):continue
			ceiling.append([x,3.32,start+d*.5,.12,.12,d,"c6c9c6"])
			for z in range(2,int(d),4):
				ceiling.append([x+1.35,3.34,start+z,1.43,.13,.46,"756d60"])
				ceiling.append([x+1.35,3.25,start+z,1.31,.06,.34,"fff6cb"])
		cover=host.batch(host.indoors,ceiling)
		chunks["roof"]=cover
	room_style=layout.style
	if state.building in STANDALONE:
		if chunks.is_empty():chunks["house"]=host.batch(host.indoors,layout.parts)
		return
	active=int(state.get("room",-1)) if state.kind=="classroom" else -1
	var row:Dictionary=room.building.floors[state.floor-1]
	if active>=0:
		var f:=frame(row.rooms[active],layout.width,layout.depth)
		origin=f[0];scale2=f[1]
	if not chunks.has("hall"):
		var hall:Node2D=room if active<0 else preview(host,room,-1)
		var plan:Dictionary=layout if active<0 else preload("res://room_3d.gd").new().build(hall)
		hall_width=plan.width
		chunks["hall"]=host.batch(host.indoors,plan.parts)
		for door:Dictionary in hall.portals:
			if door.action!="room":continue
			if room.building.has("shafts"):
				if door.side=="front":signboard(host,hall,door)
				continue
			var x:float=door.at.x/24
			openings.append(Vector3(x,0,JOIN))
			var panel:Node3D=host.batch(host.indoors,[
				[0,1.18,0,1.34,2.36,.085,"714630"],[0,1.76,.049,.94,.66,.023,"89b4b6"],
				[0,.65,.05,1.02,.84,.028,"89593c"],[.49,1.05,.1,.17,.055,.09,"edbd68"]])
			panel.position=Vector3(x,0,JOIN)
			panels.append(panel)
			chunks["door"+str(panels.size())]=panel
		if hall!=room:hall.free()
	near_cell=-9999
	if same and not room.building.has("shafts"):
		var delta:Vector2=Vector2(host.hero.position.x,host.hero.position.z)-point(host.game.player.position/24)
		if delta.length()<4 and absf(delta.x)<.72:camera_shift=Vector3(delta.x,0,delta.y)
	stream(host,room)

func preview(host:Node3D,room:Node2D,index:int)->Node2D:
	var scene:=preload("res://interior_scene.gd").new()
	var state:Dictionary={"building":room.state.building,"floor":room.state.floor,"kind":"corridor" if index<0 else "classroom"}
	if index>=0:state.room=index
	scene.setup(room.info,state,"",host.game,true)
	return scene

func stream(host:Node3D,room:Node2D)->void:
	if not chunks.has("hall"):return
	var player:=point(host.game.player.position/24)
	var cell:=floori(player.x/4)
	if cell==near_cell:return
	near_cell=cell
	var row:Dictionary=room.building.floors[room.state.floor-1]
	for spec:Dictionary in row.rooms:
		var index:=int(spec.index)
		var gap:=maxf(spec.span[0]-player.x,player.x-spec.span[1])
		if gap>23 and chunks.has(index) and active!=index:
			chunks[index].queue_free()
			chunks.erase(index)
		if (gap>17 and index!=active) or chunks.has(index):continue
		var local:Node2D=room if active==index else preview(host,room,index)
		var plan:Dictionary=host.layout if local==room else preload("res://room_3d.gd").new().build(local)
		chunks[index]=host.batch(host.indoors,placed_parts(spec,plan))
		if spec.class10 and spec.get("end",0)==-1:chalk_titles(chunks[index],spec,host.game.ui_font)
		if local!=room:local.free()

func chalk_titles(parent:Node3D,spec:Dictionary,font:Font)->void:
	var headings:=["班级公约","值日安排","十班园地","每周之星","读书角"]
	for i in range(headings.size()):
		var label:=Label3D.new()
		label.text=headings[i]
		label.font=font
		label.font_size=56
		label.outline_size=0
		label.pixel_size=.0039
		label.modulate=Color(["ffc487","9fd3ee","f5a8ae","b5df8b","ffdb83"][i])
		label.rotation.y=PI/2
		label.position=Vector3(spec.span[0]+.277,2.53,7.65-spec.deep*.54+(2-i)*1.22)
		parent.add_child(label)

func placed_parts(spec:Dictionary,plan:Dictionary)->Array:
	var f:=frame(spec,plan.width,plan.depth)
	var base:Vector2=f[0]
	var ratio:Vector2=f[1]
	var parts:Array=[]
	for b:Array in plan.parts:
		parts.append([base.x+ratio.x*b[2],b[1],base.y+ratio.y*b[0],absf(ratio.x)*b[5],b[4],ratio.y*b[3],b[6]])
	return parts

func tick(host:Node3D,room:Node2D,delta:float)->void:
	stream(host,room)
	camera_shift=camera_shift.lerp(Vector3.ZERO,1-exp(-delta*10))
	for i in range(panels.size()):
		var door:Node3D=panels[i]
		var open:bool=host.hero.position.distance_to(openings[i])<2.65 or (host.hero.position+camera_shift).distance_to(openings[i])<2.65
		door.position.z=JOIN-.17 if open else JOIN
		door.position.x=move_toward(door.position.x,openings[i].x+(1.41 if open else 0.0),delta*6.7)

func signboard(host:Node3D,hall:Node2D,door:Dictionary)->void:
	var spec:Dictionary=hall.building.floors[hall.state.floor-1].rooms[door.room]
	var board:Node3D=host.batch(host.indoors,[[0,0,0,.092,.48,.98,"795134"],[0,0,-.48,.15,.54,.067,"42291e"],[0,.225,0,.108,.038,.93,"ce9853"],[0,-.225,0,.108,.038,.93,"ce9853"]])
	board.position=Vector3(door.at.x/24+.96,2.25,3.5)
	if door.end!=0:
		board.position=Vector3(spec.front_door_x-door.end*.51,2.31,3.81)
		board.rotation.y=-door.end*PI/2
	for sign in [-1,1]:
		var label:=Label3D.new()
		label.font=host.game.ui_font
		label.text=str(spec.name).get_slice("（",0)
		label.font_size=48
		label.pixel_size=minf(.0052,.017/maxi(1,label.text.length()))
		label.modulate=Color("ffe4af")
		label.position.x=sign*.054
		label.rotation.y=sign*PI/2
		board.add_child(label)
	chunks["sign"+str(door.room)]=board
