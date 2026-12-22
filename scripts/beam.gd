extends Node3D
# Onda de energia. O choque entre raios é controlado pelo main.

var from_player := true
var damage := 40.0
var color := Color(1.0, 0.55, 0.12)
var dir := Vector3.FORWARD
var origin := Vector3.ZERO
var length := 0.5
var life := 1.2
var hit_done := false
var clashing := false
var t := 0.0
var core: MeshInstance3D
var outer: MeshInstance3D
var head: MeshInstance3D
var base_ball: MeshInstance3D


func _ready() -> void:
	core = _part(_cyl(0.2), Color(0.95, 1.0, 1.0))
	outer = _part(_cyl(0.45), Color(color.r, color.g, color.b, 0.5))
	head = _part(_ball(0.7), Color(color.r, color.g, color.b, 0.7))
	base_ball = _part(_ball(0.45), Color(0.9, 1.0, 1.0, 0.85))


func _part(mesh: Mesh, c: Color) -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.top_level = true
	add_child(mi)
	return mi


func _cyl(r: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = 1.0
	c.radial_segments = 12
	c.rings = 0
	c.cap_top = false
	c.cap_bottom = false
	return c


func _ball(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 14
	s.rings = 7
	return s


func _physics_process(delta: float) -> void:
	var main = get_parent()
	var target = main.enemy if from_player else main.player
	t += delta
	if not clashing:
		life -= delta
		length = minf(45.0, length + 34.0 * delta)
		if not hit_done and is_instance_valid(target) and not target.dead:
			var to: Vector3 = target.global_position + Vector3(0, 1.0, 0) - origin
			var along := to.dot(dir)
			if along > 0.0 and along <= length and (to - dir * along).length() < 1.1:
				hit_done = true
				length = along
				life = minf(life, 0.35)
				main.beam_hit(self, target)
		if hit_done and is_instance_valid(target):
			length = minf(length, maxf(0.5, (target.global_position + Vector3(0, 1.0, 0) - origin).dot(dir)))
		if life <= 0.0:
			queue_free()
			return
	var mid := origin + dir * length * 0.5
	var up := Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT
	var x := dir.cross(up).normalized()
	var basis_along := Basis(x, dir, x.cross(dir).normalized())
	var pulse := 1.0 + sin(t * 45.0) * 0.12
	core.global_transform = Transform3D(basis_along * Basis.from_scale(Vector3(pulse, length, pulse)), mid)
	outer.global_transform = Transform3D(basis_along * Basis.from_scale(Vector3(pulse, length, pulse)), mid)
	head.global_position = origin + dir * length
	head.scale = Vector3.ONE * (2.0 - pulse)
	base_ball.global_position = origin
	base_ball.scale = Vector3.ONE * pulse
