extends Node2D

const PPM := 24.0
var model: Dictionary
var index := -1
# Rendering is shared across districts. Stream only the active collision bodies.
func _ready() -> void:
	if get_child_count()==0:build()

func build()->void:
	y_sort_enabled = true
	var region: Dictionary = model["regions"][index]
	name = str(region["id"])
	var v: Array = region.get("visual_bounds",region["world_bounds"])
	var bounds := Rect2(v[0],v[1],v[2],v[3])
	for j: int in range(model["solids"].size()):
		var values: Array=model["solids"][j]
		var box := Rect2(values[0],values[1],values[2],values[3])
		if box.intersects(bounds.grow(1.0)): add_box(box,str(model["solid_owners"][j]))
	for values: Array in model.get("ellipses",[]):
		var box:=Rect2(values[0],values[1],values[2],values[3])
		if box.intersects(bounds): add_ellipse(box)
	for tree: Array in model["trees"]:
		if bounds.grow(3).has_point(Vector2(tree[0],tree[1])): add_tree(Vector2(tree[0],tree[1])*PPM)
	# Only the campus perimeter is physical; administrative boundaries use road gates.
	for box: Rect2 in [Rect2(-1,-1,322,1),Rect2(-1,360,322,1),Rect2(-1,0,1,360),Rect2(320,0,1,360)]:
		if box.intersects(bounds.grow(1)): add_box(box)

func add_box(box: Rect2, owner: String="campus_boundary") -> void:
	var body := StaticBody2D.new()
	body.set_meta("owner",owner)
	body.set_meta("world_box",Rect2(box.position*PPM,box.size*PPM))
	body.position = box.get_center()*PPM
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = box.size*PPM
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func add_ellipse(box: Rect2) -> void:
	var body:=StaticBody2D.new()
	body.position=box.get_center()*PPM
	body.set_meta("owner","fountain_basin")
	body.set_meta("world_box",Rect2(box.position*PPM,box.size*PPM))
	var collision:=CollisionShape2D.new()
	var shape:=ConvexPolygonShape2D.new()
	var points:=PackedVector2Array()
	for i: int in range(48): points.append(Vector2(cos(i*TAU/48),sin(i*TAU/48))*box.size*PPM/2)
	shape.points=points
	collision.shape=shape
	body.add_child(collision)
	add_child(body)

func add_tree(at: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = at
	body.z_index = 10
	var collision := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 0.175*PPM
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
