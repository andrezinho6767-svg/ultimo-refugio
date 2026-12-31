# UID dos ícones

Pasta canônica: `res://assets/icons/`.

Motivo: o catálogo da UI (`ui/icons/IconCatalog.gd`) e o adaptador de consumíveis já resolvem primeiro `res://assets/icons/`. A suíte `validate_icon_catalog.gd` exige que o caminho resolvido comece por essa pasta. `res://ui/icons/` continua no repositório como cópia; nenhum arquivo de imagem foi apagado.

Cada cópia em `ui/icons/` recebeu um `uid` novo no `.import`. O uid canônico permanece no `.import` de `assets/icons/`.

Cenas `.tscn` e temas `.tres` não referenciavam os `.webp` dos ícones por uid. Os scripts de UI que abriam arquivo passaram a preferir o caminho canônico, com fallback para a cópia.

`scripts/systems/`, `data/` e `tests/` não citam `ui/icons` nem `assets/icons`.
