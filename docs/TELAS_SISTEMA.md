# Telas de sistema

Bloco 4B. Só UI e cenas. `scripts/systems/`, `data/` e `tests/` ficam intactos.

## O que entrou

- Título: o menu cinematográfico continua. Sair pede confirmação.
- Carregamento: overlay com barra, destino e dica ao trocar de cena.
- Configurações: áudio e gráficos já existiam. Entraram idioma e escala da fonte, no menu Opções e na cena de Configurações.
- Confirmações: sair, vender item, girar loteria e comprar traje com cristais.
- Pausa: painel com o tema dourado. Sair pede confirmação.

Idioma e escala da fonte ficam em `user://visual_prefs.cfg`.

## Ganchos de sistema

1. `SettingsManager` ainda não guarda idioma nem escala da fonte. A UI grava só a preferência visual.
2. A tradução completa do jogo pede arquivos de tradução. Hoje a troca de idioma cobre título, carga, confirmações e os rótulos novos.
3. `PauseMenu.gd` não liga o botão Sair. A camada visual liga esse botão e pede confirmação.
4. A cena de Configurações apaga os filhos ao montar. O tema visual sobe uma cópia para `/root` para continuar ativo.
