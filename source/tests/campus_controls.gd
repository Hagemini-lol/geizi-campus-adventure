extends SceneTree
var g:Node2D
func _initialize()->void:go.call_deferred()
func wait_frames(n:int)->void:
	for i in range(n):await process_frame
func ready()->void:
	await wait_frames(3)
	while g.transition_busy:await process_frame

func go()->void:
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.start_new_game()
	await ready()
	var key:=InputEventKey.new()
	key.keycode=KEY_ESCAPE
	key.pressed=true
	g._input(key)
	assert(g.menu_view.visible)
	var mouse:=InputEventMouseButton.new()
	mouse.button_index=MOUSE_BUTTON_RIGHT
	mouse.pressed=true
	g._input(mouse)
	assert(not g.menu_view.visible)
	var prefs:RefCounted=g.preferences
	var ui:Control=g.front_end
	ui.open_settings()
	ui.bindings_page()
	ui.waiting="交互"
	key.keycode=KEY_G
	assert(ui.take_key(key))
	assert(ui.draft.bindings["交互"]==KEY_G)
	ui.open_settings(true)
	assert(ui.settings_controls.resolution.get_item_text(6)=="适应屏幕")
	prefs.apply(ui.draft,false)
	assert(prefs.matches(key,"交互"))
	ui.close_modal()
	assert(not g.combat_rules.hero.has("mp"))
	var old:Dictionary={"hero":g.combat_rules.hero.duplicate(true)}
	old.hero.mp=500
	old.hero.mp_current=100
	assert(g.combat_rules.valid_snapshot(old))
	g.combat_rules.restore(old)
	assert(not g.combat_rules.hero.has("mp") and g.combat_rules.hero.initial_ap==3)
	var door:Vector2=g.point(g.interior_info.entrances[0].door)*24
	g.map_jump(door+Vector2(0,46))
	await wait_frames(12)
	assert(g.fade.modulate.a==1)
	await ready()
	assert(g.fade.modulate.a==0 and g.player.position.distance_to(door+Vector2(0,46))<1)
	g.interaction_delay=0
	g.player.position=door+Vector2(0,24)
	await ready()
	assert(g.interior_state.get("building")=="B01")
	assert(g.interaction_label.text.is_empty())
	g.interaction_delay=0
	g.player.position.y=211.
	await ready()
	assert(g.interior_state.is_empty())
	await g.change_interior(g.story_system.data.classroom)
	await ready()
	var c:Node3D=g.campus_view
	var spec:Dictionary=g.terrain.current_scene.building.floors[2].rooms[0]
	for i in range(4):
		var pt:=Vector3(spec.span[1]-.238,1.32,5.34-2.18+i*.18)
		c.view.position=pt+Vector3(-1.15,.21,.1)
		c.view.look_at(pt)
		var switch:Dictionary=c.floor_view.switch_target(c)
		assert(switch.bank==i)
		g.execute_interaction(switch)
	assert(c.lighting.masks["B01/3/0"]==Vector4.ZERO)
	print("CAMPUS_CONTROLS_OK")
	g.queue_free()
	await wait_frames(5)
	quit()
