extends Node
class_name AnimacaoManager
# Gerenciador de animações

func tocar(sprite: AnimatedSprite2D, animacao: String) -> void:
	if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation(animacao):
		sprite.play(animacao)
