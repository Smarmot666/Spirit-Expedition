extends RefCounted

# arena-02 提供遗迹、月纹与冷水瀑的方向；底图在运行时绘制，不嵌入概念图的角色。
static func surface(uv: Vector2) -> Vector2:
	var depth := uv.y
	return Vector2(640.0+(uv.x-.5)*lerpf(826.0,1276.0,depth),162.0+243.0*depth)

static func shape(c: CanvasItem, points: Array[Vector2], color: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array(points), color)

static func quad(c: CanvasItem,a: Vector2,b: Vector2,d: Vector2,e: Vector2,color: Color) -> void:
	shape(c,[a,b,d,e],color)

static func rim(c: CanvasItem, a: Vector2,b: Vector2, steps: int, exposed: bool) -> void:
	for i in steps:
		var p := a.lerp(b,float(i)/steps)
		var q := a.lerp(b,float(i+1)/steps)
		var v := b-a
		var outward := Vector2(v.y,-v.x).normalized()*(12.0 if exposed else 9.0)
		var edge := Vector2(0,17 if exposed else 12)
		var tone := Color("67616a").lerp(Color("444452"),float((i*7)%5)/5.0)
		quad(c,p,p+outward,q+outward,q,tone)
		quad(c,p+outward,p+outward+edge,q+outward+edge,q+outward,tone.darkened(.46))
		c.draw_line(p+outward,q+outward,Color("a19b83"),1.5,true)
		c.draw_line(p,p+outward,Color("292b3a"),1.3,true)
		if i%3==0:
			var m := p.lerp(q,.35)+outward*.65
			shape(c,[m+Vector2(-8,0),m+Vector2(-3,-3),m+Vector2(9,1),m+Vector2(4,3)],Color("718361"))

static func scene(c: CanvasItem, clock: float) -> void:
	for i in 23:
		var t := float(i)/22.0
		c.draw_rect(Rect2(0,i*19,1280,19),Color("101427").lerp(Color("273742"),t))
	for r in 3:
		var line := PackedVector2Array([Vector2(0,285),Vector2(0,121+r*21)])
		for i in 17:
			var y := 119.0+r*30.0+sin(i*2.56+r*.81)*30.0+cos(i*1.45)*17.0
			line.append(Vector2(i*80,y))
		line.append(Vector2(1280,285))
		c.draw_colored_polygon(line,[Color("242935"),Color("1b2331"),Color("131c2b")][r])
	for side in [-1,1]:
		var origin := Vector2(640+side*522,185)
		for i in 6:
			var s: float=side
			var a := origin+Vector2(s*(20+i*13),i*15)
			quad(c,a,a+Vector2(s*65,-15),a+Vector2(s*84,128),a+Vector2(s*6,108),Color("3a4556") if i%2==0 else Color("303c4c"))
		for i in 5:
			var a := origin+Vector2(side*(21+i*10),19+i*6)
			var b := a+Vector2(-side*19,158)
			c.draw_line(a,b,Color(.24,.74,.85,.11),14.0,true)
			c.draw_line(a,b,Color(.46,.85,.86,.18),4.0,true)
			var y := fmod(clock*38.0+i*31.0,130.0)
			var line := a.lerp(b,y/158.0)
			c.draw_line(line,line+Vector2(-side*3,12),Color(.68,.93,.94,.32),1.1,true)
	var far_l := surface(Vector2(0,0))
	var far_r := surface(Vector2(1,0))
	var near_l := surface(Vector2(0,1))
	var near_r := surface(Vector2(1,1))
	quad(c,far_l+Vector2(-14,7),far_r+Vector2(14,7),near_r+Vector2(0,41),near_l+Vector2(0,41),Color("0d141e"))
	for i in 14:
		var v := float(i)/14.0
		var e := float(i+1)/14.0
		var fill := Color("263a42").lerp(Color("445c53"),v)
		quad(c,surface(Vector2(0,v)),surface(Vector2(1,v)),surface(Vector2(1,e)),surface(Vector2(0,e)),fill)
	for i in 13:
		for j in 6:
			var uv := Vector2(.031+i*.077,.09+j*.165+(i%2)*.0825)
			var vertices := PackedVector2Array()
			var visible := true
			for n in 6:
				var a := TAU*float(n)/6.0
				var p := uv+Vector2(cos(a)*.0513,sin(a)*.0953)
				if p.x<-.001 or p.x>1.001 or p.y<-.001 or p.y>1.001:
					visible=false
				vertices.append(surface(p))
			if not visible:continue
			var wear := float(posmod(i*73+j*53,23))/23.0
			var slate := Color("334b4a").lerp(Color("526659"),clampf(uv.y*.72+wear*.26,0.0,1.0))
			c.draw_colored_polygon(vertices,slate)
			vertices.append(vertices[0])
			c.draw_polyline(vertices,Color(.68,.66,.48,.34),1.2,true)
			var foot := surface(uv)
			var nick := Vector2(wear*21-10,(.5-wear)*17)
			c.draw_line(foot+nick,foot+nick+Vector2(5+wear*10,2),Color(.66,.68,.51,.16),1.1,true)
	rim(c,far_l,far_r,12,false)
	rim(c,near_l,far_l,7,false)
	rim(c,far_r,near_r,7,false)
	rim(c,near_r,near_l,20,true)
	var center := surface(Vector2(.5,.62))
	c.draw_set_transform(center,0.0,Vector2(1,.56))
	c.draw_arc(Vector2.ZERO,27,0,TAU,30,Color(.78,.65,.39,.72),1.6,true)
	c.draw_arc(Vector2.ZERO,32,0,TAU,30,Color(.69,.57,.36,.48),1.0,true)
	c.draw_arc(Vector2(1,-1),15,.34,5.55,25,Color("bda874"),2.5,true)
	c.draw_arc(Vector2(6,-2),10,-1.17,1.24,20,Color("c3ad74"),1.5,true)
	c.draw_set_transform(Vector2.ZERO)
	for side in [-1,1]:
		var p := surface(Vector2(.07 if side==-1 else .93,.05))
		c.draw_rect(Rect2(p.x-13,p.y-33,26,40),Color("262d3b"))
		c.draw_rect(Rect2(p.x-10,p.y-32,20,35),Color("4e535d"))
		c.draw_rect(Rect2(p.x-12,p.y-34,24,4),Color("7b7770"))
		c.draw_rect(Rect2(p.x-7,p.y-45,14,15),Color("221f30"))
		for radius in [24.0,15.0,8.0]:
			c.draw_circle(p+Vector2(0,-38),radius,Color(1,.66,.29,.15))
		c.draw_circle(p+Vector2(0,-38),3.5,Color("eebc78"))

static func contact(c: CanvasItem, position: Vector2, size: float, enemy: bool) -> void:
	var depth := clampf(inverse_lerp(295.0,356.0,position.y),0.0,1.0)
	c.draw_set_transform(position+Vector2(0,2),0.0,Vector2(size,lerpf(.21,.29,depth)*size))
	c.draw_circle(Vector2(3,3),55,Color(.02,.04,.08,.26))
	c.draw_circle(Vector2.ZERO,42,Color(.01,.03,.05,.50))
	c.draw_arc(Vector2.ZERO,43,0,TAU,32,Color("c9818f") if enemy else Color("83b9a5"),2.5,true)
	c.draw_set_transform(Vector2.ZERO)
