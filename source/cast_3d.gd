extends RefCounted
# Bake only the visible cast. Reuse a torso and joint meshes across all instances.
var models:Dictionary={}
var walk:=preload("res://walk_cycle.gd").new()
var local:=preload("res://local_rig.gd").new()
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
	st.set_material(preload("res://cel_material.gd").create())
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

func spawn(id:String,seated:=false,uid:="") -> Node3D:
	var body:=Node3D.new()
	body.set_meta("character",id)
	walk.assign(body,id,uid)
	if local.attach(body,id,seated):return body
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
	body.set_meta("stride",0.)
	return body

func animate(body:Node3D,time:float,moving:bool,speaking:=false) -> void:
	var pose:=walk.sample(body,time,moving)
	if body.has_meta("rigged"):
		local.animate(body,time,pose,speaking)
		return
	var torso:Node3D=body.get_node("Torso")
	if body.has_meta("creature"):
		torso.position.y=.07+.065*sin(time*3)
		torso.rotation.z=.035*sin(time*2)
		return
	var weight:float=pose.get("weight",0.)
	var lift:float=pose.get("lift",0.)
	torso.quaternion=Quaternion(Vector3.RIGHT,.029*sin(time*6) if speaking else 0.).slerp(pose.get("上半身",Quaternion.IDENTITY),weight)
	torso.position.y=.82+lift+sin(time*2)*.004*(1.-weight)
	if body.get_meta("seated"):return
	for s in ["1","-1"]:
		var side: String="左" if s=="1" else "右"
		var leg:Node3D=body.get_node("Leg"+s)
		var arm:Node3D=body.get_node("Arm"+s)
		leg.position.y=.8+lift
		arm.position.y=1.37+lift
		leg.quaternion=Quaternion.IDENTITY.slerp(pose.get(side+"足",Quaternion.IDENTITY),weight)
		leg.get_node("Knee"+s).quaternion=Quaternion.IDENTITY.slerp(pose.get(side+"ひざ",Quaternion.IDENTITY),weight)
		arm.quaternion=Quaternion(Vector3.RIGHT,.06).slerp(pose.get(side+"腕",Quaternion.IDENTITY),weight)
		arm.get_node("Elbow"+s).quaternion=Quaternion(Vector3.RIGHT,-.16).slerp(pose.get(side+"ひじ",Quaternion.IDENTITY),weight)
		if speaking and s=="-1":
			body.get_node("Arm"+s).rotation.x=-.43
			body.get_node("Arm"+s+"/Elbow"+s).rotation.x=-.91+.21*sin(time*4)

func fade(body:Node3D,opacity:float) -> void:
	for joint:Node3D in body.get_children():
		var skin:MeshInstance3D=joint.get_child(0)
		skin.transparency=1-clampf(opacity,0,1)
