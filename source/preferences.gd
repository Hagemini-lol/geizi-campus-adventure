extends RefCounted

const RESOLUTIONS: Array[Vector2i]=[Vector2i(1280,800),Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080),Vector2i(2560,1440),Vector2i(3840,2160),Vector2i.ZERO]
const FPS_VALUES: Array[int]=[30,60,120,0]
const KEYS:={"蹲站":KEY_CTRL,"前进":KEY_W,"后退":KEY_S,"左移":KEY_A,"右移":KEY_D,"奔跑":KEY_SHIFT,"交互":KEY_E,"菜单":KEY_ESCAPE,"鼠标指针":KEY_ALT,"地图":KEY_M,"回南门":KEY_R,"全屏":KEY_F11,"调试显示":KEY_F3,"暂停":KEY_P,"确认":KEY_ENTER,"上一页":KEY_PAGEUP,"下一页":KEY_PAGEDOWN,"菜单备用":KEY_Y,"交互备用":KEY_X,"前进备用":KEY_UP,"后退备用":KEY_DOWN,"左移备用":KEY_LEFT,"右移备用":KEY_RIGHT,"鼠标交互":-1,"鼠标菜单":-2,"放大":-4,"缩小":-5}
func code(action:String)->int:return int(values.bindings.get(action,KEYS[action]))
func held(action:String)->bool:
	var k:=code(action)
	return (Input.is_mouse_button_pressed((-k) as MouseButton) if k<0 else Input.is_key_pressed(k as Key))
static func describe(k:int)->String:
	return str({-1:"左键",-2:"右键",-3:"中键",-4:"滚轮向上",-5:"滚轮向下"}.get(k,"鼠标 "+str(-k))) if k<0 else OS.get_keycode_string(k as Key)
func matches(event:InputEvent,action:String)->bool:
	if event is InputEventMouseButton:return event.pressed and -event.button_index==code(action)
	return event is InputEventKey and event.pressed and not event.echo and event.keycode==code(action)
var path: String
var values: Dictionary={"bindings":{},"resolution":0,"fullscreen":false,"vsync":true,"fps":60,"master":80.0,"music":70.0,"sfx":80.0,"mobile_fps":60,"control_scale":1.15,"control_margin":44.0,"control_opacity":.85,"reduce_flash":false,"camera_shake":true}

func mobile_mode() -> bool:
	return OS.has_feature("android") or "--mobile-controls" in OS.get_cmdline_user_args()

func configure(file_path: String) -> void:
	path=file_path
	for bus: String in ["Music","SFX"]:
		if AudioServer.get_bus_index(bus)<0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count-1,bus)
			AudioServer.set_bus_send(AudioServer.bus_count-1,"Master")
	var parsed: Variant=JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if parsed is Dictionary:values=normalise(parsed)
	apply(values,false)

func normalise(candidate: Dictionary) -> Dictionary:
	var result:=values.duplicate()
	for key: String in values:
		if not candidate.has(key):continue
		if key=="bindings":
			if candidate[key] is Dictionary:
				result.bindings={}
				for action:String in KEYS:
					var v:Variant=candidate.bindings.get(action,KEYS[action])
					if (v is int or v is float) and int(v)!=0:result.bindings[action]=int(v)
		elif key in ["fullscreen","vsync","reduce_flash","camera_shake"]:
			if candidate[key] is bool:result[key]=candidate[key]
		elif candidate[key] is float or candidate[key] is int:
			if is_finite(float(candidate[key])):result[key]=candidate[key]
	result["resolution"]=clampi(int(result["resolution"]),0,RESOLUTIONS.size()-1)
	result["fps"]=int(result["fps"]) if int(result["fps"]) in FPS_VALUES else 60
	for key: String in ["master","music","sfx"]:result[key]=clampf(float(result[key]),0,100)
	result["mobile_fps"]=int(result["mobile_fps"]) if int(result["mobile_fps"]) in [30,60] else 60
	result["control_scale"]=clampf(float(result["control_scale"]),1.0,1.4)
	result["control_margin"]=clampf(float(result["control_margin"]),28,76)
	result["control_opacity"]=clampf(float(result["control_opacity"]),.45,1.0)
	return result

func preview_volume(key: String, percent: float) -> void:
	var name: String={"master":"Master","music":"Music","sfx":"SFX"}.get(key,"")
	if name.is_empty():return
	var index:=AudioServer.get_bus_index(name)
	AudioServer.set_bus_mute(index,percent<=0)
	AudioServer.set_bus_volume_db(index,linear_to_db(maxf(percent/100.0,.0001)))

func apply(candidate: Dictionary, persist: bool=true) -> bool:
	values=normalise(candidate)
	for key: String in ["master","music","sfx"]:preview_volume(key,float(values[key]))
	Engine.max_fps=int(values["mobile_fps"] if mobile_mode() else values["fps"])
	if DisplayServer.get_name()!="headless" and not mobile_mode():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if values["fullscreen"] else DisplayServer.WINDOW_MODE_WINDOWED)
		if not values["fullscreen"]:
			var size:=RESOLUTIONS[int(values.resolution)]
			if size==Vector2i.ZERO:
				var area:=DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
				size=area.size-Vector2i(18,52)
				DisplayServer.window_set_position(area.position+Vector2i(9,36))
			DisplayServer.window_set_size(size)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values["vsync"] else DisplayServer.VSYNC_DISABLED)
	if not persist:return true
	if DirAccess.make_dir_recursive_absolute(path.get_base_dir())!=OK:return false
	var file:=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if file==null:return false
	file.store_string(JSON.stringify(values,"  "))
	file.flush();file.close()
	# ConfigFile replacement is independent of gameplay saves.
	if FileAccess.file_exists(path) and DirAccess.remove_absolute(path)!=OK:return false
	return DirAccess.rename_absolute(path+".tmp",path)==OK
