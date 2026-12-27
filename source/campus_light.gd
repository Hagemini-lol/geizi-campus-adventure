extends RefCounted
var folder:String
var cache:Dictionary={}
var tracked:Array[WeakRef]=[]
var sky:ShaderMaterial
var phase:=-1
var last_strength:=-1.
var masks:Dictionary={}
var paint:Shader
var yard:Shader
var host:Node3D
const TIMES:=[Vector4(.78,.13,-.35,.44),Vector4(-.66,.77,-.3,1.),Vector4(.91,.49,.12,.91),Vector4(.85,.085,-.22,.48),Vector4(-.35,.65,.32,.26),Vector4(.13,.95,.09,1.07)]
const TINT:=[Color("a2acdb"),Color("fff7e8"),Color("ffdaad"),Color("e6a18f"),Color("7395d0"),Color("fffefa")]
const COMMON="""
uniform vec4 sun;
uniform vec3 tint;
uniform sampler2D grain_n : repeat_enable, filter_linear_mipmap;
uniform sampler2D grain_orm : repeat_enable, filter_linear_mipmap;
uniform sampler2D brush : repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying vec3 n;
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
vec3 surface(vec3 albedo,vec2 uv,vec3 orm,vec3 norm){
	vec3 bumped=normalize(n+vec3(norm.r-.5,0.,norm.g-.5)*.52);
	float angle=dot(bumped,normalize(sun.xyz));
	float diffuse=.68+.16*smoothstep(-.24,.08,angle)+.17*smoothstep(.33,.71,angle);
	float sheen=(1.-orm.g)*.125*pow(max(angle,0.),6.);
	return (albedo*diffuse+sheen)*mix(.47,1.,orm.r)*(.93+orm.b*.12);
}
"""
func tex(key:String)->Texture2D:
	if not cache.has(key):
		var img:=Image.load_from_file(folder.path_join(key+".png"))
		img.generate_mipmaps()
		cache[key]=ImageTexture.create_from_image(img)
	return cache[key]

func setup(owner:Node3D)->void:
	host=owner
	folder=owner.game.package_root.path_join("资源/校园光照")
	paint=Shader.new()
	paint.code="shader_type spatial;render_mode unshaded;"+COMMON+"""
uniform vec4 rect=vec4(0.);
uniform bool mirror=false;
uniform bool rear=false;
uniform sampler2D bake : repeat_disable;
uniform sampler2D banks : repeat_disable;
uniform sampler2D wood : repeat_enable, filter_linear_mipmap;
uniform vec4 on=vec4(1.);
uniform vec3 actor;
uniform bool room=false;
void fragment(){
	vec2 uv=abs(n.y)>.6?p.xz:(abs(n.x)>.6?p.zy:p.xy);
	vec3 orm=texture(grain_orm,uv*.67).rgb;
	vec3 normal=texture(grain_n,uv*.67).rgb;
	vec3 c=COLOR.rgb;
	bool timber=c.r>c.g*1.22&&c.g>c.b*1.2;
	vec3 pigment=timber?texture(wood,uv*.68).rgb: texture(brush,uv*.65).rgb;
	vec3 result=surface(c*(.76+pigment*.32),uv,orm,normal);
	// Smooth porcelain and matte grout. No environment or screen reflection.
	bool tile=COLOR.a<.63;
	bool grout=COLOR.a>=.63 && COLOR.a<.87;
	if(tile || grout){
		float grazing=1.-clamp(dot(NORMAL,VIEW),0.,1.);
		float glaze=.095*grazing*grazing;
		result=tile ? vec3(.809,.828,.841)+vec3(.87,.965,1.)*glaze : vec3(.701,.724,.738);
	}
	vec3 lit=result*tint*sun.w;
	if(room){
		vec2 t=(p.zx-rect.xy)/rect.zw;
		if(mirror)t.y=1.-t.y;
		vec3 baked=texture(bake,t).rgb;
		vec4 spots=texture(banks,t);
		float intensity=dot(spots,on);
		float shadow=mix(baked.r,1.,smoothstep(0.,1.28,p.y));
		float nearfloor=1.-smoothstep(.04,.24,p.y);
		vec2 offset=(actor.xz-p.xz);
		shadow*=1.-.29*nearfloor*exp(-dot(offset,offset)*3.7);
		// Select the strongest baked bank. Its centroid casts a short soft foot shadow.
		vec2 ap=(actor.zx-rect.xy)/rect.zw;
		if(mirror)ap.y=1.-ap.y;
		float strongest=0.;
		vec2 light=ap;
		for(int i=0;i<4;i++){
			vec2 lamp=vec2(.21+.29*clamp(round((ap.x-.21)/.29),0.,2.),.26+.276*float(i));
			if(i==3)lamp=vec2(.46,.075);
			float score=on[i]/(1.+length((lamp-ap)*rect.zw));
			if(score>strongest){light=lamp;strongest=score;}
		}
		vec2 ray=(ap-light)*rect.zw*.38;
		vec2 q=(t-ap)*rect.zw;
		float u=clamp(dot(q,ray)/max(dot(ray,ray),.001),0.,1.);
		shadow*=1.-.45*strongest*(1.-.6*u)*nearfloor*exp(-dot(q-ray*u,q-ray*u)*8.);
		float direct=mix(.16,baked.g,nearfloor);
		if(tile || grout){
			direct=mix(.52,direct,.48);
			shadow=mix(1.,shadow,.77);
		}
		lit=result*(tint*(sun.w*.66+direct*.39)+vec3(1.,.955,.86)*(.13*dot(on,vec4(.25))+.23*intensity))*shadow;
		if(p.y>2.88&&p.y<3.04&&c.r>.9&&c.b<.88){
			float lamp=t.y<.17?on.w:(t.y<.4?on.x:(t.y<.68?on.y:on.z));
			lit=mix(vec3(.37,.39,.4),vec3(1.15,1.12,1.),lamp);
		}
	}
	// Roll off bright patches so the joints stay legible in full daylight.
	if(tile || grout){
		vec3 peak=max(lit-.79,vec3(0.));
		lit=min(lit,vec3(.79))+peak/(1.+5.*peak);
	}
	// White emulsion reflects diffuse light without the stone or timber grain.
	if(min(c.r,min(c.g,c.b))>.994){
		float day=smoothstep(.3,.98,sun.w);
		float strength=room?dot(on,vec4(.25)):0.0;
		// Neutral matte paint (~83% reflectance), with headroom for daylight.
		vec3 base=vec3(.927,.922,.906);
		if(!OUTPUT_IS_SRGB){base=vec3(.842,.832,.8);}
		float facing=.5+.5*dot(n,normalize(vec3(.65,.22,-.71)));
		float exposure=mix(.265+.43*strength,.926+.038*facing+.012*strength,day);
		float edge=1.-.042*smoothstep(3.06,3.4,p.y);
		lit=base*exposure*edge*mix(mix(tint,vec3(1.),.67),vec3(1.),day);
	}
	ALBEDO=lit;
}"""
	yard=Shader.new()
	yard.code="shader_type spatial;render_mode unshaded;"+COMMON+"""
uniform sampler2D map : filter_linear_mipmap_anisotropic;
uniform sampler2D lawn : repeat_enable, filter_linear_mipmap;
uniform sampler2D lawn_n : repeat_enable, filter_linear_mipmap;
uniform sampler2D lawn_orm : repeat_enable, filter_linear_mipmap;
uniform sampler2D shadows : repeat_disable;
uniform vec4 area;
uniform vec4 coords;
void fragment(){
	vec2 pos=area.xy+UV*area.zw;
	vec2 uv=pos*.83;
	vec3 base=texture(map,UV*coords.xy+coords.zw).rgb;
	float grass=smoothstep(.012,.155,base.g-max(base.r,base.b)+texture(brush,uv*.23).r*.085-.054);
	vec3 detail=mix(texture(brush,uv).rgb,texture(lawn,uv*.76).rgb,grass);
	vec3 c=mix(base,detail,.22+grass*.25);
	vec3 orm=mix(texture(grain_orm,uv).rgb,texture(lawn_orm,uv*.76).rgb,grass);
	vec3 norm=mix(texture(grain_n,uv).rgb,texture(lawn_n,uv*.76).rgb,grass);
	ALBEDO=surface(c,uv,orm,norm)*tint*sun.w*texture(shadows,pos/vec2(320.,360.)).r;
}"""
	var dome:=Sky.new()
	sky=ShaderMaterial.new()
	sky.shader=Shader.new()
	sky.shader.code="""shader_type sky;
uniform vec4 sun;
uniform vec3 tint;
uniform bool evening;
void sky(){
	vec3 v=EYEDIR;
	float h=max(0.,v.y);
	vec3 zen=mix(vec3(.035,.064,.16),vec3(.22,.59,.89),smoothstep(.23,1.,sun.w));
	vec3 horizon=mix(vec3(.14,.18,.32),tint,smoothstep(.2,.82,sun.w));
	vec3 c=mix(horizon,zen,smoothstep(-.08,.7,h));
	vec3 dir=normalize(sun.xyz);
	float d=distance(dir,v);
	vec3 disc=evening?vec3(.91,.95,1.):vec3(1.,.94,.67);
	c+=disc*(.32*exp(-d*9.)+1.-smoothstep(.034,.039,d));
	if(evening){
		vec2 grid=floor(v.xz/max(h,.05)*170.);
		float stars=fract(sin(dot(grid,vec2(41.3,89.5)))*21513.);
		c+=step(.9991,stars)*smoothstep(.08,.65,h)*.57;
	}
	COLOR=c;
}"""
	dome.sky_material=sky
	owner.view.environment.sky=dome
	owner.view.environment.background_mode=Environment.BG_SKY
	period(owner.game.day_clock.current_period)

func refresh(mat:ShaderMaterial)->void:
	mat.set_shader_parameter("sun",TIMES[phase])
	var tint:Color=TINT[phase]
	mat.set_shader_parameter("tint",Vector3(tint.r,tint.g,tint.b))
	if mat==sky:mat.set_shader_parameter("evening",phase in [0,3,4])
	elif mat.shader==yard:mat.set_shader_parameter("shadows",tex("campus_"+str(phase)))
	elif mat.has_meta("layout"):mat.set_shader_parameter("bake",tex(mat.get_meta("layout")+"_"+str(phase)))

func period(value:int)->void:
	var strength:=0.
	if host.indoors.visible and host.floor_view.plates.has(host.floor_view.active):
		var mask:Vector4=masks.get(host.floor_view.level_key+"/"+str(host.floor_view.active),Vector4.ONE)
		strength=(mask.x+mask.y+mask.z+mask.w)*.25
	if value==phase and is_equal_approx(strength,last_strength):return
	last_strength=strength
	var env:Environment=host.view.environment
	var ambient:=clampf((TIMES[value].w-.26)/.6,0.,1.)
	if value==3:ambient=.04
	var reach:=clampf(ambient+strength,0.,1.)
	env.fog_enabled=reach<.99
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_light_color=Color("080b14")
	env.fog_light_energy=.17
	env.fog_density=1.
	env.fog_sky_affect=1.
	env.fog_depth_begin=1.18+reach*reach*21.
	env.fog_depth_end=1.94+reach*reach*68.
	var cel_shader:Shader=preload("res://cel_material.gd").cel
	if cel_shader!=null:
		for m:ShaderMaterial in preload("res://cel_material.gd").instances:
			m.set_shader_parameter("exposure",clampf(TIMES[value].w+.47*strength,.33,1.))
	if phase==value:return
	phase=value
	refresh(sky)
	for i in range(tracked.size()-1,-1,-1):
		var mat:ShaderMaterial=tracked[i].get_ref()
		if mat:refresh(mat)
		else:tracked.remove_at(i)

func material(ground:=false)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=yard if ground else paint
	var kind:="stone" if ground else "lime"
	mat.set_shader_parameter("brush",tex(kind+"_paint"))
	mat.set_shader_parameter("grain_n",tex(kind+"_n"))
	mat.set_shader_parameter("grain_orm",tex(kind+"_orm"))
	if ground:
		mat.set_shader_parameter("lawn",tex("grass_paint"))
		mat.set_shader_parameter("lawn_n",tex("grass_n"))
		mat.set_shader_parameter("lawn_orm",tex("grass_orm"))
	else:mat.set_shader_parameter("wood",tex("wood_paint"))
	tracked.append(weakref(mat))
	refresh(mat)
	return mat

func classroom(spec:Dictionary,key:String)->ShaderMaterial:
	var mat:=material()
	var end:bool=spec.end!=0
	var kind:="end" if end else "std"
	mat.set_meta("layout",kind)
	mat.set_shader_parameter("room",true)
	mat.set_shader_parameter("rect",Vector4(spec.front-spec.depth_world,spec.span[0],spec.depth_world,spec.span[1]-spec.span[0]))
	mat.set_shader_parameter("mirror",spec.class10 or spec.end>0)
	mat.set_shader_parameter("banks",tex(kind+"_banks"))
	mat.set_shader_parameter("on",masks.get(key,Vector4.ONE))
	refresh(mat)
	return mat
