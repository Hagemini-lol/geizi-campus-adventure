extends SubViewportContainer
var mannequin:Node3D
var library:RefCounted
var phase:=0.0
var scene:=SubViewport.new()

func setup(cast:RefCounted)->void:
	library=cast
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stretch=true
	scene.transparent_bg=true
	scene.own_world_3d=true
	scene.msaa_3d=Viewport.MSAA_2X
	scene.render_target_update_mode=SubViewport.UPDATE_WHEN_PARENT_VISIBLE
	add_child(scene)
	mannequin=library.spawn("zhao_mugei")
	scene.add_child(mannequin)
	var lens:=Camera3D.new()
	scene.add_child(lens)
	lens.position=Vector3(0,1.12,3.5)
	lens.look_at(Vector3(0,.83,0))
	lens.fov=36
	lens.current=true
	for i in [-1,1]:
		var light:=DirectionalLight3D.new()
		light.rotation_degrees=Vector3(-32,i*51,0)
		light.light_energy=.76 if i==1 else .48
		scene.add_child(light)
	var backdrop:=Control.new()
	backdrop.mouse_filter=Control.MOUSE_FILTER_IGNORE
	get_parent().add_child(backdrop)
	get_parent().move_child(backdrop,0)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.draw.connect(draw_border.bind(backdrop))
	backdrop.resized.connect(backdrop.queue_redraw)

func _process(dt:float)->void:
	if not is_visible_in_tree() or mannequin==null:return
	phase+=dt
	mannequin.rotation.y=.35+.15*sin(phase)
	library.animate(mannequin,phase,false)

func draw_border(backdrop:Control)->void:
	preload("res://ivory_ui.gd").ornament(backdrop)
	var p:=size*Vector2(.5,.5)
	for radius in [.39,.41,.52]:
		backdrop.draw_arc(p,size.x*radius,0,TAU,72,Color("605546"),1.2,true)
	for i in range(24):
		var v:=Vector2.from_angle(i*TAU/24)
		backdrop.draw_line(p+v*size.x*.41,p+v*size.x*.47,Color("786849"),1.2)