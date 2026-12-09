extends Node2D

# Effets visuels : explosions, textes qui montent, tremblement de l'écran,
# pluie et tempête de sable (dessinées dans les nœuds Rain et Sandstorm)

const SAND = Color(0.86, 0.68, 0.4)
const RAIN_DIR = Vector2(-0.18, 1.0)

var burst_scene = preload("res://scenes/effects/burst.tscn")
var floating_text_scene = preload("res://scenes/effects/floating_text.tscn")

@export var camera: Camera2D
var shake = 0.0
var time = 0.0
var drops = []
var splashes = []
var grains = []


# On relie le dessin de la pluie et du sable
func _ready():
	$Rain.draw.connect(_draw_rain)
	$Sandstorm.draw.connect(_draw_sandstorm)


# Tremblement de la caméra et mise à jour de la météo
func _process(delta):
	time += delta
	shake = move_toward(shake, 0.0, 40 * delta)
	if camera:
		camera.offset = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
	if $Rain.visible:
		_update_rain(delta)
	if $Sandstorm.visible:
		_update_sandstorm(delta)


# ---------- EXPLOSIONS ET TEXTES ----------

# Petite explosion de particules de la couleur voulue
func burst(pos: Vector2, color: Color, amount: int, power: float, particle_size: float):
	var particles = burst_scene.instantiate()
	particles.position = pos
	particles.color = color
	particles.amount = amount
	particles.initial_velocity_min = power * 0.4
	particles.initial_velocity_max = power
	particles.scale_amount_min = particle_size * 0.5
	particles.scale_amount_max = particle_size
	add_child(particles)
	particles.emitting = true
	particles.finished.connect(particles.queue_free)


# Grosse explosion (3 couleurs de particules)
func explosion(pos: Vector2):
	burst(pos, Color("ff9f1c"), 40, 380.0, 9.0)
	burst(pos, UIStyle.YELLOW, 20, 250.0, 6.0)
	burst(pos, Color(0.4, 0.4, 0.45), 16, 150.0, 14.0)


# Texte qui monte puis disparaît
func float_text(pos: Vector2, text: String, color: Color):
	var label = floating_text_scene.instantiate()
	label.text = text
	label.add_theme_color_override("font_color", color)
	add_child(label)
	label.position = pos - label.size / 2
	var tween = label.create_tween().set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 70, 0.8) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.5).set_delay(0.3)
	tween.chain().tween_callback(label.queue_free)


# ---------- MÉTÉO ----------

# Démarre la pluie
func start_rain(drop_count: int):
	for i in drop_count:
		drops.append(_new_drop(randf_range(-40, 800)))
	$Rain.show()


# Démarre la tempête de sable
func start_sandstorm(grain_count: int):
	for i in grain_count:
		grains.append({"pos": Vector2(randf_range(-20, 500), randf_range(0, 800)),
			"length": randf_range(6, 20), "speed": randf_range(0.6, 1.4)})
	$Sandstorm.show()


# Nouvelle goutte en haut de l'écran
func _new_drop(y: float) -> Dictionary:
	return {"pos": Vector2(randf_range(-40, 560), y), "length": randf_range(14, 28),
		"speed": randf_range(0.8, 1.2), "land": randf_range(100, 800)}


# Fait tomber les gouttes et crée les éclaboussures
func _update_rain(delta):
	for drop in drops:
		drop.pos += RAIN_DIR * 900.0 * drop.speed * delta
		if drop.pos.y > drop.land:
			splashes.append({"pos": drop.pos, "time": 0.0})
			var fresh = _new_drop(randf_range(-60, -10))
			drop.pos = fresh.pos
			drop.land = fresh.land
	for splash in splashes:
		splash.time += delta
	splashes = splashes.filter(func(s): return s.time < 0.25)
	$Rain.queue_redraw()


# Fait bouger les grains de sable
func _update_sandstorm(delta):
	for grain in grains:
		grain.pos += Vector2(-1.0, 0.25) * 700.0 * grain.speed * delta
		if grain.pos.x < -30 or grain.pos.y > 820:
			grain.pos = Vector2(randf_range(490, 540), randf_range(0, 800))
	$Sandstorm.queue_redraw()


# Dessin des gouttes
func _draw_rain():
	for drop in drops:
		$Rain.draw_line(drop.pos, drop.pos + RAIN_DIR * drop.length, Color(0.75, 0.85, 1.0, 0.45), 2)
	for splash in splashes:
		var t = splash.time / 0.25
		$Rain.draw_arc(splash.pos, 3 + t * 8, 0, TAU, 12, Color(0.8, 0.9, 1.0, 0.5 * (1.0 - t)), 1.5)


# Le voile de sable s'épaissit par rafales (environ toutes les 9 secondes)
func _draw_sandstorm():
	var haze = 0.12 + 0.28 * pow(max(0.0, sin(time * 0.7)), 3)
	$Sandstorm.draw_rect(Rect2(0, 0, 480, 800), Color(SAND, haze))
	for grain in grains:
		$Sandstorm.draw_line(grain.pos, grain.pos + Vector2(grain.length, -grain.length * 0.25), Color(SAND, 0.6), 2)
