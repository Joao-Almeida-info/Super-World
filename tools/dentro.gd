extends SceneTree
# Assa as malhas do mundo de dentro. Mexeu em dentro_palcos.gd ou no quintal? Rode: godot --headless --path . -s tools/dentro.gd
func _init() -> void:
	for q in ["quintal", "arvore_conta", "lenha", "estaca", "machado", "tora", "porta", "capim"]:
		var m: ArrayMesh = load("res://scripts/dentro_palcos.gd").new().malha(q)
		print(q, " ", m.get_aabb(), " ", ResourceSaver.save(m, "res://models/dentro/%s.res" % q, ResourceSaver.FLAG_COMPRESS))
	quit()
