class_name UIStyle
extends RefCounted

# Couleurs du jeu et petites fonctions de dessin

const YELLOW = Color("ffd23f")
const ORANGE = Color("ff6b35")
const RED = Color("ef476f")
const BLUE = Color("4cc9f0")
const PURPLE = Color("b388ff")
const GREEN = Color("06d6a0")
const DARK = Color("14182b")
const GREY = Color("3d4566")
const PANEL = Color(0.08, 0.09, 0.17, 0.88)

const THEME = preload("res://theme/game_theme.tres")


# Police du thème
static func font() -> Font:
	return THEME.default_font


# Tous les boutons d'une scène grossissent un peu au survol ou quand on les choisit au clavier
static func animate_buttons(root: Node) -> void:
	for button in root.find_children("*", "Button", true, false):
		button.resized.connect(func(): button.pivot_offset = button.size / 2)
		for event in [[button.mouse_entered, 1.06], [button.mouse_exited, 1.0],
				[button.focus_entered, 1.06], [button.focus_exited, 1.0]]:
			var target = event[1]
			event[0].connect(func():
				button.create_tween().tween_property(button, "scale", Vector2.ONE * target, 0.12) \
					.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))


# Rectangle arrondi pour dessiner des barres
static func make_box(color: Color, radius := 14) -> StyleBoxFlat:
	var box = StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	return box


# Dessin d'un cœur
static func draw_heart(canvas: CanvasItem, center: Vector2, heart_size: float, color: Color) -> void:
	var r = heart_size * 0.3
	canvas.draw_circle(center + Vector2(-r, -r * 0.3), r, color)
	canvas.draw_circle(center + Vector2(r, -r * 0.3), r, color)
	canvas.draw_colored_polygon(PackedVector2Array([
		center + Vector2(-2 * r, 0),
		center + Vector2(2 * r, 0),
		center + Vector2(0, heart_size * 0.55),
	]), color)


# Dessin d'une pièce
static func draw_coin(canvas: CanvasItem, center: Vector2, radius: float) -> void:
	canvas.draw_circle(center, radius, Color("c98a0b"))
	canvas.draw_circle(center, radius * 0.75, YELLOW)
	canvas.draw_circle(center + Vector2(-radius, -radius) * 0.25, radius * 0.22, Color(1, 1, 1, 0.7))


# Étoile à 5 branches
static func draw_star(canvas: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	var points = PackedVector2Array()
	for i in 10:
		var r = radius if i % 2 == 0 else radius * 0.45
		var angle = -PI / 2 + i * PI / 5
		points.append(center + Vector2(cos(angle), sin(angle)) * r)
	canvas.draw_colored_polygon(points, color)
