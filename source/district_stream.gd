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

func load_region(index: int) -> bool:
	if current_scene != null: unload()
	var region: Dictionary = model["regions"][index]
	var entry: Dictionary=static_regions.get(str(region["id"]),{})
	if entry.is_empty(): return false
	current_scene = District.instantiate()
	current_scene.model = model
	current_scene.index = index
	add_child(current_scene)
	current_id = index
	transition_count += 1
	max_scene_count = maxi(max_scene_count,get_child_count())
	return true
