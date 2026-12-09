class_name Obstacle
extends Area2D

# Tout ce qui descend la route : voitures, cônes, huile, bottes de foin, pièces et bonus.
# Le type est choisi avec "kind" (dans l'inspecteur de chaque scène, ou par spawner.gd).
# Il y a 3 voitures, chacune avec son comportement :
#   car       = voiture normale (car_normal.tscn)
#   slow_car  = voiture lente, warnings allumés (car_slow.tscn)
#   lane_car  = voiture qui met son clignotant et change de voie (car_lane.tscn)
# Et la moto (moto.tscn) : petite, très rapide, elle zigzague un peu dans sa voie

const LANES = [130, 240, 350]
# Les 3 images de moto (une est choisie au hasard)
const MOTO_TEXTURES = ["res://assets/moto_black.png", "res://assets/moto_blue.png", "res://assets/moto_green.png"]

# Vitesse commune à tous les obstacles (main.gd la met à jour)
static var world_speed = 320.0

@export_enum("car", "slow_car", "lane_car", "moto", "cone", "oil", "hay",
	"coin", "shield", "magnet", "heart", "bomb", "turbo") var kind = "car"
var speed_factor = 1.0
var time = randf() * 10.0
var attract_speed = 0.0

# Voiture qui change de voie
var target_x = 0.0
var direction = 0
var has_changed = false


# Réglages selon le type d'obstacle
func _ready():
	add_to_group("obstacles")
	target_x = position.x
	# Les voitures roulent vers nous : elles descendent plus vite que la route
	match kind:
		"car":
			speed_factor = 1.35
		"slow_car":
			speed_factor = randf_range(1.1, 1.2)
		"lane_car":
			speed_factor = 1.3
			_choose_direction()
		"moto":
			speed_factor = 1.7
			$Sprite2D.texture = load(MOTO_TEXTURES.pick_random())
		"hay":
			speed_factor = 1.25


# Les voitures, motos, cônes et bottes de foin font perdre une vie
func is_danger() -> bool:
	return kind in ["car", "slow_car", "lane_car", "moto", "cone", "hay"]


# Vrai si c'est une des 3 voitures
func is_car() -> bool:
	return kind in ["car", "slow_car", "lane_car"]


# La voiture choisit vers quelle voie elle va tourner (jamais hors de la route)
func _choose_direction():
	var lane = LANES.find(int(position.x))
	if lane == 0:
		direction = 1
	elif lane == LANES.size() - 1:
		direction = -1
	else:
		direction = [-1, 1].pick_random()


# L'obstacle descend avec la route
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

	# La moto zigzague un peu dans sa voie
	if kind == "moto":
		position.x = target_x + sin(time * 4.0) * 10
		rotation = cos(time * 4.0) * 0.12

	# Arrivée en haut de l'écran : la voiture se déporte dans la voie voisine
	if kind == "lane_car":
		if not has_changed and position.y > 140:
			has_changed = true
			target_x += direction * (LANES[1] - LANES[0])
		position.x = move_toward(position.x, target_x, world_speed * 0.45 * delta)
		rotation = clamp(-(target_x - position.x) * 0.004, -0.3, 0.3)


# Dessin selon le type
func _draw():
	if is_car():
		draw_rect(Rect2(-35 + 6, -65 + 8, 71, 131), Color(0, 0, 0, 0.3))
	match kind:
		"moto":
			_draw_moto()
		"slow_car":
			# Warnings : les deux côtés clignotent
			if fmod(time, 0.6) < 0.3:
				for side in [-1, 1]:
					_draw_blinker(Vector2(side * 40, 50))
		"lane_car":
			# Clignotant du côté où elle va tourner
			var turning = not has_changed or abs(target_x - position.x) > 2
			if turning and fmod(time, 0.4) < 0.2:
				for y in [-50, 50]:
					_draw_blinker(Vector2(direction * 40, y))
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
		"turbo":
			# Éclair jaune dans une bulle orange
			_draw_bubble(UIStyle.ORANGE)
			draw_colored_polygon(PackedVector2Array([
				Vector2(3, -14), Vector2(-8, 2), Vector2(-1, 2),
				Vector2(-4, 14), Vector2(8, -3), Vector2(1, -3),
			]), UIStyle.YELLOW)
		"bomb":
			_draw_bubble(UIStyle.ORANGE)
			draw_circle(Vector2(0, 3), 11, Color("111111"))
			draw_circle(Vector2(-4, -1), 3, Color(1, 1, 1, 0.4))
			draw_line(Vector2(4, -6), Vector2(9, -13), Color("8d6e63"), 3)
			if fmod(time, 0.2) < 0.1:
				draw_circle(Vector2(10, -14), 4, UIStyle.YELLOW)


# Ombre sous la moto (l'image de la moto est dans le Sprite2D de moto.tscn)
func _draw_moto():
	draw_rect(Rect2(-22 + 5, -50 + 7, 44, 100), Color(0, 0, 0, 0.3))


# Un clignotant orange
func _draw_blinker(pos: Vector2):
	draw_circle(pos, 11, Color(1, 0.6, 0, 0.35))
	draw_circle(pos, 6, Color("ffb703"))


# Bulle colorée autour des bonus
func _draw_bubble(color: Color):
	var pulse = sin(time * 5.0) * 3.0
	draw_circle(Vector2(4, 6), 21, Color(0, 0, 0, 0.25))
	draw_circle(Vector2.ZERO, 27 + pulse, Color(color, 0.25))
	draw_circle(Vector2.ZERO, 21, UIStyle.DARK)
	draw_arc(Vector2.ZERO, 21, 0, TAU, 32, color, 3)
