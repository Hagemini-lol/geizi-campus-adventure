extends SubViewportContainer
# A transparent 3D camera above the live location keeps the cast clear of room walls.
var cast:RefCounted
var stage:=SubViewport.new()
var lens:=Camera3D.new()
var hero:Node3D
var guest:Node3D
var current:=""
var speaker:=""
var elapsed:=0.0

func setup(library:RefCounted) -> void:
	cast=library
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_bottom=-292
	stretch=true
	stage.own_world_3d=true
	stage.transparent_bg=true
	stage.msaa_3d=Viewport.MSAA_2X
	stage.render_target_update_mode=SubViewport.UPDATE_WHEN_PARENT_VISIBLE
	add_child(stage)
	stage.add_child(lens)
	lens.fov=34
	lens.position=Vector3(0,1.54,2.54)
	lens.current=true
	var light:=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-37,-28,0)
	light.light_energy=1.12
	stage.add_child(light)
	var fill:=DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(12,52,0)
	fill.light_energy=.63
	stage.add_child(fill)
	hero=cast.spawn("zhao_mugei")
	stage.add_child(hero)
	hero.rotation.y=.62

func show_line(actor:String,partner:String) -> void:
	speaker=actor
	if partner!=current:
		if is_instance_valid(guest):guest.queue_free()
		guest=null
		current=partner
		if not current.is_empty():
			guest=cast.spawn(current)
			stage.add_child(guest)
			guest.rotation.y=-.62
	visible=actor!="system" or guest!=null

func _process(delta:float) -> void:
	if not is_visible_in_tree():return
	elapsed+=delta
	var lead:=speaker=="zhao_mugei"
	var shift:=0.0 if speaker=="system" else (-.17 if lead else .17)
	var span:=minf(1.08,.26*size.x/maxf(size.y,1))
	lens.position.x=lerpf(lens.position.x,shift,1-exp(-delta*7))
	lens.look_at(Vector3(shift*.7,1.28,0))
	hero.position=Vector3(-span if guest!=null else 0.0,0,.09 if lead else -.16)
	cast.animate(hero,elapsed,false,lead)
	if is_instance_valid(guest):
		guest.position=Vector3(span,0,.09 if speaker==current else -.16)
		cast.animate(guest,elapsed,false,speaker==current)
