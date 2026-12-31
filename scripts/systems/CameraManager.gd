extends Node
class_name CameraManager
# Configuração de câmera

var zoom: float = 1.0
var follow_speed: float = 5.0

func set_zoom(z: float) -> void:
	zoom = clampf(z, 0.5, 2.0)
