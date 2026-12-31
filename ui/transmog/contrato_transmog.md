# Contrato de Transmogrificação

A UI expõe a escolha em `/root/VisualThemeBoot/TransmogBridge`.

## Consumo

```gdscript
var bridge := get_node_or_null("/root/VisualThemeBoot/TransmogBridge")
if bridge != null:
    bridge.transmog_changed.connect(_on_transmog)
    var atual: Dictionary = bridge.estilo_atual()
```

`transmog_changed(classe, estilo)` dispara quando o jogador aplica um estilo.

`estilo_atual()` devolve `classe`, `estilo`, `titulo`, `tint` e `descricao`.

## Persistência

A ponte guarda só a sessão. Para persistir:

1. No sinal, grave `classe` e `estilo` no save.
2. Ao carregar o save, chame `bridge.aplicar(classe)`.

A UI não escreve `scripts/systems/` e não altera o save sozinha.
