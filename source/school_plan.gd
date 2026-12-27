extends RefCounted
const TEACHING:=["B01","B02","B05","B12","B13"]
const HEIGHT:=3.65
const HALL:=4.65
const SHAFT:=4.4
const NAMES:=["一","二","三","四","五","六","七","八","九","十","十一","十二","十三","十四","十五","十六","十七","十八","十九"]
const GRADES:=[ [19,16], [15,11], [10,6], [5,1] ]
const SUBJECTS:=["语文","数学","英语","物理","化学","生物","历史","地理","政治","体育","艺术","信息技术"]

static func arrange(building:Dictionary,id:String)->void:
	if id not in TEACHING:return
	var w:float=building.width_pixels/24
	building.shafts=[w/3,2*w/3]
	var academic:=id in ["B01","B05","B12"]
	var subjects:=0
	for row:Dictionary in building.floors:
		var level:=int(row.floor)
		var rooms:Array=row.rooms
		var limits:Array=GRADES[level-1] if level<=4 else [0,1]
		var count:int=limits[0]-limits[1]+1
		var target:int=([11,11,11,11,12] if id=="B12" else [13,14,14,13])[level-1] if academic else rooms.size()+2
		while rooms.size()<target:
			var added:Dictionary=rooms[-1].duplicate(true)
			added.index=rooms.size()
			added.class10=false
			rooms.append(added)
		var wings:=[[],[],[]]
		var loads:=[0.,0.,0.]
		var extras:=[]
		for i in range(rooms.size()):
			var room:Dictionary=rooms[i]
			room.wc=i>=target-2
			room.director=academic and level<=3 and i==count
			if academic:room.class10=level==3 and i==0
			if room.wc:
				room.office=true
				room.name="男卫生间" if i==target-2 else "女卫生间"
			elif academic:
				room.office=i>=count
				if room.director:room.name="教导主任办公室"
				elif room.office:
					room.name=SUBJECTS[subjects/2]+"组"+("一" if subjects%2==0 else "二")+"办公室"
					subjects+=1
				else:room.name=NAMES[limits[0]-i-1]+"班"
			if room.get("office",false):
				room.office_asset="office_white" if room.director else "office_wood"
			room.weight=.48 if room.get("office",false) else 1.
			if room.class10:room.weight=.86
			if room.director:room.weight=.34
			if room.wc:room.weight=.58
			if (academic and i<count) or (not academic and not room.wc):
				var wing:int=mini(2,i/2)
				if not academic:wing=mini(2,i*3/(target-2))
				wings[wing].append(room)
				loads[wing]+=room.weight
			else:extras.append(room)
		# Place a full-width office at the closed end before distributing the smaller bays.
		if wings[2].is_empty():
			var end:Dictionary=extras.pop_at(-3)
			end.weight=1.
			wings[2].append(end)
			loads[2]=1.
		if wings[0].is_empty():
			var end:Dictionary=extras.pop_front()
			end.weight=1.
			wings[0].append(end)
			loads[0]=1.
		for room:Dictionary in extras:
			var wing:=loads.find(loads.min())
			if wing==2:wings[wing].push_front(room)
			else:wings[wing].append(room)
			loads[wing]+=room.weight
		for k in range(3):
			var a:float=[0.,w/3+SHAFT/2,2*w/3+SHAFT/2][k]
			var high:float=[w/3-SHAFT/2,2*w/3-SHAFT/2,w][k]
			var unit:float=(high-a)/loads[k]
			var outer:Dictionary={}
			var width:=0.
			if id=="B12" and k!=1:
				outer=wings[k][0 if k==0 else -1]
				width=building.outer[0 if k==0 else 1]
				unit=(high-a-width)/maxf(.001,loads[k]-outer.weight)
			for room:Dictionary in wings[k]:
				var span:float=width if room==outer else unit*room.weight
				room.span=[a,a+span]
				room.end=-1 if a<.01 else (1 if a+span>w-.01 else 0)
				room.deep=17.6+(HALL if room.end!=0 else 0.)
				room.front=7.65 if room.end!=0 else 3.
				room.depth_world=room.deep
				if id=="B12":
					if room.end!=0:room.front+=building.projection[0 if room.end<0 else 1]
					room.depth_world=building.rear_depth+room.front-3.
				room.entry_at=room.deep*(1.-(room.front-5.34)/room.depth_world)
				room.front_door_x=a+span if room.end<0 else (a if room.end>0 else a+minf(1.45,span*.5))
				room.rear_door_x=null if room.end!=0 or room.get("office",false) or span<4.8 else a+span-1.45
				a+=span
		row.hall_left=wings[0][0].span[1]
		row.hall_right=wings[2][-1].span[0]

static func hall(scene:Node2D,row:Dictionary,level:int)->void:
	var a:float=row.hall_left*24
	var b:float=row.hall_right*24
	var openings:Array[Vector2]=[]
	scene.blockers.append(Rect2(0,65,a-7.,120))
	scene.blockers.append(Rect2(b+7.,65,scene.dimensions.x-b-7.,120))
	for wall in [a-2.,b-2.]:
		scene.blockers.append(Rect2(wall,65,4,38))
		scene.blockers.append(Rect2(wall,153,4,32))
	for spec:Dictionary in row.rooms:
		for side in ["front","rear"]:
			if spec[side+"_door_x"]==null:continue
			var x:float=spec[side+"_door_x"]*24
			var at:=Vector2(x,74)
			var trigger:=Rect2(x-10,71,20,3.6)
			if spec.end==0:openings.append(Vector2(x-16.,x+16.))
			if spec.end!=0:
				at=Vector2(x-spec.end*2.,128)
				trigger=Rect2(x-2.7,110.,5.4,36.)
			scene.portal(at,trigger,"room",{"side":side,"room":int(spec.index),"end":spec.end,"art_rect":trigger})
	openings.sort_custom(func(u:Vector2,v:Vector2):return u.x<v.x)
	var edge:=a
	for gap:Vector2 in openings:
		if gap.x>edge:scene.blockers.append(Rect2(edge,65.,gap.x-edge,7.))
		edge=gap.y
	if edge<b:scene.blockers.append(Rect2(edge,65.,b-edge,7.))
	if level==1:
		var x:float=scene.building.stairs_center_x
		scene.portal(Vector2(x,210),Rect2(x-38,209,76,11),"outside")

static func classroom(scene:Node2D,spec:Dictionary)->void:
	var size:Vector2=scene.dimensions
	var bay:float=spec.span[1]-spec.span[0]
	var pixels:=Vector2(size.x/spec.deep,size.y/bay)
	scene.blockers.clear()
	scene.furniture_footprints.clear()
	scene.portals.clear()
	if spec.wc:
		for box:Rect2 in preload("res://cubicles.gd").obstacles(bay,spec.name.begins_with("男")):
			scene.blockers.append(Rect2(box.position*pixels,box.size*pixels))
	elif scene.is_office:
		for item:Array in preload("res://office_3d.gd").plan(spec.deep,bay,spec.director,spec.entry_at if spec.end else -10.):
			var box:Rect2=item[1]
			var rect:=Rect2(box.position*pixels,box.size*pixels)
			if item[0]=="desk":
				scene.furniture_footprints.append(rect)
				rect.size.y+=.68*pixels.y
			scene.blockers.append(rect)
	else:
		for r in range(4):
			for c in range(10):
				var x:float=(1.7+floori(c/2.)*3.07+(c%2)*.95)*pixels.x
				var z:float=(.28+r*.16)*size.y
				var desk:=Rect2(Vector2(x,z)-pixels*Vector2(.39,.25),pixels*Vector2(.78,.91))
				if scene.is_ten_class:desk.position.y=size.y-desk.end.y
				scene.furniture_footprints.append(desk)
				if scene.is_ten_class and r*10+c==scene.HERO_SEAT_INDEX:
					scene.blockers.append(Rect2(Vector2(desk.position.x,desk.end.y-.36*pixels.y),Vector2(desk.size.x,.36*pixels.y)))
				else:
					var front:float=desk.end.y-.25*pixels.y if scene.is_ten_class else desk.position.y+.25*pixels.y
					var table:=Vector2(x,front)
					var chair:=table+Vector2(0,(-.67 if scene.is_ten_class else .67)*pixels.y)
					scene.blockers.append(Rect2(table-Vector2(.4,.265)*pixels,Vector2(.8,.53)*pixels))
					scene.blockers.append(Rect2(chair-Vector2(.23,.23)*pixels,Vector2(.46,.46)*pixels))
		var podium_y:=size.y-1.79*pixels.y if scene.is_ten_class else .99*pixels.y
		scene.blockers.append(Rect2(Vector2(size.x*.46-.81*pixels.x,podium_y),Vector2(1.62,.8)*pixels))
		if scene.is_ten_class:
			for box:Rect2 in [Rect2(spec.deep-.58,.84,.58,bay-1.68),Rect2(.51,0,3.13,.82)]:
				scene.blockers.append(Rect2(box.position*pixels,box.size*pixels))
		else:
			scene.blockers.append(Rect2(Vector2(1.1,bay-.4)*pixels,Vector2(10.24,.4)*pixels))
	scene.portals.clear()
	if spec.end!=0:
		var x:float=spec.entry_at*pixels.x
		var half:float=1.04*size.x/spec.depth_world
		scene.blockers.append(Rect2(0,size.y,x-half,7))
		scene.blockers.append(Rect2(x+half,size.y,size.x-x-half,7))
		var at:=Vector2(x,size.y-2)
		scene.portal(at,Rect2(at-Vector2(half,1),Vector2(2*half,4)),"corridor",{"side":"front","art_rect":Rect2(at-Vector2(24,40),Vector2(48,55))})
	else:
		var edge:=0.
		for side in ["front","rear"]:
			if spec[side+"_door_x"]==null:continue
			var at:=Vector2(size.x-2,(spec[side+"_door_x"]-spec.span[0])*pixels.y)
			var half:=.68*pixels.y
			if at.y-half>edge:scene.blockers.append(Rect2(size.x,edge,7,at.y-half-edge))
			edge=at.y+half
			scene.portal(at,Rect2(at-Vector2(1,half),Vector2(4,half*2)),"corridor",{"side":side,"art_rect":Rect2(at-Vector2(15,26),Vector2(30,52))})
		if edge<size.y:scene.blockers.append(Rect2(size.x,edge,7,size.y-edge))
	if scene.is_ten_class:scene.hero_seat=scene.seat_position(scene.HERO_SEAT_INDEX)
