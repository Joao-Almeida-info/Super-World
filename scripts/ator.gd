extends "res://scripts/fighter.gd"
# Boneco de cena: só anima, sem mente própria.

func _process(delta: float) -> void:
	update_aura(delta)


func on(yes: bool) -> void:
	visible = yes
	process_mode = Node.PROCESS_MODE_INHERIT if yes else Node.PROCESS_MODE_DISABLED
