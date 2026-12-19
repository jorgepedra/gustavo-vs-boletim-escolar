class_name AttackData
extends Resource
## Dados completos de um golpe.
## O mesmo Resource serve para Gustavo, bosses e projéteis.
## Os tempos são em segundos e as posições são relativas ao pé do lutador.

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""

@export_group("Dano e reação")
@export var damage: float = 10.0
@export var knockback: Vector2 = Vector2(260.0, -80.0)
@export var hitstun: float = 0.30
@export var blockstun: float = 0.18
@export var knockdown: bool = false
@export var knockdown_time: float = 0.95
@export var block_damage_ratio: float = 0.15

@export_group("Tempos")
## Tempo até a hitbox ligar (ou até o projétil/efeito sair).
@export var startup_time: float = 0.12
## Tempo em que a hitbox fica ligada.
@export var active_time: float = 0.10
## Tempo depois que a hitbox desliga, antes de voltar ao estado neutro.
@export var recovery_time: float = 0.24

@export_group("Regras")
## Se falso, a defesa não reduz o dano (golpe impossível de bloquear).
@export var blockable: bool = true
## Se verdadeiro, o golpe continua mesmo se o dono levar dano.
@export var uninterruptible: bool = false
## Golpes especiais usam o estado "especial" da máquina de estados.
@export var uses_special_state: bool = false

@export_group("Hitbox")
@export var hitbox_offset: Vector2 = Vector2(95.0, -110.0)
@export var hitbox_size: Vector2 = Vector2(100.0, 60.0)

@export_group("Movimento durante o golpe")
## Velocidade horizontal aplicada enquanto a hitbox está ativa (investidas).
@export var advance_speed: float = 0.0
## Início e fim da investida. Valores negativos usam startup/startup+active.
@export var advance_start: float = -1.0
@export var advance_end: float = -1.0

@export_group("Projéteis")
@export var projectile_count: int = 0
@export var projectile_interval: float = 0.18
@export var projectile_speed: float = 560.0
@export var projectile_style: String = ""
@export var projectile_size: float = 22.0
## Abertura em graus entre os tiros (0 = todos na mesma direção).
@export var projectile_spread: float = 0.0
## Multiplicador de dano para projéteis. 1.0 usa o dano normal.
@export var projectile_damage_scale: float = 1.0

@export_group("Efeito extra")
## "", "barrigada", "hamburguer", "sweat_shots", "lag", "pombo",
## "teleport", "shockwave", "ground_aoe", "heal".
@export var effect: String = ""
@export var effect_params: Dictionary = {}
## Quando o efeito extra dispara. Negativo usa startup_time.
@export var trigger_time: float = -1.0

@export_group("Apresentação")
## Estilo da animação procedural: jab, heavy, sweep, side, belly, cast, roll, dash...
@export var anim_style: String = "jab"
@export var cooldown: float = 0.0
@export_multiline var cutscene_text: String = ""
@export var sfx: String = "hit"


## Duração "de projeto" do golpe (sem contar extensões de projéteis).
func total_time() -> float:
	return maxf(0.0, startup_time) + maxf(0.0, active_time) + maxf(0.0, recovery_time)


## Duração real da animação. Inclui o último projétil e o gatilho de efeito.
func animation_length() -> float:
	var length := total_time()
	if projectile_count > 0:
		var last_spawn := startup_time + float(projectile_count - 1) * projectile_interval
		length = maxf(length, last_spawn + 0.28)
	var trigger := trigger_time if trigger_time >= 0.0 else startup_time
	if effect != "":
		length = maxf(length, trigger + 0.26)
	return maxf(length, 0.16)


func get_advance_start() -> float:
	return startup_time if advance_start < 0.0 else advance_start


func get_advance_end() -> float:
	var default_end := startup_time + active_time
	return default_end if advance_end < 0.0 else advance_end


func get_trigger_time() -> float:
	return startup_time if trigger_time < 0.0 else trigger_time
