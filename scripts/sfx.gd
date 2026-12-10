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
}

# Nombre de sons qui peuvent jouer en même temps
const MAX_PLAYERS = 8

var _streams = {}    # sons déjà chargés
var _players = []    # lecteurs audio réutilisés
var _next = 0        # prochain lecteur à utiliser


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
