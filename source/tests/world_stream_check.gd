extends SceneTree
var g:Node2D
var cam:Node3D
func _initialize()->void:go.call_deferred()
func frames(n:int)->void:
	for j in range(n):await process_frame

func press(code:Key,value:bool)->void:
	var k:=InputEventKey.new()
	k.keycode=code
	k.pressed=value
	Input.parse_input_event(k)

func go()->void:
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await frames(3)
	g.start_new_game()
	await frames(8)
	cam=g.campus_view
	var b:Dictionary=g.interior_info.buildings.B12
	var e:Dictionary=cam.exterior.entries.B12
	for row:Dictionary in b.floors:
		assert(absf(row.hall_left-b.outer[0])<.01)
		assert(absf(row.hall_right+b.outer[1]-b.width_pixels/24)<.01)
	for wing:Array in e.wings:
		assert(not g.navigation.segment_clear(Vector2(wing[0]+wing[2]/2,wing[1]-2)*24,Vector2(wing[0]+wing[2]/2,wing[1]+wing[3]+2)*24))
	var hall:={"building":"B12","floor":2,"kind":"corridor"}
	var x:float=b.floors[1].rooms[1].front_door_x
	var shaft:float=b.shafts[0]
	await g.change_interior(hall,Vector2(shaft-1.,5.2)*24)
	await frames(16)
	assert(cam.seams.levels.has("B12/1") and cam.seams.levels.has("B12/3"))
	var core:Node3D=cam.exterior.stair_cores.B12
	var lower:Node3D=cam.seams.levels["B12/1"].chunks.hall
	for n in range(20):
		cam.eyes.yaw=n*TAU/20
		await process_frame
		assert(lower.is_visible_in_tree() and core.is_visible_in_tree())
	var front:=Vector2(x,5.2)*24
	g.player.position=front
	cam.eyes.yaw=0
	await frames(20)
	assert(cam.rooms.completed>0)
	assert(is_instance_valid(lower))
	var seats:Node3D=cam.floor_view.chunks[1]
	var id:="B12/2/1"
	assert(cam.seams.ready.has(id))
	var prepared:Node2D=cam.seams.ready[id]
	var before:Dictionary={}
	for record:Dictionary in prepared.npcs.records:
		var key:String=record.uid
		var preview:Node3D=cam.seams.cast_groups[id].get_meta("models")[key]
		before[key]=preview.get_meta("gait")
	g.interaction_delay=0
	press(KEY_SHIFT,true)
	press(KEY_W,true)
	for i in range(70):
		await physics_frame
		if g.interior_state.kind=="classroom":break
	press(KEY_W,false)
	await frames(10)
	print("IN ",g.interior_state,g.player.position)
	assert(g.terrain.current_scene==prepared)
	assert(cam.floor_view.chunks[1]==seats)
	for anchor:Node3D in cam.labels.values():
		if anchor.has_meta("npc"):
			var p:Vector3=anchor.get_node("Model").global_position
			assert(before[anchor.get_meta("npc").uid]==anchor.get_node("Model").get_meta("gait"))
			var target:Vector3=cam.floor_point(anchor.get_meta("npc").at)
			assert(Vector2(p.x-target.x,p.z-target.z).length()<.025)
	g.interaction_delay=0
	press(KEY_S,true)
	for i in range(65):
		await physics_frame
		if g.interior_state.kind=="corridor":break
	press(KEY_S,false)
	press(KEY_SHIFT,false)
	await frames(10)
	print("OUT ",g.interior_state,g.player.position)
	assert(g.interior_state.kind=="corridor")
	assert(cam.floor_view.chunks[1]==seats)
	assert(cam.seams.ready.get(id)==prepared)
	assert(core==cam.exterior.stair_cores.B12)
	var nav:=preload("res://interior_navigation.gd").new()
	var walls:Array[Rect2]=[Rect2(74,30,.1,40)]
	nav.configure(Vector2(160,100),PackedVector2Array([Vector2.ZERO,Vector2(160,0),Vector2(160,100),Vector2(0,100)]),walls)
	assert(not nav.segment_clear(Vector2(15,50),Vector2(130,50)))
	assert(nav.segment_clear(Vector2(15,15),Vector2(130,15)))
	print("STREAM_OK ",cam.seams.hits," prepared scenes, ",cam.rooms.completed," async rooms")
	g.queue_free()
	for i in range(10):
		await process_frame
		OS.delay_msec(12)
	quit()
