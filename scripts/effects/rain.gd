extends Node2D

# Pluie : gouttes qui tombent en biais et petites éclaboussures sur la route

const DIRECTION = Vector2(-0.18, 1.0)

@export var fall_speed = 900.0
var drops = []
var splashes = []


func start(drop_count: int):
	drops.clear()
	for i in drop_count:
		drops.append(_new_drop(randf_range(-40, 800)))
	show()


func _new_drop(y: float) -> Dictionary:
	return {
		"pos": Vector2(randf_range(-40, 560), y),
		"length": randf_range(14, 28),
		"speed": randf_range(0.8, 1.2),
		"land": randf_range(100, 800),
	}


func _process(delta):
	for drop in drops:
		drop.pos += DIRECTION * fall_speed * drop.speed * delta
		if drop.pos.y > drop.land:
			splashes.append({"pos": drop.pos, "time": 0.0})
			var fresh = _new_drop(randf_range(-60, -10))
			drop.pos = fresh.pos
			drop.land = fresh.land
	for splash in splashes:
		splash.time += delta
	splashes = splashes.filter(func(s): return s.time < 0.25)
	queue_redraw()


func _draw():
	for drop in drops:
		draw_line(drop.pos, drop.pos + DIRECTION * drop.length, Color(0.75, 0.85, 1.0, 0.45), 2)
	for splash in splashes:
		var t = splash.time / 0.25
		draw_arc(splash.pos, 3 + t * 8, 0, TAU, 12, Color(0.8, 0.9, 1.0, 0.5 * (1.0 - t)), 1.5)
