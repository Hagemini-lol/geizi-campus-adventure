extends Node3D
var campus:Node3D
var game:Node2D
var cast:RefCounted
var performers:Dictionary={}
var focus:Node3D
var light_window:MeshInstance3D
var lab_door:MeshInstance3D
var timer:=0.0

func setup(parent:Node3D) -> void:
	campus=parent
	cast=parent.cast
	game=parent.game
	light_window=solid(BoxMesh.new(),Color("8bdcff"))
	light_window.scale=Vector3(1.39,1.55,.09)
	lab_door=solid(BoxMesh.new(),Color("e5b555"))
	lab_door.scale=Vector3(1.17,2.38,.08)

func solid(mesh:Mesh,color:Color,parent:Node3D=self) -> MeshInstance3D:
	var part:=MeshInstance3D.new()
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=color
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	part.material_override=mat
	part.mesh=mesh
	parent.add_child(part)
	return part

func place(actor:Node2D,id:String) -> void:
	var model:Node3D=cast.spawn(id)
	add_child(model)
	model.position=campus.floor_point(actor.position)
	performers[actor]=model
	actor.tree_exiting.connect(func():
		if is_instance_valid(model):model.queue_free()
		performers.erase(actor),CONNECT_ONE_SHOT)

func tick(delta:float) -> void:
	timer+=delta
	var story:Node=game.story_system
	light_window.visible=game.interior_state.is_empty() and story.stage in [1,2]
	if light_window.visible:
		light_window.position=campus.floor_point(story.window_point)+Vector3(0,1.86,-1.48)
		light_window.transparency=.3+.24*sin(timer*7)
	lab_door.visible=story.door_active()
	if lab_door.visible:
		lab_door.position=Vector3(story.observed_door_x/24+.06*sin(timer*33),1.2,3.38)
		lab_door.transparency=.68+.14*sin(timer*6)
	for actor:Node2D in performers:
		var body:Node3D=performers[actor]
		var dest:Vector3=campus.floor_point(actor.position)
		var step:=dest-body.position
		var moving:=step.length()>.0001
		if moving:body.rotation.y=atan2(step.x,step.z)
		else:body.rotation.y=1.12 if actor.get_meta("id")=="fei_yan" else -1.06
		body.position=dest
		cast.animate(body,timer,moving)
		cast.fade(body,actor.modulate.a)

func ring(parent:Node3D,r:float,tint:Color) -> MeshInstance3D:
	var torus:=TorusMesh.new()
	torus.inner_radius=r*.943
	torus.outer_radius=r
	torus.rings=48;torus.ring_segments=6
	return solid(torus,tint,parent)

func effect(id:String,at:Vector2,width:float,seconds:float) -> void:
	var stage:=Node3D.new()
	add_child(stage)
	focus=stage
	stage.position=campus.floor_point(at+Vector2(0,15))
	stage.position.y=.99
	if game.interior_state.is_empty() and at==game.story_system.window_point:stage.position=light_window.position
	var tint:=Color("83dbff")
	if id.contains("fire") or id.contains("explosion"):tint=Color("ff9346")
	elif id.contains("lightning"):tint=Color("c99aff")
	elif id.contains("magic") or id.contains("light_"):tint=Color("ffe193")
	var radius:=width/48.0
	var circle:=id=="world_magic_circle"
	if circle:stage.position.y=.095
	var main:=ring(stage,radius,tint)
	if not circle:main.rotation.x=PI*.5
	var inner:=ring(stage,radius*.69,tint)
	if id=="world_barrier":
		var shield:=solid(SphereMesh.new(),tint,stage)
		shield.scale=Vector3.ONE*radius*1.73
		shield.transparency=.73
	if id.contains("lightning"):
		for i in range(7):
			var bolt:=solid(BoxMesh.new(),tint,stage)
			bolt.scale=Vector3(.09,.64,.09);bolt.position.y=i*.52
			bolt.rotation.z=.61 if i%2 else -.61
	for i in range(14):
		var gleam:=solid(BoxMesh.new(),tint,stage)
		var a:=TAU*i/14
		gleam.position=Vector3(cos(a),0 if circle else sin(a),sin(a) if circle else sin(a*3)*.3)*radius*.84
		gleam.rotation.y=-a
		gleam.scale=Vector3(.24,.045,.06)
	var glow:=OmniLight3D.new()
	glow.light_color=tint;glow.omni_range=5
	glow.light_energy=.35 if game.preferences.values.reduce_flash else 2.2
	stage.add_child(glow)
	stage.scale=Vector3.ONE*.01
	var tween:=create_tween().set_parallel(true)
	tween.tween_property(stage,"scale",Vector3.ONE,seconds*.44).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(stage,"rotation:y",PI*.92,seconds)
	tween.tween_property(inner,"rotation:x",PI*2 if not circle else 0.0,seconds)
	tween.tween_property(stage,"scale",Vector3.ONE*.02,seconds*.33).set_delay(seconds*.67)
	await tween.finished
	focus=null
	stage.queue_free()

func transfer(from:Vector2,to:Vector2,tint:Color) -> void:
	var start:Vector3=campus.floor_point(from)+Vector3.UP*1.22
	var end:Vector3=campus.floor_point(to)+Vector3.UP*1.1
	var beam:=solid(BoxMesh.new(),tint)
	beam.position=start.lerp(end,.5)
	beam.scale=Vector3(.046,.046,start.distance_to(end))
	beam.look_at(end)
	var t:=create_tween().set_parallel()
	for j in range(5):
		var spark:=solid(SphereMesh.new(),tint,beam.get_parent())
		spark.position=start;spark.scale=Vector3.ONE*.13
		t.tween_property(spark,"position",end,.55).set_delay(.125*j)
		t.tween_callback(spark.queue_free).set_delay(.55+.125*j)
	t.tween_property(beam,"transparency",1.0,.29).set_delay(.82)
	t.tween_callback(beam.queue_free).set_delay(1.15)
