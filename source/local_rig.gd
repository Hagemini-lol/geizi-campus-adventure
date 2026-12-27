extends RefCounted
var folder:=""
var cache:Dictionary={}

func load_rig(id:String)->Dictionary:
	if cache.has(id):return cache[id]
	var file:=FileAccess.open(folder.path_join(id+".rig"),FileAccess.READ)
	if not file:return {}
	var meta:Dictionary=JSON.parse_string(file.get_buffer(file.get_32()).get_string_from_utf8())
	var mesh:=ArrayMesh.new()
	for part:Array in meta.surfaces:
		var n:=int(part[1])
		var arrays:=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=file.get_buffer(n*12).to_vector3_array()
		arrays[Mesh.ARRAY_NORMAL]=file.get_buffer(n*12).to_vector3_array()
		arrays[Mesh.ARRAY_TEX_UV]=file.get_buffer(n*8).to_vector2_array()
		arrays[Mesh.ARRAY_BONES]=file.get_buffer(n*16).to_int32_array()
		arrays[Mesh.ARRAY_WEIGHTS]=file.get_buffer(n*16).to_float32_array()
		arrays[Mesh.ARRAY_INDEX]=file.get_buffer(int(part[2])*4).to_int32_array()
		var image:=Image.load_from_file(folder.path_join(part[0]))
		if not image:return {}
		while image.get_width()>2048:image.resize(image.get_width()/2,image.get_height()/2,Image.INTERPOLATE_BILINEAR)
		image.generate_mipmaps()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_material(mesh.get_surface_count()-1,preload("res://cel_material.gd").create(ImageTexture.create_from_image(image)))
	meta.mesh=mesh
	cache[id]=meta
	return meta

func attach(body:Node3D,id:String,seated:bool)->bool:
	if folder=="" or id not in ["lao_ao","fei_yan"]:return false
	var data:=load_rig(id)
	if data.is_empty():return false
	var rig:=Skeleton3D.new()
	rig.name="Torso"
	body.add_child(rig)
	var skin:=Skin.new()
	var positions:Array[Vector3]=[]
	for bone:Array in data.bones:
		var p:Array=bone[2]
		positions.append(Vector3(p[0],p[1],p[2]))
		rig.add_bone(bone[0])
	for i in range(data.bones.size()):
		var parent:=int(data.bones[i][1])
		if parent>=0:rig.set_bone_parent(i,parent)
		rig.set_bone_rest(i,Transform3D(Basis.IDENTITY,positions[i]-(positions[parent] if parent>=0 else Vector3.ZERO)))
		skin.add_bind(i,Transform3D(Basis.IDENTITY,-positions[i]))
	rig.reset_bone_poses()
	var model:=MeshInstance3D.new()
	model.mesh=data.mesh
	model.skin=skin
	rig.add_child(model)
	model.skeleton=NodePath("..")
	body.set_meta("rigged",true)
	body.set_meta("seated",seated)
	body.set_meta("stride",0.)
	animate(body,0.,{},false)
	return true

func animate(body:Node3D,time:float,pose:Dictionary,speaking:bool)->void:
	var rig:Skeleton3D=body.get_node("Torso")
	var data:Dictionary=cache[body.get_meta("character")]
	var seated:bool=body.get_meta("seated")
	rig.position.y=pose.get("lift",0.)
	for i in range(1,data.bones.size()):
		var bone:String=data.bones[i][0]
		var rot:=Quaternion.IDENTITY
		if bone.ends_with("腕"):
			var angle:=.47 if body.get_meta("character")=="lao_ao" else .64
			rot=Quaternion(Vector3.BACK,angle*(-1 if bone.begins_with("左") else 1))
			if seated:rot=Quaternion(Vector3.RIGHT,-.72)*rot
		if seated and bone.ends_with("足"):rot=Quaternion(Vector3.RIGHT,-1.49)
		if seated and bone.ends_with("ひざ"):rot=Quaternion(Vector3.RIGHT,1.52)
		if seated and bone.ends_with("ひじ"):rot=Quaternion(Vector3.RIGHT,-.64)
		if bone=="上半身":rot=Quaternion(Vector3.RIGHT,.012*sin(time*2))
		if bone=="頭" and speaking:rot=Quaternion(Vector3.RIGHT,.052*sin(time*5))
		if pose.has(bone):rot=rot.slerp(pose[bone],pose.weight)
		rig.set_bone_pose_rotation(i,rot)
