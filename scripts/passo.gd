extends Node
# Um relógio só. Antes o boneco andava no compasso da física e a tela em outro: com o jogo a 25 quadros,
# uns quadros mostravam dois passos e outros nenhum, e isso o olho lê como tremida.
# Agora cada quadro anda exatamente o tempo que passou, na mesma ordem de sempre: jogo, câmera, gente.
static var dt := 0.0167        # tamanho deste passo
var main
var sobra := 0.0
var bom := {}               # último lugar válido de cada um
var salvos := 0


func _init() -> void:
	process_priority = -100


func _process(delta: float) -> void:
	delta = minf(delta, 0.15)
	# o celular às vezes entrega dois quadros no mesmo instante: tempo zero. Dividir por ele dava uma velocidade sem valor,
	# o herói ficava sem lugar no mundo, cada colisão olhava o mapa inteiro (350 ms por quadro) e o jogo caía
	if delta < 0.0005:
		sobra += delta
		return
	delta = minf(delta + sobra, 0.15)
	sobra = 0.0
	# quadro comprido vira dois ou três passos menores, para ninguém atravessar parede
	var n := clampi(ceili(delta / 0.05), 1, 3)
	dt = delta / n
	var pf: bool = main.lab != null and main.lab.prof != null
	for i in n:
		main._passo(dt)
		for x in get_tree().get_nodes_in_group("anda"):
			if is_instance_valid(x) and not x.is_queued_for_deletion() and x.is_inside_tree() and x.can_process():
				if pf:
					main.lab.marca("")
				x._passo(dt)
				if x is CharacterBody3D:
					_guarda(x)
				if pf:
					main.lab.marca("p_" + String(x.get_script().resource_path.get_file().get_basename()))


# rede de segurança: ninguém fica sem lugar. Se acontecer, volta para onde estava e o jogo conta quem foi
func _guarda(x: CharacterBody3D) -> void:
	var t := x.global_transform
	if t.is_finite() and x.velocity.is_finite():
		if bom.size() > 300:
			bom.clear()
		bom[x.get_instance_id()] = t
		return
	salvos += 1
	x.velocity = Vector3.ZERO
	if not t.is_finite():
		x.global_transform = bom.get(x.get_instance_id(), Transform3D(Basis.IDENTITY, main.player.global_position + Vector3(0, 0.5, 3) if x != main.player and main.player.global_position.is_finite() else Vector3(0, 200, 0)))
	if salvos <= 3 and main.lab:
		main.lab.manda("salvo", {"quem": String(x.get_script().resource_path.get_file()), "acao": str(x.get("action")), "anim": x.anim.assigned_animation if x.get("anim") else "", "dt": dt, "lugar": t.is_finite()})
