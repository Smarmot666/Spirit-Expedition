extends SubViewport

# 模型面朝 +X，Y 向上。每个关节都使用父节点局部坐标。
const BLUE="4850af"
const INDIGO="292e72"
const CREAM="ffe1a4"
const GOLD="ffc13f"
const DARK="171334"
var root3
var torso
var skull
var tail
var tip
var flame
var eyes=[]
var limbs=[]
var leaves=[]
var materials={}
var orb=SphereMesh.new()
var lamp
var camera

func project(point):
	return camera.unproject_position(point)/Vector2(size)

func joint(parent,at):
	var part=Node3D.new()
	parent.add_child(part)
	part.position=at
	return part

func paint(hex):
	if not materials.has(hex):
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color(hex)
		mat.roughness=.59
		if hex in [DARK,"ab5012"]:mat.roughness=.21
		if hex in ["ff5314","ffa01a","fff398","ffffff"]:
			mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		materials[hex]=mat
	return materials[hex]

func piece(parent,mesh,color):
	var node=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=paint(color)
	parent.add_child(node)
	return node

func oval(parent,at,r,color,angle=0.0):
	var node=piece(parent,orb,color)
	node.position=at
	node.rotation.z=angle
	node.scale=r
	return node

# 沿曲线生成有渐变截面的连续网格，用于尾、颈、角枝与火舌。
func sweep(parent,path,radii,color,flat=1.0):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n=16
	for i in path.size():
		var tangent=(path[mini(i+1,path.size()-1)]-path[maxi(0,i-1)]).normalized()
		var side=Vector3.BACK.cross(tangent).normalized()
		var axis=tangent.cross(side).normalized()
		for j in n:
			var a=TAU*j/n
			var outward=side*cos(a)+axis*sin(a)*flat
			st.set_normal((side*cos(a)+axis*sin(a)/flat).normalized())
			st.add_vertex(path[i]+outward*radii[i])
			if i>0:
				var k=(i-1)*n+j
				var b=(i-1)*n+(j+1)%n
				for v in [k,k+n,b,b,k+n,b+n]:st.add_index(v)
	return piece(parent,st.commit(),color)

func _ready():
	size=Vector2i(384,288) if OS.has_feature("web") else Vector2i(512,384)
	transparent_bg=true
	own_world_3d=true
	msaa_3d=Viewport.MSAA_DISABLED if OS.has_feature("web") else Viewport.MSAA_2X
	orb.radius=1
	orb.height=2
	orb.radial_segments=16 if OS.has_feature("web") else 24
	orb.rings=9 if OS.has_feature("web") else 14
	root3=joint(self,Vector3.ZERO)
	torso=joint(root3,Vector3(0,.95,0))
	oval(torso,Vector3(-.13,0,0),Vector3(1.16,.625,.62),BLUE,.08)
	oval(torso,Vector3(.11,-.21,0),Vector3(.93,.48,.52),CREAM,.14)
	sweep(torso,[Vector3(.15,0,0),Vector3(.6,.21,0),Vector3(.92,.53,0),Vector3(1.1,.89,0)],[.53,.59,.5,.39],BLUE)
	oval(torso,Vector3(.895,.18,0),Vector3(.437,.72,.45),CREAM,-.47)
	for s in [-1,1]:
		for j in 6:
			var x=-.89+.275*j
			var h=.18+.095*sin(j*2.3)
			var z=.62*sqrt(maxf(.01,1-pow((x+.13)/1.16,2)-pow((h-.08*x)/.625,2)))
			var r=.072 if j%2==0 else .045
			oval(torso,Vector3(x,h,s*z),Vector3(r,r*1.25,.037),GOLD,.57)
		for f in [-1,1]:make_leg(s,f)
	make_head()
	make_tail()
	camera=Camera3D.new()
	add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=4.94
	camera.position=Vector3(0,4.49,10)
	camera.look_at(Vector3(0,1.82,0))
	camera.current=true
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("dee5ff")
	env.ambient_light_energy=.47
	camera.environment=env
	for a in [[Vector3(-41,32,0),"fff0d1",1.15],[Vector3(-25,-147,0),"a5dfff",1.9]]:
		var sun=DirectionalLight3D.new()
		add_child(sun)
		sun.rotation_degrees=a[0]
		sun.light_color=Color(a[1])
		sun.light_energy=a[2]
	pose(0,0,0,-.48)

func make_leg(s,f):
	var hip=joint(root3,Vector3(.63*f,.9,.405*s))
	limbs.append([hip,s,f])
	oval(hip,Vector3(0,-.19,0),Vector3(.32 if f<0 else .25,.435,.265),BLUE,.17*f)
	oval(hip,Vector3(-.035,-.53,0),Vector3(.211,.324,.21),INDIGO,-.17)
	oval(hip,Vector3(.046,-.733,0),Vector3(.316,.17,.241),BLUE)
	for j in [-1,0,1]:
		oval(hip,Vector3(.29-abs(j)*.052,-.775,.128*j),Vector3(.103,.094,.074),CREAM,-.2)
	for j in 3:
		oval(hip,Vector3(-.115+.106*j,-.22+.08*(j%2),.255*s),Vector3(.037,.046,.02),GOLD)

func make_head():
	skull=joint(torso,Vector3(1,.87,0))
	oval(skull,Vector3(.24,.03,0),Vector3(.785,.613,.678),BLUE,.08)
	oval(skull,Vector3(.57,-.179,0),Vector3(.678,.35,.564),CREAM,.14)
	oval(skull,Vector3(.735,.017,0),Vector3(.54,.279,.563),BLUE,.09)
	oval(skull,Vector3(1.229,.099,0),Vector3(.11,.076,.174),DARK,.04)
	for s in [-1,1]:
		var eye=joint(skull,Vector3(.605,.139,.555*s))
		eyes.append(eye)
		eye.rotation.y=s*.51
		oval(eye,Vector3.ZERO,Vector3(.234,.271,.095),INDIGO)
		oval(eye,Vector3(0,-.005,s*.036),Vector3(.206,.242,.104),GOLD)
		oval(eye,Vector3(.013,.034,s*.072),Vector3(.181,.21,.094),DARK)
		oval(eye,Vector3(.069,.113,s*.153),Vector3(.059,.058,.025),"ffffff")
		oval(eye,Vector3(-.052,-.013,s*.167),Vector3(.022,.022,.012),"ffffff")
		oval(skull,Vector3(1.087,.165,s*.321),Vector3(.048,.026,.032),INDIGO)
		oval(skull,Vector3(.28,-.13,.633*s),Vector3(.134,.048,.052),"ff9e70",.16)
		for j in 3:
			oval(skull,Vector3(-.3-j*.065,-.27+j*.19,s*.46),Vector3(.304,.104,.148),"62c8ff" if j==1 else "3984dc",.44-j*.21)
		for j in 3:
			oval(skull,Vector3(.093-.115*j,.31+j*.049,s*(.581-.05*j)),Vector3(.033,.035,.036),GOLD)
		var branch=joint(skull,Vector3(-.093,.456,.285*s))
		leaves.append([branch,s])
		branch.rotation.x=s*.38
		sweep(branch,[Vector3.ZERO,Vector3(-.4,.5,0),Vector3(-.91,.88,0),Vector3(-1.41,1.12,0)],[.055,.047,.036,.003],"64671e")
		for j in 4:
			var o=Vector3(-.16-j*.302,.21+j*.32-.027*j*j,0)
			for d in [-1,1]:
				var leaf=joint(branch,o)
				leaf.rotation.z=-.67+d*.54+j*.103
				sweep(leaf,[Vector3.ZERO,Vector3(-.21,0,0),Vector3(-.44,.016,0),Vector3(-.59,.064,0)],[.014,.125,.086,.002],["819824","adc632","cfdb40","e8d54c"][j],.6)
				oval(leaf,Vector3(-.19,.012,s*.067),Vector3(.17,.013,.011),"f6e56e")

func make_tail():
	tail=joint(torso,Vector3(-.82,-.03,0))
	sweep(tail,[Vector3.ZERO,Vector3(-.31,-.13,0),Vector3(-.54,-.18,0),Vector3(-.76,-.17,0),Vector3(-.97,-.092,0),Vector3(-1.12,.06,0),Vector3(-1.21,.26,0),Vector3(-1.24,.46,0),Vector3(-1.24,.61,0)],[.381,.34,.308,.26,.226,.203,.185,.15,.119],BLUE)
	tip=joint(tail,Vector3(-1.24,.6,0))
	for j in 4:
		oval(tail,Vector3(-.44-.19*j,[.133,.078,.052,.131][j],0),Vector3(.077,.069,.084),GOLD)
	oval(tip,Vector3.ZERO,Vector3(.185,.127,.196),GOLD)
	flame=joint(tip,Vector3.ZERO)
	for s in [-1,0,1]:
		var tongue=joint(flame,Vector3(.08*s,.025,0))
		tongue.rotation.z=-s*.52
		tongue.scale=Vector3.ONE*(1.0 if s==0 else .63)
		sweep(tongue,[Vector3.ZERO,Vector3(0,.26,0),Vector3(-.05,.44,0),Vector3(-.062,.59,0),Vector3(.034,.79,0),Vector3(.046,.95,0),Vector3(-.12,1.22,0)],[.07,.322,.283,.206,.126,.073,.001],"ff5314")
	for s in [-1,1]:
		for j in 2:
			var layer=joint(flame,Vector3(0,.085,s*(.22+.087*j)))
			layer.scale=Vector3.ONE*(1.0-j*.44)
			sweep(layer,[Vector3.ZERO,Vector3(0,.24,0),Vector3(.03,.52,0),Vector3(-.115,.78,0)],[.034,.237,.11,.001],"ffa01a" if j==0 else "fff398",.55)
	lamp=OmniLight3D.new()
	tip.add_child(lamp)
	lamp.position=Vector3(0,.49,0)
	lamp.light_color=Color("ff741d")
	lamp.omni_range=2.64

func pose(t,strike,hurt,yaw):
	root3.rotation.y=yaw
	var breath=sin(t*2.86)
	torso.position.y=.95+.045*breath-.12*hurt
	torso.rotation.z=-.11*strike+.13*hurt
	skull.rotation=Vector3(.055*sin(t*1.7),.135*sin(t*1.35)-.22*strike,.045*breath-.24*strike+.19*hurt)
	var blink=clampf((absf(fposmod(t+1.0,3.7)-1.85)-.018)*13,.08,1)
	for eye in eyes:eye.scale.y=blink*(1-.73*hurt)
	for pair in leaves:pair[0].rotation.z=.067*sin(t*3+pair[1])+.19*strike
	tail.rotation.y=.4*sin(t*2.19)+.08
	tail.rotation.z=.115*sin(t*3.5)+.29*strike
	tip.rotation.z=-tail.rotation.z+.105*sin(t*5)
	flame.scale.y=.98+.116*sin(t*8)+.06*sin(t*15)+.21*strike
	flame.rotation.z=.128*sin(t*4.8)+.18*strike
	lamp.light_energy=1.48+.25*sin(t*8)
	for leg in limbs:
		leg[0].rotation.z=(leg[2]*.65+leg[1]*.26)*strike-.36*hurt
