extends Control
## Menu principal: Novo Jogo, Continuar, Loja, Configurações e Sair.

signal new_game_requested
signal continue_requested
signal shop_requested
signal settings_requested
signal quit_requested

var _continue_button: Button = null
var _save_hint: Label = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _build() -> void:
	# Arte de capa oficial (capa à direita; fundo escuro composto em tools/make_cover.gd).
	UIKit.add_backdrop(self, "res://assets/ui/menu_cover.png", Color(0.015, 0.025, 0.075, 0.18))

	# Faixa escura à esquerda para leitura do título e dos botões.
	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.025, 0.07, 0.80)
	shade.position = Vector2(0, 0)
	shade.size = Vector2(590, 720)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var line := ColorRect.new()
	line.color = Color(1.0, 0.54, 0.24, 0.85)
	line.position = Vector2(586, 0)
	line.size = Vector2(4, 720)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(line)
	# Base escura para o rodapé.
	var base := ColorRect.new()
	base.color = Color(0.015, 0.025, 0.07, 0.55)
	base.position = Vector2(590, 600)
	base.size = Vector2(690, 120)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 50)
	margin.add_theme_constant_override("margin_right", 34)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 22)
	add_child(margin)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	margin.add_child(outer)

	# Topo: chip da campanha + tecnologia.
	var top := HBoxContainer.new()
	outer.add_child(top)
	var chip := UIKit.make_panel(Color(0.96, 0.62, 0.04, 0.16), UIKit.COL_ACCENT, 10, 2, 6)
	chip.add_child(UIKit.make_label("CAMPANHA SINGLE PLAYER  ·  10 MATÉRIAS + BOLETIM", 12, UIKit.COL_GOLD))
	top.add_child(chip)
	var top_spacer := Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(top_spacer)
	var tech := UIKit.make_label("GODOT 4  ·  PC  ·  TECLADO + GAMEPAD", 12, Color(0.82, 0.86, 0.96, 0.8))
	top.add_child(tech)

	# Título.
	var title_box := VBoxContainer.new()
	title_box.add_theme_constant_override("separation", 0)
	outer.add_child(title_box)
	title_box.add_child(UIKit.make_label("A BATALHA PELA", 17, UIKit.COL_GOLD, 4))
	var title := UIKit.make_title("APROVAÇÃO", 72, UIKit.COL_TEXT, 12)
	title_box.add_child(title)
	var vs_row := HBoxContainer.new()
	vs_row.add_theme_constant_override("separation", 12)
	title_box.add_child(vs_row)
	vs_row.add_child(UIKit.make_title("GUSTAVO", 38, UIKit.COL_ACCENT, 8))
	vs_row.add_child(UIKit.make_title("VS.", 22, UIKit.COL_MUTED, 6))
	vs_row.add_child(UIKit.make_title("BOLETIM ESCOLAR", 30, Color("#ff6b7a"), 8))
	var subtitle := UIKit.make_label("Um estudante. Dez matérias. Um boletim que decide tudo.\nLute, suba de nível, compre upgrades e conquiste a aprovação.", 15, Color(0.85, 0.89, 0.99, 0.9))
	subtitle.add_theme_constant_override("line_spacing", 4)
	title_box.add_child(subtitle)

	var mid_spacer := Control.new()
	mid_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(mid_spacer)

	# Botões.
	var buttons := VBoxContainer.new()
	buttons.add_theme_constant_override("separation", 9)
	buttons.custom_minimum_size = Vector2(360, 0)
	buttons.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	outer.add_child(buttons)

	var new_btn := UIKit.make_button("NOVO JOGO", UIKit.COL_ACCENT, 21, 360, 50)
	new_btn.pressed.connect(func() -> void: new_game_requested.emit())
	buttons.add_child(new_btn)

	_continue_button = UIKit.make_button("CONTINUAR", UIKit.COL_CYAN, 21, 360, 50)
	_continue_button.pressed.connect(func() -> void: continue_requested.emit())
	buttons.add_child(_continue_button)

	var shop_btn := UIKit.make_button("LOJA", UIKit.COL_GOLD, 21, 360, 50)
	shop_btn.pressed.connect(func() -> void: shop_requested.emit())
	buttons.add_child(shop_btn)

	var settings_btn := UIKit.make_button("CONFIGURAÇÕES", UIKit.COL_SECONDARY, 21, 360, 50)
	settings_btn.pressed.connect(func() -> void: settings_requested.emit())
	buttons.add_child(settings_btn)

	var quit_btn := UIKit.make_button("SAIR", Color("#b84a55"), 19, 360, 44)
	quit_btn.pressed.connect(func() -> void: quit_requested.emit())
	buttons.add_child(quit_btn)

	_save_hint = UIKit.make_label("", 13, UIKit.COL_MUTED)
	buttons.add_child(_save_hint)

	var small_spacer := Control.new()
	small_spacer.custom_minimum_size = Vector2(0, 4)
	outer.add_child(small_spacer)

	# Rodapé.
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 16)
	outer.add_child(footer)
	footer.add_child(UIKit.make_label("v1.0  ·  Progresso salvo automaticamente em 3 espaços", 12, Color(0.65, 0.72, 0.88, 0.8)))
	# (O canto direito do rodapé fica livre para o cartão de dica.)

	# Cartão de dica no canto inferior direito.
	var tip := UIKit.make_panel(Color(0.035, 0.055, 0.11, 0.90), UIKit.COL_BORDER, 14, 2, 14)
	tip.position = Vector2(806, 600)
	tip.size = Vector2(446, 96)
	add_child(tip)
	var tip_box := VBoxContainer.new()
	tip_box.add_theme_constant_override("separation", 4)
	tip.add_child(tip_box)
	tip_box.add_child(UIKit.make_label("DICA DE LUTA", 13, UIKit.COL_GOLD, 0, true))
	var tip_text := UIKit.make_label("Normal + Pesado = Barrigada: agarra e arremessa o boss até a parede.\nCada matéria tem 2 barras de vida e 2 golpes próprios.", 13, Color(0.85, 0.89, 0.98, 0.9))
	tip_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_box.add_child(tip_text)

	_refresh_saves()


func _refresh_saves() -> void:
	var count := 0
	var names: Array[String] = []
	for slot in range(SaveManager.SLOT_COUNT):
		var summary := SaveManager.get_slot_summary(slot)
		if summary["exists"]:
			count += 1
			var status := "concluída" if summary["completed"] else ("matéria %d/10" % int(summary["boss_number"]) if int(summary["boss_index"]) < 10 else "Boletim Escolar")
			names.append("Espaço %d: Nv %d, %s" % [slot + 1, int(summary["level"]), status])
	_continue_button.disabled = count == 0
	if count == 0:
		_continue_button.tooltip_text = "Nenhum save encontrado. Comece um Novo Jogo."
		_save_hint.text = "Nenhum save encontrado ainda. Escolha NOVO JOGO para começar."
	else:
		_continue_button.tooltip_text = "Escolher um save e continuar a campanha."
		_save_hint.text = "%d save(s) encontrado(s): %s" % [count, "  ·  ".join(names)]
