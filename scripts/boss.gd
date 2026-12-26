extends "res://scripts/bandit.gd"
# Rakshasa boss with three phases

var phase := 1

func _ready() -> void:
	super()
	health = 300.0
	base_color = Color(0.25, 0.4, 0.2)
	scale = Vector3.ONE * 1.6

func take_damage(amount: float) -> void:
	health -= amount * (2.0 if stunned > 0.0 else 1.0)
	if health <= 0.0:
		defeated.emit()
		_set_active(false)
		return
	var new_phase := 3 if health <= 100.0 else (2 if health <= 200.0 else 1)
	if new_phase > phase:
		phase = new_phase
		speed = 3.2 + phase * 0.8
		attack_interval = 2.0 - phase * 0.4
		windup_time = 0.8 - phase * 0.1
		attack_damage = 15.0 + phase * 6.0
		base_color = Color(0.45, 0.25, 0.1) if phase == 2 else Color(0.45, 0.05, 0.3)

func _set_active(active: bool) -> void:
	super(active)
	if active:
		health = 300.0
