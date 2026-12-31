extends Node
## Câmera orbital do Lobby. Gira em torno do herói no altar.
## A UI permanece em CanvasLayer; o arraste só começa fora dos controles.
## Não altera scripts/systems.

const MIN_DIST := 3.2
const MAX_DIST := 8.4
const MIN_PITCH := -0.18
const MAX_PITCH := 0.92
const YAW_SENS := 0.0075
const PITCH_SENS := 0.006
const ZOOM_STEP := 0.42
const LERP := 8.5

var _cam: Camera3D
var _alvo: Node3D
var _yaw: float = 0.0
var _pitch: float = 0.42
var _dist: float = 5.1
var _yaw_alvo: float = 0.0
var _pitch_alvo: float = 0.42
var _dist_alvo: float = 5.1
var _arrastando: bool = false
var _ultimo: Vector2 = Vector2.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_ligar")


func _ligar() -> void:
	var lobby := get_parent()
	if lobby == null:
		return
	_cam = lobby.get_node_or_null("Camera3D") as Camera3D
	_alvo = lobby.get_node_or_null("Hero") as Node3D
	if _cam == null:
		return
	_cam.current = true
	var origem := _ponto_alvo()
	var offset := _cam.global_position - origem
	_dist = clampf(offset.length(), MIN_DIST, MAX_DIST)
	_dist_alvo = _dist
	if offset.length() > 0.01:
		_yaw = atan2(offset.x, offset.z)
		_pitch = asin(clampf(offset.y / offset.length(), -1.0, 1.0))
		_pitch = clampf(_pitch, MIN_PITCH, MAX_PITCH)
	_yaw_alvo = _yaw
	_pitch_alvo = _pitch
	_aplicar()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed:
				_arrastando = true
				_ultimo = mb.position
			else:
				_arrastando = false
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_dist_alvo = clampf(_dist_alvo - ZOOM_STEP, MIN_DIST, MAX_DIST)
			get_viewport().set_input_as_handled()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_dist_alvo = clampf(_dist_alvo + ZOOM_STEP, MIN_DIST, MAX_DIST)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _arrastando:
		var mm := event as InputEventMouseMotion
		var delta := mm.position - _ultimo
		_ultimo = mm.position
		_yaw_alvo -= delta.x * YAW_SENS
		_pitch_alvo = clampf(_pitch_alvo + delta.y * PITCH_SENS, MIN_PITCH, MAX_PITCH)
		get_viewport().set_input_as_handled()
	elif event is InputEventMagnifyGesture:
		var mag := event as InputEventMagnifyGesture
		_dist_alvo = clampf(_dist_alvo / maxf(mag.factor, 0.05), MIN_DIST, MAX_DIST)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_yaw_alvo -= sd.relative.x * YAW_SENS
		_pitch_alvo = clampf(_pitch_alvo + sd.relative.y * PITCH_SENS, MIN_PITCH, MAX_PITCH)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _cam == null:
		return
	var t := 1.0 - exp(-LERP * delta)
	_yaw = lerp_angle(_yaw, _yaw_alvo, t)
	_pitch = lerpf(_pitch, _pitch_alvo, t)
	_dist = lerpf(_dist, _dist_alvo, t)
	_aplicar()


func _ponto_alvo() -> Vector3:
	if _alvo != null and is_instance_valid(_alvo):
		return _alvo.global_position + Vector3(0.0, 1.05, 0.0)
	return Vector3(0.0, 1.05, 0.0)


func _aplicar() -> void:
	if _cam == null:
		return
	var alvo := _ponto_alvo()
	var cp := cos(_pitch)
	var offset := Vector3(sin(_yaw) * cp, sin(_pitch), cos(_yaw) * cp) * _dist
	_cam.global_position = alvo + offset
	_cam.look_at(alvo, Vector3.UP)
