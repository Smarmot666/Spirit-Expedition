extends RefCounted
const COUNT=[10,10,14,14]
const FIRST=[0,10,20,34]
var cache={}
func sheet(id):
	if not cache.has(id):
		var data=FileAccess.get_file_as_bytes("res://runtime_art/motion-%d.bytes"%id)
		var img=Image.new()
		if img.load_png_from_buffer(data)!=OK:return null
		if cache.size()>=8:cache.erase(cache.keys()[0])
		cache[id]=ImageTexture.create_from_image(img)
	return cache[id]

func region(mode,t):
	var i=FIRST[mode]+clampi(floori(t*COUNT[mode]+.00001),0,COUNT[mode]-1)
	return Rect2(i%8*256,floori(i/8.0)*192,256,192)

func sample(a,tick):
	if a.down>=0:
		return {mode=3,index=mini(13,floori((tick-a.down)*14/16.0))}
	if a.cell!=a.dest:
		return {mode=a.gait,index=(tick-a.move_at)*10/a.travel}
	if a.cast>=0 and tick<a.last_end:
		var age=tick-a.cast
		var wind=a.contact-a.cast
		var frame=roundi(7.0*age/wind) if age<=wind else 7+roundi(6.0*(age-wind)/8)
		return {mode=2,index=mini(13,frame)}
	return {mode=-1,index=0}
