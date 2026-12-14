extends MeshInstance3D

# Back-project the points sampled from the matching ImageMaker inverse-depth
# painting. The camera can move past nearby rock faces and see the skyline shift.
const W = 192
const H = 82
var surface = StandardMaterial3D.new()

func _init():
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = surface

func build(id, overlay):
	var depth = load("res://art/depth/"+id+".jpg").get_image()
	if depth.is_compressed():
		depth.decompress()
	depth.resize(W+1,H+1,Image.INTERPOLATE_LANCZOS)
	var vertices = PackedVector3Array()
	var coords = PackedVector2Array()
	var indices = PackedInt32Array()
	for y in H+1:
		for x in W+1:
			var uv = Vector2(float(x)/W,float(y)/H)
			# Smooth the depth gradient, keeping the colour texture at full resolution.
			var ridge = 0.0
			for dx in range(-2,3):
				ridge += depth.get_pixel(clampi(x+dx,0,W),y).r*(3-abs(dx))
			var d = 72.0-12.0*ridge/9.0
			vertices.append(Vector3((uv.x-0.5)*1.48*d,(0.5-uv.y)*0.64*d,72.0-d))
			coords.append(uv)
			if x<W and y<H:
				var k = y*(W+1)+x
				indices.append_array(PackedInt32Array([k,k+1,k+W+1,k+W+1,k+1,k+W+2]))
	var data = []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_TEX_UV] = coords
	data[Mesh.ARRAY_INDEX] = indices
	mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	surface.albedo_texture = load("res://art/"+id+".jpg")
	if overlay:
		surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		surface.render_priority = -100
	scale.z = 1.5
	position.z = (-55 if overlay else -72)*scale.z
