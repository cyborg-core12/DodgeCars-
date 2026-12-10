extends Node

# Gestionnaire des effets sonores (autoload "Sfx")
# Utilisation depuis n'importe quel script : Sfx.play("coin")

# Liste des sons du jeu : nom -> fichier
const SOUNDS = {
	"coin": "res://assets/sounds/coin.wav",
	"crash": "res://assets/sounds/crash.wav",
	"explosion": "res://assets/sounds/explosion.wav",
	"powerup": "res://assets/sounds/powerup.wav",
	"slip": "res://assets/sounds/slip.wav",
	"victory": "res://assets/sounds/victory.wav",
	"defeat": "res://assets/sounds/defeat.wav",
	"click": "res://assets/sounds/click.wav",
}

# Liste des musiques : nom -> fichier
const MUSICS = {
	"menu": "res://assets/sounds/menu_music.wav",
}
# Volume de la musique (plus doux que les effets sonores)
const MUSIC_VOLUME_DB = -10.0

# Nombre de sons qui peuvent jouer en même temps
const MAX_PLAYERS = 8

var _streams = {}    # sons déjà chargés
var _players = []    # lecteurs audio réutilisés
var _next = 0        # prochain lecteur à utiliser
var _music = AudioStreamPlayer.new()   # lecteur réservé à la musique
var _music_name = ""                   # musique demandée ("" = aucune)


# Charge tous les sons et prépare les lecteurs audio
func _ready():
	# Les sons continuent même quand le jeu est en pause (ex. menu pause)
	process_mode = Node.PROCESS_MODE_ALWAYS
	for sound_name in SOUNDS:
		_streams[sound_name] = load(SOUNDS[sound_name])
	for i in MAX_PLAYERS:
		var player = AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)
	# La musique recommence au début quand elle est finie (boucle)
	_music.volume_db = MUSIC_VOLUME_DB
	_music.finished.connect(_music.play)
	add_child(_music)
	# Au lancement, le menu demande la musique avant que Sfx soit prêt :
	# on la démarre maintenant
	if _music_name != "":
		_start_music()
	# Au lancement du jeu, le premier menu est déjà chargé avant Sfx :
	# on donne le son de clic aux boutons qui sont déjà là
	for button in get_tree().root.find_children("*", "BaseButton", true, false):
		_add_click(button)
	# Ensuite, chaque fois qu'un nœud apparaît dans le jeu, on regarde si c'est un bouton
	get_tree().node_added.connect(_on_node_added)


# Un nœud vient d'apparaître dans le jeu
func _on_node_added(node: Node):
	if node is BaseButton:
		_add_click(node)


# Donne le son de clic à un bouton (menu, garage, choix du niveau,
# pause, fin de partie...), même ceux qui seront ajoutés plus tard,
# sans avoir à modifier chaque scène.
func _add_click(button: BaseButton):
	# On vérifie qu'il n'a pas déjà le son, pour ne pas le jouer deux fois
	if not button.pressed.is_connected(_on_button_pressed):
		button.pressed.connect(_on_button_pressed)


# Un bouton a été appuyé
func _on_button_pressed():
	play("click", -6.0)


# Lance une musique en boucle (ex. Sfx.play_music("menu"))
# Si cette musique joue déjà, elle continue sans recommencer au début
func play_music(music_name: String):
	if not MUSICS.has(music_name):
		push_warning("Musique inconnue : " + music_name)
		return
	if music_name == _music_name and _music.playing:
		return
	_music_name = music_name
	# Si Sfx n'est pas encore prêt, _ready() démarrera la musique
	if is_inside_tree():
		_start_music()


# Arrête la musique (ex. quand une partie commence)
func stop_music():
	_music_name = ""
	_music.stop()


# Charge et démarre la musique demandée
func _start_music():
	_music.stream = load(MUSICS[_music_name])
	_music.play()


# Joue un son.
# - volume_db : 0 = volume normal, négatif = plus doux
# - pitch : hauteur du son (1.0 = normal, plus grand = plus aigu)
# - pitch_variation : petite variation au hasard pour qu'un son
#   répété souvent ne soit pas trop monotone
func play(sound_name: String, volume_db := 0.0, pitch := 1.0, pitch_variation := 0.0):
	if not _streams.has(sound_name):
		push_warning("Son inconnu : " + sound_name)
		return
	# On prend les lecteurs chacun leur tour : si tous jouent déjà,
	# le plus ancien son est coupé pour laisser la place au nouveau
	var player = _players[_next]
	_next = (_next + 1) % MAX_PLAYERS
	player.stream = _streams[sound_name]
	player.volume_db = volume_db
	player.pitch_scale = pitch + randf_range(-pitch_variation, pitch_variation)
	player.play()
