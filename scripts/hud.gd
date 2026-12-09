extends CanvasLayer

# Interface pendant la partie : barre du haut, messages, barre du boss,
# menu pause et écran de fin (les nœuds sont dans hud.tscn, pause_menu.tscn et end_screen.tscn)

signal restart_requested
signal menu_requested
signal next_requested

var playing = true
var level_text = ""
var max_lives = 3
var lives = 3
var stars = 0
var shield_time = 0.0
var magnet_time = 0.0
var turbo_time = 0.0
var time = 0.0
var message_tween: Tween
var combo_tween: Tween

@onready var pause_menu = %PauseMenu
@onready var end_screen = %EndScreen


# On relie les boutons et les dessins
func _ready():
	pause_menu.hide()
	end_screen.hide()
	pause_menu.get_node("%ResumeButton").pressed.connect(toggle_pause)
	pause_menu.get_node("%MenuButton").pressed.connect(_leave.bind(menu_requested))
	end_screen.get_node("%NextButton").pressed.connect(_leave.bind(next_requested))
	end_screen.get_node("%RestartButton").pressed.connect(_leave.bind(restart_requested))
	end_screen.get_node("%MenuButton").pressed.connect(_leave.bind(menu_requested))
	UIStyle.animate_buttons(self)

	# Petits dessins faits par ce script dans les nœuds de la scène
	%Hearts.draw.connect(_draw_hearts)
	$TopBar/CoinIcon.draw.connect(func(): UIStyle.draw_coin($TopBar/CoinIcon, Vector2(15, 15), 13))
	%Powerups.draw.connect(_draw_powerups)
	end_screen.get_node("%Stars").draw.connect(_draw_stars)

	var tween = create_tween()
	tween.tween_interval(5.0)
	tween.tween_property(%HintLabel, "modulate:a", 0.0, 1.0)


# Clignotement du record et de l'alerte
func _process(delta):
	time += delta
	var record_label = end_screen.get_node("%RecordLabel")
	if record_label.visible:
		record_label.modulate.a = 0.6 + 0.4 * sin(time * 8.0)
	if %WarningLabel.visible:
		%WarningLabel.modulate.a = 0.5 + 0.5 * sin(time * 12.0)


# ---------- PENDANT LA PARTIE ----------

# Appelée par main.gd à chaque image
func update_stats(score, best, coins, new_lives, distance, goal, shield, magnet, slip, turbo := 0.0):
	%ScoreLabel.text = str(score)
	%BestLabel.text = "RECORD %d" % max(best, score)
	%CoinsLabel.text = str(coins)
	%ProgressFill.size.x = %ProgressBack.size.x * clamp(distance / goal, 0.0, 1.0)
	%LevelLabel.text = "%s   ·   %d / %d m" % [level_text, min(distance, goal), goal]
	%WarningLabel.visible = slip > 0
	if new_lives != lives:
		lives = new_lives
		%Hearts.queue_redraw()
	shield_time = shield
	magnet_time = magnet
	turbo_time = turbo
	%Powerups.queue_redraw()


# Nombre de cœurs (2 ou 3 selon le niveau)
func set_max_lives(value: int):
	max_lives = value
	lives = value
	%Hearts.queue_redraw()


# Nom du niveau en haut + couleur de la barre
func set_level(number: int, level_name: String, zone_name: String, color: Color):
	level_text = "NIVEAU %d  ·  %s  ·  %s" % [number, level_name, zone_name.to_upper()]
	%LevelLabel.text = level_text
	%ProgressFill.self_modulate = color


# Compte à rebours 3, 2, 1, GO
func play_countdown():
	for text in ["3", "2", "1", "GO !"]:
		%CountdownLabel.text = text
		%CountdownLabel.add_theme_color_override("font_color", UIStyle.GREEN if text == "GO !" else Color.WHITE)
		%CountdownLabel.show()
		%CountdownLabel.scale = Vector2(1.6, 1.6)
		%CountdownLabel.modulate.a = 1.0
		var tween = create_tween()
		tween.tween_property(%CountdownLabel, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK)
		tween.tween_property(%CountdownLabel, "modulate:a", 0.0, 0.5)
		await get_tree().create_timer(0.8, false).timeout
	%CountdownLabel.hide()


# Gros message au milieu de l'écran
func show_message(text: String):
	%MessageLabel.text = text
	%MessageLabel.show()
	%MessageLabel.scale = Vector2(0.4, 0.4)
	%MessageLabel.modulate.a = 1.0
	if message_tween:
		message_tween.kill()
	message_tween = create_tween()
	message_tween.tween_property(%MessageLabel, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK)
	message_tween.tween_interval(1.6)
	message_tween.tween_property(%MessageLabel, "modulate:a", 0.0, 0.4)
	message_tween.tween_callback(%MessageLabel.hide)


# Affiche le combo
func show_combo(combo: int):
	%ComboLabel.text = "COMBO x%d !" % combo
	%ComboLabel.modulate.a = 1.0
	%ComboLabel.scale = Vector2(1.5, 1.5)
	if combo_tween:
		combo_tween.kill()
	combo_tween = create_tween()
	combo_tween.tween_property(%ComboLabel, "scale", Vector2.ONE, 0.2)
	combo_tween.tween_interval(0.6)
	combo_tween.tween_property(%ComboLabel, "modulate:a", 0.0, 0.3)


# Flash de couleur quand on se fait toucher
func flash_screen(color: Color):
	%Flash.color = Color(color, 0.45)
	create_tween().tween_property(%Flash, "color:a", 0.0, 0.4)


# Affiche la barre de vie du boss
func show_boss(boss_name: String):
	%BossName.text = boss_name
	%BossFill.size.x = %BossBack.size.x
	%BossBar.show()


# La barre descend quand le boss est touché
func set_boss_health(health: int, max_health: int):
	create_tween().tween_property(%BossFill, "size:x", %BossBack.size.x * health / float(max_health), 0.25)


# Cache la barre du boss
func hide_boss():
	%BossBar.hide()


# ---------- ÉCRAN DE FIN ----------

func show_game_over(score: int, distance: int, goal: int, coins: int, best: int, is_record: bool):
	_end_title("GAME OVER", UIStyle.RED, 0, false)
	end_screen.get_node("%StatsLabel").text = "Niveau %d (%s)\nTu as fait %d m sur %d m\nPièces : %d  ·  Record : %d" % [
		GameData.level, GameData.settings().name, distance, goal, coins, best]
	_open_end_screen(score, is_record)


# Écran de victoire
func show_victory(score: int, new_stars: int, coins: int, best: int, is_record: bool, has_next: bool):
	_end_title("NIVEAU RÉUSSI !", UIStyle.GREEN, new_stars, has_next)
	var hint = "Aucune vie perdue, parfait !" if new_stars == 3 else "Perds moins de vies pour 3 étoiles"
	end_screen.get_node("%StatsLabel").text = "Niveau %d (%s)\n%s\nPièces : %d  ·  Record : %d" % [
		GameData.level, GameData.settings().name, hint, coins, best]
	_open_end_screen(score, is_record)


# Titre, étoiles et bouton suivant de l'écran de fin
func _end_title(text: String, color: Color, new_stars: int, has_next: bool):
	playing = false
	stars = new_stars
	end_screen.get_node("%TitleLabel").text = text
	end_screen.get_node("%TitleLabel").add_theme_color_override("font_color", color)
	end_screen.get_node("%Stars").visible = new_stars > 0
	end_screen.get_node("%Stars").queue_redraw()
	end_screen.get_node("%NextButton").visible = has_next


# L'écran apparaît en fondu et le score défile de 0 au score final
func _open_end_screen(score: int, is_record: bool):
	end_screen.get_node("%RecordLabel").visible = is_record
	end_screen.modulate.a = 0.0
	end_screen.show()
	var tween = create_tween()
	tween.tween_property(end_screen, "modulate:a", 1.0, 0.3)
	tween.tween_method(func(v): end_screen.get_node("%ScoreLabel").text = str(int(v)), 0.0, float(score), 1.0)
	var next = end_screen.get_node("%NextButton")
	(next if next.visible else end_screen.get_node("%RestartButton")).grab_focus()


# ---------- PAUSE ET BOUTONS ----------

func _unhandled_input(event):
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if playing and (event.keycode == KEY_P or event.keycode == KEY_ESCAPE):
		toggle_pause()
		get_viewport().set_input_as_handled()
	elif end_screen.visible and event.keycode == KEY_ESCAPE:
		_leave(menu_requested)


# Met en pause ou relance le jeu
func toggle_pause():
	if not playing:
		return
	get_tree().paused = not get_tree().paused
	pause_menu.visible = get_tree().paused
	if pause_menu.visible:
		pause_menu.get_node("%ResumeButton").grab_focus()


# Quitte la partie (rejouer, niveau suivant ou menu) : on enlève d'abord la pause
func _leave(request: Signal):
	get_tree().paused = false
	request.emit()


# ---------- PETITS DESSINS ----------

func _draw_hearts():
	for i in max_lives:
		var color = UIStyle.RED if i < lives else Color(1, 1, 1, 0.15)
		UIStyle.draw_heart(%Hearts, Vector2(18 + i * 36, 21), 30, color)


# Dessin des 3 étoiles
func _draw_stars():
	var node = end_screen.get_node("%Stars")
	for i in 3:
		var color = UIStyle.YELLOW if i < stars else Color(1, 1, 1, 0.15)
		UIStyle.draw_star(node, Vector2(node.size.x / 2 + (i - 1) * 62, node.size.y / 2), 26, color)


# Dessin des bonus actifs
func _draw_powerups():
	var y = 0.0
	for bonus in [[shield_time, "BOUCLIER", UIStyle.BLUE], [magnet_time, "AIMANT", UIStyle.RED],
			[turbo_time, "TURBO", UIStyle.ORANGE]]:
		if bonus[0] > 0:
			%Powerups.draw_style_box(UIStyle.make_box(Color(bonus[2], 0.9), 18), Rect2(0, y, 170, 36))
			%Powerups.draw_string(UIStyle.font(), Vector2(14, y + 26), "%s  %d" % [bonus[1], ceil(bonus[0])],
				HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UIStyle.DARK)
			y += 44
