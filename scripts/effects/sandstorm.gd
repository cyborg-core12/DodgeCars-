extends Node2D

# Tempête de sable : grains qui volent de côté et voile de sable qui gêne la vue par rafales

const SAND = Color(0.86, 0.68, 0.4)

@export var wind_speed = 700.0
var grains = []
var time = 0.0


func start(grain_count: int):
	grains.clear()
	for i in grain_count:
		grains.append(_new_grain(randf_range(-20, 500)))
	show()


func _new_grain(x: float) -> Dictionary:
	return {
		"pos": Vector2(x, randf_range(0, 800)),
		"length": randf_range(6, 20),
		"speed": randf_range(0.6, 1.4),
	}


func _process(delta):
	time += delta
	for grain in grains:
		grain.pos += Vector2(-1.0, 0.25) * wind_speed * grain.speed * delta
		if grain.pos.x < -30 or grain.pos.y > 820:
			grain.pos = _new_grain(randf_range(490, 540)).pos
	queue_redraw()


# Force du voile : une rafale revient toutes les 9 secondes environ
func haze() -> float:
	return 0.12 + 0.28 * pow(max(0.0, sin(time * 0.7)), 3)


func _draw():
	draw_rect(Rect2(0, 0, 480, 800), Color(SAND, haze()))
	for grain in grains:
		draw_line(grain.pos, grain.pos + Vector2(grain.length, -grain.length * 0.25), Color(SAND, 0.6), 2)
