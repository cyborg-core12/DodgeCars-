extends Node

# Données partagées entre les scènes (autoload) + sauvegarde

const SAVE_FILE = "sauvegarde.json"
# Nombre maximum de parties gardées dans l'historique
const MAX_RESULTS = 100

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
		"unlock_after": 1,   # verrouillé tant que le niveau 1 n'est pas gagné
		"bonus_chance": 1.0,
		"score_multiplier": 2,
	},
	{
		"name": "DIFFICILE",
		"description": "Nuit d'orage · 3000 m · 4 vies, très rapide",
		"color": Color("ef476f"),
		"zone": 3,
		"goal": 3000.0,
		"start_speed": 560.0,
		"max_speed": 950.0,
		"spawn_start": 0.8,
		"spawn_min": 0.45,
		"lives": 4,   # 2 vies de plus qu'avant : le niveau était trop difficile
		"lane_changers": true,
		"double_cars": 0.0,
		"oil": true,
		"motos": true,
		"rain": 180,
		"cones": false,      # pas de cônes : le niveau était trop difficile avec
		"unlock_after": 2,   # verrouillé tant que le niveau 2 n'est pas gagné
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
# price = nombre de pièces pour acheter la voiture dans le garage
const CARS = [
	{
		"name": "LA ROUGE",
		"tagline": "La voiture de départ. Équilibrée, idéale pour apprendre.",
		"texture": "res://assets/car_red_1.png",
		"color": Color("ef476f"),
		"handling": 12.0,
		"shield": 0.0,
		"price": 0,   # gratuite : voiture de départ, toujours débloquée
	},
	{
		"name": "LE ROVER",
		"tagline": "Large et lent à tourner, mais blindé : bouclier de 10 s au départ.",
		"texture": "res://assets/car_rover.png",
		"color": Color("e9c46a"),
		"handling": 9.0,
		"shield": 10.0,
		"price": 100,
	},
	{
		"name": "F1 ARGENT",
		"tagline": "Fine et nerveuse. Se faufile partout.",
		"texture": "res://assets/car_f1_silver.png",
		"color": Color("ced4da"),
		"handling": 16.0,
		"shield": 0.0,
		"price": 60,
	},
	{
		"name": "F1 BLEUE",
		"tagline": "La plus maniable du garage. Pour les pilotes rapides !",
		"texture": "res://assets/car_f1_blue.png",
		"color": Color("4cc9f0"),
		"handling": 19.0,
		"shield": 0.0,
		"price": 150,
	},
	{
		"name": "LA PANTHÈRE",
		"tagline": "Sportive noire, rapide et compacte.",
		"texture": "res://assets/car_black_sport.png",
		"color": Color("b388ff"),
		"handling": 15.0,
		"shield": 0.0,
		"price": 30,
	},
]

# Choix du joueur (voiture et niveau)
var car = 0
var level = 1
var best_scores = []
var best_stars = []
var total_coins = 0
# Historique des parties jouées (résultats des joueurs)
var results = []
# Numéros des voitures achetées dans le garage (0 = LA ROUGE, toujours débloquée)
var owned_cars = [0]


# Prépare les tableaux de records puis charge la sauvegarde
func _ready():
	best_scores.resize(LEVELS.size())
	best_scores.fill(0)
	best_stars.resize(LEVELS.size())
	best_stars.fill(0)
	load_data()
	# Crée le fichier dès le lancement s'il n'existe pas encore
	if not FileAccess.file_exists(save_path()):
		save_data()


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


# Vrai si le joueur possède cette voiture (achetée ou gratuite)
func is_car_owned(index: int) -> bool:
	return CARS[index].price == 0 or owned_cars.has(index)


# Achète une voiture avec les pièces du joueur, puis l'équipe.
# Renvoie true si l'achat a réussi (assez de pièces et pas déjà achetée).
func buy_car(index: int) -> bool:
	var price = CARS[index].price
	if is_car_owned(index) or total_coins < price:
		return false
	total_coins -= price
	owned_cars.append(index)
	car = index
	save_data()
	return true


# Record du niveau choisi
func best_score() -> int:
	return best_scores[level - 1]


# Chemin du fichier de sauvegarde : dans le dossier du jeu
# - dans l'éditeur Godot : le dossier du projet (à côté de project.godot)
# - jeu exporté : le dossier où se trouve le .exe
func save_path() -> String:
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://").path_join(SAVE_FILE)
	return OS.get_executable_path().get_base_dir().path_join(SAVE_FILE)


# Lit le fichier de sauvegarde JSON
func load_data():
	var path = save_path()
	if not FileAccess.file_exists(path):
		return
	var file = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return
	var data = JSON.parse_string(file.get_as_text())
	if not data is Dictionary:
		push_warning("Sauvegarde illisible : " + path)
		return

	var records = data.get("records", [])
	var stars = data.get("etoiles", [])
	for i in LEVELS.size():
		if i < records.size():
			best_scores[i] = int(records[i])
		if i < stars.size():
			best_stars[i] = int(stars[i])
	total_coins = int(data.get("pieces", 0))
	car = clamp(int(data.get("voiture", 0)), 0, CARS.size() - 1)
	results = data.get("parties", [])

	# Voitures achetées (le JSON garde les nombres en décimal : 1.0 -> 1)
	owned_cars = [0]
	for index in data.get("voitures_achetees", []):
		index = int(index)
		if index >= 0 and index < CARS.size() and not owned_cars.has(index):
			owned_cars.append(index)
	# Sécurité : si la voiture équipée n'est pas achetée, on revient à LA ROUGE
	if not is_car_owned(car):
		car = 0


# Écrit le fichier de sauvegarde JSON
func save_data():
	var data = {
		"records": best_scores,
		"etoiles": best_stars,
		"pieces": total_coins,
		"voiture": car,
		"voitures_achetees": owned_cars,
		"parties": results,
	}
	var path = save_path()
	var file = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		# Ex. : jeu installé dans un dossier protégé comme Program Files
		push_error("Impossible d'écrire la sauvegarde : " + path)
		return
	file.store_string(JSON.stringify(data, "\t"))


# Enregistre la partie, renvoie true si c'est un nouveau record
func submit_score(score: int, coins: int, stars: int, distance: int, won: bool) -> bool:
	total_coins += coins
	var i = level - 1
	best_stars[i] = max(best_stars[i], stars)
	var is_record = score > best_scores[i]
	if is_record:
		best_scores[i] = score

	# Ajoute le résultat de la partie à l'historique
	results.append({
		"date": Time.get_datetime_string_from_system(false, true),
		"niveau": level,
		"nom_niveau": LEVELS[i].name,
		"voiture": CARS[car].name,
		"score": score,
		"distance": distance,
		"pieces": coins,
		"etoiles": stars,
		"victoire": won,
		"record": is_record,
	})
	# On garde seulement les dernières parties
	while results.size() > MAX_RESULTS:
		results.pop_front()

	save_data()
	return is_record
