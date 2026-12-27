"""Blender --background --factory-startup --python tools/build_campus.py"""
from pathlib import Path
import json, math, random
import bpy, bmesh
from math import pi
root=Path(__file__).resolve().parents[1]
world=root/'卡牌战斗/world'
data=json.loads((root/'资源/地图/运行数据.json').read_text('utf-8-sig'))
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
random.seed(17)
cache={}
def group(name):
    global layer
    layer=bpy.data.collections.new(name)
    scene.collection.children.link(layer)
def part(color,x,y,z,w,d,h,shape='box',angle=0,spin=0):
    key=shape+color
    if key not in cache:
        bm=bmesh.new()
        if shape=='box': bmesh.ops.create_cube(bm,size=1)
        elif shape=='rock': bmesh.ops.create_icosphere(bm,subdivisions=1,radius=.5)
        elif shape=='ball': bmesh.ops.create_uvsphere(bm,u_segments=12,v_segments=8,radius=.5)
        else: bmesh.ops.create_cone(bm,cap_ends=True,segments=24,radius1=.5,radius2=.5 if shape=='disc' else .04,depth=1)
        mesh=bpy.data.meshes.new(key)
        bm.to_mesh(mesh)
        bm.free()
        mat=bpy.data.materials.get(color) or bpy.data.materials.new(color)
        mat.diffuse_color=[(int(color[i:i+2],16)/255)**2.2 for i in (0,2,4)]+[1]
        mesh.materials.append(mat)
        cache[key]=mesh
    ob=bpy.data.objects.new(key,cache[key])
    layer.objects.link(ob)
    ob.location=x,-y,z
    ob.scale=w,d,h
    ob.rotation_euler=(pi/2 if shape=='disc' else 0,angle,spin)
    return ob

# The student uniform uses one shared chest and back insignia.
group('student')
ink='182237'
jade='168d86'
white='fff5da'
skin='f1ba92'
hair='241f2b'
part(jade,0,0,1.107,.494,.31,.57)
part(ink,0,0,.83,.49,.307,.063)
part(ink,0,0,1.395,.56,.39,.15,'ball')
part(ink,0,-.152,1.335,.438,.19,.27,'ball')
part(white,0,.157,1.106,.014,.01,.565)
part(skin,0,0,1.46,.18,.19,.18)
part(skin,0,.023,1.64,.38,.355,.43,'ball')
part(hair,0,-.028,1.72,.425,.403,.39,'ball')
for i in range(-4,5):
    part('332938' if i%2 else hair,i*.041,.143-.004*i*i,1.789-.004*i*i,.102,.103,.16+(i%3)*.024,'rock',-.24+i*.09)
for s in [-1,1]:
    part(skin,s*.182,.02,1.615,.06,.07,.1,'ball')
    part(ink,s*.075,.199,1.635,.025,.015,.043,'ball')
    for t in [-1,1]:
        part('111628',s*.084,.202,1.635+t*.041,.149,.012,.011)
        part('111628',s*.084+t*.07,.202,1.635,.011,.012,.083)
    for a in [-1,1]:
        part(white,s*.257,a*.032,1.415,.137,.022,.012,'box',s*.085)
part(ink,0,.205,1.65,.036,.012,.011)
part('9a5043',0,.184,1.535,.064,.01,.009)
for side in [-1,1]:
    # Neutral straight pose. Runtime pivots are anchored at shoulder, elbow and wrist.
    group('upper'+str(side))
    part(jade,side*.304,0,1.261,.163,.216,.292)
    part(jade,side*.304,0,1.129,.175,.213,.154,'ball')
    for a in [-1,1]:
        part(white,side*.387,a*.032,1.264,.009,.022,.288)
    group('lower'+str(side))
    part(jade,side*.304,0,1.002,.158,.193,.242)
    for a in [-1,1]:
        part(white,side*.384,a*.032,1.002,.009,.022,.24)
    part(ink,side*.304,0,.855,.15,.174,.074)
    group('grip'+str(side))
    part(skin,side*.304,.006,.766,.115,.149,.148,'ball')
    part(skin,side*.255,.041,.784,.056,.081,.092,'ball')
    group('leg'+str(side))
    part(ink,side*.122,0,.446,.212,.253,.75)
    part('b3c4cb',side*.229,0,.448,.006,.016,.715)
    part(white,side*.122,.046,.085,.22,.356,.148,'box')
    part('34425d',side*.122,.046,.03,.225,.36,.045)
group('crest')
# Reference: hero/zhao_mugei.png (back) and hero/battle/zhao_mugei_rear_quarter.png.
# Units below follow a 124-wide patch. Positive relief points out of the jacket.
def school_crest():
    verts,faces,indices=[],[],[]
    def patch(points,depth,material=1):
        start=len(verts)
        verts.extend((x/124,-depth/124,z/124) for x,z in points)
        area=sum(x*v-u*z for (x,z),(u,v) in zip(points,points[1:]+points[:1]))
        order=list(range(start,len(verts)))
        faces.append(order if area>0 else order[::-1])
        indices.append(material)
    def arc(radius,start,end,count=40):
        return [(radius*math.cos(t),radius*math.sin(t))
                for t in (math.radians(start+(end-start)*i/count) for i in range(count+1))]
    # Each wing has five stepped feathers. The gaps expose the green fabric.
    for side in (-1,1):
        for feather in [
            [(21,16),(62,33),(61,25),(23,10)],
            [(24,8),(60,22),(58,16),(25,3)],
            [(25,1),(57,13),(54,7),(25,-4)],
            [(24,-6),(52,4),(49,-2),(24,-10)],
            [(22,-12),(47,-5),(42,-11),(22,-15)]]:
            patch([(side*x,z) for x,z in feather],0)
    patch(arc(30,0,351,39),.5,0)
    patch(arc(26.5,124,416)+arc(23.6,416,124),1)
    patch(arc(20.5,204,336,18)+arc(17.5,336,204,18),1)
    patch([(-14,8),(-14,1),(0,-12),(14,1),(14,8),(2,-2),
           (2,5),(-2,5),(-2,-2)],1)
    mesh=bpy.data.meshes.new('校徽 · 双翼')
    mesh.from_pydata(verts,[],faces)
    for color in ['0645da','f8fcff']:
        mat=bpy.data.materials.new(color)
        mat.diffuse_color=[(int(color[i:i+2],16)/255)**2.2 for i in (0,2,4)]+[1]
        mesh.materials.append(mat)
    for face,index in zip(mesh.polygons,indices):
        face.material_index=index
    mesh.update()
    return mesh

badge=bpy.data.objects.new('校徽 · 胸前',school_crest())
layer.objects.link(badge)
badge.scale=(.17,)*3
badge.location=(.126,-.157,1.248)
back=badge.copy()
layer.objects.link(back)
back.name='校徽 · 后背'
back.location=(0,.157,1.094)
back.rotation_euler.z=pi
back.scale=(.394,)*3
assert badge.data==back.data
# Standard double-sided card, Y points towards the face, anchor at bottom centre.
group('card')
part('d8ae63',0,0,.111,.151,.008,.222)
part('602238',0,-.0045,.111,.139,.002,.209)
part('1e3047',0,.0045,.111,.139,.002,.209)
for f in [-1,1]:
    part('dfbd80',0,f*.006,.111,.088,.0015,.088,'box',pi/4)
    part('26324b',0,f*.007,.111,.072,.001,.072,'box',pi/4)
    part('ffda89',0,f*.008,.111,.029,.002,.029,'box',pi/4)
    for s in [-1,1]:
        part('e4c382',0,f*.006,.111+s*.082,.017,.002,.017,'box',pi/4)
group('ink')
part('2a203c',0,0,.54,1.46,1.24,1.09,'ball')
part('463354',0,0,.87,1.22,1.04,.85,'ball')
for side in [-1,1]:
    part('2a203c',side*.44,0,1.22,.27,.27,.64,'cone',side*.38)
    part('fad574',side*.24,.486,.86,.235,.067,.135,'ball',side*.27)
    part('291831',side*.24,.514,.86,.039,.039,.14,'ball')
    part('322648',side*.53,.27,.22,.59,.72,.43,'ball')
part('927598',-.16,.38,1.124,.22,.075,.096,'ball',-.25)
import sys
sys.path.insert(0,str(root/'tools'))
from cast_models import build_cast
profiles=build_cast(group,part)
group('campus')
part('ccbfaa',160,180,-.12,320,360,.22)
for x,y,w,d in [(8,40,156,240),(239,55,49,170),(5,330,125,23),(159,320,22,23),(203,320,42,23)]:
    part('92af61',x+w/2,y+d/2,0,w,d,.026)
for x in range(130,246,3):
    part('a19a89',x,334,.001,.028,39,.002)
for y in range(316,355,3):
    part('a19a89',188,y,.002,118,.028,.002)
for x in [183,193]:
    part('b17a51',x,334,.004,.36,39,.007)
for i,(x,y,w,d) in enumerate(data['solids']):
    X,Y=x+w/2,y+d/2
    if i>=21:
        if i in [29,30,25,26]: h=6
        elif i==35:h=4
        elif i>40:h=3
        elif i>=36:h=1
        else:h=2
        part('957663',X,Y,h/2,w,d,h)
        if i>40:
            part('faf2d7',X,Y,3.16,1.6,.08,1)
        continue
    floors=1 if i in (3,20) else (3 if i in (2,6,9) else 4)
    H=floors*3.65
    part('dca678' if i%2 else 'e3c694',X,Y,H/2,w,d,H)
    part('414f57',X,Y,H+.27,w+.93,d+.93,.55)
    part('ab5441',X,Y,H+.63,w+.48,d+.48,.19)
    for j in range(floors):
        z=j*3.65
        part('fff0cf',X,Y,z+.28,w+.38,d+.38,.45)
        for side in (-1,1):
            for k in range(int(w/3.2)):
                cx=x+1.6+k*3.2
                part('467083',cx,Y+side*d/2,z+2.1,2.36,.14,1.89)
                part('e2d9bb',cx,Y+side*d/2,z+2.1,.095,.19,1.9)
            for k in range(int(d/3.2)):
                part('537d87',X+side*w/2,y+1.6+k*3.2,z+2.1,.14,2.36,1.89)
    for s in (-1,1):
        part('294858',X,Y+s*d/2,1.5,4,.34,3)
        part('a55038',X,Y+s*d/2,3.24,7,4,.37)
        for t in (-1,1):
            part('f3e2bf',X+t*2.9,Y+s*(d/2+1.65),1.5,.39,.39,3)
part('394753',188,353,6,27,3,.76)
part('b75d41',188,353,6.51,28,3.3,.35)
for x,y,_ in data['trees']:
    part('70513c',x,y,1.52,.37,.36,3.05)
    for j in range(3):
        part(random.choice(['679447','88a94c','47805d','a5ba53']),x+random.uniform(-.7,.7),y+random.uniform(-.68,.68),3.42+j*.58,3,3,3,'rock',random.random())
for x,y,w,d in data['ellipses']:
    for size,h,color in [(1,.33,'e9d7b2'),(.91,.345,'5faab4'),(.23,.8,'ddc89b'),(.12,1.85,'efdbad')]:
        disk=part(color,x+w/2,y+d/2,h/2,w*size,d*size,h,'disc')
        disk.rotation_euler.x=0
    part('609eaa',x+w/2,y+d/2,1.97,2.6,2.6,.38,'ball')
# Oval running track, pitch and four courts
for i in range(96):
    a=2*pi*i/96
    x,y=93+54*math.cos(a),170+85*math.sin(a)
    angle=math.atan2(-54*math.sin(a),85*math.cos(a))
    part('ae563e',x,y,.02,11,6.2,.018,'box',spin=angle)
    for lane in range(-4,5,2):
        part('f2cba6',x+lane*math.cos(angle),y-lane*math.sin(angle),.03,.087,6.25,.005,'box',spin=angle)
part('45996a',93,170,.04,68,106,.03)
for t in [-1,1]:
    part(white,93+33*t,170,.06,.21,104,.01)
    part(white,93,170+52*t,.06,66,.21,.01)
part(white,93,170,.06,66,.21,.01)
for x in (182,196,210,225):
    part('408b82',x,285,.02,13.8,24,.03)
    part(white,x,285,.04,13.8,.12,.01)
    for t in [-1,1]:
        part('c97550',x,285+t*9,.04,4,6,.01)
        part(white,x+t*6.45,285,.04,.1,23,.01)
# Export the meshes Blender actually triangulates, instanced by material.
bpy.context.view_layer.update()
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(root/'资源/校园试玩.blend'),compress=True)
output={'meshes':{},'groups':{},'walls':data['solids'],'trees':data['trees'],'areas':[[r['name'],r['world_bounds']] for r in data['regions']]}
def flat(rows): return [round(float(v),6) for row in rows for v in row]
for coll in scene.collection.children:
    items=output['groups'][coll.name]=[]
    for ob in coll.objects:
        mesh=ob.data
        if mesh.name not in output['meshes']:
            mesh.calc_loop_triangles()
            output['meshes'][mesh.name]=[[mesh.materials[t.material_index].name,flat(mesh.vertices[n].co for n in t.vertices)] for t in mesh.loop_triangles]
        items.append([mesh.name,flat(ob.matrix_world)])
# Share mesh data between cast members and skin the articulated groups at export.
groups=output['groups']
meshes=output['meshes']
for actor,profile in profiles.items():
    palette={'241f2b':profile['hair'],'332938':profile['hair'],'168d86':profile['coat']}
    for group_id in ['student','upper-1','upper1','lower-1','lower1']:
        result=[]
        for key,matrix in groups[group_id]:
            if not profile['glasses'] and (key=='box111628' or (key=='box182237' and abs(matrix[11]-1.65)<.001)):continue
            color=key[-6:]
            if color in palette:
                new_key=key[:-6]+palette[color]
                if new_key not in meshes:meshes[new_key]=[[palette[color],verts] for _,verts in meshes[key]]
                key=new_key
            result.append([key,matrix])
        if group_id=='student':
            result+=groups['look_'+actor]
            if profile['student']:result+=groups['crest']
        groups[group_id+'_'+actor]=result
output['profiles']=profiles
(world/'campus-model.js').write_text('const campusModel='+json.dumps(output,ensure_ascii=False,separators=(',',':')),encoding='utf8')
print('EXPORTED',len(items),len(output['meshes']))

# Both runtimes consume the same rig and proportions.
import subprocess
for step in ("detail_cast.cjs", "tailor_cast.cjs"):
    subprocess.run(["node", str(root/"tools"/step)],check=True,cwd=root)
