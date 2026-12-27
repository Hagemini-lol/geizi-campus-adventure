extends RefCounted
# Compose a two-shot in the existing room. Keep the right third clear for choices.
var origin:Transform3D
var initial_fov:=73.
var elapsed:=0.
var key:=""
var direction:=Vector3.ZERO
var restore_yaw:=0.
var returning:=false
var last:Transform3D
var last_fov:=55.
var room_id:=0

func begin(host:Node3D,record:Dictionary)->void:
	origin=host.view.transform
	initial_fov=host.view.fov
	room_id=host.room_id
	elapsed=0
	returning=false
	key="npc/"+str(record.uid)+"/"+record.character+str(record.get("seated",false))
	host.sync_markers()
	var guest:Vector3=host.floor_point(record.at)
	var center:Vector3=(guest+host.hero.position)*.5
	var axis:Vector3=guest-host.hero.position
	axis.y=0
	if axis.length()<.1:axis=-host.view.basis.z
	direction=axis.cross(Vector3.UP).normalized()
	var best:=-INF
	for sign in [1,-1]:
		var side:Vector3=axis.cross(Vector3.UP).normalized()*sign
		var probe:=center+side*2.4
		var score:float=clearance(host,probe)
		for other:String in host.labels:
			if other==key or not other.begins_with("npc/"):continue
			var pos:Vector3=host.labels[other].position
			if Geometry3D.get_closest_point_to_segment(pos,center,probe).distance_to(pos)<.44:score-=1
		if score>best:
			best=score
			direction=side
	restore_yaw=host.hero.rotation.y

func clearance(host:Node3D,at:Vector3)->float:
	var p:Vector2=host.floor_view.inverse(Vector2(at.x,at.z))*24
	var room:Node2D=host.game.terrain.current_scene
	if not "dimensions" in room:return 1.
	var lo:=Vector2(0,70 if host.game.interior_state.get("kind")=="corridor" else 0)
	var hi:Vector2=room.dimensions
	return minf(minf(p.x-lo.x,hi.x-p.x),minf(p.y-lo.y,hi.y-p.y))

func update(host:Node3D,delta:float)->bool:
	if key.is_empty():return false
	var guest:Node3D=host.labels.get(key)
	if room_id!=host.room_id or not is_instance_valid(guest):
		key=""
		return false
	var cam:Camera3D=host.view
	var record:Dictionary=host.game.relationships.target
	var hero:Node3D=host.hero
	var actor:Node3D=guest.get_node("Model")
	if record.is_empty():
		if not returning:
			elapsed=0
			returning=true
			last=cam.transform
			last_fov=cam.fov
			hero.rotation.y=restore_yaw
			host.refresh=0
		if host.game.story_system.running or host.game.battle_view.visible or elapsed>=.25:
			key=""
			return false
		elapsed+=delta
		host.eyes.show_view(host,delta)
		var t:=smoothstep(0.,.25,elapsed)
		cam.transform=last.interpolate_with(cam.transform,t)
		cam.fov=lerpf(last_fov,cam.fov,t)
		hero.visible=t<.72
		return true
	elapsed+=delta
	var k:=smoothstep(0.,.47,elapsed)
	var a:=hero.position
	var b:=guest.position
	var center:Vector3=(a+b)*.5
	var dist:=clampf(1.48+a.distance_to(b)*.53,1.75,3.2)
	while dist>.72 and clearance(host,center+direction*dist)<6:dist-=.08
	var side:=Vector3.UP.cross(direction)
	var eye:=center+direction*dist+Vector3.UP*minf(2.74,1.68+maxf(0,1.95-dist))
	var aim:=center+Vector3.UP*(1.13 if record.get("seated",false) else 1.30)
	if host.game.dialogue_view.visible:aim.y-=.18
	aim+=side*dist*(.025 if host.game.dialogue_view.visible else .275)
	var dest:=Transform3D(Basis.IDENTITY,eye).looking_at(aim)
	cam.transform=origin.interpolate_with(dest,k)
	cam.fov=lerpf(initial_fov,clampf(rad_to_deg(2*atan((a.distance_to(b)+1.25)/(2.2*dist))),48,88),k)
	hero.visible=k>.27
	hero.rotation.y=atan2(b.x-a.x,b.z-a.z)
	if not record.get("seated",false):actor.rotation.y=hero.rotation.y+PI
	return true
