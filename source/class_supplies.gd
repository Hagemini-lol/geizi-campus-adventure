extends RefCounted
# Each item belongs to one classroom. Its location is the shelf, a sink or the player's hand.
const ITEMS:=["篮球","足球","羽毛球拍","扫帚","拖布","拖布桶"]
const HOME:=[Vector3(.93,.18,.46),Vector3(1.5,.18,.46),Vector3(1.45,.71,.48),Vector3(2.43,.02,.36),Vector3(2.81,.02,.37),Vector3(3.34,.01,.45)]
var state:Dictionary={}
var held:Node3D
var last_hand:=""
var targets:Array=[]
var current:=""
var revision:=0

func restore(data:Variant)->void:
	state=data.duplicate(true) if data is Dictionary else {}
	revision+=1
	last_hand="!"

func hand()->String:return state.get("hand","")
func kind(id:String)->String:return id.get_slice("|",1)
func wet(id:String)->bool:return state.get("water"+id,false)
func position(s:Dictionary,p:Vector3)->Vector3:
	return Vector3(s.span[0]+p.z,p.y,s.front-s.depth_world+p.x*s.depth_world/s.deep)

func shape(parent:Node3D,mesh:Mesh,p:Vector3,color:String)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(color)
	node.material_override=mat
	parent.add_child(node)
	node.position=p
	return node

func ring(parent:Node3D,p:Vector3,r:float,color:String)->MeshInstance3D:
	var mesh:=TorusMesh.new()
	mesh.inner_radius=r-.006
	mesh.outer_radius=r+.006
	mesh.rings=28
	mesh.ring_segments=6
	return shape(parent,mesh,p,color)

func item(host:Node3D,parent:Node3D,id:String)->Node3D:
	var node:=Node3D.new()
	parent.add_child(node)
	var parts:=[]
	var name:=kind(id)
	match name:
		"篮球","足球":
			var ball:=SphereMesh.new()
			ball.radius=.12
			ball.height=.24
			ball.radial_segments=24
			ball.rings=12
			var p:=Vector3.UP*.12
			shape(node,ball,p,"da6827" if name=="篮球" else "f7f5e6")
			if name=="篮球":
				for i in range(3):ring(node,p,.118,"392620").rotation=Vector3(PI/2 if i else 0.,i*PI/2,0.)
			else:
				for axis:Vector3 in [Vector3.UP,Vector3.DOWN,Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
					var patch:=CylinderMesh.new()
					patch.radial_segments=5
					patch.top_radius=.046
					patch.bottom_radius=.05
					patch.height=.008
					shape(node,patch,p+axis*.114,"263043").quaternion=Quaternion(Vector3.UP,axis)
		"羽毛球拍":
			var rim:=ring(node,Vector3.UP*.55,.105,"22629b")
			rim.rotation.z=PI/2
			rim.scale.x=1.29
			parts=[[0,.235,0,.014,.4,.014,"7995a9"],[0,.079,0,.035,.16,.035,"c65137"]]
			for i in range(-5,6):
				var span:=sqrt(1.-pow(i/6.,2))*.202
				parts.append([0,.55+i*.022,0,.003,.003,span,"f6f5df"])
				parts.append([0,.55,i*.017,.003,span*1.29,.003,"f6f5df"])
		"拖布桶":
			for i in range(9):ring(node,Vector3.UP*(.045+.046*i),.155+.003*i,"357aa5").scale.y=4.3
			ring(node,Vector3.UP*.44,.183,"bed1d6").scale.y=2.
			var bottom:=CylinderMesh.new()
			bottom.top_radius=.155
			bottom.bottom_radius=.151
			bottom.height=.028
			shape(node,bottom,Vector3.UP*.026,"315975")
			if wet(id):
				var water: CylinderMesh=bottom.duplicate()
				water.top_radius=.172
				shape(node,water,Vector3.UP*.367,"61c0df")
		"扫帚","拖布":
			var mop:=name=="拖布"
			parts=[[0,.76,0,.031,1.31,.031,"89b8c4" if mop else "c89957"],[0,.145,0,.112,.064,.306,"316589" if mop else "aa6232"]]
			for i in range(15):parts.append([0,.067,-.147+i*.021,.134 if mop else .05,.13,.018,("449bb6" if wet(id) else "e2dfc9") if mop else "ac8247"])
	if parts:host.batch(node,parts)
	return node

func target(p:Vector3,op:String,id:String,text:String,r:=.204)->void:
	targets.append({"point":p,"op":op,"id":id,"name":text,"radius":r,"action":"supply"})

func mount(host:Node3D,parent:Node3D,s:Dictionary,key:String)->void:
	var root:=Node3D.new()
	parent.add_child(root)
	var choices:=[]
	var old:=targets
	targets=choices
	if s.class10:
		for i in range(6):
			var id:String=key+"|"+ITEMS[i]
			var p:=position(s,HOME[i])
			var center:Vector3=p+Vector3.UP*[.12,.12,.49,.78,.78,.22][i]
			if not state.has(id):
				item(host,root,id).position=p
				target(center,"take",id,"拿起"+ITEMS[i],.22)
				if i==5 and wet(id) and kind(hand())=="拖布":target(center,"wet",hand(),"沾湿拖布",.29)
			elif hand()==id:target(center,"return",id,"放回"+ITEMS[i],.62)
		if hand().begins_with(key+"|"):target(position(s,Vector3(1.4,1,.4)),"return",hand(),"放回"+kind(hand()),.91)
	if s.wc:
		var d:float=s.span[1]-s.span[0]
		for i in range(5):
			var floor_sink:=i==4
			var id:=key+"#"+str(i)
			var tap:=position(s,Vector3(14.3,.87,.51) if floor_sink else Vector3(12.97+i*.9,1.18,d-.35))
			var basin:=position(s,Vector3(14.3,.36,.77) if floor_sink else Vector3(12.97+i*.9,.91,d-.43))
			var on:bool=state.get(id,false)
			target(tap,"tap",id,("关闭" if on else "打开")+"水龙头",.165)
			if on:
				var h:=tap.y-basin.y
				host.batch(root,[[tap.x,tap.y-h/2,tap.z,.039,h,.039,"87d4ea"],[basin.x,basin.y,basin.z,.94 if floor_sink else .27,.019,.89 if floor_sink else .45,"64bad6"]])
			if floor_sink:
				for tool:String in ["拖布桶","拖布"]:
					var slot:=key+"@"+tool
					var at:=basin+Vector3(0,-.306,.24 if tool=="拖布桶" else -.23)
					if state.has(slot):
						var stored:String=state[slot]
						item(host,root,stored).position=at
						target(at+Vector3.UP*(.21 if tool=="拖布桶" else .76),"take",stored,"取出"+tool,.235)
						if wet(stored) and tool=="拖布桶" and kind(hand())=="拖布":target(at+Vector3.UP*.36,"wet",hand(),"沾湿拖布",.22)
					elif kind(hand())==tool:target(basin,"place",hand(),"放入"+tool,.56)
			if on and kind(hand()) in ["拖布","拖布桶"] and not wet(hand()):
				target(basin+Vector3.UP*.066,"wet",hand(),"沾湿拖布" if kind(hand())=="拖布" else "接水",.28)
	root.set_meta("choices",choices)
	root.set_meta("revision",revision)
	root.name="Supplies"
	targets=old

func tick(host:Node3D)->void:
	targets=[]
	var h:=hand()
	if last_hand!=h+str(wet(h)):
		if is_instance_valid(held):held.queue_free()
		last_hand=h+str(wet(h))
		if h!="":
			held=item(host,host.view,h)
			held.scale=Vector3.ONE*.47
			held.rotation=Vector3(.2,-.92,-.22)
			held.position=Vector3(.32,-.35 if kind(h) not in ["扫帚","拖布"] else -.62,-.62)
	if is_instance_valid(held):held.visible=not host.game.dialogue_view.visible and not host.game.battle_view.visible
	var view:RefCounted=host.floor_view
	if not host.indoors.visible or view.active<0 or not view.chunks.has(view.active):return
	var room:Node2D=host.game.terrain.current_scene
	if not room.building.has("shafts"):return
	var s:Dictionary=room.building.floors[room.state.floor-1].rooms[view.active]
	if not (s.wc or s.class10):return
	var parent:Node3D=view.chunks[view.active]
	current=view.level_key+"/"+str(view.active)
	var root:=parent.get_node_or_null("Supplies")
	if root and root.get_meta("revision")!=revision:
		root.free()
		root=null
	if not root:
		mount(host,parent,s,current)
		root=parent.get_node("Supplies")
	targets=root.get_meta("choices")

func aim(host:Node3D)->Dictionary:
	var result:Dictionary={}
	var best:=INF
	var ray:Vector3=-host.view.global_basis.z
	if not host.indoors.visible and kind(hand())=="拖布" and ray.y<-.1:
		var hit:Vector3=host.view.position+ray*(.55-host.view.position.y)/ray.y
		if hit.distance_to(host.view.position)<2.6 and ((Vector2(hit.x,hit.z)-Vector2(264.72,139.8))/Vector2(8.7,13.9)).length()<=1.05:
			return {"action":"supply","op":"wet","id":hand(),"name":"沾湿拖布","at":host.game.player.position}
	for t:Dictionary in targets:
		if t.op=="take" and hand()!="":continue
		var offset:Vector3=t.point-host.view.position
		if offset.length()>2.55 or offset.dot(ray)<=0:continue
		var err:=offset.cross(ray).length()
		var score:=err+(.05 if t.op=="place" else 0.)
		if err<t.radius and score<best:
			best=score
			result=t.duplicate()
			result.at=host.game.player.position
	return result

func use(t:Dictionary)->void:
	var id:String=t.id
	match t.op:
		"take":
			if hand()!="":return
			if state.has(id):state.erase(str(state[id])+"@"+kind(id))
			state.hand=id
			state[id]="hand"
		"return":
			state.erase(id)
			state.erase("hand")
		"tap":
			state[id]=not state.get(id,false)
			if state[id] and id.ends_with("#4"):
				for tool:String in ["拖布桶","拖布"]:
					var slot:=current+"@"+tool
					if state.has(slot):state["water"+state[slot]]=true
		"place":
			state[current+"@"+kind(id)]=id
			state[id]=current
			state.erase("hand")
			if state.get(current+"#4",false):state["water"+id]=true
		"wet":state["water"+id]=true
	revision+=1
	targets=[]
