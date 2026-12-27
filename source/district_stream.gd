extends Node2D

const District = preload("res://district_scene.tscn")
var model: Dictionary
var asset_root := ""
var current_scene: Node2D
var current_id := -1
var transition_count := 0
var active_texture_bytes := 0
var max_scene_count := 0
var static_regions: Dictionary={}

func configure(value: Dictionary, directory: String) -> void:
	y_sort_enabled = true
	model = value
	asset_root = directory
	var manifest: Variant=JSON.parse_string(FileAccess.get_file_as_string(asset_root.path_join("静态区块/清单.json")))
	if manifest is Dictionary:
		for entry: Dictionary in manifest.get("regions",[]): static_regions[str(entry["id"])]=entry
		for region: Dictionary in model["regions"]:
			var entry: Dictionary=static_regions.get(str(region["id"]),{})
			if entry.has("visual_bounds"):
				region["visual_bounds"]=entry["visual_bounds"]
				region["visual_areas"]=entry["visual_areas"]

func unload() -> void:
	if is_instance_valid(current_scene):
		current_scene.free()
	current_scene = null
	current_id = -1
	active_texture_bytes = 0

# Retain the last two collision districts for turnarounds and predicted crossings.
var parked:Dictionary={}

func _exit_tree()->void:
	for node:Node2D in parked.values():node.free()
	parked.clear()

func has_prepared(index:int)->bool:return parked.has(index)

func cache_scene(index:int,node:Node2D)->void:
	if parked.has(index):parked[index].free()
	parked[index]=node
	while parked.size()>2:
		var oldest:int=parked.keys()[0]
		parked[oldest].free()
		parked.erase(oldest)

func retain_district()->void:
	remove_child(current_scene)
	cache_scene(current_id,current_scene)
	current_scene=null
	current_id=-1

func prepare(index:int)->void:
	if index<0 or index==current_id or has_prepared(index):return
	var scene:=District.instantiate()
	scene.model=model
	scene.index=index
	scene.build()
	cache_scene(index,scene)

func load_region(index: int) -> bool:
	var cached:Node2D=parked.get(index)
	parked.erase(index)
	if current_scene!=null:
		if current_id>=0:retain_district()
		else:unload()
	var region: Dictionary = model["regions"][index]
	var entry: Dictionary=static_regions.get(str(region["id"]),{})
	if entry.is_empty(): return false
	if cached:current_scene=cached
	else:current_scene=District.instantiate()
	current_scene.model = model
	current_scene.index = index
	add_child(current_scene)
	current_id = index
	transition_count += 1
	max_scene_count = maxi(max_scene_count,get_child_count())
	return true
