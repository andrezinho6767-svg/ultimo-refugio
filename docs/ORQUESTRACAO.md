# Orquestração Multi-Agente — Último Refúgio

## Arquitetura
- **Supervisor** (Grok): coordena, integra, valida, designa blocos longos.
- **RefugioCodigo**: scripts/systems/, data/, tests/.
- **RefugioVisual**: scenes/, ui/, temas.

## Regras absolutas
1. Integração limpa — nunca sobrescrever código de outro agente.
2. Separação de áreas — cada bot só escreve na sua.
3. Blocos longos (mínimo 2h) — só reportar no final.
4. Trabalho em silêncio — supervisor continua em paralelo.
5. Branches dedicadas — feature/codigo-*, feature/visual-*, feature/integracao-*.

## Fluxo
1. Bot termina → supervisor lê resultado.
2. Supervisor designa próximo bloco longo imediatamente.
3. Supervisor integra/valida em paralelo.
4. Commits grandes e coerentes.

## Status atual
- Código: feature/codigo-integracao-longa (em andamento)
- Visual: feature/visual-referencia-transparencia (em andamento)
- Integração: feature/integracao-silenciosa-supervisor

Última atualização: 2026-12-31
