extends SceneTree
func _initialize()->void:go.call_deferred()
func go()->void:
	var game:Node2D=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.start_new_game()
	while game.transition_busy:await process_frame
	var count:=0
	var doors:=0
	var eyes:RefCounted=game.campus_view.eyes
	eyes.yaw=-PI/2
	assert(eyes.movement(Vector2.UP,game.campus_view.floor_view).x>.999)
	assert(not game.campus_view.hero.visible)
	eyes.yaw=0
	var styles:Dictionary={}
	var max_chunks:=0
	for entry:Dictionary in game.interior_info.entrances:
		var id:String=entry.id
		var building:Dictionary=game.interior_info.buildings[id]
		if id in ["B01","B05","B12"]:
			var expected:=[["十九班","十八班","十七班","十六班"],["十五班","十四班","十三班","十二班","十一班"],["十班","九班","八班","七班","六班"],["五班","四班","三班","二班","一班"]]
			for row:Dictionary in building.floors:
				var names:Array=expected[row.floor-1] if row.floor<=4 else []
				for room:Dictionary in row.rooms:
					if room.index<names.size():assert(not room.office and room.name==names[room.index])
					else:assert(room.office and (room.wc or room.name.ends_with("办公室")))
			assert(building.floors[0].rooms[4].name=="教导主任办公室")
		for index in range(building.floors.size()):
			var row:Dictionary=building.floors[index]
			for i in range(0 if id in ["B03","B09","B10"] else -1,row.rooms.size()):
				var ctx:Dictionary={"building":id,"floor":index+1,"kind":"corridor" if i<0 else "classroom"}
				if i>=0:ctx.room=i
				await game.change_interior(ctx)
				await process_frame
				var f:RefCounted=game.campus_view.floor_view
				var p:Vector2=game.player.position/24
				if f.inverse(f.point(p)).distance_to(p)>.001 or game.campus_view.layout.parts.is_empty() or (f.active>=0 and not f.chunks.has(i)):push_error(str(ctx))
				if building.has("shafts"):
					var scene:Node2D=game.terrain.current_scene
					for portal:Dictionary in scene.portals:
						var to:Vector2=scene.navigation.safe_landing(portal.at)
						if portal.at.distance_to(to)>11:push_error("unreachable "+str(ctx)+" "+str(portal))
						if game.player.position.distance_to(to)>15 and scene.navigation.route(game.player.position,to).is_empty():push_error("blocked "+str(ctx)+" "+str(portal))
				if f.active>=0:
					for door:Dictionary in game.terrain.current_scene.portals:
						if door.action!="corridor":continue
						var expected:float=row.rooms[i][door.side+"_door_x"]
						if row.rooms[i].get("end",0)!=0:
							assert(absf(f.point(door.at/24).y-5.34)<.01,str(ctx))
							assert(absf(f.point(Vector2(door.at.x,game.terrain.current_scene.dimensions.y)/24).x-expected)<.01,str(ctx))
						else:assert(absf(f.point(door.at/24).x-expected)<.001,str(ctx))
						doors+=1
				var style:String=game.campus_view.layout.style
				styles[style]=styles.get(style,0)+1
				var n:=0
				for key in f.chunks:
					if key is int:n+=1
				max_chunks=maxi(max_chunks,n)
				count+=1
		print(id," ",count)
	print("DONE ",doors," aligned doors, ",count," ",styles," peak rooms ",max_chunks)
	game.queue_free()
	for k in range(10):
		await process_frame
		OS.delay_msec(12)
	quit()
