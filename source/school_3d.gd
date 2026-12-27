extends RefCounted
# Work in physical metres, then map back to the shared room snapshot for combat.
const WHITE:="ffffff"
const BLUE:="6899bb"
const STEEL:="89959f"
const BORDER:="2365ae"
const OAK:="f2c75a"
const WOOD:="854f32"
var parts:Array=[]
var books:Array=[]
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
	for i in range(1,ceili((b-a)/.83)):box(a+i*.83,.001,z+(end-z)/2,.007,.002,end-z,"c3c9c9")
	for i in range(1,ceili((end-z)/.83)):box((a+b)/2,.001,z+i*.83,b-a,.002,.007,"c3c9c9")

func wall(a:float,b:float,z:float)->void:
	# Keep the room's own finish in front of the adjoining room's light mask.
	if d>0 and (is_zero_approx(z) or is_equal_approx(z,d)):
		z+=.009 if z<d*.5 else -.009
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
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash([spec.index,n,d])
	var bx:=x+(.245 if rng.randi()%2 else -.245)
	var count:=rng.randi_range(2,8)
	var cover:=rng.randi_range(0,6)
	for j in range(count):
		var ox:=bx+rng.randf_range(-.012,.012)
		var y:=.8+j*.021
		var color:String=["cf692f","256982","458379","ac4947","445a9c","8b5071","509259"][cover if j==count-1 else rng.randi()%7]
		box(ox,y,z-.08,.211,.017,.277,"fff1ce")
		box(ox,y+.009,z-.08,.219,.004,.28,color)
		box(ox-.104,y,z-.08,.012,.022,.28,color)
		if j==count-1:
			box(ox,y+.012,z-.022,.198,.003,.069,"fff6df")
			books.append([ox,y+.016,d-z+.022 if reverse_front else z-.022,cover])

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
	if spec.class10:
		var pitch:=(d-1.68)/21.
		for i in range(21):
			var z:=.84+(i+.5)*pitch
			box(w-.3,.536,z,.51,1.06,pitch,"607987")
			for j in range(2):
				var y:=.278+j*.522
				box(w-.56,y,z,.035,.498,pitch-.019,"aec6d0")
				box(w-.586,y,z+pitch*.32,.026,.122,.03,"394b59")
				box(w-.58,y+.127,z-.071,.01,.052,.135,"ffefcb")
				for k in range(3):box(w-.58,y-.16+.034*k,z,.011,.014,.154,"647782")
		box(w-.304,1.08,d*.5,.58,.04,d-1.68,"cedde0")
		box(1.38,1.,d-.126,1.73,2.,.075,"8c5f42")
		for x in [.56,2.2]:box(x,1.,d-.444,.076,2.,.663,"be8a56")
		for y in [.14,.66,1.93]:box(1.38,y,d-.45,1.61,.065,.66,"d2a56b")
		box(2.96,1.18,d-.15,1.39,.16,.11,"819caa")
		return
	# Two rows of 21 compact student compartments below the 0.92 m sill.
	for i in range(21):
		var x:=1.34+i*.48
		box(x,.436,d-.23,.476,.838,.405,"748993")
		for j in range(2):
			var y:=.235+j*.402
			box(x,y,d-.44,.456,.382,.031,"b8c9ce")
			box(x+.158,y,d-.464,.032,.098,.024,"455961")
			box(x-.13,y+.09,d-.46,.105,.045,.012,"f9edd2")
			for k in range(2):box(x,y-.087+k*.04,d-.46,.15,.012,.019,"758792")

func washroom()->void:
	preload("res://cubicles.gd").draw(self)
	var unit:float=spec.deep/spec.depth_world
	box(14.3,.026,.75,1.24*unit,.052,1.24,"8ca8b1")
	for i in range(6):
		for side in [-1,1]:
			var offset:float=(i-2.5)*.205
			box(14.3+side*.57*unit,.245,.75+offset,.106*unit,.48,.201,"e8f0ec")
			box(14.3+offset*unit,.245,.75+side*.57,.201*unit,.48,.106,"e8f0ec")
	box(14.3,.87,.294,.05,.058,.47,STEEL)
	box(14.3,.831,.51,.06,.104,.05,STEEL)
	box(14.3,.939,.28,.153,.05,.04,"41729b")
	if spec.name.begins_with("男"):
		for i in range(5):
			var x:=1.8+i*1.85
			box(x,.805,d-.19,.43,.73,.19,"f5f6f7")
			box(x,.51,d-.31,.42,.17,.38,"f9fcfd")
			box(x,.596,d-.35,.29,.014,.21,"afc8d2")
			box(x,1.26,d-.17,.085,.12,.056,STEEL)
			box(x+.55,.94,d-.34,.052,1.13,.64,"aec3ce")
	box(14.32,.78,d-.36,3.78,.15,.66,"c6cbcb")
	box(14.32,1.69,d-.112,3.65,.96,.056,"94bcd0")
	for i in range(4):
		var x:=12.97+i*.9
		box(x,.868,d-.38,.69,.048,.42,WHITE)
		box(x,.895,d-.38,.52,.01,.29,"8ea9b6")
		box(x,1.02,d-.19,.048,.33,.053,STEEL)
		box(x,1.175,d-.291,.056,.062,.24,STEEL)

func fittings()->void:
	for row in range(3):
		for col in range(3):
			var x:=w*(.21+.29*col)
			var z:=d*(.26+.276*row)
			for s in [-1,1]:box(x+.51*s,3.215,z,.017,.39,.017,STEEL)
			box(x,3.04,z,1.38,.076,.25,"828e92")
			for s in [-1,1]:box(x,2.99,z+.067*s,1.31,.046,.055,"fffbdc")
	for s in [-1,1]:
		box(w*.46+s*1.48,3.01,.75,2.55,.11,.18,STEEL)
		box(w*.46+s*1.48,2.94,.75,2.49,.053,.117,"fffbdc")
		for j in [-1,1]:box(w*.46+s*1.48+j*.95,3.23,.75,.018,.4,.018,STEEL)
	if spec.end!=0:
		var z:=.19 if spec.class10 else d-.19
		var origin:float=spec.entry_at-2.18*spec.deep/spec.depth_world
		box(origin+.27,1.32,z,.77,.29,.061,"556475")
		for i in range(4):box(origin+i*.18,1.32,z+(.048 if spec.class10 else -.048),.145,.207,.044,"f6ebd1")
	else:
		box(w-.122,1.32,2.67,.055,.29,.77,"556475")
		for i in range(4):box(w-.167,1.32,2.4+i*.18,.044,.207,.145,"f6ebd1")

func room_plan(room:Variant)->void:
	if room is Dictionary:spec=room.spec
	else:spec=room.building.floors[room.state.floor-1].rooms[room.state.room]
	w=spec.deep
	d=spec.span[1]-spec.span[0]
	sx=room.dimensions.x/24/w
	sz=room.dimensions.y/24/d
	tiles(0,w,0,d)
	wall(0,w,0)
	window_wall(0,1)
	if spec.end!=0:
		window_wall(w,-1)
		var x:float=spec.entry_at
		var half:float=1.09*spec.deep/spec.depth_world
		wall(0,x-half,d)
		wall(x+half,w,d)
		box(x,3.18,d,2*half,.44,.17,WHITE)
		for s in [-1,1]:
			box(x+s*(half-.015),1.48,d,.094,2.96,.25,WOOD)

		for y in [2.43,2.95]:box(x,y,d,2*half,.095,.23,WOOD)
		box(x,2.7,d,2*half-.12,.43,.046,"abd1da")
		box(x,2.7,d,.082,.47,.16,WOOD)
	else:
		wall(0,w,d)
	if spec.wc: washroom()
	elif room.is_office:
		preload("res://office_3d.gd").draw(self)
	else:
		if spec.class10:bulletin()
		reverse_front=spec.class10
		blackboard()
		fittings()
		for i in range(40):
			var rect:Rect2=room.furniture_footprints[i]
			var front:float=d-rect.end.y/24/sz if reverse_front else rect.position.y/24/sz
			pupil(rect.get_center().x/24/sx,front+.25,i)
		lockers()
		reverse_front=false

func stairs(x:float,top:int)->void:
	var height:=3.65*top
	for side in [-1,1]:
		box(x+side*2.2,height*.5,.52,.15,height,5.1,WHITE)
	box(x,height*.5,-2.04,4.4,height,.17,WHITE)
	box(x,height-.14,.41,4.4,.2,5.18,WHITE)
	tiles(x-2.2,x+2.2,-2.04,3.)
	for k in range(top-1):
		var base:float=k*3.65
		for side in [-1,1]:
			for i in range(11):
				var y:float=base+(1.825*i/11 if side<0 else 3.65-1.825*(i+1)/11)
				var z:=2.86-i*.29
				box(x+side*2.09,y+.62,z,.055,1.25,.293,BLUE)
				if i%3==1:box(x+side*2.055,y+.963,z,.157,.053,.046,STEEL)
			if k<top-1:
				var rise:float=.9125 if side<0 else 2.7375
				for anchor in [.11,2.01]:
					box(x+side*anchor,base+rise+1.03,1.405,.09,.081,3.68,WOOD)
					parts[-1].append(-side*atan(1.825/3.19))
		box(x,base+2.37,-1.937,4.38,1.11,.037,BLUE)
		box(x,base+3.52,-1.91,2.84,1.86,.055,"9dbed4")
		for i in [-1,0,1]:box(x+1.42*i,base+3.52,-1.84,.069,1.93,.089,WHITE)
		for y in [2.58,3.78,4.46]:box(x,base+y,-1.84,2.92,.07,.089,WHITE)
		box(x,base+2.54,-1.76,3.04,.095,.38,"e5dfcc")
		box(x,base+4.83,-1.62,1.38,.12,.19,"fffbdc")
		box(x,base+1.725,-1.07,4.4,.2,1.88,"e3e5e1")
		for step in range(7):box(x-1.93+step*.64,base+1.827,-1.07,.014,.005,1.88,"97a5ad")
		for step in range(4):box(x,base+1.827,-1.9+step*.56,4.4,.005,.015,"97a5ad")
		for i in range(11):
			for s in [-1,1]:
				var y:float=base+1.825*(i+1)/11 if s<0 else base+3.65-1.825*i/11
				var z:=2.86-i*.29
				box(x+s*1.065,y-.096,z,2.03,.192,.307,"bbc1c5")
				box(x+s*1.065,y+.002,z+.123,2.03,.012,.036,"737f85")
				box(x+s*.11,y+.47,z,.047,.94,.052,STEEL)
				box(x+s*.11,y+.46,z,.042,.17,.31,STEEL)
	box(x+1.06,.62,2.94,2.12,1.24,.13,BLUE)
	box(x-1.06,3.65*(top-1)+.62,2.94,2.12,1.24,.13,BLUE)

func hall_plan(room:Node2D)->void:
	var row:Dictionary=room.building.floors[room.state.floor-1]
	var a:float=row.hall_left
	var b:float=row.hall_right
	tiles(a,b,3,7.65)
	var gaps:Array=[]
	for x:float in room.building.shafts:
		gaps.append([x,2.2])
	for door:Dictionary in room.portals:
		if door.action!="room" or door.end!=0:continue
		var x:float=door.at.x/24
		gaps.append([x,.74])
		for s in [-1,1]:box(x+s*.735,1.48,3,.092,2.96,.27,WOOD)
		for y in [2.44,2.96]:box(x,y,3,1.5,.096,.24,WOOD)
		box(x,2.7,3,1.4,.43,.055,"a6cedb")
		box(x,3.19,3,1.5,.44,.16,WHITE)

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
		box(entrance,-.045,9.73,5.76,.09,4.14,"e3e5e1")
		for i in range(8):box(entrance,.008,7.8+i*.5,5.76,.008,.014,"818887")
		for s in [-1,1]:box(entrance+s*2.92,1.5,9.27,.36,3,.36,"f4e5c6")
