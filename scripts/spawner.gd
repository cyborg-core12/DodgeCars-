extends Node

# Fait apparaître tout ce qui descend la route : obstacles, bonus, boss et bombes.
# main.gd l'appelle à chaque image avec update().

signal boss_arrived(boss)
signal boss_left

const LANES = Obstacle.LANES

# Chemin de la scène de chaque objet (une scène par type de voiture)
const SCENE_PATHS = {
	"car": "res://scenes/car_normal.tscn",
	"slow_car": "res://scenes/car_slow.tscn",
	"lane_car": "res://scenes/car_lane.tscn",
	"moto": "res://scenes/moto.tscn",
	"cone": "res://scenes/cone.tscn",
	"oil": "res://scenes/oil.tscn",
	"pickup": "res://scenes/pickup.tscn",
	"hay": "res://scenes/hay_bale.tscn",
	"boss": "res://scenes/boss.tscn",
}

var scenes = {}          # seulement les scènes chargées pour ce niveau
var level = {}
var world: Node2D        # nœud où on ajoute les obstacles
var player: Node2D
var cooldown = 1.5
var boss = null
var boss_done = false
var bomb_timer = 2.0


# Reçoit le niveau, le monde et le joueur
func setup(level_settings: Dictionary, world_node: Node2D, player_node: Node2D):
	level = level_settings
	world = world_node
	player = player_node
	_load_level_scenes()


# Charge seulement ce dont le niveau a besoin (pas de boss au niveau 2, pas d'huile au niveau 1...)
func _load_level_scenes():
	var needed = ["car", "slow_car", "pickup"]
	# Les cônes sont présents sauf si le niveau dit "cones": false (niveau 3)
	if level.get("cones", true):
		needed.append("cone")
	if level.lane_changers:
		needed.append("lane_car")
	if level.oil:
		needed.append("oil")
	if level.get("motos", false):
		needed.append("moto")
	if level.has("boss"):
		needed.append("boss")
		if not level.boss.projectile in needed:
			needed.append(level.boss.projectile)
	for kind in needed:
		scenes[kind] = load(SCENE_PATHS[kind])
	print("Scènes chargées pour le niveau %d : %s" % [GameData.level, ", ".join(needed)])


# progress : 0 au départ, 1 à l'arrivée. stopped : true quand la ligne d'arrivée est en vue.
func update(delta: float, progress: float, distance: float, stopped: bool):
	if not stopped and boss == null:
		cooldown -= delta
		if cooldown <= 0:
			spawn_pattern(progress)
			cooldown = lerp(level.spawn_start, level.spawn_min, progress)

	if level.has("boss") and not boss_done and boss == null and distance >= level.goal:
		_start_boss()

	# Pendant le combat, des bombes tombent pour pouvoir toucher le boss
	if boss != null:
		bomb_timer -= delta
		if bomb_timer <= 0:
			bomb_timer = 3.0
			spawn("bomb", randi() % 3, -60)


# true quand il n'y a pas (ou plus) de boss : la ligne d'arrivée peut apparaître
func boss_finished() -> bool:
	return not level.has("boss") or boss_done


# Crée un groupe d'obstacles en laissant toujours une voie libre
func spawn_pattern(progress: float):
	var free_lanes = [0, 1, 2]
	var roll = randf()

	if level.lane_changers and roll < 0.2:
		# Voiture qui change de voie : aucun bonus autour, c'est déjà assez dur
		spawn("lane_car", randi() % 3)
		free_lanes.clear()
	elif progress >= level.double_cars and roll < 0.5:
		var order = [0, 1, 2]
		order.shuffle()
		spawn("car", order[0])
		spawn("car", order[1])
		free_lanes = [order[2]]
	elif level.get("cones", true) and roll < 0.62:
		# Une file de 3 cônes dans une voie (jamais au niveau 3)
		var lane = randi() % 3
		for i in 3:
			spawn("cone", lane, -60 - i * 75)
		free_lanes.erase(lane)
	elif level.oil and roll < 0.76:
		var lane = randi() % 3
		spawn("oil", lane, -80)
		free_lanes.erase(lane)
		var other = free_lanes.pick_random()
		spawn("car", other)
		free_lanes.erase(other)
	elif level.get("motos", false) and randf() < 0.45:
		# Une moto, petite et très rapide
		var lane = randi() % 3
		spawn("moto", lane)
		free_lanes.erase(lane)
	else:
		# Une voiture seule : normale ou lente
		var lane = randi() % 3
		spawn(["car", "slow_car"].pick_random(), lane)
		free_lanes.erase(lane)

	if free_lanes.is_empty():
		return
	var lane = free_lanes.pick_random()
	var r = randf() / level.bonus_chance
	if r < 0.05:
		spawn("shield", lane)
	elif r < 0.10:
		spawn("magnet", lane)
	elif r < 0.14:
		spawn("turbo", lane)
	elif r < 0.17 and player.lives < player.max_lives:
		spawn("heart", lane)
	elif r < 0.6:
		for i in randi_range(3, 5):
			spawn("coin", lane, -100 - i * 60)


# Crée un obstacle ou un bonus dans une voie
func spawn(kind: String, lane: int, y := -100.0) -> Obstacle:
	# Les pièces et les bonus utilisent tous la scène "pickup"
	var obj = scenes.get(kind, scenes.pickup).instantiate()
	obj.kind = kind
	obj.position = Vector2(LANES[lane], y)
	world.add_child(obj)
	return obj


# Le boss arrive
func _start_boss():
	boss = scenes.boss.instantiate()
	boss.setup(level.boss, LANES)
	# Le boss lance son projectile (bottes de foin ou cônes) juste devant lui
	boss.attack.connect(func(lane): spawn(level.boss.projectile, lane, boss.position.y + 110))
	boss.left.connect(_on_boss_left)
	world.add_child(boss)
	boss_arrived.emit(boss)


# Le boss est parti
func _on_boss_left():
	boss = null
	boss_done = true
	boss_left.emit()
