extends MeshInstance3D
# RASTRO DO CORTE: uma pincelada só, no caminho exato que a lâmina fez. Nasce grossa no fio, seca e some pela cauda.
var VIDA := 0.24
var pts: Array = []        # [base, ponta, idade]
var im := ImmediateMesh.new()
var mat := ShaderMaterial.new()
var ult: Transform3D
var tem := false
var pre := Vector3.INF      # onde ela estava um quadro antes: a mão faz curva, e a curva precisa de três pontos


func _init() -> void:
	mesh = im
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mat.shader = load("res://shaders/rastro.gdshader")
	material_override = mat
	extra_cull_margin = 4.0
	visible = false


# cada espada pinta o ar de um jeito (`tipo` no shader)
const TIPOS := {"v": 0, "g": 1, "f": 2, "m": 3, "s": 4, "b": 5, "q": 6, "n": 7}
func tinta(letra: String) -> void:
	VIDA = {"n": 0.62, "m": 0.62, "q": 0.55, "v": 0.55, "b": 0.60, "s": 0.55, "g": 0.50}.get(letra, 0.40)
	mat.shader = load("res://shaders/rastro_tinta.gdshader")
	mat.set_shader_parameter("tipo", TIPOS.get(letra, 0))


func cor(c: Color) -> void:
	mat.set_shader_parameter("cor", c)


# lam: a espada no mundo. riscando: a lâmina está cortando agora
func anda(lam: Transform3D, riscando: bool, a: float, b: float, delta: float) -> void:
	for p in pts:
		p[2] += delta
	while not pts.is_empty() and pts[0][2] > VIDA:
		pts.pop_front()
	if riscando:
		if tem:
			# entre um quadro e outro a mão faz um arco, não uma reta
			var q0 := ult.basis.orthonormalized().get_rotation_quaternion()
			var q1 := lam.basis.orthonormalized().get_rotation_quaternion()
			var n := clampi(int(q0.angle_to(q1) / 0.10) + 1, 1, 14)
			for i in range(1, n + 1):
				var u := float(i) / n
				var z := Basis(q0.slerp(q1, u)) * Vector3(0, 0, 1)
				var o := ult.origin.lerp(lam.origin, u) if pre == Vector3.INF else ult.origin.cubic_interpolate(lam.origin, pre, lam.origin * 2.0 - ult.origin, u)
				pts.append([o + z * a, o + z * b, delta * (1.0 - u)])
		else:
			var z := lam.basis.orthonormalized().z
			pts.append([lam.origin + z * a, lam.origin + z * b, 0.0])
		pre = ult.origin if tem else Vector3.INF
		ult = lam
	tem = riscando
	visible = pts.size() > 2
	im.clear_surfaces()
	if not visible:
		return
	global_transform = Transform3D(Basis.IDENTITY, pts[-1][1])
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var i_p := -1
	for p in pts:
		i_p += 1
		# lua: pontuda nas duas pontas, gorda no meio
		var s := float(i_p) / (pts.size() - 1)
		var gordo := smoothstep(0.0, 0.55, s) * (1.0 - 0.75 * smoothstep(0.72, 1.0, s))
		var k: float = clampf(p[2] / VIDA, 0.0, 1.0)
		for v in 2:
			im.surface_set_uv(Vector2(k, v))
			im.surface_add_vertex(((p[1] as Vector3).lerp(p[0], gordo) if v == 0 else p[1]) - global_position)
	im.surface_end()


func limpa() -> void:
	pts.clear()
	tem = false
	im.clear_surfaces()
	visible = false
