extends SceneTree
## Gera todos os Resources (.tres) do jogo: golpes base, upgrades, ataques de bosses,
## BossData e UpgradeData. Rode com:
##   Godot --headless --path . -s res://tools/build_data.gd

const BASE_DIR := "res://resources/attacks/base/"
const UP_ATTACK_DIR := "res://resources/attacks/upgrades/"
const BOSS_ATTACK_DIR := "res://resources/attacks/bosses/"
const UPGRADE_DIR := "res://resources/upgrades/"
const BOSS_DIR := "res://resources/bosses/"


func _init() -> void:
	for dir in [BASE_DIR, UP_ATTACK_DIR, BOSS_ATTACK_DIR, UPGRADE_DIR, BOSS_DIR]:
		DirAccess.make_dir_recursive_absolute(dir)
	_build_base_attacks()
	_build_upgrades()
	_build_bosses()
	print("[build_data] Recursos gerados com sucesso.")
	quit()


func _save(res: Resource, path: String) -> Resource:
	var err := ResourceSaver.save(res, path)
	if err != OK:
		push_error("Falha ao salvar %s (erro %d)" % [path, err])
	else:
		res.take_over_path(path)
	return res


func _attack(id: String, display_name: String, description: String, damage: float, kb: Vector2,
		startup: float, active: float, recovery: float, opts: Dictionary = {}) -> AttackData:
	var a := AttackData.new()
	a.id = id
	a.display_name = display_name
	a.description = description
	a.damage = damage
	a.knockback = kb
	a.startup_time = startup
	a.active_time = active
	a.recovery_time = recovery
	for key in opts.keys():
		a.set(key, opts[key])
	return a


func _build_base_attacks() -> void:
	var jab := _attack("jab", "Jab e Direto",
		"Golpe normal fraco e rápido. Ótimo para abrir combos e interromper investidas.",
		6.0, Vector2(170, -40), 0.10, 0.08, 0.16, {
			"hitstun": 0.22, "blockstun": 0.14,
			"hitbox_offset": Vector2(96, -112), "hitbox_size": Vector2(108, 58),
			"anim_style": "jab", "sfx": "hit",
		})
	_save(jab, BASE_DIR + "jab.tres")

	var chute := _attack("chute_frontal", "Chute frontal",
		"Golpe pesado: dano maior e mais lento, com bom empurrão.",
		13.0, Vector2(300, -150), 0.22, 0.10, 0.36, {
			"hitstun": 0.38, "blockstun": 0.22,
			"hitbox_offset": Vector2(112, -100), "hitbox_size": Vector2(128, 74),
			"anim_style": "heavy", "sfx": "hit",
		})
	_save(chute, BASE_DIR + "chute_frontal.tres")

	var rasteira := _attack("rasteira", "Rasteira",
		"Normal + agachado: derruba o oponente e abre espaço.",
		9.0, Vector2(230, -270), 0.18, 0.10, 0.38, {
			"hitstun": 0.40, "blockstun": 0.20, "knockdown": true, "knockdown_time": 0.95,
			"block_damage_ratio": 0.20,
			"hitbox_offset": Vector2(100, -42), "hitbox_size": Vector2(142, 52),
			"anim_style": "sweep", "sfx": "hit",
		})
	_save(rasteira, BASE_DIR + "rasteira.tres")

	var lateral := _attack("chute_lateral", "Chute lateral",
		"Pesado + agachado: dano médio e alcance maior.",
		10.0, Vector2(360, -110), 0.16, 0.09, 0.27, {
			"hitstun": 0.32, "blockstun": 0.18,
			"hitbox_offset": Vector2(128, -106), "hitbox_size": Vector2(152, 66),
			"anim_style": "side", "sfx": "hit",
		})
	_save(lateral, BASE_DIR + "chute_lateral.tres")

	var barrigada := _attack("barrigada", "Barrigada",
		"Normal + Pesado juntos: avanço rápido que agarra o inimigo e o arremessa até o limite da arena. Dano alto, impossível de bloquear e de cancelar.",
		24.0, Vector2(300, -280), 0.14, 0.34, 0.38, {
			"hitstun": 0.45, "blockstun": 0.20,
			"blockable": false, "uninterruptible": true, "uses_special_state": true,
			"advance_speed": 1150.0, "advance_start": 0.14, "advance_end": 0.48,
			"hitbox_offset": Vector2(94, -104), "hitbox_size": Vector2(116, 108),
			"anim_style": "belly", "effect": "barrigada",
			"effect_params": {"wall_knockback": Vector2(210, -330)},
			"cutscene_text": "BARRIGADA! O Gustavo avança sem parar e arremessa o inimigo até a parede da arena.",
			"sfx": "dash",
		})
	_save(barrigada, BASE_DIR + "barrigada.tres")


func _build_upgrades() -> void:
	# --- Hambúrguer (substitui Barrigada / slot special) ---
	var hamb_attack := _attack("hamburguer", "Hambúrguer",
		"Devora um hambúrguer e fica invulnerável por 10 segundos.",
		0.0, Vector2.ZERO, 0.20, 0.0, 0.55, {
			"uses_special_state": true, "effect": "hamburguer",
			"effect_params": {"duration": 10.0}, "trigger_time": 0.20,
			"anim_style": "summon", "sfx": "buff",
			"cutscene_text": "HORA DO LANCHE! Imune a dano por 10 segundos.",
		})
	_save(hamb_attack, UP_ATTACK_DIR + "hamburguer.tres")
	var hamb := UpgradeData.new()
	hamb.id = "hamburguer"
	hamb.display_name = "Hambúrguer"
	hamb.description = "Substitui a Barrigada. Ao usar, o Gustavo come um hambúrguer e fica invulnerável por 10 s. Recarga de 15 s (equilíbrio)."
	hamb.slot = "special"
	hamb.price = 280
	hamb.cooldown = 15.0
	hamb.color = Color("#ffb347")
	hamb.icon_text = "HB"
	hamb.base_attack_name = "Barrigada"
	hamb.base_input_hint = "Normal + Pesado"
	hamb.cutscene_text = "HORA DO LANCHE!\nInvulnerável por 10 segundos."
	hamb.attack = hamb_attack
	_save(hamb, UPGRADE_DIR + "hamburguer.tres")

	# --- Suor Laser (substitui Pesado / slot heavy) ---
	var suor_attack := _attack("suor_laser", "Suor Laser",
		"Dois tiros de suor em sequência. Recarga de 10 s.",
		7.0, Vector2(160, -40), 0.16, 0.0, 0.56, {
			"hitstun": 0.22, "blockstun": 0.15,
			"uses_special_state": true, "effect": "sweat_shots",
			"projectile_count": 2, "projectile_interval": 0.18,
			"projectile_speed": 1000.0, "projectile_style": "sweat", "projectile_size": 16.0,
			"anim_style": "sweat", "sfx": "cast",
			"cutscene_text": "SUOR LASER! Dois tiros de suor em alta velocidade.",
		})
	_save(suor_attack, UP_ATTACK_DIR + "suor_laser.tres")
	var suor := UpgradeData.new()
	suor.id = "suor_laser"
	suor.display_name = "Suor Laser"
	suor.description = "Substitui o Chute frontal. Dispara dois tiros de suor (projéteis) que atravessam a arena. Recarga de 10 s."
	suor.slot = "heavy"
	suor.price = 240
	suor.cooldown = 10.0
	suor.color = Color("#5fd7ff")
	suor.icon_text = "SL"
	suor.base_attack_name = "Chute frontal"
	suor.base_input_hint = "Pesado"
	suor.cutscene_text = "SUOR LASER!\nDois tiros de suor. Recarga: 10 s."
	suor.attack = suor_attack
	_save(suor, UPGRADE_DIR + "suor_laser.tres")

	# --- Disparada (substitui Chute lateral / slot crouch_heavy) ---
	var disp_attack := _attack("disparada", "Disparada",
		"Rola pela arena atropelando quem estiver no caminho. Recarga de 30 s.",
		15.0, Vector2(430, -190), 0.12, 0.50, 0.28, {
			"hitstun": 0.45, "blockstun": 0.25, "knockdown": true, "knockdown_time": 1.0,
			"block_damage_ratio": 0.20, "uninterruptible": true, "uses_special_state": true,
			"advance_speed": 760.0, "advance_start": 0.12, "advance_end": 0.62,
			"hitbox_offset": Vector2(42, -78), "hitbox_size": Vector2(110, 112),
			"anim_style": "roll", "sfx": "dash",
			"cutscene_text": "DISPARADA! Ninguém fica de pé no caminho.",
		})
	_save(disp_attack, UP_ATTACK_DIR + "disparada.tres")
	var disp := UpgradeData.new()
	disp.id = "disparada"
	disp.display_name = "Disparada"
	disp.description = "Substitui o Chute lateral. O Gustavo rola para a frente e atropela quem estiver no caminho, derrubando o alvo. Recarga de 30 s."
	disp.slot = "crouch_heavy"
	disp.price = 320
	disp.cooldown = 30.0
	disp.color = Color("#ff8a3d")
	disp.icon_text = "DP"
	disp.base_attack_name = "Chute lateral"
	disp.base_input_hint = "Pesado + agachado"
	disp.cutscene_text = "DISPARADA!\nRole e atropele tudo. Recarga: 30 s."
	disp.attack = disp_attack
	_save(disp, UPGRADE_DIR + "disparada.tres")

	# --- Golpe Lagado (substitui Normal / slot light) ---
	var lag_attack := _attack("golpe_lagado", "Golpe Lagado",
		"Fica parado por 2 s enquanto você digita ataques e combos. Depois, tudo é executado em sequência, ignorando recargas e restrições. Recarga de 1 min.",
		0.0, Vector2.ZERO, 0.0, 0.0, 2.0, {
			"uninterruptible": true, "uses_special_state": true,
			"effect": "lag", "anim_style": "lag", "sfx": "special",
			"cutscene_text": "GOLPE LAGADO! Digite seus ataques durante 2 segundos. Eles serão executados em sequência.",
		})
	_save(lag_attack, UP_ATTACK_DIR + "golpe_lagado.tres")
	var lag := UpgradeData.new()
	lag.id = "golpe_lagado"
	lag.display_name = "Golpe Lagado"
	lag.description = "Substitui o Normal. O Gustavo fica parado por 2 s. Durante esse tempo, cada ataque ou combo pressionado entra numa fila e é executado em sequência ao final, ignorando recargas. O Gustavo leva dano, mas não pode cancelar. Recarga de 1 min."
	lag.slot = "light"
	lag.price = 360
	lag.cooldown = 60.0
	lag.color = Color("#a78bfa")
	lag.icon_text = "GL"
	lag.base_attack_name = "Jab e Direto"
	lag.base_input_hint = "Normal"
	lag.cutscene_text = "GOLPE LAGADO!\nDigite os comandos. Eles saem em 2 s. Recarga: 1 min."
	lag.attack = lag_attack
	_save(lag, UPGRADE_DIR + "golpe_lagado.tres")

	# --- Pombo Médico (substitui Rasteira / slot crouch_light) ---
	var pombo_attack := _attack("pombo_medico", "Pombo Médico",
		"Um pombo de terno branco de médico cura o Gustavo aos poucos por 10 s. Recarga de 30 s.",
		0.0, Vector2.ZERO, 0.20, 0.0, 0.55, {
			"uses_special_state": true, "effect": "pombo",
			"effect_params": {"duration": 10.0, "heal_per_second": 3.5}, "trigger_time": 0.20,
			"anim_style": "summon", "sfx": "heal",
			"cutscene_text": "POMBO MÉDICO! Cura gradual de 35 de vida em 10 segundos.",
		})
	_save(pombo_attack, UP_ATTACK_DIR + "pombo_medico.tres")
	var pombo := UpgradeData.new()
	pombo.id = "pombo_medico"
	pombo.display_name = "Pombo Médico"
	pombo.description = "Substitui a Rasteira. Um pombo de terno branco de médico acompanha o Gustavo e cura 35 de vida aos poucos, durante 10 s. Recarga de 30 s."
	pombo.slot = "crouch_light"
	pombo.price = 260
	pombo.cooldown = 30.0
	pombo.color = Color("#7ef7b0")
	pombo.icon_text = "PM"
	pombo.base_attack_name = "Rasteira"
	pombo.base_input_hint = "Normal + agachado"
	pombo.cutscene_text = "POMBO MÉDICO!\nCura gradual por 10 s. Recarga: 30 s."
	pombo.attack = pombo_attack
	_save(pombo, UPGRADE_DIR + "pombo_medico.tres")


func _boss_attack(id: String, display_name: String, description: String, damage: float, kb: Vector2,
		startup: float, active: float, recovery: float, cooldown: float, style: String, opts: Dictionary = {}) -> AttackData:
	var base_opts := {
		"uses_special_state": true, "cooldown": cooldown, "anim_style": style,
		"sfx": "cast" if (active <= 0.0 and not opts.has("hitbox_size")) else "hit",
	}
	for key in opts.keys():
		base_opts[key] = opts[key]
	var a := _attack(id, display_name, description, damage, kb, startup, active, recovery, base_opts)
	_save(a, BOSS_ATTACK_DIR + id + ".tres")
	return a


func _build_bosses() -> void:
	var attacks: Dictionary = {}

	# 1. Matemática
	attacks["math_equacao"] = _boss_attack("math_equacao", "Equação Letal",
		"Dispara uma equação que resolve o seu dano.", 9.0, Vector2(260, -90), 0.38, 0.0, 0.48, 4.2, "cast", {
			"hitstun": 0.30, "blockstun": 0.20,
			"projectile_count": 1, "projectile_interval": 0.18, "projectile_speed": 520.0,
			"projectile_style": "math", "projectile_size": 25.0, "projectile_spread": 0.0,
		})
	attacks["math_regra_tres"] = _boss_attack("math_regra_tres", "Regra de Três",
		"Três projéteis em leque para dividir a sua atenção.", 7.0, Vector2(220, -70), 0.46, 0.0, 0.66, 6.0, "cast", {
			"hitstun": 0.24, "blockstun": 0.16,
			"projectile_count": 3, "projectile_interval": 0.14, "projectile_speed": 560.0,
			"projectile_style": "math", "projectile_size": 19.0, "projectile_spread": 18.0,
		})

	# 2. Português
	attacks["port_crase"] = _boss_attack("port_crase", "Crase Proibida",
		"Golpe longo e derrubador. A crase é proibida, mas o dano é permitido.", 14.0, Vector2(430, -170), 0.30, 0.12, 0.42, 4.0, "heavy", {
			"hitstun": 0.40, "blockstun": 0.24, "knockdown": true, "knockdown_time": 1.0,
			"hitbox_offset": Vector2(130, -100), "hitbox_size": Vector2(172, 76), "sfx": "hit",
		})
	attacks["port_verbo"] = _boss_attack("port_verbo", "Verbo Irregular",
		"Um projétil imprevisível que conjuga o seu nocaute.", 10.0, Vector2(280, -80), 0.36, 0.0, 0.52, 4.8, "cast", {
			"hitstun": 0.30, "blockstun": 0.20,
			"projectile_count": 1, "projectile_interval": 0.18, "projectile_speed": 600.0,
			"projectile_style": "word", "projectile_size": 29.0,
		})

	# 3. I.A
	attacks["ia_prompt"] = _boss_attack("ia_prompt", "Prompt Injection",
		"Um projétil rápido que tenta reescrever as suas ordens.", 10.0, Vector2(260, -80), 0.28, 0.0, 0.50, 4.2, "cast", {
			"hitstun": 0.30, "blockstun": 0.20,
			"projectile_count": 1, "projectile_interval": 0.18, "projectile_speed": 840.0,
			"projectile_style": "ai", "projectile_size": 23.0,
		})
	attacks["ia_alucinacao"] = _boss_attack("ia_alucinacao", "Alucinação",
		"Teleporta para as suas costas e ataca com uma investida.", 15.0, Vector2(380, -210), 0.24, 0.14, 0.44, 5.8, "dash", {
			"hitstun": 0.40, "blockstun": 0.25, "knockdown": true, "knockdown_time": 1.05,
			"advance_speed": 900.0, "advance_start": 0.24, "advance_end": 0.38,
			"hitbox_offset": Vector2(80, -105), "hitbox_size": Vector2(108, 82),
			"effect": "teleport", "effect_params": {"behind": true}, "sfx": "hit",
		})

	# 4. Educação Física
	attacks["edf_apito"] = _boss_attack("edf_apito", "Apito Ensurdecedor",
		"Uma onda de choque ao redor do professor. Afaste-se quando ouvir o apito.", 10.0, Vector2(420, -170), 0.42, 0.0, 0.58, 5.4, "cast", {
			"hitstun": 0.34, "blockstun": 0.20,
			"effect": "shockwave", "trigger_time": 0.42,
			"effect_params": {"radius": 210.0, "delay": 0.30, "color": Color("#22d3ee")},
		})
	attacks["edf_flexao"] = _boss_attack("edf_flexao", "Flexão Explosiva",
		"Uma flexão que vira uma investida derrubadora.", 14.0, Vector2(420, -190), 0.32, 0.28, 0.48, 5.0, "roll", {
			"hitstun": 0.40, "blockstun": 0.24, "knockdown": true, "knockdown_time": 1.05,
			"advance_speed": 820.0, "advance_start": 0.32, "advance_end": 0.60,
			"hitbox_offset": Vector2(36, -76), "hitbox_size": Vector2(122, 112), "sfx": "dash",
		})

	# 5. Banco de Dados
	attacks["bd_query"] = _boss_attack("bd_query", "Query Pesada",
		"Um projétil lento, grande e doloroso. Não tente passar por cima.", 15.0, Vector2(360, -150), 0.52, 0.0, 0.58, 5.2, "cast", {
			"hitstun": 0.40, "blockstun": 0.25,
			"projectile_count": 1, "projectile_interval": 0.18, "projectile_speed": 380.0,
			"projectile_style": "db", "projectile_size": 35.0,
		})
	attacks["bd_deadlock"] = _boss_attack("bd_deadlock", "Deadlock",
		"Um golpe impossível de bloquear. Saia do alcance ou pule.", 16.0, Vector2(380, -200), 0.44, 0.12, 0.52, 6.5, "heavy", {
			"hitstun": 0.45, "blockstun": 0.25, "knockdown": true, "knockdown_time": 1.1,
			"blockable": false,
			"hitbox_offset": Vector2(108, -100), "hitbox_size": Vector2(138, 88), "sfx": "slam",
		})

	# 6. Front-End
	attacks["fe_marreta"] = _boss_attack("fe_marreta", "Marreta de CSS",
		"Um golpe pesado de marreta, com direito a queda.", 16.0, Vector2(380, -230), 0.34, 0.12, 0.50, 4.2, "heavy", {
			"hitstun": 0.42, "blockstun": 0.25, "knockdown": true, "knockdown_time": 1.1,
			"hitbox_offset": Vector2(112, -100), "hitbox_size": Vector2(138, 94), "sfx": "slam",
		})
	attacks["fe_popup"] = _boss_attack("fe_popup", "Pop-up Infinito",
		"Três pop-ups em leque. Feche todos ou bloqueie.", 8.0, Vector2(220, -70), 0.34, 0.0, 0.70, 5.4, "cast", {
			"hitstun": 0.24, "blockstun": 0.16,
			"projectile_count": 3, "projectile_interval": 0.18, "projectile_speed": 560.0,
			"projectile_style": "css", "projectile_size": 21.0, "projectile_spread": 24.0,
		})

	# 7. Back-End
	attacks["be_erro500"] = _boss_attack("be_erro500", "Erro 500",
		"Uma falha no servidor cai bem onde você está. Saia do círculo vermelho.", 16.0, Vector2(300, -240), 0.46, 0.0, 0.62, 5.0, "cast", {
			"hitstun": 0.40, "blockstun": 0.25,
			"effect": "ground_aoe", "trigger_time": 0.46,
			"effect_params": {"radius": 88.0, "delay": 0.58, "color": Color("#ef4444")},
		})
	attacks["be_requisicao"] = _boss_attack("be_requisicao", "Requisição Perdida",
		"Um pacote de dados perdido que viaja em linha reta.", 12.0, Vector2(300, -100), 0.40, 0.0, 0.52, 4.4, "cast", {
			"hitstun": 0.34, "blockstun": 0.22,
			"projectile_count": 1, "projectile_interval": 0.18, "projectile_speed": 500.0,
			"projectile_style": "api", "projectile_size": 27.0,
		})

	# 8. Versionamento de Código
	attacks["git_force"] = _boss_attack("git_force", "Git Push --Force",
		"Uma investida que sobrescreve tudo no caminho.", 14.0, Vector2(470, -190), 0.34, 0.30, 0.50, 5.0, "dash", {
			"hitstun": 0.42, "blockstun": 0.25, "knockdown": true, "knockdown_time": 1.05,
			"advance_speed": 980.0, "advance_start": 0.34, "advance_end": 0.64,
			"hitbox_offset": Vector2(50, -100), "hitbox_size": Vector2(102, 102), "sfx": "dash",
		})
	attacks["git_merge"] = _boss_attack("git_merge", "Merge Conflict",
		"Dois projéteis em direções próximas. Resolva o conflito rápido.", 9.0, Vector2(260, -80), 0.32, 0.0, 0.64, 4.8, "cast", {
			"hitstun": 0.28, "blockstun": 0.18,
			"projectile_count": 2, "projectile_interval": 0.16, "projectile_speed": 700.0,
			"projectile_style": "git", "projectile_size": 23.0, "projectile_spread": 16.0,
		})

	# 9. Mobile
	attacks["mob_notificacao"] = _boss_attack("mob_notificacao", "Notificação Fantasma",
		"Uma rajada de três notificações rápidas.", 6.0, Vector2(180, -60), 0.26, 0.0, 0.64, 4.4, "cast", {
			"hitstun": 0.20, "blockstun": 0.14,
			"projectile_count": 3, "projectile_interval": 0.11, "projectile_speed": 760.0,
			"projectile_style": "mobile", "projectile_size": 18.0, "projectile_spread": 20.0,
		})
	attacks["mob_tela"] = _boss_attack("mob_tela", "Tela Trincada",
		"Uma joelhada em investida que derruba e trinca tudo.", 14.0, Vector2(370, -200), 0.24, 0.18, 0.40, 4.6, "dash", {
			"hitstun": 0.40, "blockstun": 0.24, "knockdown": true, "knockdown_time": 1.0,
			"advance_speed": 720.0, "advance_start": 0.24, "advance_end": 0.42,
			"hitbox_offset": Vector2(76, -100), "hitbox_size": Vector2(112, 88), "sfx": "hit",
		})

	# 10. Multidisciplinar
	attacks["multi_prova"] = _boss_attack("multi_prova", "Prova Surpresa",
		"Cinco projéteis em leque. Uma prova surpresa de todas as matérias.", 7.0, Vector2(220, -80), 0.38, 0.0, 0.80, 6.4, "cast", {
			"hitstun": 0.24, "blockstun": 0.16,
			"projectile_count": 5, "projectile_interval": 0.10, "projectile_speed": 620.0,
			"projectile_style": "multi", "projectile_size": 19.0, "projectile_spread": 36.0,
		})
	attacks["multi_grupo"] = _boss_attack("multi_grupo", "Trabalho em Grupo",
		"Uma onda de choque gigante que cobra a participação de todos.", 13.0, Vector2(460, -200), 0.50, 0.0, 0.62, 6.8, "cast", {
			"hitstun": 0.38, "blockstun": 0.24,
			"effect": "shockwave", "trigger_time": 0.50,
			"effect_params": {"radius": 245.0, "delay": 0.32, "color": Color("#f472b6")},
		})

	var configs: Array = [
		{
			"id": "matematica", "name": "Matemática", "emblem": "MAT", "color": Color("#f59e0b"),
			"hp": 58.0, "speed": 210.0, "range": 122.0, "ai": 1, "coins": 150,
			"attacks": ["math_equacao", "math_regra_tres"],
			"desc": "A rainha das ciências cobra resultado. Errar uma conta aqui custa caro.",
			"intro": "Some seus esforços... ou seja dividido por zero!",
		},
		{
			"id": "portugues", "name": "Português", "emblem": "PORT", "color": Color("#ef4444"),
			"hp": 64.0, "speed": 215.0, "range": 128.0, "ai": 2, "coins": 170,
			"attacks": ["port_crase", "port_verbo"],
			"desc": "Palavras certeiras e uma crase proibida. Cuide da concordância e da vida.",
			"intro": "A vírgula é facultativa. O seu nocaute, não.",
		},
		{
			"id": "ia", "name": "I.A", "emblem": "IA", "color": Color("#a855f7"),
			"hp": 70.0, "speed": 220.0, "range": 130.0, "ai": 3, "coins": 190,
			"attacks": ["ia_prompt", "ia_alucinacao"],
			"desc": "Uma inteligência que aprendeu todos os seus movimentos. E que adora uma alucinação.",
			"intro": "Processando resposta... resultado: derrota do aluno.",
		},
		{
			"id": "edfisica", "name": "Educação Física", "emblem": "ED.F", "color": Color("#22c55e"),
			"hp": 76.0, "speed": 230.0, "range": 125.0, "ai": 4, "coins": 210,
			"attacks": ["edf_apito", "edf_flexao"],
			"desc": "Aqui não tem cadeira. Só apito, flexão e muito fôlego.",
			"intro": "Aquecimento? O aquecimento era a prova anterior.",
		},
		{
			"id": "banco_dados", "name": "Banco de Dados", "emblem": "BD", "color": Color("#14b8a6"),
			"hp": 82.0, "speed": 205.0, "range": 128.0, "ai": 5, "coins": 230,
			"attacks": ["bd_query", "bd_deadlock"],
			"desc": "Consultas pesadas e travas que parecem não ter fim. Cuidado com o Deadlock.",
			"intro": "SELECT * FROM aluno WHERE aprovado = true; resultado: nenhuma linha.",
		},
		{
			"id": "frontend", "name": "Front-End", "emblem": "FE", "color": Color("#ec4899"),
			"hp": 88.0, "speed": 225.0, "range": 130.0, "ai": 6, "coins": 250,
			"attacks": ["fe_marreta", "fe_popup"],
			"desc": "Tudo precisa ficar bonito e alinhado. Menos o seu rosto depois da marreta.",
			"intro": "Pop-ups infinitos. Centralize a defesa ou quebre.",
		},
		{
			"id": "backend", "name": "Back-End", "emblem": "BE", "color": Color("#3b82f6"),
			"hp": 94.0, "speed": 215.0, "range": 126.0, "ai": 7, "coins": 270,
			"attacks": ["be_erro500", "be_requisicao"],
			"desc": "O servidor cai, a requisição se perde e o erro 500 cai na sua cabeça.",
			"intro": "Erro 500: o seu pedido de aprovação não pôde ser processado.",
		},
		{
			"id": "versionamento", "name": "Versionamento de Código", "emblem": "GIT", "color": Color("#f97316"),
			"hp": 100.0, "speed": 235.0, "range": 130.0, "ai": 8, "coins": 290,
			"attacks": ["git_force", "git_merge"],
			"desc": "Um push forçado muda tudo de lugar. Resolva o merge antes que ele resolva você.",
			"intro": "git push --force origin aprovacao. Histórico reescrito, futuro incerto.",
		},
		{
			"id": "mobile", "name": "Mobile", "emblem": "MOB", "color": Color("#06b6d4"),
			"hp": 106.0, "speed": 240.0, "range": 126.0, "ai": 9, "coins": 310,
			"attacks": ["mob_notificacao", "mob_tela"],
			"desc": "Rápido, responsivo e cheio de notificações. A tela pode trincar.",
			"intro": "Nova notificação: você foi notificado demais.",
		},
		{
			"id": "multidisciplinar", "name": "Multidisciplinar", "emblem": "MULTI", "color": Color("#eab308"),
			"hp": 114.0, "speed": 225.0, "range": 132.0, "ai": 10, "coins": 330,
			"attacks": ["multi_prova", "multi_grupo"],
			"desc": "Todas as matérias em uma só prova. E você não estudou para o trabalho em grupo.",
			"intro": "Prova surpresa! Cinco questões em leque e um trabalho em grupo.",
		},
		{
			"id": "boletim", "name": "Boletim Escolar", "emblem": "BOL", "color": Color("#e11d48"),
			"hp": 132.0, "speed": 245.0, "range": 135.0, "ai": 11, "coins": 500,
			"attacks": [],
			"desc": "O relatório final que decide tudo. Absorveu as dez matérias e agora usa todos os golpes contra você.",
			"intro": "Dez matérias. Um único boletim. A aprovação depende desta luta.",
		},
	]

	var all_subject_attacks: Array[AttackData] = []
	for cfg in configs:
		var id: String = cfg["id"]
		var is_final: bool = id == "boletim"
		var boss := BossData.new()
		boss.id = id
		boss.display_name = cfg["name"]
		boss.subject_name = cfg["name"]
		boss.description = cfg["desc"]
		boss.intro_text = cfg["intro"]
		boss.texture_path = "res://assets/sprites/bosses/%s.svg" % id
		boss.arena_scene_path = "res://scenes/arenas/arena_%s.tscn" % id
		boss.arena_bg_path = "res://assets/backgrounds/arena_%s.svg" % id
		boss.arena_fg_path = "res://assets/backgrounds/arena_%s_fg.svg" % id
		boss.theme_color = cfg["color"]
		boss.emblem_text = cfg["emblem"]
		boss.max_health = cfg["hp"]
		boss.move_speed = cfg["speed"]
		boss.attack_range = cfg["range"]
		boss.ai_level = cfg["ai"]
		boss.coin_reward = cfg["coins"]
		boss.level_reward = 1
		boss.is_final_boss = is_final
		var list: Array[AttackData] = []
		if is_final:
			for atk in all_subject_attacks:
				list.append(atk)
		else:
			for key in cfg["attacks"]:
				var atk: AttackData = attacks[str(key)]
				list.append(atk)
				all_subject_attacks.append(atk)
		boss.special_attacks = list
		_save(boss, BOSS_DIR + id + ".tres")
