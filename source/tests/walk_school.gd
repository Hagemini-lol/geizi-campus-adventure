extends SceneTree
var game:Node2D
var cam:Node3D
var school:Dictionary
var checks:=0

func _initialize()->void:go.call_deferred()
func settle()->void:
	for i in range(4):await process_frame
	for i in range(260):
		assert(game.fade.modulate.a<.05,"unexpected fade")
		if not game.transition_busy and not cam.passage.locked:break
		await process_frame
	assert(not cam.passage.locked)
	checks+=1

func cross(action:String,index:=-1,side:="front")->void:
	var request:Dictionary={}
	for item:Dictionary in game.interactions():
		if item.action!=action:continue
		if action=="entrance" and item.building!="B01":continue
		if action=="room" and (item.room!=index or item.side!=side):continue
		if action=="corridor" and item.side!=side:continue
		request=item
		break
	assert(not request.is_empty(),action)
	game.interaction_delay=10
	game.player.position=request.at
	await process_frame
	await process_frame
	game.execute_interaction(request)
	await settle()
	print("CROSS ",action," ",game.interior_state," ",game.player.position)

func go()->void:
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.start_new_game()
	cam=game.campus_view
	await settle()
	school=game.interior_info.buildings.B01
	var entry:Dictionary=game.interior_info.entrances[0]
	game.teleport_outdoor(game.point(entry.arrival)*24)
	await settle()
	await cross("entrance")
	assert(game.interior_state.building=="B01")
	await cross("up")
	await cross("up")
	assert(game.interior_state.floor==3)
	await cross("room",0)
	assert(game.interior_state.room==0)
	var scene:Node2D=game.terrain.current_scene
	assert(scene.portals.size()==1)
	var ok:=false
	for person:Dictionary in scene.npcs.records:
		if not person.get("seated",false):continue
		var spot:Vector3=cam.floor_point(person.at)
		for axis in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
			var from:Vector3=spot+axis*2.35
			var local:Vector2=cam.floor_view.inverse(Vector2(from.x,from.z))*24
			if not scene.navigation.walkable(local):continue
			game.player.position=local
			await process_frame
			await process_frame
			cam.view.look_at(spot+Vector3.UP*1.17)
			var aimed:Dictionary=cam.aimed()
			if aimed.get("uid","")==person.uid:
				ok=true
				game.execute_interaction(aimed)
				assert(game.dialogue_view.visible)
				game.dialogue_view.close()
				break
		if ok:break
	assert(ok,"E aim target")
	await cross("corridor")
	await cross("room",1)
	assert(game.interior_state.room==1)
	await cross("corridor",-1,"rear")
	await cross("down_right")
	await cross("down_right")
	await cross("outside")
	assert(game.interior_state.is_empty())
	print("SCHOOL_WALK_OK ",checks)
	game.queue_free()
	for i in range(10):
		await process_frame
		OS.delay_msec(12)
	quit()