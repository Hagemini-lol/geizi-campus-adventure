extends RefCounted
# Keep the Blender landscaping, replace placeholder shells with the live building plans.
var ground:=preload("res://grounds_3d.gd").new()
var entries:Dictionary={}
var sectors:Dictionary={}
var loaded:Dictionary={}
var shell_nodes:Dictionary={}
var last_cell:=Vector2i(-999,-999)
var previous:="new"
var world:=Node3D.new()

func setup(host:Node3D)->void:
	host.add_child(world)
	ground.setup(world,host.game)
	host.batch(world,ground.fixtures())
	var horizon:Array=[[160,-.72,180,760,.5,800,"798961"]]
	for a in range(-110,475,9):
		for b in [-8,329]:
			var h:=4.7+sin(a*3.2)*1.1
			horizon.append([b,h*.5,a,12,h,13,"607e54"])
			horizon.append([a,h*.5,b*1.11,13,h,12,"66855d"])
	host.batch(world,horizon)
	for e:Dictionary in host.game.interior_info.entrances:
		entries[e.id]=e
	var skip:=false
	for part:Array in host.assets.groups.campus:
		var m:Array=part[1]
		if part[0] in ["boxe3c694","boxdca678"]:
			skip=false
			for e:Dictionary in entries.values():
				if absf(e.box[0]+e.box[2]/2-m[3])<.01 and absf(e.box[1]+e.box[3]/2+m[7])<.01:
					skip=true
					break
		if part[0]=="box957663":skip=false
		if skip:continue
		if part[0]=="box957663" and (m[0]<1.5 or absf(m[3]-151.32)<.2):continue
		if part[0]=="boxfaf2d7":continue
		var cell:=Vector2i(floori(m[3]/32),floori(-m[7]/32))
		if maxf(absf(m[0]),absf(m[5]))>26:cell=Vector2i(-1,-1)
		if not sectors.has(cell):sectors[cell]=[]
		sectors[cell].append(part)

func update(host:Node3D)->void:
	var state:Dictionary=host.game.interior_state
	var id:String=state.get("building","")
	world.visible=id.is_empty() or host.floor_view.chunks.has("hall")
	if not world.visible:return
	world.transform=Transform3D.IDENTITY
	if id!="":
		var e:Dictionary=entries[id]
		if absf(e.door[0]-e.box[0])<.1:world.rotation.y=PI/2
		var landing:=Vector3(host.game.terrain.current_scene.building.stairs_center_x/24,-.13-(state.floor-1)*3.65,7.62)
		world.position=landing-world.basis*Vector3(e.door[0],0,e.door[1])
	var at:Vector3=world.transform.affine_inverse()*host.hero.position
	var cell:=Vector2i(floori(at.x/12),floori(at.z/12))
	ground.pump()
	if cell==last_cell and previous==id:return
	ground.update(at)
	last_cell=cell
	previous=id
	for key:Vector2i in sectors:
		var distance:=Vector2(at.x,at.z).distance_to(Vector2(key)*32+Vector2(16,16))
		if key!=Vector2i(-1,-1) and distance>141:
			if loaded.has(key):
				loaded[key].queue_free()
				loaded.erase(key)
		elif not loaded.has(key):
			var node:=Node3D.new()
			world.add_child(node)
			host.assemble(node,sectors[key])
			loaded[key]=node
	for e:Dictionary in entries.values():
		var b:Array=e.box
		var dist:=Vector2(at.x,at.z).distance_to(Vector2(clampf(at.x,b[0],b[0]+b[2]),clampf(at.z,b[1],b[1]+b[3])))
		if dist>143 or e.id==id:
			if shell_nodes.has(e.id):
				shell_nodes[e.id].queue_free()
				shell_nodes.erase(e.id)
		elif not shell_nodes.has(e.id):
			var building:Dictionary=host.game.interior_info.buildings[e.id]
			var block:Node3D=host.batch(world,facade(e,building.floors.size()))
			if building.has("shafts"):
				var hall:=preload("res://interior_scene.gd").new()
				hall.setup(host.game.interior_info,{"building":e.id,"floor":1,"kind":"corridor"},"",host.game,true)
				var preview:=preload("res://room_3d.gd").new().build(hall)
				var vestibule:Node3D=host.batch(block,preview.parts)
				vestibule.name="Lobby"
				vestibule.position=Vector3(e.door[0]-building.stairs_center_x/24,.082,e.door[1]-7.62)
				hall.free()
			var label:=Label3D.new()
			label.font=host.game.ui_font
			label.font_size=56
			label.pixel_size=.008
			label.modulate=Color("ffe8ad")
			label.text=building.name
			label.position=Vector3(e.door[0],3.24,e.door[1])
			if absf(e.door[0]-b[0])<.1:label.rotation.y=-PI/2
			label.position+=label.basis.z*2.06
			block.add_child(label)
			shell_nodes[e.id]=block
		if not shell_nodes.has(e.id):continue
		var lobby:Node3D=shell_nodes[e.id].get_node_or_null("Lobby")
		if lobby==null:continue
		var door_distance:=Vector2(at.x-e.door[0],at.z-e.door[1]).length()
		var rooms:Node3D=lobby.get_node_or_null("Rooms")
		if door_distance>33 and rooms!=null:rooms.queue_free()
		if door_distance<26 and rooms==null:
			rooms=Node3D.new()
			rooms.name="Rooms"
			lobby.add_child(rooms)
			var plan:Dictionary=host.game.interior_info.buildings[e.id]
			var center:float=plan.stairs_center_x/24
			for spec:Dictionary in plan.floors[0].rooms:
				if spec.span[1]<center-6 or spec.span[0]>center+6:continue
				var local:=preload("res://interior_scene.gd").new()
				local.setup(host.game.interior_info,{"building":e.id,"floor":1,"kind":"classroom","room":int(spec.index)},"",host.game,true)
				var model:=preload("res://room_3d.gd").new().build(local)
				host.batch(rooms,host.floor_view.placed_parts(spec,model))
				local.free()

func facade(e:Dictionary,floors:int)->Array:
	var b:Array=e.box
	var w:float=b[2]
	var d:float=b[3]
	var x:float=b[0]+w/2
	var z:float=b[1]+d/2
	var h:=floors*3.65
	var brick:="c16a4b" if e.id!="B03" else "9eaaaa"
	var roof:String={"B01":"3077bb","B02":"3679be","B03":"899398","B05":"b85238","B12":"444e5c","B13":"b4a685","B15":"65768a"}.get(e.id,"af493b")
	var west:bool=absf(e.door[0]-b[0])<.1
	var school:bool=e.id in preload("res://school_plan.gd").TEACHING
	var setback:=5.4 if school else 3.4
	var parts:Array=[[x,h+.17,z,w+.85,.34,d+.85,"efe2cf"],[x,h+.5,z,w+.58,.34,d+.58,roof]]
	if h>3.43:parts.append([x,(h+3.43)/2,z,w,h-3.43,d,brick])
	if west:
		parts.append([x+setback/2,1.72,z,w-setback,3.44,d,brick])
		for s in [-1,1]:
			var edge:float=z+s*d/2
			var line:float=e.door[1]+s*2
			parts.append([b[0]+setback/2,1.72,(edge+line)/2,setback,3.44,absf(edge-line),brick])
	else:
		if school:
			for side in [-1,1]:parts.append([x+side*w*.5,1.72,z,.22,3.44,d,brick])
			parts.append([x,1.72,b[1],w,3.44,.2,brick])
			for side in [-1,1]:
				var field:float=w/2-9
				parts.append([x+side*(9+field*.5),1.72,b[1]+d-5.8,field,3.44,.2,"f0e8d9"])
		else:parts.append([x,1.72,z-setback/2,w,3.44,d-setback,brick])
		for s in [-1,1]:
			var edge:float=x+s*w/2
			var line:float=e.door[0]+s*2
			parts.append([(edge+line)/2,1.72,b[1]+d-(.12 if school else setback/2),absf(edge-line),3.44,.24 if school else setback,brick])
	for i in range(1,ceili(d/1.45)):
		parts.append([x,h+.73,z-d*.5+i*1.45,w+.17,.16,.14,roof])
	for i in range(0,int(w),10):
		parts.append([b[0]+i,h+.85,z,1.24,.54,1.16,"818b90"])
		parts.append([b[0]+i,h+1.18,z,1.45,.15,1.33,"485868"])
	for level in range(floors):
		var y:=level*3.65
		if level>0:parts.append([x,y+.24,z,w+.34,.39,d+.34,"ebd9b4"])
		for s in [-1,1]:
			for i in range(int(w/3.2)):
				var a:float=b[0]+1.6+i*3.2
				if not west and level==0 and s==1 and absf(a-e.door[0])<3.05:continue
				var t:float=z+s*d/2
				parts.append([a,y+1.96,t,2.34,1.86,.15,"537886"])
				parts.append([a,y+1.96,t,.085,1.86,.2,"e7e0cb"])
				parts.append([a,y+2.46,t,2.35,.065,.2,"e7e0cb"])
				parts.append([a,y+1,t,2.57,.115,.38,"fff1cd"])
			for i in range(int(d/3.2)):
				var t:float=b[1]+1.6+i*3.2
				if west and level==0 and s==-1 and absf(t-e.door[1])<3:continue
				parts.append([x+s*w/2,y+1.96,t,.15,1.86,2.35,"537886"])
				parts.append([x+s*w/2,y+1.96,t,.2,1.86,.08,"e7e0cb"])
	var entrance:Array=[[0,3.24,0,6.75,.58,4,"824333"],[0,.018,-1.18,5.2,.12,6.4,"cbcbc2"],[0,3.11,-1.87,4.1,.67,4,"e1dfd7"]]
	for sign in [-1,1]:
		entrance.append([sign*2.92,1.5,1.65,.36,3,.36,"f4e5c6"])
		entrance.append([sign*1.94,1.46,.96,.045,2.67,1.84,"b4deec"])
		for y in [.16,2.84]:entrance.append([sign*1.94,y,.96,.11,.14,1.95,"466476"])
		for t in [.06,1.87]:entrance.append([sign*1.94,1.51,t,.115,2.73,.085,"466476"])
		entrance.append([sign*1.83,1.27,1.68,.068,.76,.076,"e4d9b9"])
		entrance.append([sign*2.24,1.39,.015,.48,2.78,.23,"e9d9c9"])
	for p:Array in entrance:
		parts.append([e.door[0]+(-p[2] if west else p[0]),p[1],e.door[1]+(p[0] if west else p[2]),p[5] if west else p[3],p[4],p[3] if west else p[5],p[6]])
	return parts