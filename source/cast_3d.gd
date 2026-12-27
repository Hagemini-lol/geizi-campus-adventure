extends RefCounted
# Bake only the visible cast. Reuse a torso and joint meshes across all instances.
var models:Dictionary={}
var assets:Dictionary
var mesh_library:Callable
const AXES:=Basis(Vector3.RIGHT,-PI/2)
const ENEMIES=["ink_slime","book_eater","empty_uniform","dry_branch","book_eater_queen","dry_branch_ancient","empty_uniform_leader","gate_entity"]

func mesh(groups:Array) -> ArrayMesh:
	var id:="|".join(groups)
	if models.has(id):return models[id]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for group:String in groups:
		for part:Array in assets.groups[group]:
			var a:Array=part[1]
			var basis:=Basis(Vector3(a[0],a[4],a[8]),Vector3(a[1],a[5],a[9]),Vector3(a[2],a[6],a[10]))
			var transform:=Transform3D(AXES*basis,AXES*Vector3(a[3],a[7],a[11]))
			st.append_from(mesh_library.call(part[0]),0,transform)
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	st.set_material(mat)
	models[id]=st.commit()
	return models[id]

func limb(body:Node3D,tag:String,groups:Array,height:float) -> void:
	var joint:=Node3D.new()
	joint.name=tag
	joint.position.y=height
	var skin:=MeshInstance3D.new()
	skin.mesh=mesh(groups)
	skin.position.y=-height
	joint.add_child(skin)
	body.add_child(joint)

func spawn(id:String,seated:=false) -> Node3D:
	var body:=Node3D.new()
	body.set_meta("character",id)
	if id in ENEMIES:
		limb(body,"Torso",["ink" if id=="ink_slime" else id],0)
		body.set_meta("creature",true)
		return body
	if id=="gou_ga_boss":id="gou_ga"
	if not assets.profiles.has(id):id="student_male"
	limb(body,"Torso",["student_"+id],.82)
	for s in ["1","-1"]:
		limb(body,"Arm"+s,["upper"+s+"_"+id],1.37)
		limb(body,"Elbow"+s,["lower"+s+"_"+id,"hand"+s+"_"+id],1.125)
		body.get_node("Elbow"+s).reparent(body.get_node("Arm"+s),false)
		body.get_node("Arm"+s+"/Elbow"+s).position.y=-.245
		limb(body,"Leg"+s,["thigh"+s],.8)
		limb(body,"Knee"+s,["shin"+s],.438)
		body.get_node("Knee"+s).reparent(body.get_node("Leg"+s),false)
		body.get_node("Leg"+s+"/Knee"+s).position.y=-.362
		if seated:
			body.get_node("Leg"+s).rotation.x=-1.48
			body.get_node("Leg"+s+"/Knee"+s).rotation.x=1.53
			body.get_node("Arm"+s).rotation.x=-.55
			body.get_node("Arm"+s+"/Elbow"+s).rotation.x=-.89
	var profile:Dictionary=assets.profiles[id]
	body.scale=Vector3(profile.width,profile.height,profile.depth)
	body.set_meta("seated",seated)
	body.set_meta("pace",float(body.get_instance_id()%97)*.066)
	body.set_meta("stride",0.)
	return body

func animate(body:Node3D,time:float,moving:bool,speaking:=false) -> void:
	var torso:Node3D=body.get_node("Torso")
	if body.has_meta("creature"):
		torso.position.y=.07+.065*sin(time*3)
		torso.rotation.z=.035*sin(time*2)
		return
	var stride:=lerpf(body.get_meta("stride"),1. if moving else 0.,.24)
	body.set_meta("stride",stride)
	var phase:float=time*7.3+body.get_meta("pace")
	torso.rotation.x=.029*sin(time*6) if speaking else -.026*stride
	torso.rotation.y=.058*sin(phase)*stride
	torso.position.y=.82+absf(sin(phase))*.028*stride+sin(time*2)*.004
	if body.get_meta("seated"):return
	for s in ["1","-1"]:
		var wave:=sin(phase)*float(s)
		var flex:=maxf(0,cos(phase)*float(s))
		body.get_node("Leg"+s).rotation.x=(wave*.42-flex*.27)*stride
		body.get_node("Leg"+s+"/Knee"+s).rotation.x=flex*.62*stride
		body.get_node("Arm"+s).rotation.x=-wave*.28*stride+.06
		body.get_node("Arm"+s+"/Elbow"+s).rotation.x=-.16-.14*stride
		if speaking and s=="-1":
			body.get_node("Arm"+s).rotation.x=-.43
			body.get_node("Arm"+s+"/Elbow"+s).rotation.x=-.91+.21*sin(time*4)

func fade(body:Node3D,opacity:float) -> void:
	for joint:Node3D in body.get_children():
		var skin:MeshInstance3D=joint.get_child(0)
		skin.transparency=1-clampf(opacity,0,1)