extends RefCounted
# Árvores: crescem em tools/arvores.py (galho que procura luz, folha no raminho, sombra de dentro da copa) e chegam aqui prontas.
# Uma malha por espécie e distância: 0 de perto, 1 do meio, 2 simples (sombra, pilares). Depois disso, o retrato.
const KINDS := ["copada", "alta", "cerejeira", "pinheiro", "bambu", "bordo", "cedro", "bambuzal"]
const N := 8
# por planeta: quais nascem (o bosque inteiro costuma ser da mesma espécie)
const WHERE := [[0, 2, 1, 5, 3, 0, 2, 4, 5, 1], [3, 1, 1], [3, 3, 3, 1], [2, 0, 4, 5, 1, 2], [1, 1]]
var st: SurfaceTool


func malha(kind: int, d: int) -> ArrayMesh:
	return load("res://models/arvores/a%d_%d.res" % [kind, d])


# a cor da folha de cada espécie neste planeta; quem pinta é a placa
func cores(leaf: Color) -> PackedVector3Array:
	var o := PackedVector3Array()
	for c in [leaf.lightened(0.04), leaf.darkened(0.04), Color(0.93, 0.72, 0.79), leaf.darkened(0.12).lerp(Color(0.24, 0.42, 0.27), 0.5), leaf.lerp(Color(0.30, 0.52, 0.22), 0.65), Color(0.74, 0.28, 0.15), leaf.darkened(0.18).lerp(Color(0.22, 0.38, 0.22), 0.6), leaf.lerp(Color(0.32, 0.56, 0.22), 0.65)]:
		o.append(Vector3(c.r, c.g, c.b))
	return o


# de longe a árvore é uma foto dela mesma, virada para quem olha: dois triângulos no lugar de cem
func lado(m: Mesh) -> float:
	var b := m.get_aabb()
	return maxf(b.end.y + 0.4, 2.0 * maxf(maxf(-b.position.x, b.end.x), maxf(-b.position.z, b.end.z))) * 1.04


func vulto(kind: int) -> ArrayMesh:
	var s := lado(malha(kind, 0))
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]:
		st.set_color(Color(0.5, 0.0, (kind + 0.5) / 8.0, 1.0))
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2((kind + 0.5 + q[0] * 0.49) / 16.0, (0.5 - q[1] * 0.49) / 3.0))      # três retratos por espécie, um embaixo do outro
		st.set_uv2(Vector2(s, 2.0))
		st.add_vertex(Vector3(q[0] * s * 0.49, q[1] * s * 0.49, 0))
	st.index()
	var m := st.commit()
	m.custom_aabb = AABB(Vector3(-s, -1.0, -s) * 0.75, Vector3(s * 1.5, s + 2.0, s * 1.5))
	return m


# touceira de capim: três cartões cruzados
func tuft(w: float, h: float) -> ArrayMesh:
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var a := PI * i / 3.0 + 0.3
		var u := Vector3(cos(a), 0, sin(a)) * w * 0.5
		var o := Vector3(-sin(a), 0, cos(a)) * 0.08 * (i - 1)
		for q in [[-1, 0], [1, 0], [1, 1], [-1, 0], [1, 1], [-1, 1]]:
			st.set_color(Color.WHITE)
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0.005 + (q[0] + 1) * 0.245, 0.995 - q[1] * 0.49))
			st.set_uv2(Vector2(0, q[1]))
			st.add_vertex(o + u * q[0] + Vector3(0, h * q[1], 0))
	st.index()
	return st.commit()
