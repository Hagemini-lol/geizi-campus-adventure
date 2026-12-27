extends RefCounted
const WC=preload("res://cubicles.gd")
var leaves:Dictionary={}
var states:Dictionary={}
var prefix:String=""
var locks:Dictionary={}

func key(i:int,side:String)->String:return prefix+"/"+str(i)+"/"+side
func open(i:int,side:String)->bool:return states.get(key(i,side),not side.begins_with("wc"))
func visible_room(spec:Dictionary)->bool:
	return open(spec.index,"front") or (spec.rear_door_x!=null and open(spec.index,"rear"))

func mount(host:Node3D,parent:Node3D,i:int,side:String,at:Vector3,angle:float,width:float,double:=false)->void:
	var wc:=side.begins_with("wc")
	var pivot:=Node3D.new()
	parent.add_child(pivot)
	pivot.position=at
	pivot.rotation.y=angle
	var group:=[]
	var span:=width*.5 if double else width
	for sign in ([1,-1] if double else [1]):
		var parts:=[]
		var x:float=sign*span*.5
		if wc:
			parts=[[x,1.11,0,span,1.92,.054,"739fa8"],[x,1.11,.031,span-.094,1.81,.014,"90b7bb"],[x*1.76,1.13,0,.082,.085,.17,"ecd3a0"]]
		else:
			parts=[[x,1.19,0,span,2.36,.083,"784331"],[x,.59,0,span-.17,.89,.097,"985d3d"],[x,1.75,0,span-.18,.81,.098,"567584"],[x,1.75,0,span-.25,.72,.102,"91aeb3"],[x*1.77,1.06,0,.067,.22,.15,"d1a16a"],[x*1.68,1.08,0,.19,.047,.198,"e4c691"]]
		var leaf:Node3D=host.batch(pivot,parts)
		leaf.position.x=-width*.5*sign
		if double:
			if open(i,side):leaf.scale.x=.001
		else:leaf.rotation.y=sign*PI*.5 if open(i,side) else 0.
		group.append(leaf)
	leaves[key(i,side)]={"origin":Vector2(at.x,at.z),"angle":angle,"pivot":pivot,"group":group,"i":i,"side":side,"width":width,"wc":wc,"busy":false}

func attach_floor(host:Node3D,view:RefCounted,row:Dictionary)->void:
	prefix=view.level_key
	for spec:Dictionary in row.rooms:
		for side in ["front","rear"]:
			if spec[side+"_door_x"]==null:continue
			if prefix=="B02/1" and int(spec.index)==int(host.game.story_system.data.lab_room) and host.game.story_system.stage<5:continue
			var end:int=spec.end
			var at:=Vector3(spec[side+"_door_x"],0,5.34 if end else 3.)
			mount(host,view.chunks.hall,spec.index,side,at,-end*PI*.5,2.06 if end else 1.36,end!=0)

func stalls(host:Node3D,view:RefCounted,spec:Dictionary)->void:
	var d:float=spec.span[1]-spec.span[0]
	for j in range(WC.COUNT):
		var x:=WC.FIRST+WC.PITCH*(j+.5)
		var at:=Vector3(spec.span[0]+WC.depth(d),0,3.-spec.depth_world+x*spec.depth_world/spec.deep)
		mount(host,view.chunks[int(spec.index)],spec.index,"wc"+str(j),at,PI*.5,1.02*spec.depth_world/spec.deep)

func lock_stalls(scene:Node2D,spec:Dictionary)->void:
	locks.clear()
	var d:float=spec.span[1]-spec.span[0]
	var scale2:Vector2=scene.dimensions/Vector2(spec.deep,d)
	for j in range(WC.COUNT):
		var id:=key(spec.index,"wc"+str(j))
		var rect:=Rect2(Vector2(WC.FIRST+j*WC.PITCH+.42,WC.depth(d)-.04)*scale2,Vector2(1.02,.08)*scale2)
		locks[id]={"box":rect}
		if not states.get(id,false):
			scene.blockers.append(rect)
			locks[id].body=scene.add_box(rect)
	scene.navigation.configure(scene.dimensions,scene.navigation.floor_polygon,scene.blockers,1.8)

# Sweep through the logical aperture, independent of mesh visibility.
func clear_path(view:RefCounted,from:Vector2,to:Vector2)->bool:
	var a:Vector2=view.point(from/24.)
	var b:Vector2=view.point(to/24.)
	for id:String in leaves:
		var leaf:Dictionary=leaves[id]
		if leaf.wc or (view.active>=0 and view.active!=leaf.i):continue
		var origin:Vector2=leaf.origin
		if origin.distance_squared_to(a)>pow(2.5+a.distance_to(b),2):continue
		var start:Vector2=(a-origin).rotated(leaf.angle)
		var end:Vector2=(b-origin).rotated(leaf.angle)
		var half:float=leaf.width*.5
		if leaf.busy or not states.get(id,true):
			if absf(end.x)<half+.3 and absf(end.y)<.35 and absf(start.y)>absf(end.y):return false
			if start.y*end.y<=0 and absf(end.x)<half+.3:return false
		elif leaf.group.size()==1 and minf(start.y,end.y)<0 and view.active>=0:
			for side in ([-1,1] if leaf.group.size()>1 else [-1]):
				var panel:=Vector2(side*half,0)
				var edge:=Vector2(side*half,-leaf.width/leaf.group.size())
				var near:Vector2=Geometry2D.get_closest_point_to_segment(end,panel,edge)
				if end.distance_squared_to(near)<.09 and start.distance_squared_to(near)>end.distance_squared_to(near):return false
				if Geometry2D.segment_intersects_segment(start,end,panel,edge)!=null:return false
	return true

func target(host:Node3D,active:int)->Dictionary:
	var eye:Vector3=host.view.global_position
	var aim:Vector3=-host.view.global_basis.z
	var best:=2.6
	var result:Dictionary={}
	for id:String in leaves:
		var door:Dictionary=leaves[id]
		if door.busy or (active>=0 and active!=door.i) or (door.wc and active!=door.i) or not is_instance_valid(door.pivot):continue
		var local:Vector3=door.pivot.to_local(eye)
		var ray:Vector3=door.pivot.global_basis.inverse()*aim
		if absf(ray.z)<.075:continue
		var t:float=-local.z/ray.z
		if t<.14 or t>best:continue
		var hit:Vector3=local+ray*t
		if absf(hit.x)>door.width*.5 or hit.y<.12 or hit.y>(2.12 if door.wc else 2.4):continue
		best=t
		result={"action":"toggle_door","at":host.game.player.position,"id":id,"name":("关" if open(door.i,door.side) else "开")+("隔间门" if door.wc else "门")}
	return result

func toggle(host:Node3D,view:RefCounted,id:String)->void:
	if not leaves.has(id):return
	var door:Dictionary=leaves[id]
	if door.busy:return
	var scene:Node2D=host.game.terrain.current_scene
	var opening:=not open(door.i,door.side)
	if not door.wc:
		var p:Vector2=(view.point(host.game.player.position/24.)-door.origin).rotated(door.angle)
		if absf(p.y)<.3:return
		if p.y<0 and door.group.size()==1:
			for side in ([-1,1] if door.group.size()>1 else [-1]):
				if p.distance_to(Vector2(door.width*.5*side,0))<door.width/door.group.size()+.24:return
	if door.wc:
		var lock:Dictionary=locks[id]
		if not opening and lock.box.grow(7.5).has_point(host.game.player.position):return
		if opening:
			scene.blockers.erase(lock.box)
			lock.body.free()
		else:
			scene.blockers.append(lock.box)
			lock.body=scene.add_box(lock.box)
		scene.navigation.configure(scene.dimensions,scene.navigation.floor_polygon,scene.blockers,1.8)
	door.busy=true
	if opening:
		states[id]=true
		if not door.wc:
			view.near_cell=-9999
			view.stream(host,scene,INF,door.i)
			host.seams.prepare(host,scene.state.building,scene.state.floor,door.i if view.active<0 else -1)
			host.seams.show_cast(host,scene,door.i if view.active<0 else -1,3)
			await host.get_tree().process_frame
	if not is_instance_valid(door.pivot):return
	var tween:Tween=door.pivot.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for panel:Node3D in door.group:
		if door.group.size()>1:
			tween.tween_property(panel,"scale:x",.001 if opening else 1.,.25)
			continue
		tween.tween_property(panel,"rotation:y",-signf(panel.position.x)*PI*.5 if opening else 0.,.25)
	await tween.finished
	states[id]=opening
	door.busy=false
	view.near_cell=-9999

func passable(i:int,side:String)->bool:
	var id:=key(i,side)
	return not leaves.has(id) or (open(i,side) and not leaves[id].busy)
