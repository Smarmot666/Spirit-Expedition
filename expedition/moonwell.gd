extends "res://candle.gd"

# 正交相机下，石台与烛尾兽共用世界坐标和光源。远景投在台面以下。
const PITCH=deg_to_rad(37.0)
const WIDTH=1280.0
const HEIGHT=460.0
const PPU=32.0
const VIEW=preload("res://runtime_art/moonwell.png")
const LIGHT=preload("res://moonwell.gdshader")
const OUTLINE=[Vector2(.27,.267),Vector2(.73,.267),Vector2(.768,.31),Vector2(.865,.704),Vector2(.818,.807),Vector2(.18,.807),Vector2(.133,.704),Vector2(.232,.31)]
var sky
var slate
var flash_light
var halo
var anchor=Vector2.ZERO

static func unproject(uv:Vector2,h=0.0)->Vector3:
	return Vector3((uv.x-.5)*WIDTH/PPU,h,((uv.y-.5)*HEIGHT/PPU+cos(PITCH)*h)/sin(PITCH))

func surface(points,h,mat):
	var builder=SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in points:
		builder.set_uv(p)
		builder.set_normal(Vector3.UP)
		builder.add_vertex(unproject(p,h))
	for i in range(1,points.size()-1):
		for j in [0,i,i+1]:builder.add_index(j)
	var slab=MeshInstance3D.new()
	slab.mesh=builder.commit()
	slab.material_override=mat
	slab.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(slab)

func _ready():
	super()
	size=Vector2i(1280,460)
	msaa_3d=Viewport.MSAA_DISABLED
	camera.size=HEIGHT/PPU
	camera.position=Vector3(0,sin(PITCH),cos(PITCH))*39
	camera.look_at(Vector3.ZERO)
	camera.far=76
	sky=ShaderMaterial.new()
	sky.shader=LIGHT
	sky.set_shader_parameter("valley",VIEW)
	surface([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN],-3.,sky)
	slate=StandardMaterial3D.new()
	slate.albedo_texture=VIEW
	slate.cull_mode=BaseMaterial3D.CULL_DISABLED
	slate.roughness=.82
	slate.metallic_specular=.12
	surface(OUTLINE,0.,slate)
	var suns=find_children("*","DirectionalLight3D",true,false)
	suns[0].shadow_enabled=true
	suns[0].directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	suns[0].directional_shadow_max_distance=62
	suns[0].shadow_bias=.044
	suns[1].light_energy=1.16
	flash_light=OmniLight3D.new()
	add_child(flash_light)
	flash_light.omni_range=6.3
	halo=OmniLight3D.new()
	add_child(halo)
	halo.position=Vector3(0,2.6,-1.35)
	halo.omni_range=15
	render_target_update_mode=SubViewport.UPDATE_ALWAYS

func environment_at(t,boss):
	sky.set_shader_parameter("time_s",t)
	sky.set_shader_parameter("nightmare",1.0 if boss else 0.0)
	slate.albedo_color=Color("796590") if boss else Color("8393a9")
	halo.light_color=Color("fc669d") if boss else Color("8ee6ff")
	halo.light_energy=(1.1 if boss else .46)+sin(t*1.45)*.12
	flash_light.light_energy=0.0

func actor_at(uv,leap,t,attack,hit,yaw,camp):
	anchor=uv
	root3.position=unproject(uv)+Vector3.UP*leap
	root3.scale=Vector3(1,1.24,1) if camp else Vector3.ONE*1.12
	pose(t,attack,hit,yaw)
	lamp.omni_range=4.7

func illuminate(uv,tone,energy):
	flash_light.position=unproject(uv)+Vector3.UP*1.9
	flash_light.light_color=tone
	flash_light.light_energy=energy
