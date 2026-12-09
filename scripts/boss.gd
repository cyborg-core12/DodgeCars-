extends Node2D

# Boss de fin de niveau : il arrive en haut de l'écran, change de voie,
# lance des projectiles et repart quand il n'a plus de vie.
# Niveau 1 : le tracteur (bottes de foin). Niveau 4 : le camion de chantier (cônes).

signal left           # le boss est reparti
signal attack(lane)   # spawner.gd crée un projectile dans cette voie

const TOP_Y = 275.0   # sous la barre de vie, pour qu'on voie tout le boss

var boss_name = "BOSS"
var look = "tractor"   # apparence : "tractor" ou "truck"
var time = 0.0
var max_health = 3
var health = 3
var hit_flash = 0.0    # le boss clignote quand il est touché
var lanes = []
var lane = 1
var entering = true
var leaving = false
var move_timer = 2.0
var attack_delay = 1.6   # secondes entre deux bottes de foin
var attack_timer = 1.0


# Récupère les réglages du boss (nom, vie, vitesse d'attaque)
func setup(settings: Dictionary, lane_list: Array):
	boss_name = settings.name
	look = settings.look
	max_health = settings.health
	health = max_health
	attack_delay = settings.attack_delay
	lanes = lane_list
	position = Vector2(lanes[lane], -200)


# Le boss arrive par le haut de l'écran
func _ready():
	var tween = create_tween()
	tween.tween_property(self, "position:y", TOP_Y, 1.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func(): entering = false)


# Déplacement du boss et lancer des bottes
func _process(delta):
	time += delta
	queue_redraw()
	hit_flash = max(hit_flash - delta, 0.0)
	visible = hit_flash <= 0 or fmod(hit_flash, 0.1) < 0.05
	if entering or leaving:
		return
	position.x = lerp(position.x, float(lanes[lane]), 4 * delta)
	move_timer -= delta
	if move_timer <= 0:
		lane = (lane + [1, 2].pick_random()) % lanes.size()
		move_timer = randf_range(1.5, 2.5)

	# Lance une botte de foin dans la voie où il se trouve
	attack_timer -= delta
	if attack_timer <= 0:
		attack_timer = attack_delay
		attack.emit(_nearest_lane())


# Touché par une bombe : quand il n'a plus de vie, il repart
func take_hit():
	if health <= 0 or entering:
		return
	health -= 1
	hit_flash = 0.5
	if health <= 0:
		_leave()


# Trouve la voie la plus proche du boss
func _nearest_lane() -> int:
	var best = 0
	for i in lanes.size():
		if abs(lanes[i] - position.x) < abs(lanes[best] - position.x):
			best = i
	return best


# Le boss repart par le haut de l'écran
func _leave():
	leaving = true
	var tween = create_tween()
	tween.tween_property(self, "position:y", -250.0, 1.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(func():
		left.emit()
		queue_free())


# Dessin du boss selon son apparence (vu du dessus, l'avant est en bas)
func _draw():
	if look == "truck":
		_draw_truck()
	else:
		_draw_tractor()


# Dessin du camion de chantier jaune
func _draw_truck():
	# Le camion est plus long : on le décale un peu vers le bas pour ne pas passer sous la barre de vie
	draw_set_transform(Vector2(0, 16))
	draw_rect(Rect2(-44, -90, 100, 190), Color(0, 0, 0, 0.3))
	for y in [-70, -30, 40]:
		for side in [-1, 1]:
			draw_rect(Rect2(side * 42 - 8, y, 16, 30), Color("222222"))
	# Benne avec des bandes noires et jaunes
	draw_rect(Rect2(-40, -96, 80, 120), Color("e9a800"))
	draw_rect(Rect2(-32, -88, 64, 104), Color("6b5a3c"))
	for i in 4:
		draw_rect(Rect2(-40 + i * 20, 16, 10, 8), Color("1b1b1b"))
	# Cabine et pare-brise
	draw_rect(Rect2(-36, 30, 72, 66), Color("ffc300"))
	draw_rect(Rect2(-28, 70, 56, 18), Color(0.55, 0.75, 0.9, 0.7))
	# Gyrophare orange qui clignote
	var light = Color("ff6b00") if fmod(time, 0.4) < 0.2 else Color("8a3a00")
	draw_circle(Vector2(0, 42), 9, light)
	draw_circle(Vector2(0, 42), 16, Color(light, 0.25))
	# Phares "méchants"
	for side in [-1, 1]:
		draw_circle(Vector2(side * 22, 94), 7, Color("ffd23f"))
		draw_line(Vector2(side * 30, 82), Vector2(side * 14, 88), Color("1b1b1b"), 4)


# Dessin du tracteur rouge
func _draw_tractor():
	draw_rect(Rect2(-46, -72, 104, 162), Color(0, 0, 0, 0.3))
	for side in [-1, 1]:
		draw_rect(Rect2(side * 38 - 14, -74, 28, 58), Color("222222"))
		draw_rect(Rect2(side * 30 - 8, 34, 16, 34), Color("222222"))
	draw_rect(Rect2(-30, -80, 60, 150), Color("c1121f"))
	draw_rect(Rect2(-22, 0, 44, 72), Color("9d0208"))
	draw_rect(Rect2(-34, -68, 68, 58), Color("1b1b1b"))
	draw_rect(Rect2(-28, -62, 56, 46), Color(0.55, 0.75, 0.9, 0.6))
	draw_circle(Vector2(14, 14), 6, Color("444444"))
	# Phares "méchants"
	for side in [-1, 1]:
		draw_circle(Vector2(side * 12, 66), 7, Color("ffd23f"))
		draw_line(Vector2(side * 20, 54), Vector2(side * 4, 60), Color("1b1b1b"), 4)
