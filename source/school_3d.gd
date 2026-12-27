extends RefCounted
# Work in physical metres, then map back to the shared room snapshot for combat.
const WHITE:="eef1ed"
const BLUE:="6899bb"
const STEEL:="89959f"
const BORDER:="2365ae"
const OAK:="f2c75a"
const WOOD:="854f32"
var parts:Array=[]
var sx:=1.
var sz:=1.
var w:=0.
var d:=0.
var spec:Dictionary
var reverse_front:=false

func box(x:float,y:float,z:float,a:float,b:float,c:float,col:String)->void:
	if reverse_front:z=d-z
	if a>0 and b>0 and c>0:parts.append([x*sx,y,z*sz,a*sx,b,c*sz,col])

func tiles(a:float,b:float,z:float,end:float)->void:
	box((a+b)/2,-.1,(z+end)/2,b-a,.2,end-z,"e3e5e1")
	for i in range(1,ceili((b-a)/.83)):box(a+i*.83,.0015,(z+end)/2,.012,.003,end-z,"a5b0b1")
	for i in range(1,ceili((end-z)/.83)):box((a+b)/2,.0015,z+i*.83,b-a,.003,.012,"a5b0b1")

func wall(a:float,b:float,z:float)->void:
	box((a+b)/2,1.7,z,b-a,3.4,.16,WHITE)
	box((a+b)/2,.61,z,b-a,1.22,.178,BLUE)
	box((a+b)/2,.07,z,b-a,.14,.202,"405765")
	box((a+b)/2,1.23,z,b-a,.035,.191,"416587")

func sidewall(x:float,a:float,b:float)->void:
	box(x,1.7,(a+b)/2,.2,3.4,b-a,WHITE)
	box(x,.61,(a+b)/2,.216,1.22,b-a,BLUE)
	box(x,.075,(a+b)/2,.235,.15,b-a,"405765")

func pane(x:float,z:float,size:float,side:int)->void:
	var u:=x-side*.116
	box(x,.45,z,.27,.9,size,BLUE)
	box(x,3.21,z,.27,.4,size,WHITE)
	box(u,1.96,z,.045,2.14,size,"a6ccdd")
	box(x+side*.07,.92,z,.46,.09,size+.14,"fbfaf2")
	for s in [-1,0,1]:box(u+side*.055,1.98,z+s*(size-.06)/2,.105,2.13,.069,"fdfcf8")
	for y in [.99,2.56,3.0]:box(u+side*.055,y,z,.115,.078,size,"f5f6f6")
	if side==1:
		for y in [.23,.71]:box(.22,y,z,.095,.056,size,"8797a3")
		for i in range(15):box(.245,.48,z+(i-7)*size*.055,.16,.58,.044,"ced6db")
		box(.22,.68,z+size*.46,.068,.067,.11,"b05847")

func window_wall(x:float,side:int)->void:
	var stride:=d/3
	for i in range(3):
		var z:float=(i+.5)*stride
		sidewall(x,z-stride*.5,z-stride*.5+.29)
		pane(x,z,stride-.58,side)
		sidewall(x,z+stride*.5-.29,z+stride*.5)

func pupil(x:float,z:float,n:int)->void:
	for s in [-1,1]:
		var a:float=x+.307*s
		for t in [-1,1]:box(a,.36,z+.18*t,.043,.69,.046,STEEL)
		box(a,.045,z,.06,.065,.48,"5d686f")
		box(x+s*.174,.23,z+.53,.038,.43,.038,STEEL)
		box(x+s*.174,.424,z+.835,.04,.814,.04,STEEL)
		box(x+s*.174,.04,z+.68,.055,.054,.4,"505c68")
	box(x,.63,z,.68,.14,.42,"929da4")
	box(x,.63,z+.214,.59,.092,.015,"404d59")
	box(x,.747,z,.8,.068,.53,BORDER)
	box(x,.782,z,.769,.016,.5,OAK)
	box(x,.441,z+.67,.44,.057,.412,BORDER)
	box(x,.472,z+.67,.414,.015,.389,OAK)
	box(x,.807,z+.848,.452,.22,.049,BORDER)
	box(x,.807,z+.818,.422,.187,.02,OAK)
	box(x,.807,z+.876,.422,.187,.02,OAK)
	if spec.class10 and n==16:
		for i in range(24):
			var a:=TAU*i/24
			box(x+.151*cos(a),.484,z+.67+.151*sin(a),.039,.012,.039,"fff9e1")
	if n%7 in [1,5]:
		box(x+.12,.812,z,.175,.04,.24,"f8ebcc")
		box(x+.12,.836,z,.19,.018,.25,["40886c","a64e41","528bae"][n%3])
		box(x+.12,.846,z-.05,.11,.004,.039,WHITE)

func blackboard()->void:
	var center:=w*.46
	box(center,1.94,.14,6.5,1.88,.15,"adb8bf")
	box(center,1.94,.226,6.35,1.75,.055,"16232a")
	box(center,1.94,.27,2.57,1.78,.11,"3e4d59")
	box(center,1.94,.334,2.4,1.57,.03,"dae9ef")
	box(center,2.6,.36,2.4,.18,.02,"397ab5")
	for i in range(6):
		var h:=.11+.11*((i*5)%6)
		box(center-.86+.18*i,1.59+h/2,.36,.126,h,.02,"4c88bd")
		box(center+.58,2.28-i*.117,.36,.78-.06*(i%3),.039,.02,"698fb7")
		box(center-2.3,2.45-.15*i,.26,1.3-i*.1,.02,.017,"cccfc4")
	box(center,1,.26,6.52,.058,.21,STEEL)
	box(center,.088,.99,5.65,.176,1.81,"b1afa6")
	box(center,.583,1.39,1.46,.82,.66,WOOD)
	box(center,1.035,1.39,1.62,.11,.8,"ab693f")
	box(center,1.21,1.33,.49,.31,.065,"273439")
	for s in [-1,1]:
		box(center+3.68*s,2.67,.18,.36,.5,.31,"26303a")
		box(center+3.68*s,2.64,.344,.21,.21,.035,"101820")
	box(center+4.86,1.89,.13,1.35,.91,.1,WOOD)
	box(center+4.86,1.89,.193,1.25,.82,.04,"2c668e")
	for i in range(4):box(center+4.41+.296*i,1.9-.11*(i%2),.225,.228,.48,.021,WHITE if i!=1 else OAK)

func bulletin()->void:
	var x:=w*.46
	box(x,1.89,.14,6.5,1.88,.15,WOOD)
	box(x,1.89,.225,6.36,1.75,.05,"204c43")
	for j in range(5):
		var pos:=x+(j-2)*1.22
		var ink:String=["ffc487","9fd3ee","f5a8ae","b5df8b","ffdb83"][j]
		box(pos,2.32,.264,.78,.021,.02,ink)
		for i in range(7):
			box(pos,2.23-.134*i,.27,.94-.093*((i+j)%4),.025,.018,"dedec6")
	for i in range(19):
		box(x-2.88+i*.32,1.16+.058*sin(i),.268,.22,.065,.02,"ffcf82" if i%2 else "80b9c8")

func lockers()->void:
	var count:=floori(d*.4/.47)
	for i in range(count):
		var z:=d*.5+(i-(count-1)*.5)*.47
		box(w-.28,1,z,.48,2,.465,"82959e")
		for j in range(3):
			var y:=.365+j*.647
			box(w-.538,y,z,.05,.621,.439,"bccbd0")
			box(w-.573,y,z+.147,.035,.12,.031,"435867")
			for k in range(3):box(w-.566,y+.136+k*.043,z,.009,.015,.22,"758792")

func room_plan(room:Node2D)->void:
	var row:Dictionary=room.building.floors[room.state.floor-1]
	spec=row.rooms[room.state.room]
	w=spec.deep
	d=spec.span[1]-spec.span[0]
	sx=room.dimensions.x/24/w
	sz=room.dimensions.y/24/d
	tiles(0,w,0,d)
	wall(0,w,0)
	window_wall(0,1)
	if spec.end!=0:
		window_wall(w,-1)
		var x:=w-2.31
		wall(0,x-1.09,d)
		wall(x+1.09,w,d)
		box(x,3.18,d,2.18,.44,.17,WHITE)
		for s in [-1,1]:
			box(x+s*1.075,1.48,d,.094,2.96,.25,WOOD)
			# Paired leaves are parked open against the reveals.
			leaf(x+s*.99,d-.48,1.01)
		for y in [2.43,2.95]:box(x,y,d,2.17,.095,.23,WOOD)
		box(x,2.7,d,2.05,.43,.046,"abd1da")
		box(x,2.7,d,.082,.47,.16,WOOD)
	else:
		wall(0,w,d)
	if room.is_office:
		for rect:Rect2 in room.furniture_footprints:
			var p:=rect.get_center()/24
			var a:=p.x/sx
			var b:=p.y/sz
			box(a,.74,b,rect.size.x/24/sx,.09,rect.size.y/24/sz,"aa7b51")
			box(a,.35,b,.25,.7,.3,STEEL)
	else:
		if spec.class10:bulletin()
		reverse_front=spec.class10
		blackboard()
		for i in range(32):
			var rect:Rect2=room.furniture_footprints[i]
			var front:float=d-rect.end.y/24/sz if reverse_front else rect.position.y/24/sz
			pupil(rect.get_center().x/24/sx,front+.25,i)
		reverse_front=false
		lockers()

func leaf(x:float,z:float,size:float)->void:
	box(x,.44,z,.09,.88,size,WOOD)
	box(x,1.61,z,.035,1.44,size-.1,"9dc7d1")
	for s in [-1,1]:box(x,1.6,z+s*(size-.086)/2,.094,1.56,.086,WOOD)
	for y in [.89,2.34]:box(x,y,z,.09,.12,size,WOOD)
	box(x,1.1,z-size*.37,.18,.22,.048,"d5b472")

func stairs(x:float,level:int,top:int)->void:
	for side in [-1,1]:
		box(x+side*2.2,1.7,.52,.15,7.35,5.1,WHITE)
	box(x,1.7,-2.04,4.4,7.35,.17,WHITE)
	box(x,5.19,.41,4.4,.2,5.18,WHITE)
	box(x,-2.12,.41,4.4,.22,5.18,WHITE)
	box(x,3.44,-1.945,2.81,1.97,.07,"89bad1")
	box(x,3.44,-1.87,.072,2.1,.09,WHITE)
	box(x,3.44,-1.87,2.85,.087,.09,WHITE)
	for k in [-1,0]:
		if level+k<1 or level+k>=top:continue
		var base:float=3.65*k
		box(x,base+1.725,-1.07,4.4,.2,1.88,"adb6bd")
		for i in range(11):
			for s in [-1,1]:
				var y:float=base+1.825*(i+1)/11 if s<0 else base+3.65-1.825*i/11
				var z:=2.86-i*.29
				box(x+s*1.065,y-.096,z,2.03,.192,.307,"bbc1c5")
				box(x+s*1.065,y+.002,z+.123,2.03,.012,.036,"737f85")
				box(x+s*.11,y+.47,z,.047,.94,.052,STEEL)
				box(x+s*.11,y+.96,z,.091,.084,.31,WOOD)
	if level==1:box(x+1.06,.62,2.94,2.12,1.24,.13,BLUE)
	if level==top:box(x-1.06,.62,2.94,2.12,1.24,.13,BLUE)

func hall_plan(room:Node2D)->void:
	var row:Dictionary=room.building.floors[room.state.floor-1]
	var a:float=row.hall_left
	var b:float=row.hall_right
	tiles(a,b,3,7.65)
	var gaps:Array=[]
	for x:float in room.building.shafts:
		gaps.append([x,2.2])
		stairs(x,room.state.floor,room.building.floors.size())
	for door:Dictionary in room.portals:
		if door.action!="room" or door.end!=0:continue
		var x:float=door.at.x/24
		gaps.append([x,.74])
		for s in [-1,1]:box(x+s*.735,1.48,3,.092,2.96,.27,WOOD)
		for y in [2.44,2.96]:box(x,y,3,1.5,.096,.24,WOOD)
		box(x,2.7,3,1.4,.43,.055,"a6cedb")
		box(x,3.19,3,1.5,.44,.16,WHITE)
		leaf(x-.66,2.32,1.33)
	gaps.sort_custom(func(u:Array,v:Array):return u[0]<v[0])
	var edge:=a
	for gap:Array in gaps:
		wall(edge,gap[0]-gap[1],3)
		edge=gap[0]+gap[1]
	wall(edge,b,3)
	var entrance:float=room.building.stairs_center_x/24
	for i in range(ceili((b-a)/3.2)):
		var l:=a+i*3.2
		var r:=minf(b,l+3.2)
		if room.state.floor==1 and absf((l+r)/2-entrance)<3.5:continue
		box((l+r)/2,.48,7.62,r-l,.96,.2,BLUE)
		box((l+r)/2,1.02,7.62,r-l,.12,.29,WHITE)
		box(l,1.7,7.62,.23,3.4,.31,WHITE)
		box((l+r)/2,3.17,7.62,r-l,.44,.24,WHITE)
		box((l+r)/2,2.63,7.62,r-l,.055,.12,STEEL)
		box((l+r)/2,1.98,7.62,.055,1.92,.12,STEEL)
	if room.state.floor==1:
		for s in [-1,1]:
			var x:float=entrance+s*1.94
			box(x,1.46,8.58,.045,2.67,1.84,"b4deec")
			for y in [.16,2.84]:box(x,y,8.58,.11,.14,1.95,"466476")
			for z in [7.68,9.49]:box(x,1.51,z,.115,2.73,.085,"466476")
			box(x-s*.11,1.27,9.3,.068,.76,.076,"e4d9b9")
			box(entrance+s*2.21,1.5,7.65,.5,3,.32,WHITE)
		box(entrance,3.24,7.62,6.75,.58,4,"824333")
		box(entrance,-.1,8.8,5,.18,2.55,"c6c4bd")
