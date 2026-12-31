# Merge Status - Forja + Mochila

## Regra de coordenação ativa
- Cada bot trabalha em arquivos diferentes
- Ninguém sobrescreve código do outro
- Junção coordenada

## Próximos passos
1. Usar ForgeManager do PR #2 como base (regras v99 completas)
2. Adaptar telas do PR #1 para chamar a API do PR #2
3. Testar integração

## Arquivos de responsabilidade
- Agente Código: scripts/systems/ForgeManager.gd, data/*.json, SaveManager
- Agente Visual: scenes/ui/*, ui/forja/*, tooltips, ícones
