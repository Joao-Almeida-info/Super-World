extends SceneTree
# Tira as expressões (blend shapes) da malha do rosto e guarda numa imagem: coluna = ponto, linha = expressão (lugar e normal).
# O motor redobrava o rosto na placa por um caminho que algumas placas erram: os cílios escorriam até o pé.
# ORIG=pasta com as malhas originais OUT=models/anime/
func _init() -> void:
	for q in ["f1", "f2", "f3", "m1", "m2"]:
		var m: ArrayMesh = ResourceLoader.load(OS.get_environment("ORIG") + "rosto_%s.res" % q, "", ResourceLoader.CACHE_MODE_IGNORE)
		var nb := m.get_blend_shape_count()
		var total := 0
		for i in m.get_surface_count():
			total += (m.surface_get_arrays(i)[0] as PackedVector3Array).size()
		var im := Image.create(total, nb * 2, false, Image.FORMAT_RGBAH)
		var o := ArrayMesh.new()
		var bases := PackedInt32Array()
		var nomes := PackedStringArray()
		for b in nb:
			nomes.append(str(m.get_blend_shape_name(b)))
		var x := 0
		var maior := 0.0
		for i in m.get_surface_count():
			var a := m.surface_get_arrays(i)
			var f := m.surface_get_blend_shape_arrays(i)
			bases.append(x)
			var nv := (a[0] as PackedVector3Array).size()
			for b in nb:
				for v in nv:
					var d: Vector3 = f[b][0][v] - a[0][v]
					var n: Vector3 = f[b][1][v] - a[1][v]
					maior = maxf(maior, d.length())
					im.set_pixel(x + v, b * 2, Color(d.x, d.y, d.z))
					im.set_pixel(x + v, b * 2 + 1, Color(n.x, n.y, n.z))
			x += nv
			o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
			o.surface_set_name(i, m.surface_get_name(i))
		o.set_meta("formas", im)
		o.set_meta("nomes", nomes)
		o.set_meta("bases", bases)
		print(q, " pontos ", total, " maior desvio ", snappedf(maior, 0.0001), " m, salvo ", ResourceSaver.save(o, OS.get_environment("OUT") + "rosto_%s.res" % q, ResourceSaver.FLAG_COMPRESS))
	quit()
