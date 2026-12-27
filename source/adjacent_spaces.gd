extends RefCounted
# Only the active scene owns live physics. Prepared scenes remain detached.
const Floor=preload("res://floor_3d.gd")
const Interior=preload("res://interior_scene.gd")
const Room=preload("res://room_3d.gd")
var states:Dictionary={}
var expiry:Dictionary={}
var floor_expiry:Dictionary={}
var clock:=0.
var exit_district:=-1
var exit_building:=""
var ready:Dictionary={}
var levels:Dictionary={}
var stamp:=""
var hits:=0
var level_hits:=0
var cast_groups:Dictionary={}
var claiming:Node3D
var street_id:=""
var street:Node3D
var old_lobby:Node3D

func finish_claims()->void:
	if is_instance_valid(claiming):
		claiming.queue_free()
		claiming=null

func claim(uid:String)->Node3D:
	if not is_instance_valid(claiming):return null
	var model:Node3D=claiming.get_meta("models",{}).get(uid)
	if model:claiming.remove_child(model)
	return model

func show_cast(host:Node3D,scene:Node2D,i:int,budget:int,preview:RefCounted=null)->void:
	var id:=key(scene.state.building,scene.state.floor,i)
	var local:Node2D=ready.get(id)
	if not local or not local.npcs:return
	var view:RefCounted=preview if preview else host.floor_view
	if not view.plans.has(i):return
	var plan:Dictionary=view.plans[i]
	var base:=Vector2.ZERO
	var scale:=Vector2.ONE
	if i>=0:
		var f:Array=view.frame(scene.building.floors[scene.state.floor-1].rooms[i],plan.width,plan.depth)
		base=f[0]
		scale=f[1]
	if not cast_groups.has(id):
		var holder:=Node3D.new()
		view.chunks.hall.add_child(holder)
		holder.set_meta("models",{})
		cast_groups[id]=holder
	var group:Node3D=cast_groups[id]
	var models:Dictionary=group.get_meta("models")
	for record:Dictionary in local.npcs.records:
		if models.has(record.uid):continue
		var seated:bool=record.get("seated",false)
		var p:Vector2=record.at/24
		if i>=0:p=base+Vector2(p.y,p.x)*scale
		var model:Node3D=host.cast.spawn(record.character,seated,record.uid)
		group.add_child(model)
		models[record.uid]=model
		model.position=Vector3(p.x,-.24 if seated else 0.,p.y)
		var angle:float=[0.,PI,-PI/2,PI/2][record.facing]
		model.rotation.y=angle if i<0 else (PI/2 if seated and local.is_ten_class else PI/2-angle)
		if scale.x<0:model.rotation.y=-model.rotation.y
		host.cast.animate(model,host.elapsed,false)
		budget-=1
		if budget<=0:break

func release_cast(id:String)->void:
	if cast_groups.has(id):
		if is_instance_valid(cast_groups[id]):
			cast_groups[id].hide()
			cast_groups[id].queue_free()
		cast_groups.erase(id)


func key(b:String,f:int,i:int)->String:return b+"/"+str(f)+"/"+str(i)

func purge()->void:
	for scene:Node2D in ready.values():scene.free()
	ready.clear()
	for id:String in cast_groups.keys():release_cast(id)

func prepare(host:Node3D,b:String,f:int,i:int)->void:
	var id:=key(b,f,i)
	if ready.has(id):return
	var scene:=Interior.new()
	var ctx:={"building":b,"floor":f,"kind":"corridor" if i<0 else "classroom"}
	if i>=0:ctx.room=i
	if not scene.setup(host.game.interior_info,ctx,host.game.interior_directory,host.game):
		scene.free()
		return
	ready[id]=scene

# Preserve the actual departing simulation and models until the portal is culled.
func suspend(host:Node3D,next:Dictionary)->bool:
	var game:Node2D=host.game
	var s:Dictionary=game.interior_state
	var terrain:Node2D=game.terrain
	var room:Node2D=terrain.current_scene
	if not room or host.passage.pending.is_empty():return false
	if s.is_empty():
		if not game.interior_info.buildings[next.building].has("shafts"):return false
		terrain.retain_district()
		return true
	if not room.building.has("shafts") or room.monsters or s.building!=next.building:return false
	var i:int=s.get("room",-1)
	if i>=0 and room.building.floors[s.floor-1].rooms[i].wc:return false
	var id:=key(s.building,s.floor,i)
	if ready.has(id):return false
	if s.floor==next.floor and room.npcs:
		var group:=Node3D.new()
		var models:Dictionary={}
		host.floor_view.chunks.hall.add_child(group)
		for anchor:Node3D in host.labels.values():
			if not anchor.has_meta("npc"):continue
			var record:Dictionary=anchor.get_meta("npc")
			var body:Node3D=anchor.get_node_or_null("Model")
			if not body:continue
			body.reparent(group,true)
			models[record.uid]=body
		group.set_meta("models",models)
		cast_groups[id]=group
	terrain.remove_child(room)
	terrain.current_scene=null
	ready[id]=room
	expiry[id]=clock+7.
	return true

func take(ctx:Dictionary)->Node2D:
	var id:=key(ctx.building,ctx.floor,ctx.get("room",-1))
	if not ready.has(id):return null
	var scene:Node2D=ready[id]
	ready.erase(id)
	finish_claims()
	claiming=cast_groups.get(id)
	cast_groups.erase(id)
	if claiming:claiming.hide()
	hits+=1
	return scene

func park(view:RefCounted,offset:Vector3)->void:
	for node:Node3D in view.chunks.values():
		node.position+=offset

func display_street(host:Node3D,view:RefCounted,b:String)->void:
	var block:Node3D=host.exterior.shell_nodes.get(b)
	if not block or not block.has_node("Lobby"):return
	old_lobby=block.get_node("Lobby")
	street_id=view.level_key
	street=Node3D.new()
	block.add_child(street)
	street.transform=old_lobby.transform
	old_lobby.hide()
	view.group.reparent(street,false)

func leave(host:Node3D)->void:
	var view:RefCounted=host.floor_view
	var b:String=view.level_key.get_slice("/",0)
	if not view.level_key.ends_with("/1") or not host.exterior.shell_nodes.has(b) or not host.exterior.shell_nodes[b].has_node("Lobby"):
		view.clear()
		return
	levels[view.level_key]=view
	display_street(host,view,b)
	host.floor_view=Floor.new()

func enter(host:Node3D,scene:Node2D)->void:
	var state:Dictionary=scene.state
	var id:String=state.building+"/"+str(state.floor)
	var current:RefCounted=host.floor_view
	if current.level_key==id:return
	if is_instance_valid(street) and street_id!=id:
		if is_instance_valid(old_lobby):old_lobby.show()
		for parked:RefCounted in levels.values():parked.clear()
		levels.clear()
		street.queue_free()
		street=null
	if levels.has(id):
		var target:RefCounted=levels[id]
		levels.erase(id)
		if is_instance_valid(street):
			target.group.reparent(host.indoors,false)
			if is_instance_valid(old_lobby):old_lobby.show()
			street.queue_free()
			street=null
		var delta:Vector3=target.chunks.hall.position
		park(target,-delta)
		if current.level_key.get_slice("/",0)==state.building:
			park(current,-delta)
			levels[current.level_key]=current
		else:current.clear()
		host.floor_view=target
		level_hits+=1
	else:current.clear()
	for k:String in levels.keys():
		if k.get_slice("/",0)!=state.building or abs(int(k.get_slice("/",1))-state.floor)>1:
			levels[k].clear()
			levels.erase(k)

func tick(host:Node3D,scene:Node2D,delta:float)->void:
	clock+=delta
	var game:Node2D=host.game
	var s:Dictionary=game.interior_state
	var version:="%d/%d/%d/%d/%d/%d" % [game.economy.day_serial,game.day_clock.current_period,game.campaign.index,game.story_system.stage,game.campaign.ao_until,game.relationships.revision]
	if version!=stamp:
		purge()
		stamp=version
	var wanted:Dictionary={}
	var neighbours:Dictionary={}
	var at:Vector3=host.hero.position
	var predicted:Vector3=at+host.forecast
	if s.is_empty():
		if host.forecast.length_squared()>1.:
			var district:int=game.navigation.region_at(Vector2(predicted.x,predicted.z)*24.)
			if district!=game.terrain.current_id:game.terrain.prepare(district)
		var nearest:=INF
		var entry:Dictionary={}
		for e:Dictionary in game.interior_info.entrances:
			if not game.interior_info.buildings[e.id].has("shafts"):continue
			var threshold:=Vector3(e.door[0],0,e.door[1])
			var radius:=40. if levels.has(e.id+"/1") else 23.
			var distance:=minf(at.distance_to(threshold),predicted.distance_to(threshold))
			if distance<minf(radius,nearest):
				nearest=distance
				entry=e
		if not entry.is_empty():
			var b:Dictionary=game.interior_info.buildings[entry.id]
			var mid:float=b.stairs_center_x/24.
			wanted[key(entry.id,1,-1)]=true
			neighbours[entry.id+"/1"]=mid
			if nearest<15.:
				for spec:Dictionary in b.floors[0].rooms:
					for side in ["front","rear"]:
						if spec[side+"_door_x"]==null or absf(spec[side+"_door_x"]-mid)>9.:continue
						if states.get(key(entry.id,1,spec.index)+"/"+side,true):wanted[key(entry.id,1,spec.index)]=true
	elif scene.building.has("shafts"):
		var floor_view:RefCounted=host.floor_view
		var b:String=s.building
		var f:int=s.floor
		if s.kind=="corridor":
			for shaft:float in scene.building.shafts:
				if minf(absf(at.x-shaft),absf(predicted.x-shaft))>18.:continue
				for j in [f+1,f-1]:
					if j<1 or j>scene.building.floors.size():continue
					neighbours[b+"/"+str(j)]=shaft
					wanted[key(b,j,-1)]=true
			if f==1 and absf(at.x-scene.building.stairs_center_x/24)<18. and (b!=exit_building or not game.terrain.has_prepared(exit_district)):
				for e:Dictionary in game.interior_info.entrances:
					if e.id==b:
						var normal:=Vector2.LEFT if absf(e.door[0]-e.box[0])<.1 else Vector2.DOWN
						exit_building=b
						exit_district=game.navigation.region_at(game.safe_outdoor(game.point(e.door)*24+normal*30))
						game.terrain.prepare(exit_district)
			for spec:Dictionary in scene.building.floors[f-1].rooms:
				for side in ["front","rear"]:
					if spec[side+"_door_x"]==null or not floor_view.doors.open(spec.index,side):continue
					if minf(absf(at.x-spec[side+"_door_x"]),absf(predicted.x-spec[side+"_door_x"]))<11.:wanted[key(b,f,spec.index)]=true
		else:
			var spec:Dictionary=scene.building.floors[f-1].rooms[s.room]
			if floor_view.doors.visible_room(spec):wanted[key(b,f,-1)]=true
	for id:String in wanted:expiry[id]=clock+7.
	for id:String in neighbours:floor_expiry[id]=clock+10.
	for id:String in ready.keys():
		if not wanted.has(id):
			var retain:bool=clock<expiry.get(id,0.) and not s.is_empty() and id.begins_with(s.building+"/"+str(s.floor)+"/")
			var room_index:=int(id.get_slice("/",2))
			if retain and room_index==-1 and s.kind=="classroom":retain=host.floor_view.doors.visible_room(scene.building.floors[s.floor-1].rooms[s.room])
			if retain and room_index>=0:
				retain=host.floor_view.doors.visible_room(scene.building.floors[s.floor-1].rooms[room_index])
			if retain:continue
			release_cast(id)
			ready[id].free()
			ready.erase(id)
	if not s.is_empty() and scene.building.has("shafts"):
		for id:String in ready:
			if id.begins_with(s.building+"/"+str(s.floor)+"/"):show_cast(host,scene,int(id.get_slice("/",2)),3)
	for id:String in levels.keys():
		if not neighbours.has(id):
			if not s.is_empty() and id.begins_with(s.building+"/") and clock<floor_expiry.get(id,0.):continue
			levels[id].clear()
			levels.erase(id)
			if is_instance_valid(street) and street_id==id:
				if is_instance_valid(old_lobby):old_lobby.show()
				street.queue_free()
				street=null
	for id:String in wanted:
		if ready.has(id):continue
		prepare(host,id.get_slice("/",0),int(id.get_slice("/",1)),int(id.get_slice("/",2)))
		break
	for id:String in neighbours:
		var hall:Node2D=ready.get(id+"/-1")
		if levels.has(id):
			var cached:RefCounted=levels[id]
			if hall:
				show_cast(host,hall,-1,2,cached)
				if s.is_empty():
					for prepared:String in ready:
						if prepared.begins_with(id+"/") and not prepared.ends_with("/-1"):show_cast(host,hall,int(prepared.get_slice("/",2)),2,cached)
			if hall and cached.near_cell==-9999:
				var previous:Array=cached.chunks.keys()
				cached.stream(host,hall,neighbours[id])
				for k in cached.chunks:
					if previous.has(k):continue
					cached.chunks[k].position.y=cached.chunks.hall.position.y
			continue
		if not hall:continue
		var view:=Floor.new()
		var layout:=Room.new().build(hall)
		view.enter(host,hall,layout,neighbours[id])
		levels[id]=view
		if not s.is_empty():park(view,Vector3.UP*(hall.state.floor-s.floor)*3.65)
		else:display_street(host,view,hall.state.building)
		break
