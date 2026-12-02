extends Node

# Fait apparaître tout ce qui descend la route : obstacles, bonus, boss et bombes.
# main.gd l'appelle à chaque image avec update().

signal boss_arrived(boss)
signal boss_left

const LANES = Obstacle.LANES

# Une scène par type de voiture (chacune a son propre comportement)
var car_scene = preload("res://scenes/car_normal.tscn")
var slow_car_scene = preload("res://scenes/car_slow.tscn")
var lane_car_scene = preload("res://scenes/car_lane.tscn")
var cone_scene = preload("res://scenes/cone.tscn")
var oil_scene = preload("res://scenes/oil.tscn")
var pickup_scene = preload("res://scenes/pickup.tscn")
var hay_bale_scene = preload("res://scenes/hay_bale.tscn")
var boss_scene = preload("res://scenes/boss.tscn")

var level = {}
var world: Node2D        # nœud où on ajoute les obstacles
var player: Node2D
var cooldown = 1.5
var boss = null
var boss_done = false
var bomb_timer = 2.0


func setup(level_settings: Dictionary, world_node: Node2D, player_node: Node2D):
	level = level_settings
	world = world_node
	player = player_node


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
	elif roll < 0.62:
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
	elif r < 0.13 and player.lives < player.max_lives:
		spawn("heart", lane)
	elif r < 0.6:
		for i in randi_range(3, 5):
			spawn("coin", lane, -100 - i * 60)


func spawn(kind: String, lane: int, y := -100.0) -> Obstacle:
	var scenes = {"car": car_scene, "slow_car": slow_car_scene, "lane_car": lane_car_scene,
		"cone": cone_scene, "oil": oil_scene, "hay": hay_bale_scene}
	var obj = scenes.get(kind, pickup_scene).instantiate()
	obj.kind = kind
	obj.position = Vector2(LANES[lane], y)
	world.add_child(obj)
	return obj


func _start_boss():
	boss = boss_scene.instantiate()
	boss.setup(level.boss, LANES)
	boss.attack.connect(func(lane): spawn("hay", lane, boss.position.y + 90))
	boss.left.connect(_on_boss_left)
	world.add_child(boss)
	boss_arrived.emit(boss)


func _on_boss_left():
	boss = null
	boss_done = true
	boss_left.emit()
