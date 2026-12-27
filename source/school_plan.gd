extends RefCounted
const TEACHING:=["B01","B02","B05","B12","B13"]
const HEIGHT:=3.65
const HALL:=4.65
const SHAFT:=4.4
const NAMES:=["一","二","三","四","五","六","七","八","九","十","十一","十二","十三","十四","十五","十六","十七","十八","十九"]
const GRADES:=[ [19,16], [15,11], [10,6], [5,1] ]
const SUBJECTS:=["语文","数学","英语","物理","化学","生物","历史","地理","政治","体育","艺术","信息技术"]

static func assign_rooms(row:Dictionary)->void:
	var level:=int(row.floor)
	var limits:Array=GRADES[level-1] if level<=4 else [0,1]
	var count:int=limits[0]-limits[1]+1
	for i in range(row.rooms.size()):
		var room:Dictionary=row.rooms[i]
		room.class10=level==3 and i==0
		room.office=i>=count
		if not room.office:
			room.name=NAMES[limits[0]-i-1]+"班"
			room.erase("office_location")
			room.erase("office_asset")
		else:
			var director:=level==1 and i==count
			room.office_asset="office_white" if director else "office_wood"
			room.name="教导主任办公室" if director else SUBJECTS[(i-count+(level-1)*3)%SUBJECTS.size()]+"教师办公室"

static func arrange(building:Dictionary,id:String)->void:
	if id not in TEACHING:return
	var w:float=building.width_pixels/24
	var left:=w/3
	var right:=2*w/3
	building.shafts=[left,right]
	for row:Dictionary in building.floors:
		var rooms:Array=row.rooms
		var n:=rooms.size()
		var third:=roundi(n/3.0)
		var bays:=[0.0,left-SHAFT/2,left+SHAFT/2,right-SHAFT/2,right+SHAFT/2,w]
		var order:Array=rooms.duplicate()
		# Keep quest indices stable. Move the office that occupied the end bay to a stair bay.
		if id in ["B01","B05","B12"]:
			assign_rooms(row)
		elif order[-1].get("office",false):
			var office:Dictionary=order.pop_back()
			order.insert(n-third-1,office)
		for i in range(n):
			var room:Dictionary=order[i]
			var wing:=0 if i<third else (1 if i<n-third else 2)
			var start:int=[0,third,n-third][wing]
			var amount:=n-2*third if wing==1 else third
			var span:float=(bays[wing*2+1]-bays[wing*2])/amount
			var a:float=bays[wing*2]+(i-start)*span
			room.span=[a,a+span]
			room.end=-1 if i==0 else (1 if i==n-1 else 0)
			room.deep=15.1+HALL if room.end!=0 else 15.1
			if room.end!=0:
				room.front_door_x=a+span if i==0 else a
				room.rear_door_x=null
			else:
				room.front_door_x=a+1.45
				room.rear_door_x=a+span-1.45
		row.hall_left=order[0].span[1]
		row.hall_right=order[-1].span[0]

static func hall(scene:Node2D,row:Dictionary,level:int)->void:
	var a:float=row.hall_left*24
	var b:float=row.hall_right*24
	scene.blockers.append(Rect2(0,69,a,115))
	scene.blockers.append(Rect2(b,69,scene.dimensions.x-b,115))
	for center:float in scene.building.shafts:
		for sign in [-1,1]:
			if (sign<0 and level>=scene.building.floors.size()) or (sign>0 and level==1):continue
			var x:float=(center+sign*1.03)*24
			scene.portal(Vector2(x,84),Rect2(x-20,70,40,19),"up" if sign<0 else "down_right",{"shaft":center})
	for spec:Dictionary in row.rooms:
		for side in ["front","rear"]:
			if spec[side+"_door_x"]==null:continue
			var x:float=spec[side+"_door_x"]*24
			var at:=Vector2(x,86)
			var trigger:=Rect2(x-15,70,30,21)
			if spec.end!=0:
				at=Vector2(x-spec.end*12,127)
				trigger=Rect2(at-Vector2(9,24),Vector2(18,48))
			scene.portal(at,trigger,"room",{"side":side,"room":int(spec.index),"end":spec.end,"art_rect":trigger})
	if level==1:
		var x:float=scene.building.stairs_center_x
		scene.portal(Vector2(x,169),Rect2(x-38,161,76,19),"outside")

static func classroom(scene:Node2D,spec:Dictionary)->void:
	var size:Vector2=scene.dimensions
	var bay:float=spec.span[1]-spec.span[0]
	var pixels:=Vector2(size.x/spec.deep,size.y/bay)
	scene.blockers.clear()
	scene.furniture_footprints.clear()
	scene.portals.clear()
	if scene.is_office:scene.configure_office(scene.source_factor)
	else:
		for r in range(4):
			for c in range(8):
				var x:float=(2.1+floori(c/2.)*3.04+(c%2)*.95)*pixels.x
				var z:float=(.285+r*.166)*size.y
				var desk:=Rect2(Vector2(x,z)-pixels*Vector2(.39,.25),pixels*Vector2(.78,.91))
				if scene.is_ten_class:desk.position.y=size.y-desk.end.y
				scene.furniture_footprints.append(desk)
				if scene.is_ten_class and r*8+c==scene.HERO_SEAT_INDEX:
					scene.blockers.append(Rect2(Vector2(desk.position.x,desk.end.y-.36*pixels.y),Vector2(desk.size.x,.36*pixels.y)))
				else:scene.blockers.append(desk.grow(-1.45))
		var podium_y:=size.y-1.76*pixels.y if scene.is_ten_class else 1.14*pixels.y
		scene.blockers.append(Rect2(Vector2(size.x*.43,podium_y),Vector2(size.x*.12,.62*pixels.y)))
		# Wardrobe occupies only the wall strip between the two doors.
		scene.blockers.append(Rect2(size.x-.5*pixels.x,.34*size.y,.5*pixels.x,.32*size.y))
	scene.portals.clear()
	if spec.end!=0:
		var at:=Vector2(size.x-2.31*pixels.x,size.y-11)
		scene.portal(at,Rect2(at-Vector2(22,9),Vector2(44,18)),"corridor",{"side":"front","art_rect":Rect2(at-Vector2(24,40),Vector2(48,55))})
	else:
		for side in ["front","rear"]:
			var at:=Vector2(size.x-10,(spec[side+"_door_x"]-spec.span[0])*pixels.y)
			scene.portal(at,Rect2(at-Vector2(8,13),Vector2(16,26)),"corridor",{"side":side,"art_rect":Rect2(at-Vector2(15,26),Vector2(30,52))})
	if scene.is_ten_class:scene.hero_seat=scene.seat_position(scene.HERO_SEAT_INDEX)
