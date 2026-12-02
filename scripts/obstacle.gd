class_name Obstacle
extends Area2D

# Tout ce qui descend la route : voitures, cônes, huile, bottes de foin, pièces et bonus.
# Le type est choisi avec "kind" (dans l'inspecteur de chaque scène, ou par spawner.gd).

const CAR_TEXTURES = [
	preload("res://assets/car_black_4.png"),
	preload("res://assets/car_green_1.png"),
	preload("res://assets/car_yellow_4.png"),
]

# Vitesse commune à tous les obstacles (main.gd la met à jour)
static var world_speed = 320.0

@export_enum("car", "cone", "oil", "hay", "coin", "shield", "magnet", "heart", "bomb") var kind = "car"
var speed_factor = 1.0
var time = randf() * 10.0
var attract_speed = 0.0

# Voiture qui change de voie
var lane_changer = false
var lanes = []
var target_lane = 0
var target_x = 0.0
var direction = 0
var has_changed = false


func _ready():
	add_to_group("obstacles")
	target_x = position.x
	if kind == "car":
		$Sprite2D.texture = CAR_TEXTURES.pick_random()
	elif kind == "hay":
		speed_factor = 1.25


# Les voitures, cônes et bottes de foin font perdre une vie
func is_danger() -> bool:
	return kind in ["car", "cone", "hay"]


func make_lane_changer(lane_list: Array, current_lane: int):
	lanes = lane_list
	lane_changer = true
	if current_lane == 0:
		direction = 1
	elif current_lane == lanes.size() - 1:
		direction = -1
	else:
		direction = [-1, 1].pick_random()
	target_lane = current_lane + direction


func _process(delta):
	time += delta
	queue_redraw()

	# Aimant : les pièces proches vont vers le joueur
	var player = get_tree().get_first_node_in_group("player")
	if kind == "coin" and player and player.magnet_time > 0 \
			and global_position.distance_to(player.global_position) < 320:
		attract_speed += 2000 * delta
		global_position = global_position.move_toward(player.global_position, attract_speed * delta)
		return

	position.y += world_speed * speed_factor * delta
	if position.y > 1000:
		queue_free()

	if lane_changer:
		if not has_changed and position.y > 140:
			has_changed = true
			target_x = lanes[target_lane]
		position.x = move_toward(position.x, target_x, world_speed * 0.45 * delta)
		rotation = clamp(-(target_x - position.x) * 0.004, -0.3, 0.3)


func _draw():
	match kind:
		"car":
			draw_rect(Rect2(-35 + 6, -65 + 8, 71, 131), Color(0, 0, 0, 0.3))
			var turning = not has_changed or abs(target_x - position.x) > 2
			if lane_changer and turning and fmod(time, 0.4) < 0.2:
				for y in [-50, 50]:
					draw_circle(Vector2(direction * 40, y), 11, Color(1, 0.6, 0, 0.35))
					draw_circle(Vector2(direction * 40, y), 6, Color("ffb703"))
		"cone":
			draw_circle(Vector2(4, 6), 19, Color(0, 0, 0, 0.25))
			draw_rect(Rect2(-17, -17, 34, 34), Color("c4471a"))
			draw_circle(Vector2.ZERO, 14, Color("ff7b29"))
			draw_circle(Vector2.ZERO, 9, Color.WHITE)
			draw_circle(Vector2.ZERO, 5, Color("ff7b29"))
		"oil":
			var oil = Color(0.05, 0.05, 0.08, 0.9)
			for blob in [[Vector2(0, 0), 24], [Vector2(-18, 8), 14], [Vector2(16, -10), 16], [Vector2(10, 16), 12]]:
				draw_circle(blob[0], blob[1], oil)
			draw_arc(Vector2(-4, -4), 12, PI, PI * 1.6, 12, Color(0.7, 0.4, 1, 0.7), 3)
			draw_arc(Vector2(10, 4), 8, 0, PI * 0.7, 10, Color(0.3, 0.9, 1, 0.6), 2)
		"hay":
			draw_circle(Vector2(5, 7), 24, Color(0, 0, 0, 0.25))
			draw_circle(Vector2.ZERO, 24, Color("d4a017"))
			draw_arc(Vector2.ZERO, 23, 0, TAU, 32, Color("a67c00"), 3)
			for r in [8, 14, 19]:
				draw_arc(Vector2.ZERO, r, 0, TAU, 24, Color("a67c00"), 2)
		"coin":
			draw_circle(Vector2(4, 6), 14, Color(0, 0, 0, 0.25))
			draw_set_transform(Vector2.ZERO, 0, Vector2(max(abs(cos(time * 4.0)), 0.15), 1))
			UIStyle.draw_coin(self, Vector2.ZERO, 15)
			draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		"shield":
			_draw_bubble(UIStyle.BLUE)
			draw_colored_polygon(PackedVector2Array([
				Vector2(0, -12), Vector2(11, -7), Vector2(9, 5),
				Vector2(0, 13), Vector2(-9, 5), Vector2(-11, -7),
			]), Color.WHITE)
		"magnet":
			_draw_bubble(UIStyle.RED)
			draw_arc(Vector2.ZERO, 9, 0, PI, 16, Color("e63946"), 7)
			for x in [-12.5, 5.5]:
				draw_rect(Rect2(x, -10, 7, 10), Color("e63946"))
				draw_rect(Rect2(x, -14, 7, 5), Color("dee2e6"))
		"heart":
			_draw_bubble(UIStyle.GREEN)
			UIStyle.draw_heart(self, Vector2(0, -2), 24, UIStyle.RED)
		"bomb":
			_draw_bubble(UIStyle.ORANGE)
			draw_circle(Vector2(0, 3), 11, Color("111111"))
			draw_circle(Vector2(-4, -1), 3, Color(1, 1, 1, 0.4))
			draw_line(Vector2(4, -6), Vector2(9, -13), Color("8d6e63"), 3)
			if fmod(time, 0.2) < 0.1:
				draw_circle(Vector2(10, -14), 4, UIStyle.YELLOW)


func _draw_bubble(color: Color):
	var pulse = sin(time * 5.0) * 3.0
	draw_circle(Vector2(4, 6), 21, Color(0, 0, 0, 0.25))
	draw_circle(Vector2.ZERO, 27 + pulse, Color(color, 0.25))
	draw_circle(Vector2.ZERO, 21, UIStyle.DARK)
	draw_arc(Vector2.ZERO, 21, 0, TAU, 32, color, 3)
