extends SceneTree

var game: Node2D
var checks:=0
var failures: Array[String]=[]
var auto_intro:=false
func _process(_delta: float) -> bool:
	if auto_intro and game!=null and game.dialogue_view.visible:game.dialogue_view.accept()
	return false
func _initialize() -> void:call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok:failures.append(message);push_error(message)
func frames(count: int=3) -> void:
	for i: int in range(count):await process_frame
func touch(index: int, at: Vector2, pressed: bool) -> void:
	var event:=InputEventScreenTouch.new();event.index=index;event.position=at;event.pressed=pressed
	root.push_input(event,true)
func drag(index: int, at: Vector2, relative: Vector2=Vector2(60,0)) -> void:
	var event:=InputEventScreenDrag.new();event.index=index;event.position=at;event.relative=relative
	root.push_input(event,true)
func tap(index: int, at: Vector2) -> void:
	touch(index,at,true);await frames();touch(index,at,false);await frames()
func wait_transition() -> void:
	var end:=Time.get_ticks_msec()+60000
	while game.transition_busy and Time.get_ticks_msec()<end:await process_frame
	check(not game.transition_busy,"mobile scene transition completes")
	await frames()
func run() -> void:
	game=load("res://main.tscn").instantiate();root.add_child(game);await frames(10)
	var wide: bool="--wide-mobile" in OS.get_cmdline_user_args()
	if wide:DisplayServer.window_set_size(Vector2i(1600,900));await frames(8)
	check(game.load_error.is_empty(),"mobile bundle loads all startup assets")
	check(game.package_root=="res://package","resources use bundled mobile root")
	check(game.mobile_controls.active,"mobile input enabled")
	check(game.mobile_controls.base_art!=null and game.mobile_controls.knob_art!=null and game.mobile_controls.button_art!=null,"library joystick and button textures load")
	check(not game.mobile_controls.visible,"controls hidden on cover")
	await tap(0,game.front_end.title_buttons["start"].get_global_rect().get_center());await wait_transition()
	check(game.game_started and game.mobile_controls.visible,"touch starts game from cover")
	game.story_system.stage=6;game.story_system.reward_given=true
	var controls: Control=game.mobile_controls
	await tap(0,controls.crouch_rect().get_center())
	check(game.player.crouching,"crouch control")
	await tap(0,controls.crouch_rect().get_center())
	check(not game.player.crouching,"stand control")
	var yaw:float=game.campus_view.eyes.yaw
	touch(0,Vector2(550,320),true)
	drag(0,Vector2(710,320),Vector2(160,0))
	touch(0,Vector2(710,320),false)
	await frames()
	check(game.campus_view.eyes.yaw!=yaw,"drag turns camera")
	touch(1,controls.stick_rect.get_center(),true)
	drag(1,controls.stick_rect.get_center()+Vector2(75,0))
	await frames()
	check(controls.direction.x>.5,"stick direction")
	touch(1,controls.stick_rect.get_center(),false)
	await frames()
	game.battle_view.start({"monster":{"uid":"touch-ui","id":"ink_slime","level":1,"hp":100000}},"probe")
	await frames(8)
	var table:Control=game.battle_view.get_child(0)
	await tap(0,table.row.get_child(0).get_global_rect().get_center())
	check(table.order.size()==1,"touch card")
	var actions:Control=table.info.get_parent().get_child(2)
	await tap(0,actions.get_child(1).get_global_rect().get_center())
	check(table.turn==2,"touch resolve turn")
	await tap(0,actions.get_child(0).get_global_rect().get_center())
	check(not game.battle_view.visible,"touch retreat")
	print("POCKET_CHECKS ",checks," ",failures)
	game.queue_free()
	await frames()
	quit(0 if failures.is_empty() else 1)
