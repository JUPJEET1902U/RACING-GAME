extends Node
## Vehicle audio. The periodic PCM sources are built by audio/synthesize.py.
## Use AudioStreamPlayer's native sample backend on web, with no script audio thread.

const LOOPS := {
	"idle": preload("res://audio/idle.wav"),
	"intake": preload("res://audio/intake.wav"),
	"exhaust": preload("res://audio/exhaust.wav"),
	"rival": preload("res://audio/exhaust.wav"),
	"wind": preload("res://audio/wind.wav"),
	"rubber": preload("res://audio/rubber.wav"),
	"jet": preload("res://audio/jet.wav")
}
const SHOTS := {
	"select": [preload("res://audio/select.wav"), 0.28],
	"start": [preload("res://audio/start.wav"), 0.48],
	"count": [preload("res://audio/count.wav"), 0.32],
	"go": [preload("res://audio/go.wav"), 0.4],
	"lap": [preload("res://audio/lap.wav"), 0.36],
	"finish": [preload("res://audio/finish.wav"), 0.54],
	"boost": [preload("res://audio/boost.wav"), 0.38],
	"crash": [preload("res://audio/crash.wav"), 0.58],
	"shift": [preload("res://audio/shift.wav"), 0.21]
}
# Road speeds at the shift points in m/s.
const REDLINE := [19.0, 32.0, 44.0, 56.0, 68.0, 87.0]
var gear := 0
var rpm := 1160.0
var _shift := 0.0
var _active := false
var _elapsed := 0.0
var _voices := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	for key in LOOPS:
		_voice(key, LOOPS[key], 0.0)
	for key in SHOTS:
		_voice(key, SHOTS[key][0], SHOTS[key][1])


func _voice(key: String, sample: AudioStreamWAV, gain: float) -> void:
	var player := AudioStreamPlayer.new()
	player.name = key
	player.stream = sample
	player.volume_linear = maxf(gain, 0.0001)
	_voices[key] = player
	add_child(player)


func cue(event: String) -> void:
	if not SHOTS.has(event):
		return
	var voice: AudioStreamPlayer = _voices[event]
	if event == "crash":
		if voice.playing and voice.get_playback_position() < 0.23:
			return
		voice.pitch_scale = _rng.randf_range(0.82, 1.12)
	elif event == "shift":
		voice.pitch_scale = _rng.randf_range(0.9, 1.12)
	voice.play()


func silence() -> void:
	if _active:
		_active = false
		for key in LOOPS:
			var voice: AudioStreamPlayer = _voices[key]
			voice.stop()
			voice.volume_linear = 0.0001


func _mix(key: String, gain: float, pitch: float, weight: float) -> void:
	var voice: AudioStreamPlayer = _voices[key]
	voice.pitch_scale = pitch
	voice.volume_linear = lerpf(voice.volume_linear, maxf(0.0001, gain), weight)


func drive(delta: float, speed: float, throttle: float, drift: float, boost: bool, opponent: float) -> void:
	speed = absf(speed)
	throttle = 1.0 if boost else clampf(throttle, 0.0, 1.0)
	drift = clampf(drift, 0.0, 1.0)
	_elapsed += delta
	_shift = maxf(0.0, _shift - delta)
	var last_gear := gear
	while gear < REDLINE.size() - 1 and speed >= REDLINE[gear]:
		gear += 1
	while gear > 0 and speed < REDLINE[gear - 1] * 0.85:
		gear -= 1

	# The clutch slips on launch. A shift cuts the intake and drops engine speed.
	var target := maxf(1160.0 + throttle * 1650.0, 7540.0 * speed / REDLINE[gear])
	target = minf(target + drift * 640.0, 7750.0)
	if not _active:
		_active = true
		_shift = 0.0
		rpm = target
		for key in LOOPS:
			_voices[key].play()
	elif last_gear != gear:
		_shift = 0.16 if gear > last_gear else 0.08
		if gear > last_gear and throttle > 0.2:
			cue("shift")
	rpm = lerpf(rpm, target, 1.0 - exp(-delta * 16.0))
	var pitch := rpm / 4800.0
	var revs := smoothstep(1350.0, 2950.0, rpm)
	var load_gain := throttle * (1.0 - smoothstep(0.0, 0.16, _shift))
	var response := 1.0 - exp(-delta * 23.0)
	var fade := 1.0 - exp(-delta * 10.0)
	var air := clampf(speed / 82.0, 0.0, 1.0)
	_mix("idle", 0.26 * (1.0 - revs), minf(1.95, rpm / 1200.0), response)
	_mix("intake", revs * (0.04 + 0.35 * load_gain), pitch, response)
	_mix("exhaust", revs * (0.30 - 0.19 * load_gain), pitch * 0.995, response)
	_mix("wind", 0.25 * air, 0.62 + 0.56 * air, fade)
	_mix("rubber", drift * 0.21 * smoothstep(1.0, 11.0, speed), 0.78 + 0.3 * air + 0.055 * sin(_elapsed * 11.0), fade)
	_mix("jet", 0.29 if boost else 0.0, 0.86 + 0.29 * air, fade)
	var rival_pitch := 0.56 + 0.5 * air + 0.12 * sin(_elapsed * 2.8)
	_mix("rival", clampf(opponent, 0.0, 1.0) * 0.18, rival_pitch, fade)
