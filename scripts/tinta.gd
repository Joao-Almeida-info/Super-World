extends RefCounted
# Mexer numa pintura manda o pacote inteiro dela de novo à placa, mesmo que o valor seja igual ao de antes.
# Aqui só passa o que mudou a ponto de aparecer.
static func poe(m: ShaderMaterial, k: StringName, v) -> void:
	var a = m.get_shader_parameter(k)
	if typeof(a) == typeof(v):
		match typeof(v):
			TYPE_FLOAT:
				if absf(a - v) < 0.0015:
					return
			TYPE_COLOR:
				if maxf(maxf(absf(a.r - v.r), absf(a.g - v.g)), maxf(absf(a.b - v.b), absf(a.a - v.a))) < 0.003:
					return
			_:
				if a == v:
					return
	m.set_shader_parameter(k, v)
