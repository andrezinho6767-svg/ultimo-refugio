extends Node
class_name VersaoManager
# Controle de versão do jogo

const VERSAO := "0.5.0"
const BUILD := "gerente-integracao"

func get_versao() -> String:
	return VERSAO

func get_build() -> String:
	return BUILD
