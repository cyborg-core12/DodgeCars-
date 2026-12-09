extends Node

# Données partagées entre les scènes (autoload) + sauvegarde

const SAVE_PATH = "user://sauvegarde.cfg"

# Réglages des 3 niveaux
const LEVELS = [
	{
		"name": "FACILE",
		"description": "La campagne · 1200 m · boss : le Tracteur Fou",
		"color": Color("06d6a0"),
		"zone": 0,
		"goal": 1200.0,
		"start_speed": 260.0,
		"max_speed": 420.0,
		"spawn_start": 1.7,
		"spawn_min": 1.1,
		"lives": 3,
		"lane_changers": false,
		"double_cars": 2.0,
		"oil": false,
		"motos": true,
		"rain": 0,
		"boss": {"name": "LE TRACTEUR FOU", "look": "tractor", "projectile": "hay", "health": 3, "attack_delay": 1.6},
		"bonus_chance": 1.5,
		"score_multiplier": 1,
	},
	{
		"name": "NORMAL",
		"description": "La ville sous la pluie · 2000 m · huile et clignotants",
		"color": Color("ff6b35"),
		"zone": 1,
		"goal": 2000.0,
		"start_speed": 380.0,
		"max_speed": 650.0,
		"spawn_start": 1.15,
		"spawn_min": 0.7,
		"lives": 3,
		"lane_changers": true,
		"double_cars": 0.2,
		"oil": true,
		"motos": true,
		"rain": 100,
		"bonus_chance": 1.0,
		"score_multiplier": 2,
	},
	{
		"name": "DIFFICILE",
		"description": "Nuit d'orage · 3000 m · 2 vies, très rapide",
		"color": Color("ef476f"),
		"zone": 3,
		"goal": 3000.0,
		"start_speed": 560.0,
		"max_speed": 950.0,
		"spawn_start": 0.8,
		"spawn_min": 0.45,
		"lives": 2,
		"lane_changers": true,
		"double_cars": 0.0,
		"oil": true,
		"motos": true,
		"rain": 180,
		"bonus_chance": 0.5,
		"score_multiplier": 3,
	},
	{
		"name": "EXPERT",
		"description": "Le désert · tempête · boss : le Camion de Chantier",
		"color": Color("e9c46a"),
		"zone": 2,
		"goal": 2500.0,
		"start_speed": 500.0,
		"max_speed": 820.0,
		"spawn_start": 0.9,
		"spawn_min": 0.55,
		"lives": 3,
		"lane_changers": true,
		"double_cars": 0.0,
		"oil": true,
		"motos": true,
		"rain": 0,
		"sandstorm": 90,
		"unlock_after": 3,   # verrouillé tant que le niveau 3 n'est pas terminé
		"boss": {"name": "LE CAMION DE CHANTIER", "look": "truck", "projectile": "cone", "health": 4, "attack_delay": 1.2},
		"bonus_chance": 0.8,
		"score_multiplier": 4,
	},
]

# Voitures du garage
const CARS = [
	{
		"name": "LA ROUGE",
		"tagline": "La voiture de départ. Équilibrée, idéale pour apprendre.",
		"texture": "res://assets/car_red_1.png",
		"color": Color("ef476f"),
		"handling": 12.0,
		"shield": 0.0,
	},
	{
		"name": "LE ROVER",
		"tagline": "Large et lent à tourner, mais blindé : bouclier de 10 s au départ.",
		"texture": "res://assets/car_rover.png",
		"color": Color("e9c46a"),
		"handling": 9.0,
		"shield": 10.0,
	},
	{
		"name": "F1 ARGENT",
		"tagline": "Fine et nerveuse. Se faufile partout.",
		"texture": "res://assets/car_f1_silver.png",
		"color": Color("ced4da"),
		"handling": 16.0,
		"shield": 0.0,
	},
	{
		"name": "F1 BLEUE",
		"tagline": "La plus maniable du garage. Pour les pilotes rapides !",
		"texture": "res://assets/car_f1_blue.png",
		"color": Color("4cc9f0"),
		"handling": 19.0,
		"shield": 0.0,
	},
	{
		"name": "LA PANTHÈRE",
		"tagline": "Sportive noire, rapide et compacte.",
		"texture": "res://assets/car_black_sport.png",
		"color": Color("b388ff"),
		"handling": 15.0,
		"shield": 0.0,
	},
]

# Choix du joueur (voiture et niveau)
var car = 0
var level = 1
var best_scores = []
var best_stars = []
var total_coins = 0


# Prépare les tableaux de records puis charge la sauvegarde
func _ready():
	best_scores.resize(LEVELS.size())
	best_scores.fill(0)
	best_stars.resize(LEVELS.size())
	best_stars.fill(0)
	load_data()


# Réglages du niveau choisi
func settings() -> Dictionary:
	return LEVELS[level - 1]


# Réglages de la voiture choisie
func car_settings() -> Dictionary:
	return CARS[car]


# Vrai si le niveau est encore verrouillé (le niveau d'avant n'a pas d'étoile)
func is_locked(number: int) -> bool:
	var settings = LEVELS[number - 1]
	return settings.has("unlock_after") and best_stars[settings.unlock_after - 1] == 0


# Record du niveau choisi
func best_score() -> int:
	return best_scores[level - 1]


# Lit le fichier de sauvegarde
func load_data():
	var config = ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		for i in LEVELS.size():
			best_scores[i] = config.get_value("records", "niveau_%d" % (i + 1), 0)
			best_stars[i] = config.get_value("etoiles", "niveau_%d" % (i + 1), 0)
		total_coins = config.get_value("joueur", "pieces", 0)
		car = clamp(config.get_value("joueur", "voiture", 0), 0, CARS.size() - 1)


# Écrit le fichier de sauvegarde
func save_data():
	var config = ConfigFile.new()
	for i in LEVELS.size():
		config.set_value("records", "niveau_%d" % (i + 1), best_scores[i])
		config.set_value("etoiles", "niveau_%d" % (i + 1), best_stars[i])
	config.set_value("joueur", "pieces", total_coins)
	config.set_value("joueur", "voiture", car)
	config.save(SAVE_PATH)


# Enregistre la partie, renvoie true si c'est un nouveau record
func submit_score(score: int, coins: int, stars: int) -> bool:
	total_coins += coins
	var i = level - 1
	best_stars[i] = max(best_stars[i], stars)
	var is_record = score > best_scores[i]
	if is_record:
		best_scores[i] = score
	save_data()
	return is_record
