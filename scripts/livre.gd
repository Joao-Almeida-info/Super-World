extends RefCounted
# TREINO LIVRE: um parceiro que faz o que você pedir, e fôlego que não acaba. Ninguém ganha experiência, ninguém morre.
const MODOS := ["parado", "defende", "desvia", "revida"]
const NOMES := ["Ficar parado", "Defender", "Desviar", "Revidar"]
var main
var on := false
var modo := 0
var quieto := 0.0          # há quanto tempo ninguém bate nele
var troco := 0             # pancadas que ele já levou desde o último troco


func _init(m) -> void:
	main = m


func comeca() -> void:
	on = true
	modo = 0
	main.fight = {}
	main._remove_enemy()
	_chama()
	main._msg("TREINO LIVRE\nO botão Treino muda o que ele faz", 3.2)


func _chama() -> void:
	main._spawn_enemy()
	var e = main.enemy
	e.dmg *= 0.5
	var fr: Vector3 = -main.player.global_transform.basis.z
	var at: Vector3 = main.player.global_position + fr * 4.0
	at.y = maxf(main.world.ground(at.x, at.z), at.y if main.player.flying else -9.0)
	e.global_position = at
	e.face(main.player.global_position - at)


func para() -> void:
	on = false
	main.espadas.empresta(false)
	main._remove_enemy()
	main.fight = {}
	main.fight_wait = 3.0
	main.player.hp = main.player.max_hp
	main._msg("Fim do treino", 1.6)


func painel() -> void:
	main.talking = true
	main._free_touch()
	var op: Array = []
	for i in 4:
		op.append(NOMES[i] + ("  (agora)" if i == modo else ""))
	op.append("Provocar a raiva")
	op.append("Devolver a Nanquim" if main.espadas.emprestada else "Experimentar a Nanquim")
	op.append("Acabar o treino")
	var r: int = await main.talk.ask("Treino livre", "O que ele faz?", op)
	main.talking = false
	if not on:
		return
	if r < 4:
		modo = r
		troco = 0
		main._msg(NOMES[r], 1.2)
	elif r == 4:
		if is_instance_valid(main.enemy):
			main.player.raiva.com = main.enemy
			main.player.raiva.espera = 0.0
			main.player.raiva.estoura()
	elif r == 5 and not main.progress.espadas.has("nanquim"):
		main.espadas.empresta(not main.espadas.emprestada)
		if main.espadas.emprestada:
			main._msg("NANQUIM\nSegure Pesado para carregar, solte para cortar", 4.5)
	elif r == 5:
		main.espadas.usa_esta("nanquim")
	else:
		para()


func passo(delta: float) -> void:
	if not on:
		return
	var p = main.player
	p.ki = p.max_ki
	p.stamina = p.max_stamina
	if p.hp < p.max_hp * 0.25:
		p.hp = p.max_hp
	if p.raiva.espera > 0.0 and not p.raiva.on():
		p.raiva.espera = 0.0
	main.fight_wait = 99.0
	var e = main.enemy
	if not is_instance_valid(e) or e.dead or e.global_position.distance_to(p.global_position) > 90.0:
		main._remove_enemy()
		_chama()
		return
	quieto += delta
	if quieto > 1.3:
		e.hp = move_toward(e.hp, e.max_hp, e.max_hp * delta * 1.4)
		e.poise = 0.0


# o inimigo pergunta o que fazer enquanto está de pé, sem nada acontecendo
func pensa(e, dist: float) -> void:
	var p = main.player
	match MODOS[modo]:
		"revida":
			if troco >= 3 and dist < 3.4:
				troco = 0
				e._start(["sequencia", "gancho", "chute"][randi() % 3], 1.0)


# o jogador armou um golpe
func leu(e, quando: float) -> void:
	match MODOS[modo]:
		"defende":
			e.plan = "guarda"
			e.plan_t = maxf(quando - 0.16, 0.0)
		"desvia":
			e.plan = "lado"
			e.plan_t = maxf(quando - 0.17, 0.0)


func levou(e, quanto: float) -> float:
	quieto = 0.0
	troco += 1
	return minf(quanto, maxf(e.hp - 1.0, 0.0))
