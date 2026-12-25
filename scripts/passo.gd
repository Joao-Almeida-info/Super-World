extends Node
# Um relógio só. Antes o boneco andava no compasso da física e a tela em outro: com o jogo a 25 quadros,
# uns quadros mostravam dois passos e outros nenhum, e isso o olho lê como tremida.
# Agora cada quadro anda exatamente o tempo que passou, na mesma ordem de sempre: jogo, câmera, gente.
static var dt := 0.0167        # tamanho deste passo
var main


func _init() -> void:
	process_priority = -100


func _process(delta: float) -> void:
	delta = minf(delta, 0.15)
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
				if pf:
					main.lab.marca("p_" + String(x.get_script().resource_path.get_file().get_basename()))
