extends Node3D
# Use the game's 2D navigation and save coordinates. Only the presentation uses metres.
const SCALE_METRES := 24.0
const AXES := Basis(Vector3.RIGHT, -PI/2)
var game: Node2D
var view := Camera3D.new()
var supplies:=preload("res://class_supplies.gd").new()
var lighting:=preload("res://campus_light.gd").new()
var exterior:=preload("res://exterior_3d.gd").new()
var fill:=OmniLight3D.new()
var indoors := Node3D.new()
var actors := Node3D.new()
var hero:Node3D
var cast:=preload("res://cast_3d.gd").new()
var story:=preload("res://story_3d.gd").new()
var layout:Dictionary={}
var elapsed:=0.0
var sun:=DirectionalLight3D.new()
var assets := {}
var models := {}
var room_id := 0
var labels := {}
var seams:=preload("res://adjacent_spaces.gd").new()
var floor_view:=preload("res://floor_3d.gd").new()
var passage:=preload("res://passage_3d.gd").new()
var conversation:=preload("res://conversation_camera.gd").new()
var eyes:=preload("res://eyes_3d.gd").new()
var glass:=BoxMesh.new()
var cube:=BoxMesh.new()
var refresh := 0.0

var rooms:=preload("res://room_stream.gd").new()
var forecast:=Vector3.ZERO
func _exit_tree()->void:
	rooms.shutdown()
	exterior.ground.shutdown()
	seams.purge()

func setup(owner_game: Node2D) -> void:
	game=owner_game
	var material:=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.roughness=.87
	cube.material=material
	var pane:=StandardMaterial3D.new()
	pane.albedo_color=Color(.51,.8,.89,.27)
	pane.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	pane.metallic=.27
	pane.roughness=.09
	glass.material=pane
	var source:=FileAccess.get_file_as_string(game.package_root.path_join("卡牌战斗/world/campus-model.js"))
	assets=JSON.parse_string(source.trim_prefix("const campusModel="))
	cast.assets=assets
	cast.local.folder=game.package_root.path_join("model/local")
	cast.mesh_library=geometry
	cast.walk.load_from(cast.local.folder)
	hero=cast.spawn("zhao_mugei")
	for node in [fill,indoors,actors,hero,view,story]:add_child(node)
	story.setup(self)
	floor_view.configure(game)

	fill.omni_range=10
	fill.light_color=Color("f6fbff")
	fill.light_energy=0
	fill.omni_attenuation=.67
	view.far=640
	get_viewport().msaa_3d=Viewport.MSAA_2X
	var light:=sun
	light.rotation_degrees=Vector3(-53,-35,0)
	light.shadow_enabled=false
	light.directional_shadow_max_distance=42
	add_child(light)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("c3deee")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("ffeed9")
	env.ambient_light_energy=.74
	view.environment=env
	lighting.setup(self)
	cube.material=lighting.material()
	exterior.ground.lighting=lighting
	exterior.setup(self)
	view.fov=48
	view.current=true
	hide()

func geometry(key: String) -> ArrayMesh:
	if models.has(key):return models[key]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tri: Array in assets.meshes[key]:
		var v: Array=tri[1]
		st.set_color(Color.from_string("#"+str(tri[0]),Color.WHITE))
		for i in [0,6,3]:st.add_vertex(Vector3(v[i],v[i+1],v[i+2]))
	st.generate_normals()
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	st.set_material(mat)
	var mesh:=st.commit()
	models[key]=mesh
	return mesh

func assemble(parent: Node3D, group: Array) -> void:
	var batches: Dictionary={}
	for instance: Array in group:
		var key: String=instance[0]
		var m: Array=instance[1]
		var basis:=Basis(Vector3(m[0],m[4],m[8]),Vector3(m[1],m[5],m[9]),Vector3(m[2],m[6],m[10]))
		if not batches.has(key):batches[key]=[]
		batches[key].append(Transform3D(AXES*basis,AXES*Vector3(m[3],m[7],m[11])))
	for key: String in batches:
		var multi:=MultiMesh.new()
		multi.transform_format=MultiMesh.TRANSFORM_3D
		multi.mesh=geometry(key)
		multi.instance_count=batches[key].size()
		for i in range(multi.instance_count):multi.set_instance_transform(i,batches[key][i])
		var node:=MultiMeshInstance3D.new()
		node.multimesh=multi
		parent.add_child(node)

func floor_point(at: Vector2) -> Vector3:
	var p:=floor_view.point(at/SCALE_METRES)
	return Vector3(p.x,0,p.y)

func pick(screen: Vector2) -> Vector2:
	var point: Variant=Plane(Vector3.UP,0).intersects_ray(view.project_ray_origin(screen),view.project_ray_normal(screen))
	if point==null:return game.player.position
	return floor_view.inverse(Vector2(point.x,point.z))*SCALE_METRES

func enter_room(room: Node2D) -> void:
	seams.enter(self,room)
	var index:int=room.state.get("room",-1)
	layout=floor_view.plans.get(index,{})
	if layout.is_empty():layout=preload("res://room_3d.gd").new().build(room)
	floor_view.enter(self,room,layout)

func batch(parent:Node3D,parts:Array)->MultiMeshInstance3D:
	var panes:Array=[]
	var opaque:Array=[]
	for b:Array in parts:
		if b[6] in ["b4deec","9dc7d1","abd1da","a6cedb","a6ccdd"]:panes.append(b)
		else:opaque.append(b)
	parts=opaque
	var instances:=MultiMesh.new()
	instances.transform_format=MultiMesh.TRANSFORM_3D
	instances.use_colors=true
	instances.mesh=cube
	instances.instance_count=parts.size()
	for i in range(parts.size()):
		var b:Array=parts[i]
		var basis:=Basis.from_scale(Vector3(b[3],b[4],b[5]))
		if b.size()>7:basis=Basis(Vector3.RIGHT,b[7])*basis
		instances.set_instance_transform(i,Transform3D(basis,Vector3(b[0],b[1],b[2])))
		var pigment:=Color.from_string("#"+b[6],Color.WHITE)
		# The opaque campus shader reserves vertex alpha for the tile finish.
		if b[6]=="e3e5e1":pigment.a=.5
		elif b[6]=="c3c9c9":pigment.a=.75
		instances.set_instance_color(i,pigment.srgb_to_linear().lerp(pigment,.22))
	var block:=MultiMeshInstance3D.new()
	block.multimesh=instances
	parent.add_child(block)
	if not panes.is_empty():
		var multi:=MultiMesh.new()
		multi.transform_format=MultiMesh.TRANSFORM_3D
		multi.mesh=glass
		multi.instance_count=panes.size()
		for i in range(panes.size()):
			var b:Array=panes[i]
			multi.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(b[3],b[4],b[5])),Vector3(b[0],b[1],b[2])))
		var panel:=MultiMeshInstance3D.new()
		panel.multimesh=multi
		panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		block.add_child(panel)
	return block

func sync_markers() -> void:
	var keep:Dictionary={}
	var items:Array=game.interactions()
	if not OS.get_cmdline_user_args().has("--manual-story-checks"):
		items.append_array(game.story_system.extra_interactions())
		items.append_array(game.campaign.extra_interactions())
	var room:Node2D=game.terrain.current_scene
	for item:Dictionary in items:
		var at:=floor_point(item.at)
		var distance:=at.distance_to(hero.position)
		if distance>42 and item.action!="npc":continue
		var kind:String=item.action
		var npc:=kind=="npc"
		var enemy:=kind=="monster"
		var record:Dictionary={}
		var id:=""
		if npc:
			record=room.npcs.find(item.uid)
			id=record.character
		if enemy:
			record=room.monsters.find(item.uid)
			id=record.monster.id
		var seated:bool=record.get("seated",false)
		var key:=kind+"/"+str(item.get("uid",item.at))+"/"+id+str(seated)
		keep[key]=true
		if not labels.has(key):
			var marker:=Label3D.new()
			marker.name="Caption"
			marker.font=game.ui_font;marker.font_size=42;marker.pixel_size=.0048
			marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			marker.no_depth_test=false
			marker.modulate=Color("fff2cd")
			var anchor:=Node3D.new()
			actors.add_child(anchor)
			if npc or enemy:
				var model:Node3D=seams.claim(item.uid) if npc else null
				if not model:model=cast.spawn(id,seated,item.uid)
				model.name="Model"
				anchor.add_child(model)
				model.position=Vector3.DOWN*.24 if seated else Vector3.ZERO
				if npc:anchor.set_meta("npc",record)
			anchor.add_child(marker)
			marker.position.y=(1.57 if seated else 2.21) if npc or enemy else .91
			if kind=="room":marker.position.y=2.78;marker.position.z=-.87;marker.pixel_size=.0032
			labels[key]=anchor
		var anchor:Node3D=labels[key]
		var marker:Label3D=anchor.get_node("Caption")
		marker.text=item.get("name",game.interaction_text(item))
		if kind=="room":marker.text=marker.text.trim_prefix("进入")
		marker.visible=not npc and distance<6 and distance>.32 and (npc or enemy or distance>1.1) and not game.dialogue_view.visible and not game.story_system.running
		marker.pixel_size=minf(.0032,maxf(.00072,distance*.00071))
		if kind in ["story_seat","story_window","lesson","entrance","board","up","down_left","down_right","outside","corridor"]:marker.hide()
		if kind=="room":
			marker.billboard=BaseMaterial3D.BILLBOARD_DISABLED
			marker.text=marker.text.get_slice("（",0).trim_suffix(" 后门")
			marker.pixel_size=minf(.0042,.026/maxi(1,marker.text.length()))
			marker.hide()
		if kind=="corridor" and floor_view.active>=0 and room.building.has("shafts"):marker.hide()
		if kind=="corridor" and floor_view.active>=0:
			marker.position.y=2.75
			marker.position.z=2.82-at.z
		if npc or enemy:
			var actor:Node3D=anchor.get_node("Model")
			if npc:
				actor.rotation.y=[0.0,PI,-PI/2,PI/2][int(record.get("facing",0))]
				if floor_view.active>=0:actor.rotation.y=PI/2-actor.rotation.y
				if seated or distance<1.06 or (not record.get("special",false) and distance>1.45):marker.hide()
			else:actor.rotation.y=atan2(hero.position.x-at.x,hero.position.z-at.z)
			actor.set_meta("moving",anchor.position.distance_to(at)>.02)
			if seated and room.building.has("shafts"):
				at=floor_point(room.seat_position(record.seat_index))
				if room.is_ten_class:actor.rotation.y=PI/2
				if floor_view.scale2.x<0:actor.rotation.y=-actor.rotation.y
			elif seated:at+=floor_point(record.get("art_offset",Vector2.ZERO))-floor_point(Vector2.ZERO)
			if not anchor.has_meta("dest"):anchor.position=at
			anchor.set_meta("dest",at)
			continue
		anchor.position=at
	for key in labels.keys():
		if not keep.has(key):
			labels[key].queue_free()
			labels.erase(key)

func _process(delta: float) -> void:
	if game==null:return
	visible=game.game_started and game.terrain.current_scene!=null and not game.front_end.visible
	eyes.update_cursor(game,visible)
	rooms.reap()
	if not visible:return
	game.terrain.hide()
	game.player.hide()
	var room:Node2D=game.terrain.current_scene
	indoors.visible=not game.interior_state.is_empty()
	var changed:=room_id!=room.get_instance_id()
	if changed:
		room_id=room.get_instance_id()
		for child in actors.get_children():
			child.hide()
			child.queue_free()
		labels.clear()
		refresh=0
		if indoors.visible:enter_room(room)
		else:
			layout={}
			seams.leave(self)
		if passage.pending.is_empty():eyes.orient(self)
	var tint:Color=game.day_clock.tint(indoors.visible)
	supplies.tick(self)
	lighting.period(game.day_clock.current_period)
	sun.light_color=tint
	view.environment.ambient_light_color=Color("fffaf0")*tint
	view.environment.background_color=(Color("adcddd") if indoors.visible else Color("c3deee"))*tint
	sun.light_energy=.66 if indoors.visible else .52
	view.environment.ambient_light_energy=.81 if indoors.visible else .6
	if indoors.visible:floor_view.tick(self,room,delta)
	if is_instance_valid(floor_view.cover):floor_view.cover.visible=not game.story_system.running or floor_view.active>=0
	var speaking:bool=game.dialogue_view.visible and game.dialogue_view.stage.visible
	hero.visible=not speaking
	actors.visible=not speaking
	for performer:Node3D in story.performers.values():performer.visible=not speaking
	hero.position=floor_point(game.player.position)+Vector3.UP*(.025 if indoors.visible else .107)
	var speed:Vector2=game.player.velocity/24.
	if floor_view.active>=0:speed=Vector2(speed.y,speed.x)*floor_view.scale2
	var lead:=Vector3(speed.x,0,speed.y).limit_length(8.)*1.6
	forecast=lead if changed else forecast.lerp(lead,1.-exp(-delta*9.))
	exterior.update(self)
	if changed:passage.begin(self)
	if passage.active:hero.position=passage.point+Vector3.UP*.025
	seams.tick(self,room,delta)
	fill.visible=indoors.visible
	fill.position=hero.position+Vector3.UP*2.5
	var velocity:Vector2=game.player.velocity
	if floor_view.active>=0:velocity=Vector2(velocity.y,velocity.x)
	if velocity.length_squared()>1:hero.rotation.y=atan2(velocity.x,velocity.y)
	if not game.paused:elapsed+=delta
	cast.animate(hero,elapsed,velocity.length_squared()>1)
	story.tick(delta)
	refresh-=delta
	if refresh<=0:
		refresh=.12
		sync_markers()
		seams.finish_claims()
	for anchor:Node3D in labels.values():
		var actor:Node3D=anchor.get_node_or_null("Model")
		if actor!=null:
			var dest:Vector3=anchor.get_meta("dest",anchor.position)
			if anchor.has_meta("npc"):dest=floor_point(anchor.get_meta("npc").at)
			var diff:=dest-anchor.position
			anchor.position=dest
			if diff.length()>.001:
				actor.rotation.y=lerp_angle(actor.rotation.y,atan2(diff.x,diff.z),minf(1,delta*11))
			cast.animate(actor,elapsed,diff.length()>.001)
	if conversation.update(self,delta):return
	if not game.story_system.running and not is_instance_valid(story.focus):
		eyes.show_view(self,delta)
		return
	view.fov=48
	var distance:=clampf(1.5/game.player.camera.zoom.x,.76,1.6)
	var offset:=Vector3(0,8.3,6.7) if indoors.visible else Vector3(0,6,7)
	var center:=hero.position+Vector3.UP*.68
	if indoors.visible:
		center+=floor_view.camera_shift
		offset=Vector3(0,9.65,6.8)
		distance=maxf(.94,distance)
		if floor_view.hall_width>0 and floor_view.chunks.has("hall"):
			center.x=clampf(center.x,3.4,floor_view.hall_width-3.4)
			if floor_view.active<0:center.z=minf(5.5,center.z)
		else:
			center.x=clampf(center.x,3.8,layout.width-3.8)
			center.z=clampf(center.z,3,layout.depth-2.9)
	if not indoors.visible:
		if absf(hero.position.x-188)<16 and hero.position.z>338:offset.z=minf(offset.z,maxf(.25,(350.72-hero.position.z)/distance))
		for wall: Array in assets.walls:
			if hero.position.x>wall[0]-.3 and hero.position.x<wall[0]+wall[2]+.3 and wall[1]>=hero.position.z-.3 and wall[1]-hero.position.z<8*distance:
				offset.z=minf(offset.z,maxf(.12,(wall[1]-hero.position.z-.45)/distance))
		if story.light_window.visible and hero.position.distance_to(story.light_window.position)<6:
			center=center.lerp(story.light_window.position,.38)
			offset=Vector3(0,5.2,-6)
	if game.story_system.running and not story.performers.is_empty():
		for actor:Node3D in story.performers.values():center+=actor.position+Vector3.UP*.7
		center/=story.performers.size()+1
		offset=Vector3(0,5,9);distance=1.13
	if is_instance_valid(story.focus):
		center=center.lerp(story.focus.position,.58)
		distance*=.87
	if indoors.visible and floor_view.active>=0:
		# Shoot inside the room from the far end. The corridor wall stays solid.
		var base:=floor_view.origin
		var extent:=Vector2(layout.depth,layout.width)*floor_view.scale2
		var eye:=Vector3(base.x+extent.x*.42,2.86,base.y+.83)
		if center.z<base.y+extent.y*.47:eye.z=base.y+extent.y-.81
		center.y=clampf(center.y,1.05,1.68)
		view.fov=63
		distance=1
		offset=eye-center
	var shake:Vector2=game.player.camera.offset
	view.position=center+offset*distance+Vector3(shake.x,shake.y,0)/24
	view.look_at(center)

func aimed()->Dictionary:
	if game.interior_state.is_empty() or passage.locked or not visible:return {}
	var scene:Node2D=game.terrain.current_scene
	if scene==null or scene.npcs==null:return {}
	var best:=INF
	var chosen:Dictionary={}
	var ray:Vector3=-view.global_basis.z
	for rec:Dictionary in scene.npcs.records:
		var base:=floor_point(rec.at)
		var distance:=hero.position.distance_to(base)
		if distance>2.7:continue
		var along:=ray.dot(base+Vector3.UP*1.12-view.position)
		if along<.08:continue
		var nearest:=view.position+ray*along
		var error:=Vector2(base.x-nearest.x,base.z-nearest.z).length()
		if error>.36 or nearest.y<.32 or nearest.y>(1.5 if rec.get("seated",false) else 1.87):continue
		var score:=error+along*.025
		if score<best:
			best=score
			chosen={"action":"npc","at":rec.at,"uid":rec.uid,"name":rec.name,"trigger":Rect2()}
	return chosen
