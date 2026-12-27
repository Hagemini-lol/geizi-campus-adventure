extends RefCounted
static var instances:Array[ShaderMaterial]=[]
static var cel:Shader
static var ink:ShaderMaterial
static func create(tex:Texture2D=null)->ShaderMaterial:
	if cel==null:
		cel=Shader.new()
		cel.code="""shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform bool painted=false;
uniform float exposure=1.;
void fragment(){
	vec4 c=painted?texture(paint,UV):COLOR;
	if(c.a<.34) discard;
	vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
	float l=dot(n,normalize(vec3(-.5,.8,.4)));
	float band=.62+.24*smoothstep(-.12,-.075,l)+.17*smoothstep(.48,.52,l);
	ALBEDO=c.rgb*mix(vec3(.81,.85,1.),vec3(1.,.97,.9),band)*band*exposure;
}"""
		ink=ShaderMaterial.new()
		ink.shader=Shader.new()
		ink.shader.code="""shader_type spatial;
render_mode cull_front,unshaded;
void vertex(){VERTEX+=NORMAL*.0021;}
void fragment(){ALBEDO=vec3(.045,.033,.059);}"""
	var mat:=ShaderMaterial.new()
	mat.shader=cel
	if tex:
		mat.set_shader_parameter("paint",tex)
		mat.set_shader_parameter("painted",true)
	instances.append(mat)
	mat.next_pass=ink
	return mat
