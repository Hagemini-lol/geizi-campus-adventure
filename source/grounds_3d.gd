extends RefCounted
# Use the original district tiles for surface markings, clipping by district polygons.
var patches:Dictionary={}
var materials:Dictionary={}
var pending:Array=[]
var parent:Node3D
var game:Node2D

func setup(world:Node3D,owner_game:Node2D)->void:
	parent=world
	game=owner_game

func update(at:Vector3)->void:
	var here:=Vector2(at.x,at.z)
	for r:Dictionary in game.model.regions:
		var b:Array=r.world_bounds
		var gap:=here.distance_to(Vector2(clampf(at.x,b[0],b[0]+b[2]),clampf(at.z,b[1],b[1]+b[3])))
		if gap>114:
			if patches.has(r.id):
				patches[r.id].queue_free()
				patches.erase(r.id)
			pending.erase(r)
		elif gap<94 and not patches.has(r.id) and not pending.has(r):
			if gap<6:pending.push_front(r)
			else:pending.append(r)

func pump()->void:
	if pending.is_empty():return
	var r:Dictionary=pending.pop_front()
	var path:String=game.package_root.path_join("资源/地图").path_join(r.image)
	var image:=Image.load_from_file(path)
	if not image:return
	image.generate_mipmaps()
	var mat:=StandardMaterial3D.new()
	mat.albedo_texture=ImageTexture.create_from_image(image)
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.roughness=.97
	mat.albedo_color=Color(.58,.61,.65)
	var b:Array=r.world_bounds
	var group:=Node3D.new()
	parent.add_child(group)
	patches[r.id]=group
	for area:Array in r.world_areas:
		var node:=MeshInstance3D.new()
		var plane:=PlaneMesh.new()
		plane.size=Vector2(area[2],area[3])
		var surface:StandardMaterial3D=mat.duplicate()
		surface.uv1_scale=Vector3(area[2]/b[2],area[3]/b[3],1)
		surface.uv1_offset=Vector3((area[0]-b[0])/b[2],(area[1]-b[1])/b[3],0)
		plane.material=surface
		node.mesh=plane
		node.position=Vector3(area[0]+area[2]*.5,.076,area[1]+area[3]*.5)
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.add_child(node)

func fixtures()->Array:
	var parts:Array=[]
	for prop:Dictionary in game.model.props:
		var b:Array=prop.rect
		var x:float=b[0]+b[2]/2
		var z:float=b[1]+b[3]/2
		if prop.kind=="hoop":
			hoop(parts,x,z,1 if z<285 else -1)
		else:
			var cross:bool=b[2]>b[3]
			var length:float=maxf(b[2],b[3])
			var h:=1.54 if cross else 2.36
			for k in range(9):parts.append([x,h-k*.115,z,b[2] if cross else .018,.018,b[3] if not cross else .018,"eeeeea" if k==0 else "364355"])
			for k in range(ceili(length/.23)+1):
				var t:=k*.23-length/2
				parts.append([x+(t if cross else 0),h-.46,z+(0 if cross else t),.014,.93,.014,"364355"])
			for s in [-1,1]:parts.append([x+s*b[2]/2,h/2,z+s*b[3]/2,.105,h,.105,"345983"])
	for x in [26.,47.]:
		for s in [-1,1]:hoop(parts,x,324+s*5,-s)
	# Electronic notice screen and stone plinths at the south gate.
	for s in [-1,1]:
		parts.append([151.32+s*3.7,1.24,338,.32,2.48,.32,"344558"])
		parts.append([188+s*10,3,349.86,3.8,4.8,.4,"bdb6a7"])
		parts.append([188+s*10,5.48,349.86,4.2,.3,.72,"d8d3c1"])
	parts.append([151.32,3.7,338,10.6,4.4,.62,"273643"])
	parts.append([151.32,3.7,338.34,10.1,3.91,.12,"376791"])
	for i in range(7):parts.append([151.2,4.96-i*.38,338.42,7.6-(i%3),.075,.03,"86d9eb"])
	# Covered passage, west bleachers, pitches, beds around the fountain.
	for z in [39.,61.]:
		parts.append([195,3.32,z,35,.24,2.7,"985246"])
		for x in range(179,213,4):parts.append([x,1.66,z,.23,3.32,.24,"f0dfc0"])
	for i in range(8):
		parts.append([18-i*1.4,.36+i*.44,169,1.42,.58,64,"7895ae"])
		for z in range(139,201,2):parts.append([18-i*1.4,.73+i*.44,z,1.12,.28,1.61,"365e8d"])
	for s in [-1,1]:
		parts.append([93,2.58,170+s*52,8.2,.12,.12,"ffffff"])
		for dx in [-4,4]:parts.append([93+dx,1.29,170+s*52,.12,2.58,.12,"ffffff"])
		for i in range(28):parts.append([89+i*.29,1.17,170+s*53.35,.023,2.22,.022,"c4c8cb"])
	for i in range(72):
		var a:=TAU*i/72
		if i%9 in [0,1,8]:continue
		var x:=264.72+cos(a)*8.7
		var z:=139.8+sin(a)*13.9
		parts.append([x,.24,z,1.22,.46,1.36,"608347"])
		for n in range(4):parts.append([x+.31*cos(n*1.58),.52+.07*(n%2),z+.32*sin(n*1.58),.32,.29,.37,["d84367","ee9260","f5bcc4"][i%3]])
	for i in range(16):
		var a:=TAU*i/16
		for n in range(14):
			var t:=n/13.
			parts.append([264.72+4*t*cos(a),.55+7.8*t*(1.-t),139.8+6*t*sin(a),.105,.18,.115,"bcf1fd"])
	return parts

func hoop(parts:Array,x:float,z:float,side:int)->void:
	parts.append([x,1.49,z,.15,2.98,.16,"39507b"])
	parts.append([x,2.95,z+side*.48,.1,.12,1.13,"39507b"])
	parts.append([x,3.28,z+side,1.88,1.1,.115,"f7f3e2"])
	for i in range(16):
		var a:=TAU*i/16
		parts.append([x+.29*cos(a),3.03,z+side*1.36+.29*sin(a),.116,.055,.119,"b5402c"])
		if i%2==0:parts.append([x+.237*cos(a),2.86,z+side*1.36+.237*sin(a),.026,.33,.026,"efe9d5"])