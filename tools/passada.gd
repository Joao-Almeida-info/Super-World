extends SceneTree
# O CORPO EM CADA VELOCIDADE: anda de mansinho até disparar e diz, para cada uma, quanto o tronco deita, quanto braço e coxa abrem,
# quanto o corpo sobe e desce e quantos passos dá. Serve para ver se andar, trotar e disparar são mesmo diferentes.
var main
var f := 0
var g := 0
var i := -1
var d := {}
const V := [1.4, 2.4, 3.6, 5.5, 7.5, 9.5, 13.0]
class U extends Node:
	var faz: Callable
	func _process(_x: float) -> void: faz.call()
func _process(_d: float) -> bool:
	f += 1
	if f == 1:
		var fl := FileAccess.open("user://progresso.json", FileAccess.WRITE)
		fl.store_string(JSON.stringify({"level": 40, "chapter": 0, "step": 3, "cleared": {}, "n": {"hist2": 1, "hist3": 1, "infancia": 1}}))
		fl.close()
		main = load("res://scenes/jogo.tscn").instantiate()
		root.add_child(main)
		var o := U.new()
		o.process_priority = 9999
		o.faz = _mede
		root.add_child(o)
	if f == 20:
		main.intro.stop()
		main._begin(false)
		main.testing = false
	if f == 60:
		main.travel(main.world.spawn + Vector2(-90, -60))
	return i >= V.size()
func _mede() -> void:
	if f < 90 or i >= V.size(): return
	var P = main.player
	main.fight_wait = 99.0
	P.stamina = P.max_stamina
	if g == 0:
		if i >= 0: _diz()
		i += 1
		if i >= V.size(): return
		d = {"t": [], "b": [], "c": [], "y": [], "v": [], "troca": 0}
		P.regua = V[i]
	main.joy_vec = Vector2(0, -1)
	g += 1
	if g > 75:
		var B: Basis = P.global_transform.basis.orthonormalized().inverse()
		var s: Vector3 = B * (P.bone_at("neck_01") - P.bone_at("pelvis"))
		d.t.append(rad_to_deg(atan2(-s.z, s.y)))
		for sd in ["l", "r"]:
			var a: Vector3 = B * (P.bone_at("lowerarm_" + sd) - P.bone_at("upperarm_" + sd))
			d.b.append(rad_to_deg(atan2(-a.z, -a.y)))
			var c: Vector3 = B * (P.bone_at("calf_" + sd) - P.bone_at("thigh_" + sd))
			d.c.append(rad_to_deg(atan2(-c.z, -c.y)))
		d.y.append(P.bone_at("pelvis").y - P.global_position.y)
		d.v.append(Vector2(P.velocity.x, P.velocity.z).length())
		d.clip = P.anim.assigned_animation
	if g > 200: g = 0
func _diz() -> void:
	var m := func(l): return l.reduce(func(a, b): return a + b, 0.0) / l.size()
	print("# %4.1f m/s  %-9s tronco %3d  braco %4d a %3d  coxa %4d a %3d  quadril sobe %.3f" % [m.call(d.v), d.clip, m.call(d.t), d.b.min(), d.b.max(), d.c.min(), d.c.max(), d.y.max() - d.y.min()])
