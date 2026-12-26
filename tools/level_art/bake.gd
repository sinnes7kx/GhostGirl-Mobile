extends SceneTree
func _init():
	var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	for n in d:
		var m:Dictionary=d[n]; var a:=[]; a.resize(Mesh.ARRAY_MAX); var v:=PackedVector2Array(); var uv:=PackedVector2Array(); var c:=PackedColorArray()
		for i in range(0,m.v.size(),2): v.append(Vector2(m.v[i],m.v[i+1])); uv.append(Vector2(m.uv[i],m.uv[i+1]))
		for i in range(0,m.c.size(),3): c.append(Color8(int(m.c[i]),int(m.c[i+1]),int(m.c[i+2])))
		a[Mesh.ARRAY_VERTEX]=v; a[Mesh.ARRAY_TEX_UV]=uv; a[Mesh.ARRAY_COLOR]=c; a[Mesh.ARRAY_INDEX]=PackedInt32Array(m.i)
		var mesh:=ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		print(n," ",error_string(ResourceSaver.save(mesh,"res://art/weighed_door/depth/%s_mesh.res"%n,ResourceSaver.FLAG_COMPRESS)))
	quit()
