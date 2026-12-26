extends Node
## One pair of looping music players persists across the title, field and battles.
const TRACKS := [preload("res://audio/pass.ogg"),preload("res://audio/duel.ogg"),preload("res://audio/choir.ogg")]
const CUES := {
	"bell":[preload("res://audio/bell.wav"),-3.0],
	"select":[preload("res://audio/select.wav"),-13.0],
	"sword":[preload("res://audio/sword.wav"),-7.0],
	"jab":[preload("res://audio/jab.wav"),-2.0],
	"shield":[preload("res://audio/shield.wav"),-9.0],
	"pulse":[preload("res://audio/pulse.wav"),-5.0],
	"award":[preload("res://audio/award.wav"),-4.0]
}
static var current: Node
var path := "user://sound.cfg"
var music := 0.66
var effects := 0.78
var mix := 0.0
var battle := false
var underground := false
var depth := 0.0
var playback := DisplayServer.get_name() != "headless"
var players: Array[AudioStreamPlayer] = []
var sounds: Array[AudioStreamPlayer] = []
var index := 0

func _ready() -> void:
	current = self
	var config := ConfigFile.new()
	if config.load(path) == OK:
		music = level(config,"music",music)
		effects = level(config,"effects",effects)
	for source in TRACKS:
		var player := AudioStreamPlayer.new()
		source.loop = true
		player.stream = source
		players.append(player)
		add_child(player)
	for i in 8:
		var player := AudioStreamPlayer.new()
		sounds.append(player)
		add_child(player)
	apply_volume()

func level(config: ConfigFile, key: String, fallback: float) -> float:
	var value: Variant = config.get_value("volume",key,fallback)
	if (value is int or value is float) and is_finite(value): return clampf(value,0,1)
	return fallback

func save() -> void:
	var config := ConfigFile.new()
	config.set_value("volume","music",music)
	config.set_value("volume","effects",effects)
	if config.save(path) != OK: push_warning("Could not store volume preferences")

func shutdown() -> void:
	for player in players+sounds:
		player.stop()
		player.stream = null

func _exit_tree() -> void:
	shutdown()
	if current == self: current = null

static func fx(name_: String, pitch := 1.0) -> void:
	if not is_instance_valid(current) or not current.playback or current.effects <= 0 or not CUES.has(name_): return
	var player: AudioStreamPlayer = current.sounds[current.index]
	current.index = (current.index+1)%current.sounds.size()
	player.stream = CUES[name_][0]
	player.volume_db = CUES[name_][1]+linear_to_db(current.effects)
	player.pitch_scale = pitch
	player.play()

static func combat(enabled: bool) -> void:
	if is_instance_valid(current): current.battle = enabled

static func dungeon(enabled: bool) -> void:
	if is_instance_valid(current): current.underground = enabled

func apply_volume() -> void:
	for i in players.size():
		var amount := music*sqrt(mix if i == 1 else (1.0-mix)*(depth if i == 2 else 1.0-depth))
		var player := players[i]
		if amount == 0:
			player.stream_paused = true
			continue
		player.volume_db = linear_to_db(amount)-4.5
		if player.stream_paused: player.stream_paused = false
		if playback and not player.playing: player.play()
	if effects <= 0:
		for sound in sounds: sound.stop()

func _process(delta: float) -> void:
	var goal := 1.0 if battle else 0.0
	var destination := 1.0 if underground else 0.0
	if mix==goal and depth==destination: return
	depth = move_toward(depth,destination,delta*1.72)
	mix = move_toward(mix,goal,delta*2.25)
	apply_volume()
