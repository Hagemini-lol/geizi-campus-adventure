extends RefCounted
# A floor is one metre-based coordinate space. Only the occupied room runs NPC logic.
const JOIN:=3.0
const STANDALONE:=["STORY_SEAL","STORY_HOUSE","B03","B09","B10"]
var doors:=preload("res://portal_doors.gd").new()
var plans:Dictionary={}
var worker:RefCounted
var loading:Dictionary={}
var group:Node3D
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
var plates:Dictionary={}
var far_rooms:Dictionary={}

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
	var deep:float=spec.get("depth_world",clampf(w,11,16))
	if spec.get("end",0)!=0:
		if spec.end>0:left+=size;size=-size
		return [Vector2(left,spec.front-deep),Vector2(size/d,deep/w)]
	return [Vector2(left,JOIN-deep),Vector2(size/d,deep/w)]

func clear()->void:
	for job:String in loading:worker.discard(job)
	loading.clear()
	if is_instance_valid(group):
		group.hide()
		group.queue_free()
		group=null
	chunks.clear()
	plans.clear()
	doors.leaves.clear()
	doors.locks.clear()
	plates.clear()
	far_rooms.clear()
	panels.clear()
	openings.clear()
	near_cell=-9999
	level_key=""
	active=-1
	camera_shift=Vector3.ZERO

func enter(host:Node3D,room:Node2D,layout:Dictionary,focus:=INF)->void:
	var state:Dictionary=room.state
	var key:String=state.building+"/"+str(state.floor)
	var same:=key==level_key
	if not same:clear()
	if not group:
		group=Node3D.new()
		host.indoors.add_child(group)
	worker=host.rooms
	level_key=key
	doors.states=host.seams.states
	if not chunks.has("roof"):
		var single:bool=state.building in STANDALONE
		var w:float=layout.width if single else room.building.width_pixels/24
		var d:float=layout.depth if single else 21.0
		var start:float=0 if single else -16.0
		var ceiling:Array=[[w/2,3.48,start+d/2,w,.16,d,"f0f2ef"]]
		if room.building.has("shafts"):
			ceiling=[[w/2,3.48,5.325,w,.16,4.65,"f0f2ef"]]
			for r:Dictionary in room.building.floors[state.floor-1].rooms:
				if r.front>7.65:ceiling.append([(r.span[0]+r.span[1])*.5,3.48,(r.front+7.65)*.5,r.span[1]-r.span[0],.16,r.front-7.65,"f0f2ef"])
			var edge:=0.0
			for x:float in room.building.shafts:
				ceiling.append([(edge+x-2.2)/2,3.48,-6.5,x-2.2-edge,.16,19,"f0f2ef"])
				edge=x+2.2
			ceiling.append([(edge+w)/2,3.48,-6.5,w-edge,.16,19,"f0f2ef"])
		for x in range(2,int(w),4):
			if room.building.has("shafts") and room.building.shafts.any(func(v:float):return absf(x-v)<3.6):continue
			ceiling.append([x,3.32,start+d*.5,.12,.12,d,"c6c9c6"])
			for z in ([21] if room.building.has("shafts") else range(2,int(d),4)):
				ceiling.append([x+1.35,3.34,start+z,1.43,.13,.46,"756d60"])
				ceiling.append([x+1.35,3.25,start+z,1.31,.06,.34,"fff6cb"])
		cover=host.batch(group,ceiling)
		chunks["roof"]=cover
	room_style=layout.style
	if state.building in STANDALONE:
		if not chunks.has("house"):chunks["house"]=host.batch(group,layout.parts)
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
		plans[-1]=plan
		chunks["hall"]=host.batch(group,plan.parts)
		if room.building.has("shafts"):doors.attach_floor(host,self,row)
		for door:Dictionary in hall.portals:
			if door.action!="room":continue
			if room.building.has("shafts"):
				if door.side=="front":signboard(host,hall,door)
				continue
			var x:float=door.at.x/24
			openings.append(Vector3(x,0,JOIN))
			var panel:Node3D=host.batch(group,[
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
	stream(host,room,focus)
	if active>=0 and row.rooms[active].get("wc",false):doors.lock_stalls(room,row.rooms[active])

func preview(host:Node3D,room:Node2D,index:int)->Node2D:
	var scene:=preload("res://interior_scene.gd").new()
	var state:Dictionary={"building":room.state.building,"floor":room.state.floor,"kind":"corridor" if index<0 else "classroom"}
	if index>=0:state.room=index
	scene.setup(room.info,state,"",host.game,true)
	return scene

func stream(host:Node3D,room:Node2D,focus:=INF,requested:=-1)->void:
	if not chunks.has("hall"):return
	var player:=point(host.game.player.position/24)
	if focus!=INF:player.x=focus
	var cell:=floori(player.x/4)
	if cell==near_cell:return
	near_cell=cell
	var row:Dictionary=room.building.floors[room.state.floor-1]
	var enclosed:bool=active>=0 and room.building.has("shafts") and not doors.visible_room(row.rooms[active])
	var limit:=64. if focus==INF else 34.
	var budget:=1
	var submissions:=2
	var rooms:Array=row.rooms.duplicate()
	rooms.sort_custom(func(a:Dictionary,b:Dictionary):return absf(a.span[0]+a.span[1]-player.x*2)<absf(b.span[0]+b.span[1]-player.x*2))
	for spec:Dictionary in rooms:
		var index:=int(spec.index)
		var gap:=maxf(spec.span[0]-player.x,player.x-spec.span[1])
		var ahead:float=player.x+host.forecast.x
		if focus==INF:gap=minf(gap,maxf(spec.span[0]-ahead,ahead-spec.span[1]))
		if chunks.has(index) and gap<limit+20.:gap=minf(gap,limit)
		if room.building.has("shafts") and not far_rooms.has(index):
			var shell:=preload("res://school_3d.gd").new()
			var end:float=spec.span[1]
			var left:float=spec.span[0]
			var rear:float=spec.front-spec.depth_world
			shell.tiles(left,end,rear,3.)
			shell.wall(left,end,rear)
			shell.sidewall(left,rear,3.)
			shell.sidewall(end,rear,3.)
			if spec.end!=0:
				shell.tiles(left,end,3.,spec.front)
				shell.wall(left,end,spec.front)
				var entry:float=spec.front_door_x
				shell.sidewall(entry,3.,4.25)
				shell.sidewall(entry,6.43,spec.front)
			var proxy:Node3D=host.batch(group,shell.parts)
			chunks["proxy"+str(index)]=proxy
			far_rooms[index]=proxy
		var shut:bool=room.building.has("shafts") and (enclosed or not doors.visible_room(spec)) and index!=active
		var job:=level_key+"/"+str(index)
		if far_rooms.has(index):far_rooms[index].visible=(not chunks.has(index) or shut or gap>limit) and active!=index
		if loading.has(job) and (shut or gap>limit or index==active or index==requested):
			worker.discard(job)
			loading.erase(job)
		if shut:gap=INF
		if gap>limit and chunks.has(index) and active!=index:
			chunks[index].hide()
			chunks[index].queue_free()
			chunks.erase(index)
			plans.erase(index)
			if spec.get("wc",false):
				for j in range(6):doors.leaves.erase(doors.key(index,"wc"+str(j)))
			plates.erase(index)
		if (gap>limit and index!=active) or chunks.has(index):continue
		var plan:Dictionary={}
		if room.building.has("shafts") and index!=active and index!=requested:
			if not loading.has(job):
				if submissions>0:
					var snapshot:=preview(host,room,index)
					worker.request(job,snapshot,spec)
					loading[job]=true
					snapshot.free()
					submissions-=1
				near_cell=-9999
				continue
			if budget>0:plan=worker.poll(job)
			if plan.is_empty():
				near_cell=-9999
				continue
			loading.erase(job)
			budget-=1
		elif index==active:plan=host.layout
		else:
			var local:=preview(host,room,index)
			plan=preload("res://room_3d.gd").new().build(local)
			local.free()
		if far_rooms.has(index):far_rooms[index].hide()
		plans[index]=plan
		chunks[index]=host.batch(group,placed_parts(spec,plan))
		if plan.has("books"):
			for book:Array in plan.books:
				var label:=Label3D.new()
				label.text=["金太阳练习册","语文","数学","英语","物理","化学","生物"][book[3]]
				label.font=host.game.ui_font
				label.font_size=42
				label.outline_size=0
				label.pixel_size=.00074
				label.modulate=Color("253754")
				label.rotation=Vector3(-PI/2,-PI/2 if spec.class10 else PI/2,0)
				label.position=Vector3(spec.span[1]-book[2] if spec.end>0 else spec.span[0]+book[2],book[1],spec.front-spec.depth_world+book[0]*spec.depth_world/spec.deep)
				label.visibility_range_end=3.8
				chunks[index].add_child(label)
		if spec.class10 or spec.get("wc",false):host.supplies.mount(host,chunks[index],spec,level_key+"/"+str(index))
		if spec.get("wc",false):doors.stalls(host,self,spec)
		if room.building.has("shafts"):
			chunks[index].visibility_range_end=112.
			chunks[index].visibility_range_end_margin=3.
			if not spec.get("office",false):
				var key:=level_key+"/"+str(index)
				var lit:ShaderMaterial=host.lighting.classroom(spec,key)
				chunks[index].material_override=lit
				plates[index]=lit
		if spec.class10 and spec.get("end",0)==-1:chalk_titles(chunks[index],spec,host.game.ui_font)

func chalk_titles(parent:Node3D,spec:Dictionary,font:Font)->void:
	var headings:=["化学 · 班主任 老敏子","英语 老美子 · 物理 马小","十班园地","语文 萱子 · 数学 kb","生物 大鹅"]
	for i in range(headings.size()):
		var label:=Label3D.new()
		label.text=headings[i]
		label.font=font
		label.font_size=56
		label.outline_size=0
		label.pixel_size=.0022
		label.modulate=Color(["ffc487","9fd3ee","f5a8ae","b5df8b","ffdb83"][i])
		label.rotation.y=PI/2
		label.position=Vector3(spec.span[0]+.277,2.53,spec.front-spec.depth_world*.54+(2-i)*1.22)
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
	for i:int in plates:plates[i].set_shader_parameter("actor",host.hero.position if i==active else Vector3(500,0,500))
	camera_shift=camera_shift.lerp(Vector3.ZERO,1-exp(-delta*10))
	for i in range(panels.size()):
		var door:Node3D=panels[i]
		var open:bool=host.hero.position.distance_to(openings[i])<2.65 or (host.hero.position+camera_shift).distance_to(openings[i])<2.65
		door.position.z=JOIN-.17 if open else JOIN
		door.position.x=move_toward(door.position.x,openings[i].x+(1.41 if open else 0.0),delta*6.7)

func switch_target(host:Node3D)->Dictionary:
	if not host.indoors.visible:return {}
	var door:=doors.target(host,active)
	if active<0 or not plates.has(active):return door
	var scene:Node2D=host.game.terrain.current_scene
	if not scene.building.has("shafts"):return {}
	var spec:Dictionary=scene.building.floors[scene.state.floor-1].rooms[active]
	var aim:Vector3=-host.view.global_basis.z
	var best:=.16
	var result:Dictionary=door
	var mask:Vector4=host.lighting.masks.get(level_key+"/"+str(active),Vector4.ONE)
	for i in range(4):
		var local:=Vector2(2.4+i*.18,spec.deep-.17)
		if spec.end!=0:
			var bay:float=spec.span[1]-spec.span[0]
			local=Vector2(bay-.238,spec.entry_at-2.18*spec.deep/spec.depth_world+i*.18)
		var side:float=spec.span[1]-local.x if spec.end>0 else spec.span[0]+local.x
		var goal:=Vector3(side,1.32,spec.front-spec.depth_world+local.y*spec.depth_world/spec.deep)
		var delta:Vector3=goal-host.view.position
		if delta.length()>2.45 or delta.dot(aim)<0:continue
		var error:=delta.cross(aim).length()
		if error<best:
			best=error
			result={"action":"light","at":host.game.player.position,"bank":i,"name":("打开" if mask[i]<.5 else "关闭")+["第一排灯","第二排灯","第三排灯","讲台灯"][i]}
	return result

func toggle_light(host:Node3D,index:int)->void:
	if not plates.has(active):return
	var key:=level_key+"/"+str(active)
	var mask:Vector4=host.lighting.masks.get(key,Vector4.ONE)
	mask[index]=1.-mask[index]
	host.lighting.masks[key]=mask
	plates[active].set_shader_parameter("on",mask)

func signboard(host:Node3D,hall:Node2D,door:Dictionary)->void:
	var spec:Dictionary=hall.building.floors[hall.state.floor-1].rooms[door.room]
	var board:Node3D=host.batch(group if group else host.indoors,[[0,0,0,.092,.48,.98,"795134"],[0,0,-.48,.15,.54,.067,"42291e"],[0,.225,0,.108,.038,.93,"ce9853"],[0,-.225,0,.108,.038,.93,"ce9853"]])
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
