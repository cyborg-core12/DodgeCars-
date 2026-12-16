extends Node2D

# Déroulement d'une partie : départ, vitesse, score, fin.
# Les obstacles sont gérés par spawner.gd et les effets visuels par effects.gd.

# Réglages du niveau joué
var level = GameData.settings()
var speed = 0.0
var distance = 0.0
var coins = 0
var bonus_points = 0
# Combo : pièces ramassées à la suite
var combo = 0
var combo_timer = 0.0
var finishing = false
var game_over = false
var started = false

@onready var road = $Road
@onready var world = $World
@onready var player = $Player
@onready var spawner = $Spawner
@onready var effects = $Effects
@onready var hud = $HUD
@onready var engine_sound = $EngineSound


# Préparation du niveau puis compte à rebours
func _ready():
	get_tree().paused = false
	speed = level.start_speed
	Obstacle.world_speed = speed
	spawner.setup(level, world, player)
	spawner.boss_arrived.connect(_on_boss_arrived)
	spawner.boss_left.connect(hud.hide_boss)

	player.set_lanes(spawner.LANES)
	player.max_lives = level.lives
	player.lives = level.lives
	player.crashed.connect(_on_player_crashed)
	player.died.connect(_on_player_died)
	player.shield_broken.connect(_on_shield_broken)
	player.coin_collected.connect(_on_coin_collected)
	player.powerup_collected.connect(_on_powerup_collected)
	player.slipped.connect(_on_slipped)
	player.smashed.connect(_on_smashed)

	hud.set_max_lives(level.lives)
	hud.restart_requested.connect(get_tree().reload_current_scene)
	hud.menu_requested.connect(get_tree().change_scene_to_file.bind("res://scenes/menu.tscn"))
	hud.next_requested.connect(func():
		GameData.level += 1
		get_tree().reload_current_scene())
	_setup_level_look()

	engine_sound.finished.connect(engine_sound.play)
	engine_sound.play()
	engine_sound.pitch_scale = 0.7

	# Compte à rebours : la route et le joueur sont bloqués jusqu'au "GO !"
	road.speed = 0.0
	player.set_process(false)
	player.set_process_unhandled_input(false)
	hud.update_stats(0, GameData.best_score(), 0, player.lives, 0.0, level.goal, player.shield_time, 0.0, 0.0)
	await hud.play_countdown()
	started = true
	player.set_process(true)
	player.set_process_unhandled_input(true)


# Décor, météo et message de départ selon le niveau
func _setup_level_look():
	var zone = Road.ZONES[level.zone]
	road.set_zone(level.zone, true)
	$Tint.color = zone.tint
	player.night = zone.get("night", false)
	hud.set_level(GameData.level, level.name, zone.name, level.color)
	var message = "NIVEAU %d\n%s" % [GameData.level, level.name]
	if level.rain > 0:
		effects.start_rain(level.rain)
		$Tint.color = zone.tint * Color(0.8, 0.85, 0.95)
		player.move_speed *= 0.8
		message += "\nIL PLEUT !"
	elif level.get("sandstorm", 0) > 0:
		effects.start_sandstorm(level.sandstorm)
		message += "\nTEMPÊTE DE SABLE !"
	hud.show_message(message)


# Avancement dans le niveau (entre 0 et 1)
func progress() -> float:
	return clamp(distance / level.goal, 0.0, 1.0)


# Score = distance + bonus, multiplié selon le niveau
func get_score() -> int:
	return (int(distance) + bonus_points) * level.score_multiplier


# Boucle du jeu : vitesse, distance, obstacles, arrivée
func _process(delta):
	if not started:
		return
	if game_over:
		road.speed = move_toward(road.speed, 0.0, 500 * delta)
		return

	speed = lerp(level.start_speed, level.max_speed, progress())
	# Turbo : la route va 60 % plus vite
	if player.turbo_time > 0:
		speed *= 1.6
	Obstacle.world_speed = speed
	road.speed = speed
	distance += speed * delta / 10.0
	engine_sound.pitch_scale = 0.85 + progress() * 0.6
	spawner.update(delta, progress(), distance, finishing)

	if not finishing and spawner.boss_finished() and distance >= level.goal:
		finishing = true
		road.show_finish_line()
		hud.show_message("DERNIÈRE LIGNE\nDROITE !")
	if finishing and road.finish_y >= player.position.y:
		_end_game(true)
		return

	combo_timer -= delta
	if combo_timer <= 0:
		combo = 0
	hud.update_stats(get_score(), GameData.best_score(), coins, player.lives,
		distance, level.goal, player.shield_time, player.magnet_time, player.slip_time, player.turbo_time)


# ---------- ÉVÉNEMENTS DU JOUEUR ----------

func _on_coin_collected(pos: Vector2):
	coins += 1
	combo = min(combo + 1, 5) if combo_timer > 0 else 1
	combo_timer = 1.6
	bonus_points += 10 * combo
	effects.burst(pos, UIStyle.YELLOW, 12, 180.0, 4.0)
	effects.float_text(pos, "+%d" % (10 * combo * level.score_multiplier), UIStyle.YELLOW)
	# Son de pièce : plus aigu à chaque pièce du combo
	Sfx.play("coin", -4.0, 1.0 + 0.08 * (combo - 1))
	if combo >= 2:
		hud.show_combo(combo)


# Le joueur a pris un bonus
func _on_powerup_collected(kind: String, pos: Vector2):
	var texts = {"shield": "BOUCLIER !", "magnet": "AIMANT !", "heart": "+1 VIE", "bomb": "BOUM !", "turbo": "TURBO !"}
	var colors = {"shield": UIStyle.BLUE, "magnet": UIStyle.RED, "heart": UIStyle.GREEN,
		"bomb": UIStyle.ORANGE, "turbo": UIStyle.ORANGE}
	if kind == "turbo":
		effects.shake = 8
	effects.burst(pos, colors[kind], 30, 260.0, 6.0)
	effects.float_text(pos, texts[kind], colors[kind])
	# Petite montée de notes pour tous les bonus (un peu plus aigu pour le turbo)
	Sfx.play("powerup", -3.0, 1.25 if kind == "turbo" else 1.0)
	# Bombe ramassée : elle touche le boss
	var boss = spawner.boss
	if kind == "bomb" and boss != null and boss.health > 0:
		boss.take_hit()
		hud.set_boss_health(boss.health, boss.max_health)
		effects.burst(boss.position, UIStyle.ORANGE, 40, 350.0, 8.0)
		# La bombe explose sur le boss
		Sfx.play("explosion", 0.0, 0.85)
		_shout(boss.position + Vector2(0, 200), "TOUCHÉ !", UIStyle.ORANGE, 8)


# Le joueur roule sur une flaque d'huile : il glisse
func _on_slipped():
	_shout(player.position, "GLISSADE !", UIStyle.PURPLE, 6)
	# Son de pneus qui dérapent
	Sfx.play("slip", -2.0)


# Le boss arrive
func _on_boss_arrived(boss):
	effects.shake = 10
	hud.show_message("ATTENTION !\n" + boss.boss_name)
	hud.show_boss(boss.boss_name)


# Le bouclier a pris le choc
func _on_shield_broken(obstacle):
	_destroy(obstacle)
	# Choc plus doux et plus aigu : le bouclier a protégé le joueur
	Sfx.play("crash", -8.0, 1.4)
	effects.burst(player.position, UIStyle.BLUE, 30, 300.0, 6.0)
	_shout(player.position, "PROTÉGÉ !", UIStyle.BLUE, 8)


# Turbo : l'obstacle touché explose et rapporte des points
func _on_smashed(obstacle):
	_destroy(obstacle)
	bonus_points += 20
	_shout(obstacle.position, "BOUM !", UIStyle.ORANGE, 6)


# Le joueur perd une vie
func _on_player_crashed(obstacle):
	_destroy(obstacle)
	# Son du choc quand le joueur perd une vie
	Sfx.play("crash", 0.0, 1.0, 0.05)
	combo = 0
	hud.flash_screen(UIStyle.RED)
	_shout(player.position, "-1 VIE", UIStyle.RED, 14)


# Plus de vie : game over
func _on_player_died(obstacle):
	_destroy(obstacle)
	# Dernier choc, un peu plus grave
	Sfx.play("crash", 0.0, 0.8)
	effects.explosion(player.global_position)
	# Grosse explosion grave : la voiture du joueur est détruite
	Sfx.play("explosion", 2.0, 0.7)
	hud.flash_screen(UIStyle.RED)
	effects.shake = 22
	var tween = create_tween().set_parallel(true)
	tween.tween_property(player, "rotation", player.rotation + 2.5, 0.8).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(player, "modulate", Color(0.35, 0.35, 0.35), 0.8)
	_end_game(false)


# Texte au-dessus d'un objet + tremblement de l'écran
func _shout(pos: Vector2, text: String, color: Color, shake: float):
	effects.float_text(pos + Vector2(0, -90), text, color)
	effects.shake = shake


# Fait exploser un obstacle
func _destroy(obstacle):
	effects.explosion(obstacle.global_position)
	# Explosion assez douce : elle arrive souvent (turbo, bouclier, collision)
	Sfx.play("explosion", -6.0, 1.0, 0.1)
	obstacle.queue_free()


# ---------- FIN DE PARTIE ----------

# Victoire (ligne d'arrivée passée) ou défaite (plus de vie)
func _end_game(won: bool):
	game_over = true
	world.process_mode = Node.PROCESS_MODE_DISABLED
	hud.playing = false
	var stars = 0
	if won:
		player.alive = false
		var lives_lost = level.lives - player.lives
		stars = 3 if lives_lost == 0 else (2 if lives_lost == 1 else 1)
		bonus_points += 500 * stars
		for i in 6:
			effects.burst(Vector2(randf_range(60, 420), randf_range(150, 500)),
				[UIStyle.YELLOW, UIStyle.GREEN, UIStyle.BLUE, UIStyle.RED].pick_random(), 40, 400.0, 7.0)
		create_tween().tween_property(player, "position:y", -200.0, 1.2).set_trans(Tween.TRANS_QUAD)
		# Petite fanfare quand on passe la ligne d'arrivée
		Sfx.play("victory")
		# Le bruit du moteur baisse doucement puis s'arrête (à tous les niveaux)
		var engine_fade = create_tween()
		engine_fade.tween_property(engine_sound, "volume_db", -40.0, 0.8)
		engine_fade.tween_callback(engine_sound.stop)
	else:
		engine_sound.stop()

	var score = get_score()
	var is_record = GameData.submit_score(score, coins, stars, int(distance), won)
	hud.update_stats(score, GameData.best_score(), coins, player.lives, distance, level.goal, 0.0, 0.0, 0.0)
	await get_tree().create_timer(1.0).timeout
	if won:
		hud.show_victory(score, stars, coins, GameData.best_score(), is_record, GameData.level < GameData.LEVELS.size())
	else:
		# Notes tristes qui descendent, quand l'écran de game over apparaît
		# (une seconde après l'explosion, pour ne pas jouer en même temps)
		Sfx.play("defeat")
		hud.show_game_over(score, int(distance), int(level.goal), coins, GameData.best_score(), is_record)
