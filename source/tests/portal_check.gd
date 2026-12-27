extends SceneTree
var game:Node2D
var cam:Node3D
func _initialize()->void:run.call_deferred()
func frames(n:=8)->void:
	for i in range(n):await process_frame

func use_door(id:String)->void:
	await frames()
	var pick:Dictionary=cam.floor_view.switch_target(cam)
	assert(pick.get("id","")==id,str(pick))
	game.interaction_delay=0
	game.execute_interaction(pick)
	await create_timer(.38).timeout
	await frames(2)

func run()->void:
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await frames(2)
	game.start_new_game()
	await frames()
	cam=game.campus_view
	var building:Dictionary=game.interior_info.buildings.B01
	var row:Dictionary=building.floors[0]
	var shaft:float=building.shafts[0]
	game.interaction_delay=100
	await game.change_interior({"building":"B01","floor":1,"kind":"corridor"},Vector2(shaft-1.,4.6)*24)
	await frames()
	assert(cam.seams.levels.has("B01/2"))
	var upstairs:Node3D=cam.seams.levels["B01/2"].chunks.hall
	assert(is_equal_approx(upstairs.position.y,3.65))
	var spec:Dictionary=row.rooms[1]
	cam.eyes.yaw=0
	cam.eyes.pitch=-.1
	for side in ["rear","front"]:
		game.player.position=Vector2(spec[side+"_door_x"],5.15)*24
		await use_door("B01/1/1/"+side)
		assert(cam.floor_view.chunks.has(1)==(side=="rear"))
	assert(not cam.seams.ready.has("B01/1/1"))
	assert(not cam.floor_view.doors.passable(1,"front"))
	await use_door("B01/1/1/front")
	assert(cam.floor_view.chunks.has(1) and cam.seams.ready.has("B01/1/1"))
	var prepared:Node2D=cam.seams.ready["B01/1/1"]
	await game.change_interior({"building":"B01","floor":1,"kind":"classroom","room":1})
	await frames()
	assert(game.terrain.current_scene==prepared)
	var index:int=row.rooms.size()-2
	await game.change_interior({"building":"B01","floor":1,"kind":"classroom","room":index})
	await frames()
	var scene:Node2D=game.terrain.current_scene
	var wc:Dictionary=row.rooms[index]
	var d:float=wc.span[1]-wc.span[0]
	var depth:float=preload("res://cubicles.gd").depth(d)
	var scale:Vector2=scene.dimensions/Vector2(wc.deep,d)
	game.player.position=Vector2(7.09,depth+1.32)*scale
	cam.eyes.yaw=PI/2
	cam.eyes.pitch=-.24
	var threshold:=Vector2(7.09,depth)*scale
	assert(not scene.navigation.walkable(threshold))
	await use_door("B01/1/"+str(index)+"/wc3")
	assert(scene.navigation.walkable(threshold))
	await use_door("B01/1/"+str(index)+"/wc3")
	assert(not scene.navigation.walkable(threshold))
	print("PORTAL_CHECK_OK")
	game.queue_free()
	for i in range(10):
		await process_frame
		OS.delay_msec(12)
	quit()
