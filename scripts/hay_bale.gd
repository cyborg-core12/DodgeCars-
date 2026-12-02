extends Obstacle

# Botte de foin lancée par le boss : fait perdre une vie si on la touche


func _ready():
	super()
	kind = "danger"
	speed_factor = 1.25   # un peu plus rapide que la route


func _draw():
	draw_circle(Vector2(5, 7), 24, Color(0, 0, 0, 0.25))
	draw_circle(Vector2.ZERO, 24, Color("d4a017"))
	draw_arc(Vector2.ZERO, 23, 0, TAU, 32, Color("a67c00"), 3)
	for r in [8, 14, 19]:
		draw_arc(Vector2.ZERO, r, 0, TAU, 24, Color("a67c00"), 2)
