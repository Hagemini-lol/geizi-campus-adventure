extends SceneTree
func _initialize()->void:
	var folder:=ProjectSettings.globalize_path("res://").get_base_dir().trim_suffix("/").get_base_dir().path_join("资源")
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("地图/运行数据.json")))
	for r:Dictionary in data.regions:
		var im:=Image.load_from_file(folder.path_join("地图").path_join(r.image))
		var scale:=minf(1.,320./maxi(im.get_width(),im.get_height()))
		im.resize(maxi(2,roundi(im.get_width()*scale)),maxi(2,roundi(im.get_height()*scale)),Image.INTERPOLATE_LANCZOS)
		im.save_png(folder.path_join("校园光照/low_"+r.id+".png"))
	print("LOD ",data.regions.size())
	quit()
