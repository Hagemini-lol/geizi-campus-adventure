extends RefCounted
# A crossing keeps an eye-space trajectory while the active collision and quest zone changes.
var pending:Dictionary={}
var elapsed:=0.
var duration:=0.
var start:=Vector3.ZERO
var via:=Vector3.ZERO
var mid:=Vector3.ZERO
var target:=Vector3.ZERO
var yaw:=0.
var turn:=0.
var stair:=false
var locked:=false
var axis:=0

func remember(host:Node3D,item:Dictionary)->void:
	if item.action not in ["entrance","outside","room","corridor","up","down_right","down_left"]:return
	var space:Transform3D=host.exterior.world.transform
	pending={"door":item,"from":host.view.position,"yaw":host.eyes.yaw,"space":space,"inside":host.indoors.visible}
	if item.action=="entrance":pending.world=host.hero.position

func begin(host:Node3D)->void:
	if pending.is_empty():return
	var e:Dictionary=pending.door
	var scene:Dictionary=host.game.interior_state
	var inside:bool=host.indoors.visible
	yaw=pending.yaw
	turn=0
	var finish:Vector3=host.hero.position+Vector3.UP*1.58
	start=pending.from
	stair=e.has("shaft")
	if inside!=pending.inside:
		var map:Transform3D=host.exterior.world.transform*pending.space.affine_inverse()
		start=map*start
		yaw+=map.basis.get_euler().y
		if start.distance_to(finish)>8:
			# Rooms without a shared public corridor use their local threshold.
			yaw=PI/2 if inside else PI
			start=finish+Vector3(sin(yaw),0,cos(yaw))*1.32
	if stair:
		var sign:float=1.0 if e.action=="up" else -1.0
		start.y-=sign*3.65
		via=Vector3(e.shaft-sign*1.04,finish.y-sign*1.825,-.94)
		mid=Vector3(e.shaft+sign*1.04,via.y,-.94)
		yaw=0.
		turn=-sign*PI
	elif start.distance_to(finish)>6:
		start=finish+Vector3(0,0,1.4)
	host.eyes.yaw=yaw
	elapsed=0
	target=finish
	duration=1.93 if stair else clampf(start.distance_to(target)/5.3,.065,.42)
	locked=true
	pending.clear()

func sample(host:Node3D,dt:float)->void:
	if not locked:return
	elapsed+=dt
	var t:=clampf(elapsed/duration,0,1)
	var cam:Camera3D=host.view
	if stair:
		var k:=smoothstep(.325,.64,t)
		cam.position=start.lerp(via,minf(1,t/.39)) if t<.39 else (via.lerp(mid,(t-.39)/.22) if t<.61 else mid.lerp(target,(t-.61)/.39))
		cam.position.y+=.017*sin(t*PI*44)
		host.eyes.yaw=yaw+turn*k
		cam.rotation=Vector3(-.08-.16*sin(t*PI),host.eyes.yaw,0)
	else:
		cam.position=start.lerp(target,t)
	if t>=1:locked=false

func stop()->void:
	pending.clear()
	locked=false
