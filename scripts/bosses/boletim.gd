extends BossBase
## Boletim Escolar: boss final.
## Absorve as dez matérias e usa os DOIS golpes próprios de cada uma (20 no total).
## Na segunda barra, entra em uma forma que muda de cor e fica mais agressiva.

var _form_time: float = 0.0
var _form_index: int = 0


func _boss_id() -> String:
	return "boletim"


## Junta os ataques próprios de todas as matérias.
func _build_own_attacks() -> Array[AttackData]:
	var list: Array[AttackData] = []
	for subject_id in GameData.SUBJECT_IDS:
		var subject: BossData = GameData.boss_data(subject_id)
		if subject == null:
			continue
		for attack in subject.special_attacks:
			if attack != null:
				list.append(attack)
	if list.is_empty() and boss_data != null:
		for attack in boss_data.special_attacks:
			list.append(attack)
	return list


func get_phase_break_duration() -> float:
	return 1.55


func _pre_physics_hook(delta: float) -> void:
	super._pre_physics_hook(delta)
	if _phase >= 2 and not knocked_out:
		_form_time += delta
		if _form_time >= 0.9:
			_form_time = 0.0
			_form_index = (_form_index + 1) % GameData.SUBJECT_IDS.size()


func _get_sprite_tint() -> Color:
	if _phase < 2:
		return Color(1, 1, 1, 1)
	# Forma absorvida: alterna tons das matérias absorvidas.
	var subject: BossData = GameData.boss_data(GameData.SUBJECT_IDS[_form_index % GameData.SUBJECT_IDS.size()])
	var c: Color = subject.theme_color if subject != null else Color("#ff8a3d")
	return Color(0.78 + c.r * 0.22, 0.78 + c.g * 0.22, 0.78 + c.b * 0.22, 1.0)


func _on_phase_two_started() -> void:
	# Forma final: mais agressiva e com ataques próprios mais frequentes.
	if ai != null:
		ai.difficulty = minf(3.6, ai.difficulty + 0.25)
	move_speed *= 1.07
