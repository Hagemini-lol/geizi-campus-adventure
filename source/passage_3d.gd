extends RefCounted
# Indoor movement uses the same XZ metres as the floor mesh. The two ramps meet at z=-.2.
var pending:Dictionary={}
var locked:=false
var active:=false
var shaft:=0.
var sign_y:=1
var point:=Vector3.ZERO
var source_level:=0
var building:=""

func remember(host:Node3D,item:Dictionary)->void:
	if item.action in ["entrance","room","outside","corridor"]:
		pending={"arrival":host.floor_view.point(host.game.player.position/24),"inside":host.indoors.visible,"yaw":host.eyes.yaw,"space":host.exterior.world.transform}

func begin(host:Node3D)->void:
	if pending.has("landing"):
		pending.clear()
		return
	active=false
	if pending.is_empty():return
	if pending.inside!=host.indoors.visible:
		var map:Transform3D=host.exterior.world.transform*pending.space.affine_inverse()
		host.eyes.yaw=pending.yaw+map.basis.get_euler().y
	pending.clear()

func stop()->void:
	pending.clear()
	active=false

func walk(game:Node2D,dir:Vector2,dt:float,sprint:bool)->bool:
	if game.interior_state.get("kind","")!="corridor":return false
	var room:Node2D=game.terrain.current_scene
	if not room.building.has("shafts"):return false
	var pos:Vector2=game.player.position/24
	if not active:
		if dir.y>=0 or pos.y>3.42:return false
		for x:float in room.building.shafts:
			var dx:=pos.x-x
			if absf(dx)<.41 or absf(dx)>1.77:continue
			sign_y=1 if dx<0 else -1
			source_level=game.interior_state.floor
			if source_level+sign_y<1 or source_level+sign_y>room.building.floors.size():return false
			shaft=x
			building=game.interior_state.building
			active=true
			point=Vector3(pos.x,0,pos.y)
			game.player.path.clear()
			break
	if not active:return false
	if dir.is_zero_approx():return true
	var step:=dir*dt*(4.1 if sprint else 2.45)
	var x:=clampf(point.x-shaft+step.x,-1.77,1.77)
	var z:=clampf(point.z+step.y,-1.54,3.5)
	# Sweep against the centre rail, including diagonal sprint steps.
	var side:=signf(point.x-shaft)
	if point.z>-.54 and side*x<.41:x=side*.41
	if absf(x)<.41 or absf(point.x-shaft)<.41:z=minf(-.54,z)
	var ascent:=clampf((3.-z)/3.19,0.,1.)
	var same:=signf(x)==-sign_y
	var h:=sign_y*1.825*(ascent if same else 2.-ascent)
	point=Vector3(shaft+x,h,z)
	game.player.velocity=Vector2.ZERO
	if not same and absf(x)>.12 and z<-.4 and not game.transition_busy:
		# Exchange floors on the shared landing. Both coordinate frames describe the same step.
		source_level+=sign_y
		point.y-=sign_y*3.65
		sign_y=-sign_y
		pending={"landing":true}
		game.change_interior({"building":building,"floor":source_level,"kind":"corridor"},Vector2(shaft-sign_y,3.43)*24)
	elif z>=3.42 and dir.y>0:
		active=false
		game.player.position=Vector2(point.x,3.43)*24
	return true
