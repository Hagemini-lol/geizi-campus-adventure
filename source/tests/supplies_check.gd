extends SceneTree
var g:Node2D
var c:Node3D
var kit:RefCounted
func _initialize()->void:run.call_deferred()
func settle()->void:
	for i in range(7):await process_frame
	while g.transition_busy:await process_frame
func action(op:String,id:String)->void:
	kit.tick(c)
	for t:Dictionary in kit.targets:
		if t.op!=op or t.id!=id:continue
		c.view.position=t.point+Vector3(1.12,.43,.08)
		c.view.look_at(t.point)
		var choice:Dictionary=kit.aim(c)
		assert(choice.get("op")==op and choice.id==id,str([op,id,choice]))
		g.interaction_delay=0
		g.execute_interaction(choice)
		return
	assert(false,str([op,id,kit.targets]))
func run()->void:
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await settle()
	g.start_new_game()
	await settle()
	c=g.campus_view
	kit=c.supplies
	await g.change_interior(g.story_system.data.classroom)
	await settle()
	assert(c.floor_view.plans[0].books.size()==40)
	var event:=InputEventKey.new()
	event.keycode=KEY_CTRL
	event.pressed=true
	g._unhandled_input(event)
	assert(g.player.crouching)
	g._unhandled_input(event)
	assert(not g.player.crouching)
	var home:="B01/3/0|"
	for tool:String in kit.ITEMS:
		action("take",home+tool)
		assert(kit.hand()==home+tool)
		if tool!="拖布桶":action("return",home+tool)
	var row:Dictionary=g.interior_info.buildings.B01.floors[2]
	var idx:int=row.rooms.size()-2
	var bath:={"building":"B01","floor":3,"room":idx,"kind":"classroom"}
	var key:="B01/3/"+str(idx)
	await g.change_interior(bath)
	await settle()
	action("place",home+"拖布桶")
	action("tap",key+"#4")
	assert(kit.wet(home+"拖布桶"))
	action("tap",key+"#4")
	await g.change_interior(g.story_system.data.classroom)
	await settle()
	action("take",home+"拖布")
	await g.change_interior(bath)
	await settle()
	action("tap",key+"#0")
	action("wet",home+"拖布")
	assert(kit.wet(home+"拖布"))
	action("tap",key+"#0")
	action("place",home+"拖布")
	kit.restore(JSON.parse_string(JSON.stringify(kit.state)))
	action("take",home+"拖布桶")
	assert(kit.wet(kit.hand()))
	assert(kit.state.has(key+"@拖布"))
	print("SUPPLIES_OK")
	g.queue_free()
	await process_frame
	quit()
