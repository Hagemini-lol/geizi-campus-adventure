extends RefCounted
# Poses are sampled in place. Position always comes from navigation.
var clips:Array=[]
var choices:Dictionary={}
var rng:=RandomNumberGenerator.new()

func load_from(folder:String)->void:
	rng.randomize()
	var path:=folder.path_join("gaits.json")
	if not FileAccess.file_exists(path):return
	var raw:Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not raw is Array or raw.size()!=2:return
	for clip:Dictionary in raw:
		for rig:Dictionary in clip.values():
			for bone:String in rig:
				if bone=="height":continue
				var track:Array=rig[bone]
				for i in range(track.size()):
					var v:Array=track[i]
					track[i]=Quaternion(v[0],v[1],v[2],v[3]).normalized()
	clips=raw

func assign(body:Node3D,id:String,uid:String)->void:
	var key:=uid if not uid.is_empty() and (id in preload("res://npc_catalog.gd").ORDINARY_IDS) else id
	if not choices.has(key):choices[key]=rng.randi_range(0,1)
	body.set_meta("gait",choices[key])
	body.set_meta("phase",rng.randf_range(0.,1.))

func sample(body:Node3D,time:float,moving:bool)->Dictionary:
	var weight:float=body.get_meta("stride",0.)
	var clock:float=body.get_meta("walk_clock",time-.016)
	var dt:=clampf(time-clock,0.,.08)
	body.set_meta("walk_clock",time)
	var now:=body.global_position if body.is_inside_tree() else body.position
	var old:Vector3=body.get_meta("walk_at",now)
	body.set_meta("walk_at",now)
	if body.get_meta("seated",false):return {}
	weight=move_toward(weight,1. if moving else 0.,dt*7.)
	body.set_meta("stride",weight)
	if weight<.0001:return {}
	var index:int=body.get_meta("gait")
	var name:String=body.get_meta("character") if body.has_meta("rigged") else "campus"
	var phase:float=body.get_meta("phase")
	if moving:
		var distance:=Vector2(now.x-old.x,now.z-old.z).length()
		var cycle:=1.17 if index==0 else .86
		phase=fposmod(phase+clampf(distance/cycle,dt*.64,dt*2.3),1.)
		body.set_meta("phase",phase)
	if clips.is_empty():
		# Portable builds have no local motion files. Keep a distance-driven gait.
		var angle:=phase*TAU
		var stride:=.38 if index==0 else .27
		var procedural:={"weight":weight,"lift":.026*absf(sin(angle))*weight}
		for side:String in ["左","右"]:
			var t:=angle if side=="左" else angle+PI
			procedural[side+"足"]=Quaternion(Vector3.RIGHT,stride*cos(t))
			procedural[side+"ひざ"]=Quaternion(Vector3.RIGHT,.44*maxf(0.,sin(t)))
			procedural[side+"腕"]=Quaternion(Vector3.RIGHT,-stride*.69*cos(t))
			procedural[side+"ひじ"]=Quaternion(Vector3.RIGHT,-.22+.09*cos(t))
		return procedural
	var tracks:Dictionary=clips[index].get(name,clips[index].campus)
	var count:int=tracks.height.size()
	var f:=phase*count
	var a:=int(f)%count
	var b:=(a+1)%count
	var pose:={"weight":weight,"lift":lerpf(tracks.height[a],tracks.height[b],f-int(f))*weight}
	for key:String in tracks:
		if key!="height":pose[key]=tracks[key][a].slerp(tracks[key][b],f-int(f))
	return pose
