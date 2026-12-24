extends "res://scripts/fighter.gd"
# Morador nas costas: nunca voou e está adorando. Ou não.
const LINES := {
	"sobe": ["Eu nunca voei. É igual andar, né? Só que sem chão."],
	"calmo": ["Olha a minha casa! ...Nossa, precisa pintar.", "Dá para ver tudo daqui. O vizinho mente sobre a piscina."],
	"rapido": ["Tá rápido, né? Tá rápido.", "Vai devagar...", "Devagar... DEVAGAR!"],
	"alto": ["Eu não vou olhar para baixo. ...Olhei."],
	"giro": ["FAZ DE NOVO! ...Não, não faz!"],
	"briga": ["Eu sou só o passageiro, moço!"],
	"chao": ["Chão... Oi, chão."],
}
var main
var who := ""
var said := {}
var quiet := 3.0
var done := false
var fast_t := 0.0


func setup(m, n: String, d: Dictionary) -> void:
	main = m
	who = n
	build_body()
	apply_look(d)
	for c in get_children():
		if c is CollisionShape3D:
			c.disabled = true
	play("p/carona", 1.0, true, 0.0)
	say("sobe")


func anim_set() -> Array:
	return ["carona", "tired", "Idle_Loop"]


func say(k: String) -> void:
	var i: int = said.get(k, 0)
	if i >= LINES[k].size() or not main.barks.is_empty() or main.bark_t > 0.0:
		return
	said[k] = i + 1
	quiet = 5.0
	main.bark(["[%s]%s" % [who, LINES[k][i]]])


func _enter_tree() -> void:
	add_to_group("anda")


func _passo(delta: float) -> void:
	if done:
		play("p/tired", 1.0, false, 0.3)
		global_position.y = main.world.ground(global_position.x, global_position.z)
		return
	var p = main.player
	visible = p.model.visible and main.corte.kind == ""
	quiet -= delta
	# colado nas costas, acompanhando o balanço do peito
	var chest: Vector3 = p.bone_at("spine_03")
	var b: Basis = p.skeleton.global_transform.basis.orthonormalized() * p.skeleton.get_bone_global_pose(p.skeleton.find_bone("spine_03")).basis.orthonormalized() * p.skeleton.get_bone_global_rest(p.skeleton.find_bone("spine_03")).basis.orthonormalized().inverse()
	var up: Vector3 = b * Vector3.UP
	var fw: Vector3 = b * Vector3.BACK      # o modelo olha para +Z
	var k: float = model.scale.y
	global_transform = Transform3D(Basis(fw.cross(up) * -1.0, up, -fw).orthonormalized(), chest - fw * 0.36 * k - up * 1.17 * k)
	var v: float = p.velocity.length()
	fast_t = fast_t + delta if v > 32.0 else 0.0
	feel = "shout" if v > 45.0 or p.spin > 0.1 else ("effort" if v > 28.0 else ("happy" if v > 8.0 else ""))
	if quiet > 0.0:
		return
	if is_instance_valid(main.enemy):
		say("briga")
	elif p.spin > 0.5:
		say("giro")
	elif fast_t > 0.6:
		say("rapido")
	elif p.altitude() > 180.0:
		say("alto")
	elif p.flying and v > 6.0:
		say("calmo")


func arrive() -> void:
	done = true
	var p = main.player
	var f: Vector3 = -p.global_transform.basis.z
	global_transform = Transform3D(Basis(Vector3.UP, p.rotation.y), p.global_position + f * 1.7 + p.global_transform.basis.x * 0.5)
	visible = true
	feel = ""
	play("p/tired", 1.0, true, 0.1)
	main.barks.clear()
	main.bark_t = 0.0
	main.bark(["[%s]%s" % [who, LINES["chao"][0]]])
	get_tree().create_timer(9.0).timeout.connect(queue_free)
