extends RefCounted
# Join the three source footprints before generating navigation or the five floors.
static func align(info:Dictionary,model:Dictionary)->void:
	var parts:Array=[]
	var ids:Array=[]
	for i in range(model.solids.size()):
		if model.solid_owners[i]=="B12":
			ids.append(i)
			parts.append(model.solids[i].duplicate())
	if parts.size()!=3:return
	var b:Dictionary=info.buildings.B12
	var main:Array=parts[0].duplicate()
	var west:Array=parts[1]
	var east:Array=parts[2]
	var front:float=main[1]+main[3]
	var left:float=main[0]-west[0]
	var right:float=east[0]+east[2]-main[0]-main[2]
	var trim:=left*.12
	main[0]+=trim
	main[2]+=trim
	left-=trim
	var extra:=[west[1]+west[3]-front,east[1]+east[3]-front]
	# Stop short of the basketball hoop line to the north.
	var depth:=16.1
	var width:float=left+main[2]+right
	var blocks:=[[main[0],front-depth,main[2],depth],[west[0],front-depth,left,depth+extra[0]],[main[0]+main[2],front-depth,right,depth+extra[1]]]
	b.width_pixels=width*24
	b.stairs_center_x=(left+main[2]*.5)*24
	b.outer=[left,right]
	b.projection=extra
	b.rear_depth=depth-4.65
	b.box=blocks[0]
	for e:Dictionary in info.entrances:
		if e.id=="B12":
			e.box=blocks[0]
			e.old_blocks=parts
			e.wings=blocks.slice(1)
	var mask:PackedByteArray=model.blocked.to_ascii_buffer()
	for i in range(3):
		var box:Array=blocks[i]
		model.solids[ids[i]]=box
		for z in range(floori(box[1]),ceili(box[1]+box[3])):
			for x in range(floori(box[0]),ceili(box[0]+box[2])):mask[z*320+x]=49
	model.blocked=mask.get_string_from_ascii()

static func extensions(entry:Dictionary,floors:int)->Array:
	var output:=[]
	var h:=3.65*floors
	for b:Array in entry.wings:
		var x:float=b[0]+b[2]/2
		var z:float=b[1]+b[3]/2
		output.append([x,h/2,z,b[2],h,b[3],"a65a49"])
		output.append([x,h+.15,z,b[2]+.55,.31,b[3]+.68,"e6d8bf"])
		output.append([x,h+.47,z,b[2]+.48,.33,b[3]+.52,"444e5c"])
		for j in range(floors):
			var y:=j*3.65
			output.append([x,y+.28,z,b[2]+.29,.35,b[3]+.32,"e7dcc7"])
			for s in [-1,1]:
				for i in range(3):
					var w:float=b[2]/3.
					var u:float=b[0]+w*(i+.5)
					var v:float=z+s*b[3]*.5
					output.append([u,y+2.,v,w-.59,1.98,.16,"597988"])
					for n in [-1,0,1]:output.append([u+n*(w-.65)*.5,y+2.,v,.085,2.,.2,"efe4ce"])
					output.append([u,y+2.56,v,w-.56,.08,.22,"efe4ce"])
					output.append([u,y+1.,v,w-.43,.12,.32,"e5d8bc"])
	return output
