# Gustavo vs. Boletim Escolar

Jogo de luta 2D single player, estilo Mortal Kombat, feito em **Godot 4.x (GDScript)** para PC (teclado e gamepad).

Gustavo é um estudante que precisa passar de ano. Para isso, enfrenta **10 mini bosses** (as matérias) e, no fim, o **Boletim Escolar**, que absorve todas as matérias e se transforma no chefe final. Não existem minions: cada etapa é uma luta 1 contra 1.

| Ordem | Chefe | Vida por barra | Velocidade | Nível da IA | Moedas |
|---|---|---|---|---|---|
| 1 | Matemática | 58 | 210 | 1 | 150 |
| 2 | Português | 64 | 215 | 2 | 170 |
| 3 | I.A | 70 | 220 | 3 | 190 |
| 4 | Educação Física | 76 | 230 | 4 | 210 |
| 5 | Banco de Dados | 82 | 205 | 5 | 230 |
| 6 | Front-End | 88 | 225 | 6 | 250 |
| 7 | Back-End | 94 | 215 | 7 | 270 |
| 8 | Versionamento de Código | 100 | 235 | 8 | 290 |
| 9 | Mobile | 106 | 240 | 9 | 310 |
| 10 | Multidisciplinar | 114 | 225 | 10 | 330 |
| 11 | **Boletim Escolar** | 132 | 245 | 11 | 500 |

Todos os chefes têm **2 barras de vida** (a segunda começa cheia após uma animação curta de quebra de barra, e a partir dela o chefe fica mais agressivo). O Boletim Escolar tem 2 barras de 132 e usa os **20 golpes próprios** das 10 matérias (2 de cada), alternando a cor da forma absorvida.

---

## Baixar o jogo pronto (Windows)

O executável para Windows x64 está na aba **Releases** do repositório: [GustavoVsBoletimEscolar.exe](https://github.com/jorgepedra/gustavo-vs-boletim-escolar/releases/latest). É um arquivo único (PCK embutido): baixe e execute, sem precisar instalar a Godot.

Para gerar o executável na sua máquina (com os export templates da Godot 4.7.2 instalados):

```bash
godot --headless --path . --export-release "Windows Desktop" build/GustavoVsBoletimEscolar.exe
```

A configuração de exportação está em `export_presets.cfg` (Windows Desktop, x86_64, PCK embutido, sem testes/ferramentas).

---

## 1. Como abrir e rodar

Requisitos: **Godot 4.x** (testado na versão 4.7.2 estável). Não há dependências externas: arte, áudio e dados já estão no projeto.

1. Abra a Godot, clique em **Import** e selecione `project.godot` nesta pasta.
2. Pressione **F5** (ou o botão Play). A cena principal é `res://scenes/main.tscn`.
3. Para rodar pelo terminal:

```bash
godot --path .                       # abre o jogo
godot --headless --path . --import   # reimporta os recursos (SVGs, WAV, PNG)
```

Se a Godot não estiver no PATH no Windows, use o caminho completo, por exemplo:
`"/c/Program Files/Godot/Godot.exe" --path .`.

> Observação: o projeto usa o renderizador **GL Compatibility** (funciona em placas integradas; em drivers antigos a Godot troca automaticamente para ANGLE).

---

## 2. Controles padrão

As ações ficam no **InputMap**, criadas em tempo de execução por `InputManager.ensure_defaults()`. Cada ação tem uma entrada de teclado e uma de gamepad, e todas podem ser remapeadas nas Configurações.

| Ação | Teclado | Gamepad |
|---|---|---|
| Mover | `A` / `D` | Analógico esquerdo |
| Pular | `W` | `A` |
| Agachar | `S` | `B` |
| Defesa (segurar) | `L` | `RB` |
| Ataque Normal | `J` | `X` |
| Ataque Pesado | `K` | `Y` |
| Pausa | `Esc` | `Start` |

### Ataques base do Gustavo

| Entrada | Ataque | Características |
|---|---|---|
| Normal (`J`) | Jab e Direto | Fraco e rápido (6 de dano) |
| Pesado (`K`) | Chute frontal | Dano maior (13), mais lento, bom empurrão |
| Normal + agachado (`S` + `J`) | Rasteira | Derruba o oponente (9 de dano) |
| Pesado + agachado (`S` + `K`) | Chute lateral | Dano médio (10), mais alcance |
| Normal + Pesado juntos (`J` + `K`, na mesma janela de 0,16 s) | **Barrigada** | Avanço rápido, agarra, arremessa até o limite da arena, 24 de dano; **não pode ser bloqueada nem cancelada**; ativa cutscene |

Gustavo tem **1 barra de vida**. A vida máxima cresce com o nível: `100 + 6 × (nível − 1)`.

Dica: soltar o Normal e o Pesado juntos é mais fácil segurando os dois ao mesmo tempo; se um deles sair antes do outro dentro de 0,16 s, o jogo entende como combo (Normal + Pesado = Barrigada).

---

## 3. Upgrades (loja)

Os upgrades são comprados na **Loja** com as moedas ganhas nas vitórias. Cada um substitui um golpe base, tem recarga controlada por `Timer`, aparece no HUD e ativa uma cutscene curta ao ser usado (pulável). Podem ser equipados e desequipados; desequipar devolve o golpe base.

| Upgrade | Substitui | Entrada | Efeito | Recarga |
|---|---|---|---|---|
| **Hambúrguer** | Barrigada | Normal + Pesado | Gustavo come e fica **invulnerável por 10 s** | 15 s |
| **Suor Laser** | Chute frontal (Pesado) | Pesado | Dispara **2 projéteis** de suor (Area2D), 7 de dano cada | 10 s |
| **Disparada** | Chute lateral | Pesado + agachado | Rola para a frente e **atropela/derruba** quem estiver no caminho (15 de dano) | 30 s |
| **Golpe Lagado** | Jab e Direto (Normal) | Normal | Fica parado **2 s** capturando comandos em uma **fila**; ao final executa tudo em sequência, **ignorando recargas e restrições de combos**. Gustavo pode levar dano, mas não pode cancelar | 1 min (60 s) |
| **Pombo Médico** | Rasteira | Normal + agachado | Um pombo de terno branco de médico acompanha Gustavo e **cura 3,5 de vida por segundo durante 10 s** (35 no total) | 30 s |

Preços: Hambúrguer 280, Suor Laser 240, Disparada 320, Golpe Lagado 360, Pombo Médico 260.

**Decisão de balanceamento:** o Hambúrguer deixa Gustavo invulnerável por 10 s. Para evitar que a invulnerabilidade fique disponível quase o tempo todo, a recarga foi definida em **15 s** (e o efeito não pode ser renovado enquanto estiver ativo/em recarga).

O **UpgradeManager** (`scripts/upgrade_manager.gd`, `RefCounted`, instanciado em `GameState.upgrades`) guarda quais upgrades foram comprados (`bought`) e qual está equipado em cada slot (`equipped`: `light`, `heavy`, `crouch_light`, `crouch_heavy`, `special`).

---

## 4. Entregas em etapas

O projeto foi montado em 6 etapas, na mesma ordem do pedido. Cada etapa tem código comentado em português e as cenas/nós descritos abaixo.

### Etapa 1 — Projeto base, InputMap, máquina de estados e Gustavo atacando

- `project.godot`: autoloads `GameState`, `SaveManager`, `AudioManager`; janela 1280×720; `stretch/mode = canvas_items`, `aspect = keep`; renderizador GL Compatibility; cena principal `res://scenes/main.tscn`.
- **InputMap** em `scripts/input_manager.gd` (dados `DEFAULTS`, `ACTION_ORDER`, `ACTION_INFO`) e persistência em `user://settings.cfg` via `SaveManager`.
- **Máquina de estados genérica** em `scripts/state_machine.gd` (`StateMachine`, com estados nomeados e callbacks; nos lutadores roda em modo manual: `start_manual()`/`tick(delta)` chamados pelo `Fighter`).
- Estados usados pelos lutadores: `idle`, `andar`, `pular`, `agachar`, `ataque`, `defesa`, `dano`, `nocaute`, `especial`.
- Gustavo com os 5 ataques base, animações procedurais no `AnimationPlayer` (tracks de método ligam/desligam a hitbox) e cutscene da Barrigada.

### Etapa 2 — Vida, hitbox/hurtbox, HUD e primeiro boss (Matemática)

- `scripts/fighter.gd` (classe base `Fighter`, `CharacterBody2D`): vida, barras (`total_lives`), defesa, dano, hitstun, knockdown, quebra de fase, nocaute, empurrão e animações.
- **Hitbox** (`Area2D`, camada 4, máscara 2) ativada por tracks de método do `AnimationPlayer` e **Hurtbox** (`Area2D`, camada 2) no corpo. Camadas: corpo/piso = 1, hurtbox = 2, hitbox = 4.
- Dados de cada golpe em `AttackData` (`dano`, `knockback`, `startup_time`, `active_time`, `recovery_time`, hitbox, projéteis, efeito etc.).
- Bosses com **2 barras**: ao zerar a primeira, toca `phase_break` (animação curta + partículas + tremor) e a segunda começa cheia; a IA fica mais agressiva.
- HUD (`scripts/ui/hud.gd` + `scenes/ui/hud.tscn`): vida do Gustavo, 2 barras do boss, etapa, 5 slots de golpes com recarga/efeito/fila do Golpe Lagado e dicas de controle (atualizadas se o jogador remapear).
- Primeiro boss: **Matemática** (`scripts/bosses/matematica.gd`, 2 golpes próprios: *Equação Letal* e *Regra de Três*).
- `scripts/boss_ai.gd` (classe `BossAI`): estados `APPROACH`, `ATTACK`, `DEFEND`, `SPECIAL`; dificuldade crescente por nível (`ai_level`).

### Etapa 3 — Cutscenes, menus, pausa, configurações e saves

- **Cutscenes** (detalhes na seção 6):
  - `scenes/cutscenes/boss_intro.tscn` → `scripts/cutscenes/boss_intro_cutscene.gd` (entrada das matérias; AnimationPlayer + GPUParticles2D + Tween; pulável);
  - `scenes/cutscenes/special.tscn` → `scripts/cutscenes/special_cutscene.gd` (cutscene curta de especiais/upgrades; pulável);
  - `scenes/cutscenes/boletim.tscn` → `scripts/cutscenes/boletim_cutscene.gd` (absorção das 10 matérias + transformação; mais longa, pulável após 0,8 s).
- **Menu principal** (`scenes/ui/main_menu.tscn`): Novo Jogo, Continuar, Loja, Configurações e Sair.
- **Seleção de saves** (`scenes/ui/save_select.tscn`): 3 espaços; modos `new`, `continue` e `shop`; trocar de save, sobrescrever e excluir com confirmação (`ConfirmationDialog`).
- **Pausa** (`scenes/ui/pause_menu.tscn`, `CanvasLayer` 70): Retomar, Configurações, Voltar ao Menu.
- **Configurações** (`scenes/ui/settings.tscn`, `CanvasLayer` 96): abas **Controles**, **Áudio** e **Skins**.
  - Controles: remapeamento por captura de `InputEvent` (tecla ou botão de gamepad), troca automática em conflito, restaurar padrões.
  - Áudio: sliders de Master, Música e Efeitos ligados aos barramentos `Music` e `SFX` da `AudioServer`.
  - Skins: skin padrão do Gustavo exibida; seleção de novas skins marcada como **"Em desenvolvimento"**.
- **Saves** (`scripts/save_manager.gd`, autoload): salvamento automático em JSON em `user://saves/slot_0.json`, `slot_1.json`, `slot_2.json` (fase atual, nível, moedas, upgrades comprados e equipados, campanha concluída, tempo de jogo, vitórias). Configurações e controles remapeados em `user://settings.cfg` (`ConfigFile`).
- **Game** (`scenes/game.tscn` + `scripts/game.gd`) e **Main** (`scenes/main.tscn` + `scripts/main.gd`): roteamento de telas, luta, pausa, cutscenes, vitória/derrota e avanço de etapa.

### Etapa 4 — Loja e os 5 upgrades

- `scenes/ui/shop.tscn` + `scripts/ui/shop.gd`: loja com os 5 cartões (ícone, nome, golpe substituído, entrada, descrição, efeito, recarga, preço), comprar, equipar, desequipar e salvar automaticamente.
- `resources/upgrades/*.tres` (`UpgradeData`) e `resources/attacks/upgrades/*.tres` (`AttackData`): Hambúrguer, Suor Laser, Disparada, Golpe Lagado, Pombo Médico.
- Lógica dos upgrades em `scripts/gustavo.gd`: recargas com `Timer` (`cooldown_timers`), buffs (`_hamburger_time_left`, `_pigeon_time_left`), projéteis de suor, rolagem da Disparada, fila do Golpe Lagado (`_buffer_button`, `_advance_lag_sequence`), pombo (`scripts/pigeon.gd`) e regurgitamento da Barrigada (`_begin_barrigada_throw`/`_barrigada_slam`).
- HUD mostra recarga, efeito ativo (`IMUNE`, `CURA`, `LAG`) e a fila do Golpe Lagado (`scripts/ui/skill_slot.gd`).

### Etapa 5 — Demais bosses, Boletim Escolar e balanceamento

- 10 scripts em `scripts/bosses/*.gd` + cenas herdadas em `scenes/characters/bosses/*.tscn`: cada matéria só informa `_boss_id()`; os dados e os 2 golpes próprios vêm de `BossData`.
- **Boletim Escolar** (`scripts/bosses/boletim.gd`): agrega os 20 golpes próprios das matérias, tem 2 barras de 132, na segunda barra ganha mais agressividade e alterna a cor da forma absorvida; cutscene longa de absorção/transformação.
- 11 arenas em `scenes/arenas/arena_*.tscn` (herdam `arena_base.tscn`), cada uma com `ParallaxBackground` (2 camadas), piso, limites laterais, pontos de spawn e câmera com tremor. Fundos e primeiros planos em SVG (`assets/backgrounds/`).
- **Balanceamento**: IA com curva de dificuldade (tempo de descanso, chance de golpe próprio, chance de defesa e tempo de reação variam com `difficulty = 1 + 0,22 × (ai_level − 1)`); vida, dano e recompensas por matéria na tabela do topo; moedas e níveis recompensam cada vitória; vida máxima do Gustavo cresce 6 por nível.

### Etapa 6 — Documentação e testes

- Este README (estrutura, nós, controles, etapas).
- Testes automatizados headless em `tests/` (seção 10).
- Geradores em `tools/` para recriar dados, arte e áudio (seção 9).

---

## 5. Arquitetura de pastas e cenas

```text
projeto/
├── project.godot
├── export_presets.cfg   preset "Windows Desktop" (gera build/GustavoVsBoletimEscolar.exe)
├── README.md
├── assets/
│   ├── audio/            músicas (music_menu/battle/boss.wav) e 19 efeitos sfx_*.wav
│   ├── backgrounds/      arena_<id>.svg e arena_<id>_fg.svg (22 SVGs)
│   ├── sprites/          gustavo.svg e bosses/<id>.svg (11 bosses)
│   └── ui/               menu_cover.png (menu principal com a capa), cover.png (capa oficial), menu_bg.png (fundo de saves/loja) e menu_fallback.svg
├── resources/
│   ├── attack_data.gd    class_name AttackData  (extends Resource)
│   ├── boss_data.gd      class_name BossData    (extends Resource)
│   ├── upgrade_data.gd   class_name UpgradeData (extends Resource)
│   ├── save_data.gd      class_name SaveData    (extends Resource)
│   ├── attacks/base/     5 ataques base (.tres)
│   ├── attacks/upgrades/ 5 ataques de upgrade (.tres)
│   ├── attacks/bosses/   20 ataques próprios (.tres)
│   ├── bosses/           11 BossData (.tres)
│   └── upgrades/         5 UpgradeData (.tres)
├── scenes/
│   ├── main.tscn         cena principal (Main)
│   ├── game.tscn         controlador de luta (Game)
│   ├── characters/
│   │   ├── fighter_base.tscn
│   │   ├── gustavo.tscn
│   │   ├── boss_base.tscn
│   │   └── bosses/<id>.tscn (11)
│   ├── arenas/
│   │   ├── arena_base.tscn
│   │   └── arena_<id>.tscn (11)
│   ├── ui/
│   │   ├── hud.tscn  main_menu.tscn  pause_menu.tscn
│   │   ├── save_select.tscn  settings.tscn  shop.tscn
│   └── cutscenes/
│       ├── boss_intro.tscn  special.tscn  boletim.tscn
├── scripts/
│   ├── state_machine.gd  fighter.gd  gustavo.gd
│   ├── characters/boss_base.gd  boss_ai.gd
│   ├── bosses/<id>.gd (11)
│   ├── arena.gd  fx.gd  hitbox.gd  hurtbox.gd  projectile.gd  ground_strike.gd  pigeon.gd
│   ├── game_data.gd  game_state.gd  save_manager.gd  audio_manager.gd
│   ├── input_manager.gd  upgrade_manager.gd
│   ├── main.gd  game.gd
│   ├── ui/ (ui_kit, skill_slot, hud, main_menu, save_select, pause_menu, settings, shop)
│   └── cutscenes/ (boss_intro_cutscene, special_cutscene, boletim_cutscene)
├── tests/                core_test, ui_flow_test, cutscene_test (e testes .tscn)
└── tools/                build_data.gd, generate_art.gd, generate_audio.gd, svg_preview.gd
```

### Árvore de nós — `scenes/characters/fighter_base.tscn`

```text
FighterBase (CharacterBody2D)             script: fighter.gd
├── CollisionShape2D                      CapsuleShape2D (28 × 150)
├── Visual (Node2D)
│   └── Sprite2D                          position (0, -130)
├── AnimationPlayer                       root_node = ".." (animações criadas por código)
├── Hitbox (Area2D, layer 4, mask 2)      script: hitbox.gd; monitoring = false
│   └── CollisionShape2D                  RectangleShape2D (100 × 60)
├── Hurtbox (Area2D, layer 2, mask 0)     script: hurtbox.gd; monitorable = true
│   └── CollisionShape2D                  position (0, -85); RectangleShape2D (80 × 160)
└── StateMachine (Node)                   script: state_machine.gd; initial_state = "idle"
```

- `gustavo.tscn` herda de `fighter_base.tscn`: troca o script para `scripts/gustavo.gd`, a textura para `assets/sprites/gustavo.svg` e ajusta atributos (`team = "player"`, `total_lives = 1`, `move_speed = 335`, `jump_velocity = 860`).
- `boss_base.tscn` herda de `fighter_base.tscn`: script `scripts/characters/boss_base.gd`, `team = "enemy"`, `total_lives = 2`.
- `bosses/<id>.tscn` herdam de `boss_base.tscn`: só trocam o script para `scripts/bosses/<id>.gd`, que retorna o id em `_boss_id()`. O resto vem do `BossData` (`resources/bosses/<id>.tres`), inclusive os dois ataques próprios.

### Árvore de nós — `scenes/arenas/arena_base.tscn`

```text
ArenaBase (Node2D)                        script: arena.gd; boss_id, left_bound = 90, right_bound = 1190, floor_y = 560
├── ParallaxBackground
│   ├── FarLayer (ParallaxLayer)          motion_scale (0.18, 0.04)
│   │   └── Background (Sprite2D)         fundo arena_<id>.svg
│   └── NearLayer (ParallaxLayer)         motion_scale (0.42, 0.08)
│       └── Foreground (Sprite2D)         primeiro plano arena_<id>_fg.svg
├── Floor (StaticBody2D)                  position (640, 620), layer 1
│   └── CollisionShape2D                  RectangleShape2D (1600 × 120)
├── LeftBound (Marker2D)                  (90, 560)
├── RightBound (Marker2D)                 (1190, 560)
├── SpawnPlayer (Marker2D)                (350, 560)
├── SpawnBoss (Marker2D)                  (930, 560)
├── Projectiles (Node2D)                  camada dos projéteis
├── Effects (Node2D)                      camada dos efeitos/partículas
└── Camera2D                              position (640, 360), enabled = true
```

Cada `arena_<id>.tscn` herda de `arena_base.tscn` e só define `boss_id = "<id>"`; o script `arena.gd` carrega as duas texturas do `BossData` e aplica o tremor de câmera (`shake`).

### Árvore de nós — cenas principais

```text
Main (Node)                               scenes/main.tscn — script: main.gd
└── UILayer (CanvasLayer, layer 1)        criado por código; recebe a tela atual (Control):
    ├── MainMenu                          main_menu.tscn (Control) — construído por código
    ├── SaveSelect                        save_select.tscn (Control)
    ├── Shop                              shop.tscn (Control)
    └── (Settings)                        settings.tscn (CanvasLayer 96) quando aberto pelo menu
(Game é adicionado como filho de Main durante a luta)
```

```text
Game (Node)                               scenes/game.tscn — script: game.gd
├── (Arena)                              instanciada de scenes/arenas/arena_<id>.tscn
├── (Boss)                               instanciado de scenes/characters/bosses/<id>.tscn
├── (Gustavo)                            instanciado de scenes/characters/gustavo.tscn
├── HUD (CanvasLayer 10)                 scenes/ui/hud.tscn
├── BossIntro (CanvasLayer 62)           scenes/cutscenes/boss_intro.tscn
├── SpecialCutscene (CanvasLayer 62)     scenes/cutscenes/special.tscn
├── BoletimCutscene (CanvasLayer 62)     scenes/cutscenes/boletim.tscn
├── PauseMenu (CanvasLayer 70)           scenes/ui/pause_menu.tscn
└── ResultLayer (CanvasLayer 80)         criado por código (overlay de vitória/derrota)
```

Os nós internos do HUD, dos menus, das cutscenes e do resultado são montados por código com o kit visual `scripts/ui/ui_kit.gd` (painéis, botões, rótulos e barras com o mesmo estilo). As cenas `.tscn` correspondentes são propositalmente simples (um `Control` ou `CanvasLayer` com o script), o que facilita editar pela Godot.

### Como o `Game` conduz a luta

1. `begin_stage()` carrega arena, boss e Gustavo, posiciona nos markers, liga os sinais e aplica a vida pelo nível (`gustavo.apply_level_stats`).
2. Pausa a árvore (`get_tree().paused = true`) e toca a cutscene de entrada (`boss_intro` para matérias; `boletim` para o chefe final). Ao terminar (ou pular), despausa, libera controles/IA, mostra o HUD e toca a música (`battle` ou `boss`).
3. Especial/upgrade: Gustavo emite `cutscene_requested(slot, data, upgrade_id)`. O `Game` pausa a árvore, toca `special.tscn` e chama `gustavo.commit_special_execution()` ao final.
4. Nocaute: `Fighter.defeated` dispara. O `Game` espera a animação de nocaute, pausa a árvore e mostra o resultado:
   - **Vitória**: `GameState.complete_current_boss(boss_id)` dá moedas/nível, libera o próximo chefe (ou conclui a campanha) e `SaveManager.save_game()` salva. Botões: **Próximo Desafio** e **Voltar ao Menu** (no chefe final: **Voltar ao Menu** e **Revanche**).
   - **Derrota**: botões **Tentar de novo** e **Voltar ao Menu**; o progresso não é perdido.
5. Pausa na luta: a ação `pause` abre o `PauseMenu` (com a árvore pausada). Configurações abrem por cima e, ao fechar, a pausa volta. Voltar ao menu salva automaticamente.

---

## 6. Cutscenes

Todas usam `CanvasLayer` (layer 62, `process_mode = ALWAYS`), `AnimationPlayer`, `GPUParticles2D` (`GameFX`) e `Tween`, e podem ser puladas com o botão **PULAR**, `Esc`, `Enter`, ataque ou botão do gamepad depois de um pequeno atraso de segurança.

| Cena | Script | Conteúdo |
|---|---|---|
| `boss_intro.tscn` | `boss_intro_cutscene.gd` | Painel escuro, brilho na cor da matéria, retrato do boss deslizando/ampliando, emblema, nome, descrição e frase de entrada; `AnimationPlayer` pulsa o retrato, `GPUParticles2D` sobe partículas coloridas e `Tween` anima entrada/saída; selo "PREPARE-SE!". |
| `boletim.tscn` | `boletim_cutscene.gd` | Boletim em branco flutua no centro; os 10 emblemas das matérias (cores e siglas) aparecem em anel e são sugados um a um para dentro do boletim (Tween + burst de partículas + ticker "ABSORVENDO · n/10"); aos 4,6 s ocorre a transformação: flash, explosão, retrato do Boletim Escolar, título, subtítulo e frase final. `AnimationPlayer` mantém a flutuação; termina em ~8,3 s. |
| `special.tscn` | `special_cutscene.gd` | Cutscene curta (1,45 s) com Gustavo em destaque, emblema, nome do golpe/upgrade, o que substitui, entrada, frase de efeito, descrição e recarga; faixas diagonais, partículas na cor do golpe, flash e pulsação no `AnimationPlayer`. |

Durante cutscenes, `Game`, `PauseMenu` e `Settings` verificam o grupo **`modal_overlay`** para não reagir a entradas enquanto a cutscene está na tela. A pausa da árvore não impede as cutscenes porque seus nós usam `PROCESS_MODE_ALWAYS` e os Tweens usam `TWEEN_PAUSE_PROCESS`.

---

## 7. Recursos personalizados (`extends Resource`)

| Script | Campos principais | Onde é usado |
|---|---|---|
| `resources/attack_data.gd` (`AttackData`) | `id`, `display_name`, `description`, `damage`, `knockback`, `hitstun`, `blockstun`, `knockdown`, `blockable`, `uninterruptible`, `startup_time`, `active_time`, `recovery_time`, `hitbox_offset`, `hitbox_size`, `advance_speed`, `projectile_*`, `effect`, `effect_params`, `anim_style`, `cooldown`, `cutscene_text`, `sfx` | Golpes base, de upgrades e dos bosses; projéteis e efeitos |
| `resources/boss_data.gd` (`BossData`) | `id`, `display_name`, `subject_name`, `description`, `intro_text`, `texture_path`, `arena_scene_path`, `arena_bg_path`, `arena_fg_path`, `theme_color`, `emblem_text`, `max_health` (por barra), `move_speed`, `attack_range`, `ai_level`, `special_attacks`, `coin_reward`, `level_reward`, `is_final_boss` | Chefes, arenas, HUD e cutscenes |
| `resources/upgrade_data.gd` (`UpgradeData`) | `id`, `display_name`, `description`, `slot`, `price`, `cooldown`, `color`, `icon_text`, `base_attack_name`, `base_input_hint`, `cutscene_text`, `attack` (`AttackData`) | Loja, `UpgradeManager`, HUD e cutscene de especial |
| `resources/save_data.gd` (`SaveData`) | `version`, `slot`, `current_boss_index`, `player_level`, `coins`, `campaign_completed`, `upgrades_bought`, `upgrades_equipped`, `total_play_time`, `total_victories`, `saved_unix`, `saved_at`; `to_dict()`/`from_dict()` | `SaveManager` (JSON dos slots) |

Os arquivos `.tres` em `resources/` são gerados por `tools/build_data.gd` (execute `godot --headless --path . -s res://tools/build_data.gd` para recriá-los). A arte SVG é gerada por `tools/generate_art.gd`, o áudio por `tools/generate_audio.gd` e há um pré-visualizador de SVG em `tools/svg_preview.gd`. A arte de capa do menu (`assets/ui/cover.png` e `assets/ui/menu_cover.png`) é montada a partir da imagem de capa enviada pelo usuário por `tools/make_cover.gd` (`godot --headless --path . -s res://tools/make_cover.gd`).

---

## 8. Scripts principais

| Arquivo | Responsabilidade |
|---|---|
| `scripts/state_machine.gd` | Máquina de estados genérica (trocas, callbacks de entrada/saída, modo manual). |
| `scripts/fighter.gd` | Base dos lutadores: física, estados, vida/barras, defesa, dano, hitstun/knockdown, fase, animações procedurais, hitbox/hurtbox, projéteis básicos. |
| `scripts/gustavo.gd` | Gustavo: entradas de ataque, combos/chord, Barrigada (agarrar/arremessar), upgrades, recargas, buffs, fila do Golpe Lagado, pombo. |
| `scripts/characters/boss_base.gd` | Base dos bosses: lê `BossData`, cria a IA, golpes básicos + próprios, fase 2, teleporte, efeitos `shockwave`, `ground_aoe`, `heal`. |
| `scripts/boss_ai.gd` | IA simples: aproximar, atacar, defender, golpe próprio; parâmetros por dificuldade. |
| `scripts/bosses/<id>.gd` | Cada matéria só retorna `_boss_id()`; `boletim.gd` agrega os 20 golpes e a forma absorvida. |
| `scripts/arena.gd` | Arena: parallax, texturas do tema, limites, spawns, partículas ambientes, tremor de câmera. |
| `scripts/hitbox.gd` / `scripts/hurtbox.gd` | Áreas de ataque e de corpo; filtragem por time e `Hitbox` ativada por animação. |
| `scripts/projectile.gd` / `scripts/ground_strike.gd` / `scripts/pigeon.gd` / `scripts/fx.gd` | Projétil Area2D com estilos visuais; ataque de área com aviso; pombo médico desenhado à mão; partículas/explosões. |
| `scripts/input_manager.gd` | InputMap: padrões, descritores serializáveis, aplicação, remapeamento com swap de conflitos. |
| `scripts/save_manager.gd` (autoload) | Saves JSON em `user://saves/`, resumos, exclusão, `settings.cfg` (áudio, skins, controles), salvamento automático. |
| `scripts/game_state.gd` (autoload) | Sessão/campanha: slot atual, índice do boss, nível, moedas, upgrades, conclusão, recompensas (`complete_current_boss`), sinais. |
| `scripts/audio_manager.gd` (autoload) | Músicas em loop, efeitos com vozes simultâneas, barramentos `Music` e `SFX`, volumes. |
| `scripts/upgrade_manager.gd` | Comprados/equipados por slot; `to_dict`/`from_dict`. |
| `scripts/game_data.gd` | Catálogo e cache dos Resources (`boss_data`, `upgrade`, `base_attack`, ordens de bosses/slots). |
| `scripts/main.gd` / `scripts/game.gd` | Roteamento de telas e controlador da luta (cutscenes, pausa, resultado, progressão). |
| `scripts/ui/*.gd` | Kit visual e telas (menu, saves, pausa, configurações, loja, HUD, slots). |
| `scripts/cutscenes/*.gd` | Cutscenes de entrada, especiais e Boletim. |

---

## 9. Saves e configurações

- **Saves:** `user://saves/slot_0.json`, `slot_1.json`, `slot_2.json` (JSON gerado a partir de `SaveData`). No Windows, `user://` fica em `%APPDATA%\Godot\app_userdata\Gustavo vs. Boletim Escolar\`. O jogo salva automaticamente ao começar um novo jogo, ao vencer uma etapa (recompensa + próximo boss), ao comprar/equipar/desequipar na loja, ao voltar ao menu e ao sair da pausa para o menu.
- **Configurações:** `user://settings.cfg` (`ConfigFile`) com seções `[audio]` (master/music/sfx), `[skins]` (`selected`) e `[controls]` (`<ação>_key`, `<ação>_joy` em JSON). Aplicado no início em `Main._ready()` (`InputManager.ensure_defaults()` + `SaveManager.apply_controls_to_input()`).
- Exclusão de save e sobrescrita pedem confirmação. Excluir o slot ativo limpa a sessão.

---

## 10. Testes

Os testes rodam sem janela (headless), usam o slot 2 e fazem backup/restauração dos saves e do `settings.cfg` reais:

```bash
godot --headless --path . res://tests/core_test.tscn
godot --headless --path . res://tests/ui_flow_test.tscn
godot --headless --path . res://tests/cutscene_test.tscn
```

| Teste | O que verifica | Situação |
|---|---|---|
| `tests/core_test.tscn` | Arena herdada, ParallaxBackground/textura, limites, Gustavo/boss em idle, 2 barras, animações, Jab causando dano, Barrigada arremessando até o limite e voltando ao idle | `CORE_TEST failures=0` |
| `tests/ui_flow_test.tscn` | Recursos das 11 etapas, menu principal, seleção de saves, novo jogo, cutscene de entrada pulável, cutscene de especial + execução, pausa + configurações, vitória com 2 barras, progressão, derrota, loja e persistência dos 5 upgrades, abas das configurações, remapeamento persistente e restauração de padrões, exclusão de save com confirmação | `UI_FLOW_TEST failures=0` (124 verificações) |
| `tests/cutscene_test.tscn` | Boletim: cutscene longa **não pulada** (absorção das 10 matérias + transformação), chefe final com 20 golpes; cutscene de especial **não pulada**; os 5 upgrades em jogo (recargas, bloqueio por recarga, projéteis, cura do pombo, fila e duração de 2 s do Golpe Lagado) | `CUTSCENE_TEST failures=0` (48 verificações) |

Também foram feitas verificações visuais manuais com o jogo aberto (menu principal, seleção de saves, loja, configurações nas três abas, luta, HUD, pausa, cutscene de entrada e tela de derrota).

---

## 11. Limitações e próximos passos

- **Skins:** apenas a skin padrão do Gustavo; a seleção de skins aparece como "Em desenvolvimento", conforme pedido.
- **Arte e áudio:** os sprites, arenas e sons são procedurais (SVG desenhado por código e WAVs gerados por `tools/`). A única arte externa é a capa oficial enviada pelo usuário (`assets/ui/cover.png`), usada no menu principal.
- **Idioma:** interface e textos em português do Brasil.
- **Não há minions, multiplayer ou backend.**
- **Créditos:** capa oficial "Gustavo vs Escola: Confronto Meia-Noite" enviada pelo usuário; código, arte procedural e áudio gerados para este projeto.
