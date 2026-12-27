extends RefCounted
var yaw:=0.0
var pitch:=-.09
var was_inside:=false
var last_kind:=""
var captured:=false
var pending:=Vector2.INF
var height:=1.58
var walking:=0.0
var bob:=0.0

func update_cursor(game:Node2D,active:bool)->void:
	if DisplayServer.get_name()=="headless":return
	var enabled:bool=active and game.get_window().has_focus() and not game.player.frozen and not game.paused and not game.transition_busy and not game.story_blocked() and not game.dialogue_view.visible and not game.battle_view.visible and not game.menu_view.visible and not game.map_view.visible and not game.phone.visible and not game.lesson_blocked() and not game.preferences.held("鼠标指针")
	if enabled!=captured:
		captured=enabled
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if enabled else Input.MOUSE_MODE_VISIBLE

func turn(event:InputEventMouseMotion)->void:
	if not captured:return
	yaw=wrapf(yaw-event.screen_relative.x*.00255,-PI,PI)
	pitch=clampf(pitch-event.screen_relative.y*.00255,-1.35,1.35)

func orient(host:Node3D)->void:
	var kind:String=host.game.interior_state.get("kind","")
	if pending.is_finite():
		yaw=pending.x
		pitch=pending.y
		pending=Vector2.INF
		last_kind=kind
		was_inside=kind!=""
		return
	if kind==last_kind and kind=="":return
	pitch=-.1
	if kind=="classroom":
		yaw=.31 if host.floor_view.active>=0 else 1.16
	elif last_kind=="classroom" or (kind=="" and was_inside):yaw=PI
	else:yaw=0.0
	was_inside=kind!=""
	last_kind=kind

func movement(raw:Vector2,floor_view:RefCounted)->Vector2:
	var v:=raw.rotated(-yaw)
	if floor_view.active<0:return v
	v/=floor_view.scale2
	return Vector2(v.y,v.x)

func show_view(host:Node3D,delta:float)->void:
	var game:Node2D=host.game
	var speed:float=game.player.velocity.length()/24.0 if not game.player.frozen else 0.0
	walking+=minf(speed,6)*delta*2.3
	bob=lerpf(bob,.018 if speed>.1 else 0.,minf(1,delta*10))
	var cam:Camera3D=host.view
	cam.fov=73
	cam.near=.035
	height=move_toward(height,.93 if game.player.crouching else 1.58,delta*3.5)
	cam.position=host.hero.position+Vector3.UP*(height+sin(walking)*bob)
	if host.indoors.visible:cam.position+=host.floor_view.camera_shift
	cam.rotation=Vector3(pitch,yaw,0)
	host.hero.hide()

func restore(value:Variant)->void:
	pending=Vector2.INF
	if not value is Array or value.size()!=2:return
	for n:Variant in value:
		if not (n is float or n is int) or not is_finite(n):return
	pending=Vector2(wrapf(value[0],-PI,PI),clampf(value[1],-1.35,1.35))
