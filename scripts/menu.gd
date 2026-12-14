extends Control

# Menu principal, choix du niveau et garage
# (les nœuds sont dans menu.tscn, level_select.tscn et garage.tscn)

const CAR_CENTER = Vector2(240, 270)   # voiture dans la vitrine du garage
const SHOW_HEIGHT = 250.0
const GAME_HEIGHT = 135.0
const THUMB_WIDTH = 80.0
const THUMB_GAP = 8.0
const STAT_NAMES = ["MANIABILITÉ", "FINESSE", "PROTECTION"]

var time = 0.0
var textures = []
var garage_index = 0
var stat_values = [0.0, 0.0, 0.0]
var stat_targets = [0.0, 0.0, 0.0]

@onready var levels = %LevelSelect
@onready var garage = %Garage


# On relie les boutons du menu, du choix de niveau et du garage
func _ready():
	get_tree().paused = false
	for settings in GameData.CARS:
		textures.append(load(settings.texture))
	levels.hide()
	garage.hide()
	UIStyle.animate_buttons(self)

	%PlayButton.pressed.connect(_open_levels)
	%GarageButton.pressed.connect(_open_garage)
	%QuitButton.pressed.connect(get_tree().quit)
	for i in GameData.LEVELS.size():
		_level_node("Button", i).pressed.connect(_start_level.bind(i + 1))
	levels.get_node("%BackButton").pressed.connect(_back_to_menu)
	_garage_node("LeftArrow").pressed.connect(_change_car.bind(-1))
	_garage_node("RightArrow").pressed.connect(_change_car.bind(1))
	_garage_node("ChooseButton").pressed.connect(_choose_car)
	_garage_node("BackButton").pressed.connect(_back_to_menu)
	_garage_node("Thumbs").gui_input.connect(_on_thumbs_input)

	# Dessins faits par ce script dans les nœuds des scènes
	%MenuCar.draw.connect(_draw_menu_car_shadow)
	_garage_node("Turntable").draw.connect(_draw_turntable)
	_garage_node("Stats").draw.connect(_draw_stats)
	_garage_node("Thumbs").draw.connect(_draw_thumbs)

	%RecordLabel.text = "RECORD : %d" % GameData.best_scores.max()
	_update_coins_label()
	_show_menu_car()
	%PlayButton.grab_focus()
	# Musique du menu (elle continue dans le garage et le choix du niveau)
	Sfx.play_music("menu")


# On quitte le menu (ex. une partie commence) : on arrête la musique
func _exit_tree():
	Sfx.stop_music()


# Animation du titre, de la voiture et du garage
func _process(delta):
	time += delta
	%Title.position.y = 60 + sin(time * 2.0) * 6
	%Title.rotation = -0.05 + sin(time * 1.3) * 0.02
	%MenuCar.position.x = 240 + sin(time * 0.9) * 110
	%MenuCar.rotation = cos(time * 0.9) * 0.54
	if garage.visible:
		var car = _garage_node("CarSprite")
		car.position.y = CAR_CENTER.y + sin(time * 2.0) * 4
		car.rotation = sin(time * 1.2) * 0.04
		for i in 3:
			stat_values[i] = lerp(stat_values[i], stat_targets[i], 8 * delta)
		_garage_node("Turntable").queue_redraw()
		_garage_node("Stats").queue_redraw()


# Flèches et Échap dans le garage et le choix du niveau
func _unhandled_input(event):
	if garage.visible:
		if event.is_action_pressed("ui_left"):
			_change_car(-1)
		elif event.is_action_pressed("ui_right"):
			_change_car(1)
	if (garage.visible or levels.visible) and event.is_action_pressed("ui_cancel"):
		_back_to_menu()


# Raccourci pour trouver un nœud du choix de niveau
func _level_node(part: String, i: int) -> Node:
	return levels.get_node("%%Level%d%s" % [i + 1, part])


# Raccourci pour trouver un nœud du garage
func _garage_node(node_name: String) -> Node:
	return garage.get_node("%" + node_name)


# ---------- NAVIGATION ----------

func _set_main_visible(value: bool):
	for node in [%Box, %Title, %Subtitle, %RecordPanel, %MenuCar, %HintLabel]:
		node.visible = value


# Ouvre le choix du niveau avec les records à jour
func _open_levels():
	_set_main_visible(false)
	%Title.show()
	for i in GameData.LEVELS.size():
		var settings = GameData.LEVELS[i]
		var button = _level_node("Button", i)
		# Niveau verrouillé : bouton grisé et on explique comment le débloquer
		button.disabled = GameData.is_locked(i + 1)
		if button.disabled:
			button.text = "NIVEAU %d  ·  VERROUILLÉ" % (i + 1)
			_level_node("Info", i).text = "%s\nTermine le niveau %d pour le débloquer" % [
				settings.description, settings.unlock_after]
			continue
		button.text = "NIVEAU %d  ·  %s" % [i + 1, settings.name]
		var stars = GameData.best_stars[i]
		var done = "Étoiles : %d/3" % stars if stars > 0 else "Pas encore terminé"
		_level_node("Info", i).text = "%s\n%s  ·  Record : %d" % [settings.description, done, GameData.best_scores[i]]
	levels.show()
	var focus_level = 1 if GameData.is_locked(GameData.level) else GameData.level
	_level_node("Button", focus_level - 1).grab_focus()


# Ouvre le garage sur la voiture équipée
func _open_garage():
	_set_main_visible(false)
	garage_index = GameData.car
	garage.show()
	_refresh_garage(0)
	_garage_node("ChooseButton").grab_focus()


# Retour au menu principal
func _back_to_menu():
	var from_garage = garage.visible
	levels.hide()
	garage.hide()
	_set_main_visible(true)
	_show_menu_car()
	# Les pièces ont pu changer (achat d'une voiture au garage)
	_update_coins_label()
	(%GarageButton if from_garage else %PlayButton).grab_focus()


# Lance le niveau
func _start_level(number: int):
	if GameData.is_locked(number):
		return
	GameData.level = number
	get_tree().change_scene_to_file("res://scenes/main.tscn")


# Pièces du joueur dans le menu. On écrit "PIÈCES" et plus "PIÈCES GAGNÉES"
# car on peut maintenant les dépenser au garage.
func _update_coins_label():
	%CoinsLabel.text = "PIÈCES : %d" % GameData.total_coins


# Met la voiture choisie dans le menu
func _show_menu_car():
	var texture = load(GameData.car_settings().texture)
	$MenuCar/Sprite2D.texture = texture
	$MenuCar/Sprite2D.scale = Vector2.ONE * GAME_HEIGHT / texture.get_height()
	%MenuCar.queue_redraw()


# ---------- GARAGE ----------

func _change_car(dir: int):
	garage_index = wrapi(garage_index + dir, 0, GameData.CARS.size())
	_refresh_garage(dir)


# Équipe la voiture et sauvegarde (ou l'achète si elle est verrouillée)
func _choose_car():
	if GameData.is_car_owned(garage_index):
		GameData.car = garage_index
		GameData.save_data()
	elif GameData.buy_car(garage_index):
		# Achat réussi : les pièces sont retirées et la voiture est équipée
		Sfx.play("powerup")
	else:
		# Pas assez de pièces : on ne fait rien
		return
	_refresh_garage(0)
	var car = _garage_node("CarSprite")
	var normal_scale = car.scale
	car.scale = normal_scale * 1.15
	create_tween().tween_property(car, "scale", normal_scale, 0.25).set_trans(Tween.TRANS_BACK)


# Clic sur une miniature du garage
func _on_thumbs_input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var clicked = int(event.position.x / (THUMB_WIDTH + THUMB_GAP))
		if clicked >= 0 and clicked < textures.size() and clicked != garage_index:
			var dir = 1 if clicked > garage_index else -1
			garage_index = clicked
			_refresh_garage(dir)


# Met à jour la vitrine. dir = sens de l'animation (-1, 1 ou 0 = pas d'animation)
func _refresh_garage(dir: int):
	var settings = GameData.CARS[garage_index]
	var texture = textures[garage_index]
	var car = _garage_node("CarSprite")
	car.texture = texture
	car.scale = Vector2.ONE * SHOW_HEIGHT / texture.get_height()
	_garage_node("NameLabel").text = settings.name
	_garage_node("NameLabel").add_theme_color_override("font_color", settings.color)
	_garage_node("TaglineLabel").text = settings.tagline

	var game_width = texture.get_width() * GAME_HEIGHT / texture.get_height()
	stat_targets = [
		clamp((settings.handling - 8.0) / 12.0, 0.05, 1.0),
		clamp(1.0 - (game_width - 50.0) / 40.0, 0.05, 1.0),
		clamp(settings.shield / 10.0, 0.0, 1.0),
	]
	# Pièces du joueur, affichées sous le titre du garage
	garage.get_node("SubtitleLabel").text = "Choisis ta voiture  ·  Tes pièces : %d" % GameData.total_coins

	var choose = _garage_node("ChooseButton")
	var owned = GameData.is_car_owned(garage_index)
	# Voiture verrouillée : elle est assombrie dans la vitrine
	car.modulate = Color.WHITE if owned else Color(0.25, 0.25, 0.32)
	if owned:
		var equipped = garage_index == GameData.car
		choose.disabled = false
		choose.text = "ÉQUIPÉE" if equipped else "CHOISIR"
		choose.theme_type_variation = &"GreenButton" if equipped else &"OrangeButton"
	elif GameData.total_coins >= settings.price:
		# Pas encore achetée mais assez de pièces : on peut l'acheter
		choose.disabled = false
		choose.text = "ACHETER · %d PIÈCES" % settings.price
		choose.theme_type_variation = &"OrangeButton"
	else:
		# Pas assez de pièces : bouton grisé avec ce qu'il manque
		choose.disabled = true
		choose.text = "IL MANQUE %d PIÈCES" % (settings.price - GameData.total_coins)
		choose.theme_type_variation = &"GreyButton"
	_garage_node("Thumbs").queue_redraw()

	if dir != 0:
		car.position.x = CAR_CENTER.x + dir * 320
		create_tween().tween_property(car, "position:x", CAR_CENTER.x, 0.35) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ---------- DESSINS ----------

func _draw_menu_car_shadow():
	var sprite = $MenuCar/Sprite2D
	if sprite.texture:
		var car_size = sprite.texture.get_size() * sprite.scale
		%MenuCar.draw_rect(Rect2(-car_size / 2 + Vector2(6, 8), car_size), Color(0, 0, 0, 0.3))


# Plateau tournant et projecteur sous la voiture du garage
func _draw_turntable():
	var node = _garage_node("Turntable")
	var color = GameData.CARS[garage_index].color
	node.draw_colored_polygon(PackedVector2Array([
		Vector2(-40, -174), Vector2(40, -174), Vector2(180, 150), Vector2(-180, 150),
	]), Color(1, 1, 1, 0.04))
	node.draw_circle(Vector2.ZERO, 175, Color(color, 0.10))
	node.draw_circle(Vector2.ZERO, 158, Color(color, 0.12))
	node.draw_circle(Vector2.ZERO, 145, Color(0.1, 0.11, 0.18, 0.95))
	node.draw_arc(Vector2.ZERO, 145, 0, TAU, 64, Color(color, 0.9), 3)
	node.draw_arc(Vector2.ZERO, 118, 0, TAU, 64, Color(1, 1, 1, 0.08), 2)
	for i in 24:
		var angle = time * 0.6 + i * TAU / 24.0
		node.draw_arc(Vector2.ZERO, 132, angle, angle + 0.12, 4, Color(color, 0.7), 4)


# Barres de stats de la voiture
func _draw_stats():
	var node = _garage_node("Stats")
	var color = GameData.CARS[garage_index].color
	for i in 3:
		var y = i * 30.0
		node.draw_string(UIStyle.font(), Vector2(0, y + 19), STAT_NAMES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
		var bar = Rect2(140, y + 6, 240, 14)
		node.draw_style_box(UIStyle.make_box(Color(1, 1, 1, 0.1), 7), bar)
		if stat_values[i] > 0.02:
			node.draw_style_box(UIStyle.make_box(color, 7), Rect2(bar.position, Vector2(bar.size.x * stat_values[i], bar.size.y)))


# Miniatures des voitures
func _draw_thumbs():
	var node = _garage_node("Thumbs")
	for i in textures.size():
		var slot = Rect2(i * (THUMB_WIDTH + THUMB_GAP), 0, THUMB_WIDTH, node.size.y)
		var box = UIStyle.make_box(Color(1, 1, 1, 0.12) if i == garage_index else Color(0, 0, 0, 0.35), 12)
		if i == garage_index:
			box.border_color = GameData.CARS[i].color
			box.set_border_width_all(3)
		node.draw_style_box(box, slot)
		var car_size = textures[i].get_size() * (52.0 / textures[i].get_height())
		node.draw_set_transform(slot.get_center(), PI / 2, Vector2.ONE)
		node.draw_texture_rect(textures[i], Rect2(-car_size / 2, car_size), false)
		node.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		if i == GameData.car:
			node.draw_circle(slot.position + Vector2(THUMB_WIDTH - 10, 10), 6, UIStyle.GREEN)
		# Voiture pas encore achetée : miniature assombrie, cadenas et prix
		if not GameData.is_car_owned(i):
			node.draw_style_box(UIStyle.make_box(Color(0, 0, 0, 0.55), 12), slot)
			_draw_lock(node, slot.get_center() + Vector2(0, -8))
			var price_pos = slot.position + Vector2(THUMB_WIDTH / 2, slot.size.y - 9)
			UIStyle.draw_coin(node, price_pos + Vector2(-14, -5), 6)
			node.draw_string(UIStyle.font(), price_pos + Vector2(-6, 0), str(GameData.CARS[i].price),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UIStyle.YELLOW)


# Petit cadenas dessiné (anse + corps + trou de serrure)
func _draw_lock(node: CanvasItem, center: Vector2):
	node.draw_arc(center + Vector2(0, -4), 7, PI, TAU, 12, Color.WHITE, 3)
	node.draw_rect(Rect2(center + Vector2(-10, -4), Vector2(20, 15)), Color.WHITE)
	node.draw_circle(center + Vector2(0, 3), 2.5, UIStyle.DARK)
