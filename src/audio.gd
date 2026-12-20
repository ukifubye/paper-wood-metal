extends Node
## 音频总管：SFX 池 + 滑翔风声循环 + BGM 循环 + 静音开关。
## 素材全部由 scripts/gen_audio.py 合成（无外部版权问题）；文件缺失时静默跳过（不崩）。

const CHAR_PITCH := {1: 1.25, 2: 1.0, 3: 0.72}   # 纸人/木人/金属人 的音高（越重越低）
const BGM_PATH := "res://assets/audio/bgm_toybox.wav"
const BGM_DB := -15.0
const SFX_DIR := "res://assets/audio/"

var muted: bool = false
var _streams: Dictionary = {}
var _pool: Array = []
var _music: AudioStreamPlayer = null
var _glide: AudioStreamPlayer = null
var _fan: AudioStreamPlayer = null

func _ready() -> void:
	for nm in ["switch", "jump", "land", "glide", "slip", "grow", "climb", "plate", "gate", "win", "reset", "shock", "fan"]:
		var path: String = SFX_DIR + "sfx_%s.wav" % nm
		if ResourceLoader.exists(path):
			_streams[nm] = load(path)
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	# 滑翔风声：循环播放（滑翔开始时 play，结束时 stop）
	if _streams.has("glide"):
		_glide = AudioStreamPlayer.new()
		_glide.stream = _looped(_streams["glide"])
		_glide.volume_db = -9.0
		add_child(_glide)
	# 风扇转动的循环风声（第二关金属人接通电路后开）
	if _streams.has("fan"):
		_fan = AudioStreamPlayer.new()
		_fan.stream = _looped(_streams["fan"])
		_fan.volume_db = -14.0
		add_child(_fan)
	# BGM：循环
	if ResourceLoader.exists(BGM_PATH):
		_music = AudioStreamPlayer.new()
		_music.stream = _looped(load(BGM_PATH))
		_music.volume_db = BGM_DB
		add_child(_music)
		_music.play()

## 把 WAV 复用为循环流（duplicate 一份，避免改到别的使用者）。
func _looped(src: AudioStream) -> AudioStream:
	var st: AudioStream = src.duplicate()
	if st is AudioStreamWAV:
		var w := st as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(round(w.get_length() * w.mix_rate))
	return st

## 播放音效。pitch 给音高（可按角色调），volume_db 相对音量。
func play(nm: String, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	if muted or not _streams.has(nm):
		return
	var target: AudioStreamPlayer = null
	for p in _pool:
		if not (p as AudioStreamPlayer).playing:
			target = p
			break
	if target == null:
		target = _pool[0]
	target.stream = _streams[nm]
	target.pitch_scale = pitch
	target.volume_db = volume_db
	target.play()

func set_gliding(on: bool) -> void:
	if _glide == null:
		return
	if on:
		if not muted and not _glide.playing:
			_glide.play()
	elif _glide.playing:
		_glide.stop()

## M：静音 / 恢复（返回切换后的状态）。
## 第二关：风扇循环音（开/关）。
func set_fan(on: bool) -> void:
	if _fan == null:
		return
	if on:
		if not muted and not _fan.playing:
			_fan.play()
	elif _fan.playing:
		_fan.stop()

func toggle_mute() -> bool:
	muted = not muted
	if muted:
		if _glide != null:
			_glide.stop()
		if _fan != null:
			_fan.stop()
		if _music != null:
			_music.stop()
	elif _music != null and not _music.playing:
		_music.play()
	return muted

func has_stream(nm: String) -> bool:
	return _streams.has(nm)
