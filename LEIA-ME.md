# Último Refúgio 3D — Beta Jogável Estabilizada (Rodada 13)

Beta jogável completa e blindada do **Último Refúgio 3D** em **Godot 4.8**, com carregamento robusto em qualquer ambiente (com ou sem cache `.godot/`, com ou sem modelos opcionais, com saves antigos ou corrompidos), autodiagnóstico integrado (`user://diagnostico.txt`) e fluxo ponta a ponta validado.

---

## Como Instalar (RECOMENDADO: Pasta Nova Limpa)

> **Recomendação principal**: extraia o pacote completo em uma **PASTA NOVA E LIMPA** (não misture com pastas antigas de rodadas anteriores nem reaproveite caches `.godot/` antigos). Isso elimina qualquer risco de conflito de arquivos legados.

### Opção 1 — Pacote Completo em Pasta Nova (RECOMENDADO)
1. Crie uma pasta vazia (ex.: `UltimoRefugio_Beta_R13/`).
2. Extraia `ultimo_refugio_rodada13.zip` diretamente dentro dela (os arquivos já estão na raiz do ZIP: `project.godot`, `scripts/`, `scenes/`, `data/`, `assets/`, etc.).
3. Abra `project.godot` no **Godot 4.8** (aguarde a primeira importação automática) e pressione **F5**.

### Opção 2 — Atualização Delta sobre a Rodada 12 (`ultimo_refugio_rodada13_sobre_r12.zip`)
Para quem já está com a **Rodada 12** limpa:
1. Extraia `ultimo_refugio_rodada13_sobre_r12.zip` diretamente sobre a raiz do projeto da Rodada 12 (sobrescrevendo arquivos existentes).
2. Abra o projeto no **Godot 4.8** e pressione **F5**.

---

## BETA — Como Jogar

### Controles
- **Teclado e Mouse**
  - **WASD / Setas**: mover o herói
  - **Clique esquerdo / 1 / Enter**: ataque básico
  - **2 / 3 / 4**: habilidades da classe (desbloqueadas nos níveis 1, 3 e 5)
  - **Espaço / Shift**: esquiva (com **Esquiva Perfeita**: +15% CRIT e +25% velocidade por 4 s)
  - **Q**: Poção de Vida · **E**: Poção de Mana
  - **ESC**: pausar no combate ou voltar nas sub-telas do Lobby
- **Gamepad / Controle**
  - **Analógico esquerdo / D-Pad**: mover · **X**: ataque básico · **A / B / Y**: habilidades 1, 2 e 3
  - **RB**: esquiva · **LB**: Poção de Vida · **LT**: Poção de Mana · **Start**: pausa

### Fluxo Completo do Jogo
1. **Menu Principal** → clique em **Jogar** (ou use teclado/Enter) para ir ao **Lobby**.
2. **Lobby** → escolha entre as **5 classes** (**Guerreiro**, **Troiano**, **Arqueiro**, **Taoísta**, **Ninja**) e acesse **Fases/Infinito**, **Bolsa**, **Equipamentos**, **Forja**, **Loja**, **Talentos**, **Missões**, **Conquistas**, **Estatísticas** e **Configurações**.
3. **Combate** → 4 Fases (20 ondas, com **Imperador Sombrio** na Fase 4 e fase de Fúria Final <25% HP) + **Modo Infinito** (afixos rotativos, marcos a cada 5 ondas, cristais a cada 10 ondas, ciclo 2+ na onda 27+ e ranking top 3) + **Elites** com aura visível e 4 arquétipos.
4. **Vitória / Derrota** → receba ouro, XP, estrelas e materiais, volte ao Lobby, melhore itens na **Forja**, equipe na **Bolsa/Equipamentos** e avance para a próxima fase.

---

## Solução de Problemas & Diagnóstico Integrado

O jogo agora executa um **autodiagnóstico automático** ao abrir e ao iniciar combate, salvando o relatório em:
`user://diagnostico.txt`

Você também pode abrir **Configurações → Diagnóstico** dentro do jogo para ver o status em tempo real (**32/32 autoloads**, **13/13 cenas**, **5/5 dados JSON**, **modelos 3D KayKit v8**, integridade do save e telemetria do último início de combate).

### Se algo não abrir ou travar na sua máquina:
1. **Extraia `ultimo_refugio_rodada13.zip` em uma pasta nova vazia** (evita cache `.godot/` antigo ou arquivos legados misturados).
2. **Sem som / sem placa de áudio**: o jogo detecta automaticamente o driver `Dummy` e roda normalmente sem erros.
3. **Modelos 3D ausentes ou corrompidos**: se algum `.glb` não estiver importado (ou houver `heroi_*.glb` antigo em formato Draco), o jogo ativa automaticamente o fallback procedural/cápsula sem quebrar o combate.
4. **Save antigo ou corrompido**: o `SaveManager` migra saves v0–v4 automaticamente, normaliza classes em português e cria backup atômico (`refugio_save.bak.json`). Se precisar recomeçar do zero, use **Configurações → Resetar Progresso** (confirmação em 2 cliques).
5. **Ainda encontrou um erro?** Abra **Configurações → Diagnóstico**, clique em **Atualizar & Salvar** e envie o conteúdo de `user://diagnostico.txt`.
