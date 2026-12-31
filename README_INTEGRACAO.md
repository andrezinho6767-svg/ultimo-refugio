# Guia de Integração - Sistemas Prioritários

## Autoloads necessários (adicionar em project.godot)

```
[autoload]
ForgeSys="*res://scripts/systems/ForgeManager.gd"
EconomiaManager="*res://scripts/systems/EconomiaManager.gd"
ItemAvancadoManager="*res://scripts/systems/ItemAvancadoManager.gd"
LobbyManager="*res://scripts/systems/LobbyManager.gd"
TooltipManager="*res://scripts/systems/TooltipManager.gd"
SetBonusManager="*res://scripts/systems/SetBonusManager.gd"
ComposeManager="*res://scripts/systems/ComposeManager.gd"
EvolucaoManager="*res://scripts/systems/EvolucaoManager.gd"
QuebraManager="*res://scripts/systems/QuebraManager.gd"
TrajeManager="*res://scripts/systems/TrajeManager.gd"
HabilidadeManager="*res://scripts/systems/HabilidadeManager.gd"
MissaoManager="*res://scripts/systems/MissaoManager.gd"
RankingManager="*res://scripts/systems/RankingManager.gd"
LoteriaManager="*res://scripts/systems/LoteriaManager.gd"
PasseBatalhaManager="*res://scripts/systems/PasseBatalhaManager.gd"
ConquistaManager="*res://scripts/systems/ConquistaManager.gd"
LoginDiarioManager="*res://scripts/systems/LoginDiarioManager.gd"
LojaManager="*res://scripts/systems/LojaManager.gd"
EnergiaManager="*res://scripts/systems/EnergiaManager.gd"
ModoJogoManager="*res://scripts/systems/ModoJogoManager.gd"
FragmentoManager="*res://scripts/systems/FragmentoManager.gd"
EstrelaManager="*res://scripts/systems/EstrelaManager.gd"
FusaoGemaManager="*res://scripts/systems/FusaoGemaManager.gd"
IntegracaoPrioridade="*res://scripts/systems/IntegracaoPrioridade.gd"
ContaManager="*res://scripts/systems/ContaManager.gd"
CronicasManager="*res://scripts/systems/CronicasManager.gd"
```

## Ordem de merge recomendada
1. PR #2 (Forja v99)
2. PR #3 (Equipamentos)
3. PR #4 (Sistemas avançados)
4. Branch gerente/integracao-prioridade
5. PR do Lobby (quando abrir)
