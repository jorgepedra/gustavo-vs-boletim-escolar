extends SceneTree
## Gera a arte 2D desenhada em SVG (sem depender de texto do SVG: as letras são
## desenhadas como blocos, pois o importador de SVG da Godot não garante fontes).
## Rode com: Godot --headless --path . -s res://tools/generate_art.gd

const SPRITE_DIR := "res://assets/sprites/"
const BOSS_SPRITE_DIR := "res://assets/sprites/bosses/"
const BG_DIR := "res://assets/backgrounds/"

const FONT := {
	"A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
	"B": ["11110", "10001", "10001", "11110", "10001", "10001", "11110"],
	"C": ["01111", "10000", "10000", "10000", "10000", "10000", "01111"],
	"D": ["11110", "10001", "10001", "10001", "10001", "10001", "11110"],
	"E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
	"F": ["11111", "10000", "10000", "11110", "10000", "10000", "10000"],
	"G": ["01111", "10000", "10000", "10111", "10001", "10001", "01111"],
	"H": ["10001", "10001", "10001", "11111", "10001", "10001", "10001"],
	"I": ["11111", "00100", "00100", "00100", "00100", "00100", "11111"],
	"J": ["00111", "00010", "00010", "00010", "10010", "10010", "01100"],
	"K": ["10001", "10010", "10100", "11000", "10100", "10010", "10001"],
	"L": ["10000", "10000", "10000", "10000", "10000", "10000", "11111"],
	"M": ["10001", "11011", "10101", "10101", "10001", "10001", "10001"],
	"N": ["10001", "11001", "10101", "10011", "10001", "10001", "10001"],
	"O": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
	"P": ["11110", "10001", "10001", "11110", "10000", "10000", "10000"],
	"Q": ["01110", "10001", "10001", "10001", "10101", "10010", "01101"],
	"R": ["11110", "10001", "10001", "11110", "10100", "10010", "10001"],
	"S": ["01111", "10000", "10000", "01110", "00001", "00001", "11110"],
	"T": ["11111", "00100", "00100", "00100", "00100", "00100", "00100"],
	"U": ["10001", "10001", "10001", "10001", "10001", "10001", "01110"],
	"V": ["10001", "10001", "10001", "10001", "10001", "01010", "00100"],
	"W": ["10001", "10001", "10001", "10101", "10101", "11011", "10001"],
	"X": ["10001", "10001", "01010", "00100", "01010", "10001", "10001"],
	"Y": ["10001", "10001", "01010", "00100", "00100", "00100", "00100"],
	"Z": ["11111", "00001", "00010", "00100", "01000", "10000", "11111"],
	"0": ["01110", "10001", "10011", "10101", "11001", "10001", "01110"],
	"1": ["00100", "01100", "00100", "00100", "00100", "00100", "01110"],
	"2": ["01110", "10001", "00001", "00010", "00100", "01000", "11111"],
	"3": ["11110", "00001", "00001", "01110", "00001", "00001", "11110"],
	"4": ["00010", "00110", "01010", "10010", "11111", "00010", "00010"],
	"5": ["11111", "10000", "11110", "00001", "00001", "10001", "01110"],
	"6": ["01110", "10000", "10000", "11110", "10001", "10001", "01110"],
	"7": ["11111", "00001", "00010", "00100", "01000", "01000", "01000"],
	"8": ["01110", "10001", "10001", "01110", "10001", "10001", "01110"],
	"9": ["01110", "10001", "10001", "01111", "00001", "00001", "01110"],
	"+": ["00000", "00100", "00100", "11111", "00100", "00100", "00000"],
	"-": ["00000", "00000", "00000", "11111", "00000", "00000", "00000"],
	"=": ["00000", "00000", "11111", "00000", "11111", "00000", "00000"],
	"?": ["01110", "10001", "00001", "00010", "00100", "00000", "00100"],
	"!": ["00100", "00100", "00100", "00100", "00100", "00000", "00100"],
	"/": ["00001", "00010", "00010", "00100", "01000", "01000", "10000"],
	"<": ["00010", "00100", "01000", "10000", "01000", "00100", "00010"],
	">": ["01000", "00100", "00010", "00001", "00010", "00100", "01000"],
	"*": ["00000", "10101", "01110", "11111", "01110", "10101", "00000"],
	".": ["00000", "00000", "00000", "00000", "00000", "00000", "00100"],
	":": ["00000", "00100", "00000", "00000", "00000", "00100", "00000"],
	"_": ["00000", "00000", "00000", "00000", "00000", "00000", "11111"],
	"#": ["01010", "01010", "11111", "01010", "11111", "01010", "01010"],
	"(": ["00010", "00100", "01000", "01000", "01000", "00100", "00010"],
	")": ["01000", "00100", "00010", "00010", "00010", "00100", "01000"],
	"{": ["00010", "00100", "01000", "11000", "01000", "00100", "00010"],
	"}": ["01000", "00100", "00010", "00011", "00010", "00100", "01000"],
	",": ["00000", "00000", "00000", "00000", "00000", "00100", "01000"],
	"'": ["00100", "00100", "00000", "00000", "00000", "00000", "00000"],
	"^": ["00100", "01110", "10101", "00100", "00100", "00100", "00100"],
}

var BOSSES: Array = [
	{"id": "matematica", "name": "MATEMATICA", "emblem": "MAT", "primary": "#b45309", "secondary": "#f59e0b", "dark": "#3b1d06", "accent": "#fde047", "skin": "#e8b58c", "glove": "#fde68a", "cape": true, "head": "wizard", "weapon": "ruler"},
	{"id": "portugues", "name": "PORTUGUES", "emblem": "PORT", "primary": "#b91c1c", "secondary": "#f87171", "dark": "#3f0d12", "accent": "#fcd34d", "skin": "#e8b58c", "glove": "#fecaca", "cape": true, "head": "beret", "weapon": "pencil"},
	{"id": "ia", "name": "IA", "emblem": "IA", "primary": "#6d28d9", "secondary": "#c084fc", "dark": "#1e103f", "accent": "#67e8f9", "skin": "#c4b5fd", "glove": "#a78bfa", "cape": false, "head": "android", "weapon": "orb"},
	{"id": "edfisica", "name": "ED. FISICA", "emblem": "EDF", "primary": "#15803d", "secondary": "#4ade80", "dark": "#0b2a17", "accent": "#fde047", "skin": "#c98a63", "glove": "#22c55e", "cape": false, "head": "coach", "weapon": "whistle"},
	{"id": "banco_dados", "name": "BANCO DE DADOS", "emblem": "BD", "primary": "#0f766e", "secondary": "#2dd4bf", "dark": "#082a2b", "accent": "#99f6e4", "skin": "#5eead4", "glove": "#14b8a6", "cape": false, "head": "databot", "weapon": "database"},
	{"id": "frontend", "name": "FRONT-END", "emblem": "FE", "primary": "#be185d", "secondary": "#f472b6", "dark": "#3b0a22", "accent": "#fbcfe8", "skin": "#f1c7a5", "glove": "#f9a8d4", "cape": true, "head": "designer", "weapon": "hammer"},
	{"id": "backend", "name": "BACK-END", "emblem": "BE", "primary": "#1d4ed8", "secondary": "#60a5fa", "dark": "#0f1f4d", "accent": "#93c5fd", "skin": "#d7a57c", "glove": "#3b82f6", "cape": false, "head": "hoodie", "weapon": "laptop"},
	{"id": "versionamento", "name": "VERSIONAMENTO", "emblem": "GIT", "primary": "#c2410c", "secondary": "#fb923c", "dark": "#3a1607", "accent": "#fde68a", "skin": "#e0a57e", "glove": "#f97316", "cape": false, "head": "hardhat", "weapon": "branch"},
	{"id": "mobile", "name": "MOBILE", "emblem": "MOB", "primary": "#0e7490", "secondary": "#22d3ee", "dark": "#072b38", "accent": "#a5f3fc", "skin": "#67e8f9", "glove": "#06b6d4", "cape": false, "head": "phone", "weapon": "phone"},
	{"id": "multidisciplinar", "name": "MULTIDISCIPLINAR", "emblem": "MULTI", "primary": "#a16207", "secondary": "#facc15", "dark": "#382405", "accent": "#f472b6", "skin": "#e8b58c", "glove": "#fde047", "cape": true, "head": "jester", "weapon": "book"},
	{"id": "boletim", "name": "BOLETIM ESCOLAR", "emblem": "BOL", "primary": "#7f1d3a", "secondary": "#be123c", "dark": "#1c0710", "accent": "#fbbf24", "skin": "#f2e6cf", "glove": "#dc2626", "cape": true, "head": "report", "weapon": "claws", "final": true},
]

const INK := "#111526"


func _init() -> void:
	for dir in [SPRITE_DIR, BOSS_SPRITE_DIR, BG_DIR, "res://assets/ui/"]:
		DirAccess.make_dir_recursive_absolute(dir)
	_write(SPRITE_DIR + "gustavo.svg", _gustavo_svg())
	for cfg in BOSSES:
		_write(BOSS_SPRITE_DIR + str(cfg["id"]) + ".svg", _boss_svg(cfg))
		_write(BG_DIR + "arena_" + str(cfg["id"]) + ".svg", _arena_bg(cfg))
		_write(BG_DIR + "arena_" + str(cfg["id"]) + "_fg.svg", _arena_fg(cfg))
	_write("res://assets/ui/menu_fallback.svg", _menu_fallback_svg())
	print("[generate_art] SVGs gerados com sucesso.")
	quit()


func _write(path: String, content: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("Não foi possível escrever " + path)
		return
	f.store_string(content)
	f.close()


# ---------------------------------------------------------------------------
# Fonte de blocos (substitui <text> para funcionar em qualquer importador SVG)
# ---------------------------------------------------------------------------

func _text_width(text: String, cw: float, gap: float = 1.0) -> float:
	var w := 0.0
	for i in range(text.length()):
		var ch := text[i]
		if ch == " ":
			w += cw * 3.0
		else:
			w += cw * 5.0 + (cw * gap if i < text.length() - 1 else 0.0)
	return w


func _pixel_text(text: String, x: float, y: float, cw: float, ch: float, color: String, gap: float = 1.0, skew: float = 0.0, opacity: float = 1.0) -> String:
	var out := "<g transform='translate(%.2f,%.2f) skewX(%.2f)' fill='%s' opacity='%.2f'>" % [x, y, skew, color, opacity]
	var cursor := 0.0
	for i in range(text.length()):
		var ch2 := text[i]
		if ch2 == " ":
			cursor += cw * 3.0
			continue
		var pattern: Array = FONT.get(ch2, FONT["?"])
		for row in range(7):
			var line: String = pattern[row]
			for col in range(5):
				if line[col] == "1":
					out += "<rect x='%.2f' y='%.2f' width='%.2f' height='%.2f'/>" % [cursor + float(col) * cw, float(row) * ch, cw * 1.08, ch * 1.08]
		cursor += cw * 5.0 + cw * gap
	out += "</g>"
	return out


func _center_text(text: String, cx: float, y: float, cw: float, ch: float, color: String, gap: float = 1.0, skew: float = 0.0, opacity: float = 1.0) -> String:
	return _pixel_text(text, cx - _text_width(text, cw, gap) * 0.5, y, cw, ch, color, gap, skew, opacity)


# ---------------------------------------------------------------------------
# Gustavo
# ---------------------------------------------------------------------------

func _gustavo_svg() -> String:
	var ink := INK
	var navy := "#1b2f5e"
	var navy_hi := "#27457f"
	var navy_dark := "#111d3a"
	var jeans := "#9db9dc"
	var jeans_dark := "#748fb5"
	var skin := "#e6b28a"
	var skin_dark := "#c98d66"
	var s := "<svg xmlns='http://www.w3.org/2000/svg' width='190' height='260' viewBox='0 0 190 260'>"
	# Sombra de contato.
	s += "<ellipse cx='96' cy='252' rx='54' ry='7' fill='#000000' opacity='0.28'/>"
	# Pernas (calça jeans clara) - perna de trás e perna da frente.
	s += "<path d='M74 168 L64 208 L58 234 L78 238 L86 210 L94 174 Z' fill='%s' stroke='%s' stroke-width='3.2' stroke-linejoin='round'/>" % [jeans_dark, ink]
	s += "<path d='M93 170 L105 206 L124 232 L142 224 L122 196 L114 166 Z' fill='%s' stroke='%s' stroke-width='3.2' stroke-linejoin='round'/>" % [jeans, ink]
	s += "<path d='M70 183 L67 206' stroke='%s' stroke-width='2' opacity='0.7'/><path d='M108 181 L118 205' stroke='%s' stroke-width='2' opacity='0.6'/>" % ["#c5d9f0", "#c5d9f0"]
	# Tênis preto (de trás e da frente).
	s += "<path d='M50 234 Q48 248 60 250 L82 250 Q88 248 84 237 L76 232 L60 232 Z' fill='#151821' stroke='%s' stroke-width='3' stroke-linejoin='round'/>" % ink
	s += "<path d='M52 247 L84 247' stroke='#f1f5f9' stroke-width='4' stroke-linecap='round'/>"
	s += "<path d='M122 228 Q132 238 158 244 Q166 248 160 252 L124 252 Q118 246 118 234 Z' fill='#151821' stroke='%s' stroke-width='3' stroke-linejoin='round'/>" % ink
	s += "<path d='M122 249 L161 249' stroke='#f1f5f9' stroke-width='4' stroke-linecap='round'/>"
	s += "<path d='M128 237 L132 243 M136 239 L140 245 M145 241 L148 247' stroke='#f8fafc' stroke-width='2' stroke-linecap='round'/>"
	# Moletom: braço de trás (guardado junto ao queixo).
	s += "<path d='M72 103 L47 126 L60 113' fill='none' stroke='%s' stroke-width='24' stroke-linecap='round' stroke-linejoin='round'/>" % ink
	s += "<path d='M72 103 L47 126 L60 113' fill='none' stroke='%s' stroke-width='18' stroke-linecap='round' stroke-linejoin='round'/>" % navy
	s += "<circle cx='64' cy='109' r='10' fill='%s' stroke='%s' stroke-width='3'/>" % [skin, ink]
	s += "<path d='M58 106 Q62 102 68 105' fill='none' stroke='%s' stroke-width='2' stroke-linecap='round'/>" % skin_dark
	# Capuz atrás da cabeça.
	s += "<path d='M75 92 Q62 70 74 55 Q86 45 96 58 Q110 46 124 58 Q136 72 120 94 Q98 104 75 92 Z' fill='%s' stroke='%s' stroke-width='3.2' stroke-linejoin='round'/>" % [navy_dark, ink]
	s += "<path d='M82 88 Q74 72 82 62 Q88 56 95 64 Q104 56 113 63 Q121 73 113 89 Z' fill='#0e1730'/>"
	# Torso do moletom.
	s += "<path d='M76 92 Q64 97 63 116 L68 166 Q96 176 124 166 L129 116 Q128 97 115 92 L103 86 L86 86 Z' fill='%s' stroke='%s' stroke-width='3.4' stroke-linejoin='round'/>" % [navy, ink]
	s += "<path d='M84 96 Q96 112 108 96 L104 88 L88 88 Z' fill='%s'/>" % navy_hi
	s += "<path d='M75 104 Q70 126 74 152' fill='none' stroke='%s' stroke-width='3' stroke-linecap='round' opacity='0.65'/>" % navy_hi
	# Cordões do capuz.
	s += "<path d='M89 95 Q87 106 88 118' fill='none' stroke='#e2e8f0' stroke-width='2.4' stroke-linecap='round'/>"
	s += "<path d='M103 95 Q105 106 102 118' fill='none' stroke='#e2e8f0' stroke-width='2.4' stroke-linecap='round'/>"
	s += "<circle cx='88' cy='119' r='2.2' fill='#cbd5e1'/><circle cx='102' cy='119' r='2.2' fill='#cbd5e1'/>"
	# Marca VOLCOM no peito (letras em blocos).
	s += _center_text("VOLCOM", 96.0, 121.0, 1.5, 1.45, "#f8fafc", 0.7, -9.0)
	s += "<path d='M78 132 L72 129 L71 134 L77 137 Z' fill='#f8fafc' opacity='0.9'/>"
	# Bolso canguru.
	s += "<path d='M79 164 L85 141 Q96 148 107 141 L113 164 Z' fill='%s' stroke='%s' stroke-width='2.6' stroke-linejoin='round'/>" % [navy_hi, ink]
	s += "<path d='M85 141 Q88 150 82 158 M107 141 Q104 150 110 158' fill='none' stroke='#f8fafc' stroke-width='1.6' opacity='0.55'/>"
	# Faixa listrada cinza e branca na barra do moletom.
	s += "<rect x='67' y='163' width='60' height='13' rx='4' fill='#f1f5f9' stroke='%s' stroke-width='3'/>" % ink
	for i in range(4):
		s += "<rect x='%d' y='164' width='6' height='11' fill='#7c879b'/>" % (72 + i * 14)
	s += "<rect x='67' y='163' width='60' height='13' rx='4' fill='none' stroke='%s' stroke-width='3'/>" % ink
	# Braço da frente (soco pronto, à direita).
	s += "<path d='M117 103 L141 121 L153 108' fill='none' stroke='%s' stroke-width='27' stroke-linecap='round' stroke-linejoin='round'/>" % ink
	s += "<path d='M117 103 L141 121 L153 108' fill='none' stroke='%s' stroke-width='20' stroke-linecap='round' stroke-linejoin='round'/>" % navy
	s += "<path d='M143 125 L151 115' fill='none' stroke='#e2e8f0' stroke-width='5' stroke-linecap='round'/>"
	s += "<path d='M143 125 L151 115' fill='none' stroke='#7c879b' stroke-width='2' stroke-linecap='round' stroke-dasharray='3 3'/>"
	s += "<circle cx='157' cy='106' r='11' fill='%s' stroke='%s' stroke-width='3.2'/>" % [skin, ink]
	s += "<path d='M153 101 Q159 99 163 104 M151 107 Q158 105 164 109' fill='none' stroke='%s' stroke-width='2' stroke-linecap='round'/>" % skin_dark
	# Pescoço.
	s += "<path d='M88 82 L88 96 Q96 102 104 96 L104 82 Z' fill='%s' stroke='%s' stroke-width='2.6'/>" % [skin_dark, ink]
	# Rosto.
	s += "<ellipse cx='97' cy='60' rx='23' ry='26' fill='%s' stroke='%s' stroke-width='3'/>" % [skin, ink]
	s += "<ellipse cx='75' cy='63' rx='5' ry='7' fill='%s' stroke='%s' stroke-width='2.4'/>" % [skin, ink]
	# Cabelo preto curto.
	s += "<path d='M74 57 Q69 34 88 27 Q108 23 119 40 Q126 50 121 62 Q116 50 104 47 Q88 44 79 57 Z' fill='#12141b' stroke='%s' stroke-width='2.6' stroke-linejoin='round'/>" % ink
	s += "<path d='M84 31 L90 24 L94 30 L102 25 L106 31 L114 30 L116 38' fill='#12141b' stroke='#12141b' stroke-width='2.5' stroke-linejoin='round'/>"
	# Sobrancelha, olho, nariz e sorriso.
	s += "<path d='M100 55 L112 57' stroke='#14161d' stroke-width='3' stroke-linecap='round'/>"
	s += "<ellipse cx='106' cy='62' rx='4.8' ry='3.6' fill='#f8fafc' stroke='%s' stroke-width='1.2'/>" % ink
	s += "<circle cx='108' cy='62.5' r='2.1' fill='#2b1a12'/>"
	s += "<path d='M111 67 Q114 72 108 73' fill='none' stroke='%s' stroke-width='2' stroke-linecap='round'/>" % skin_dark
	s += "<path d='M98 77 Q104 81 112 75' fill='none' stroke='#5a2d1c' stroke-width='2.4' stroke-linecap='round'/>"
	# Cavanhaque curto.
	s += "<path d='M88 81 Q96 87 108 81 L107 88 Q98 93 91 88 Z' fill='#171920' stroke='%s' stroke-width='1.4' stroke-linejoin='round'/>" % ink
	s += "<path d='M93 83 Q98 86 103 83' fill='none' stroke='#343846' stroke-width='1.2'/>"
	# Brilho no cabelo.
	s += "<path d='M85 33 Q92 29 99 31' fill='none' stroke='#3b4254' stroke-width='2' stroke-linecap='round'/>"
	s += "</svg>"
	return s


# ---------------------------------------------------------------------------
# Bosses
# ---------------------------------------------------------------------------

func _boss_svg(cfg: Dictionary) -> String:
	var p: String = cfg["primary"]
	var sec: String = cfg["secondary"]
	var dk: String = cfg["dark"]
	var acc: String = cfg["accent"]
	var skin: String = cfg["skin"]
	var glove: String = cfg["glove"]
	var head: String = cfg["head"]
	var ink := INK
	var final_boss: bool = bool(cfg.get("final", false))
	var s := "<svg xmlns='http://www.w3.org/2000/svg' width='190' height='260' viewBox='0 0 190 260'>"
	# Aura.
	s += "<ellipse cx='96' cy='140' rx='84' ry='112' fill='%s' opacity='0.10'/>" % acc
	s += "<circle cx='96' cy='132' r='56' fill='none' stroke='%s' stroke-width='2' opacity='0.35' stroke-dasharray='6 7'/>" % acc
	# Sombra.
	s += "<ellipse cx='96' cy='252' rx='58' ry='7' fill='#000000' opacity='0.30'/>"

	# Capa / casaco.
	if bool(cfg["cape"]):
		s += "<path d='M68 92 Q28 142 40 222 L68 206 L82 218 L110 218 L124 206 L152 222 Q164 142 124 92 Z' fill='%s' stroke='%s' stroke-width='3.4' stroke-linejoin='round'/>" % [dk, ink]
		s += "<path d='M52 150 Q40 186 48 212 M142 150 Q154 186 146 212' fill='none' stroke='%s' stroke-width='2.5' opacity='0.5' stroke-linecap='round'/>" % sec
	if final_boss:
		# Orbes das 10 matérias ao redor do Boletim.
		var orb_colors := ["#f59e0b", "#ef4444", "#a855f7", "#22c55e", "#14b8a6", "#ec4899", "#3b82f6", "#f97316", "#06b6d4", "#eab308"]
		for i in range(10):
			var ang := -PI * 0.5 + TAU * float(i) / 10.0
			var ox := 96.0 + cos(ang) * 78.0
			var oy := 132.0 + sin(ang) * 96.0
			s += "<circle cx='%.1f' cy='%.1f' r='9' fill='%s' opacity='0.25'/><circle cx='%.1f' cy='%.1f' r='5.5' fill='%s' stroke='%s' stroke-width='1.5'/>" % [ox, oy, orb_colors[i], ox, oy, orb_colors[i], ink]

	# Pernas e botas.
	s += "<path d='M70 164 L62 228 L82 230 L92 170 Z' fill='#1d2438' stroke='%s' stroke-width='3.4' stroke-linejoin='round'/>" % ink
	s += "<path d='M92 168 L104 228 L126 224 L120 164 Z' fill='#252d45' stroke='%s' stroke-width='3.4' stroke-linejoin='round'/>" % ink
	s += "<path d='M68 180 L66 220' stroke='%s' stroke-width='3' opacity='0.7'/><path d='M110 178 L118 220' stroke='%s' stroke-width='3' opacity='0.7'/>" % [p, p]
	s += "<path d='M54 230 Q50 244 62 248 L86 248 Q90 240 84 232 L78 226 L64 226 Z' fill='%s' stroke='%s' stroke-width='3.2' stroke-linejoin='round'/>" % [dk, ink]
	s += "<path d='M98 228 Q104 238 128 240 Q138 242 134 248 L104 248 Q96 242 94 232 Z' fill='%s' stroke='%s' stroke-width='3.2' stroke-linejoin='round'/>" % [dk, ink]
	s += "<path d='M56 245 L84 245 M102 245 L132 245' stroke='%s' stroke-width='3.5' stroke-linecap='round'/>" % sec

	# Torso.
	var tro := 78.0 if not final_boss else 72.0
	s += "<path d='M62 94 Q50 102 52 128 L58 166 Q95 178 132 166 L138 128 Q140 102 126 94 L112 86 L78 86 Z' fill='%s' stroke='%s' stroke-width='3.8' stroke-linejoin='round'/>" % [p, ink]
	s += "<path d='M78 98 Q95 116 112 98 L110 164 Q95 170 80 164 Z' fill='%s' opacity='0.35'/>" % sec
	s += "<path d='M62 94 Q54 104 57 126' fill='none' stroke='%s' stroke-width='3' opacity='0.45'/>" % sec
	# Cinto e fivela.
	s += "<rect x='56' y='158' width='76' height='13' rx='5' fill='%s' stroke='%s' stroke-width='3'/>" % [dk, ink]
	s += "<circle cx='94' cy='164.5' r='7' fill='%s' stroke='%s' stroke-width='2.5'/><circle cx='94' cy='164.5' r='2.5' fill='%s'/>" % [acc, ink, ink]
	# Emblema no peito.
	s += "<circle cx='94' cy='128' r='19' fill='#0d1326' opacity='0.86' stroke='%s' stroke-width='2.6'/>" % acc
	var emb: String = cfg["emblem"]
	var ecw := 1.5 if emb.length() <= 3 else 1.15
	s += _center_text(emb, 94.0, 128.0 - 3.5 * 1.5, ecw, 1.5, "#f8fafc")
	# Detalhes do peito.
	s += "<path d='M68 112 L74 150 M120 112 L114 150' stroke='%s' stroke-width='2' opacity='0.5' stroke-linecap='round'/>" % acc

	# Ombreiras.
	s += "<circle cx='60' cy='101' r='16' fill='%s' stroke='%s' stroke-width='3.4'/>" % [sec, ink]
	s += "<circle cx='128' cy='101' r='16' fill='%s' stroke='%s' stroke-width='3.4'/>" % [sec, ink]
	s += "<circle cx='60' cy='101' r='5' fill='%s' opacity='0.8'/><circle cx='128' cy='101' r='5' fill='%s' opacity='0.8'/>" % [acc, acc]

	# Braço esquerdo (lado esquerdo da imagem), fechado em punho.
	s += "<path d='M58 108 L40 136 L48 156' fill='none' stroke='%s' stroke-width='26' stroke-linecap='round' stroke-linejoin='round'/>" % ink
	s += "<path d='M58 108 L40 136 L48 156' fill='none' stroke='%s' stroke-width='19' stroke-linecap='round' stroke-linejoin='round'/>" % p
	s += "<circle cx='49' cy='163' r='12' fill='%s' stroke='%s' stroke-width='3.2'/>" % [glove, ink]
	s += "<path d='M42 160 Q50 164 56 160' fill='none' stroke='%s' stroke-width='2' opacity='0.6'/>" % ink

	# Arma (atrás do braço direito).
	s += _boss_weapon(cfg)

	# Braço direito segurando a arma.
	s += "<path d='M128 108 L148 130 L156 108' fill='none' stroke='%s' stroke-width='28' stroke-linecap='round' stroke-linejoin='round'/>" % ink
	s += "<path d='M128 108 L148 130 L156 108' fill='none' stroke='%s' stroke-width='21' stroke-linecap='round' stroke-linejoin='round'/>" % p
	s += "<circle cx='158' cy='106' r='12' fill='%s' stroke='%s' stroke-width='3.2'/>" % [glove, ink]

	# Cabeça.
	s += _boss_head(cfg)

	# Detalhes finais.
	s += "<path d='M50 98 L56 92' stroke='#ffffff' stroke-width='2.5' stroke-linecap='round' opacity='0.35'/>"
	s += "<circle cx='146' cy='92' r='3' fill='%s' opacity='0.8'/>" % acc
	s += "</svg>"
	return s


func _boss_weapon(cfg: Dictionary) -> String:
	var acc: String = cfg["accent"]
	var sec: String = cfg["secondary"]
	var p: String = cfg["primary"]
	var ink := INK
	var w: String = cfg["weapon"]
	var s := ""
	match w:
		"ruler":
			s = "<g transform='translate(158,108) rotate(24)'>"
			s += "<rect x='-7' y='-74' width='14' height='100' rx='4' fill='%s' stroke='%s' stroke-width='3.4'/>" % [sec, ink]
			for i in range(8):
				var tl := 8 if i % 2 == 0 else 5
				s += "<path d='M-7 %d L%d %d' stroke='%s' stroke-width='2'/>" % [-64 + i * 11, -7 + tl, -64 + i * 11, ink]
			s += "<circle cx='0' cy='-72' r='4' fill='%s' stroke='%s' stroke-width='2'/>" % [acc, ink]
			s += "</g>"
			return s
		"pencil":
			s = "<g transform='translate(158,108) rotate(18)'>"
			s += "<rect x='-8' y='-58' width='16' height='96' rx='3' fill='%s' stroke='%s' stroke-width='3.4'/>" % [sec, ink]
			s += "<rect x='-8' y='-58' width='16' height='22' rx='3' fill='%s' stroke='%s' stroke-width='3.4'/>" % [acc, ink]
			s += "<path d='M-8 38 L8 38 L0 62 Z' fill='#f3d9b1' stroke='%s' stroke-width='3.2' stroke-linejoin='round'/>" % ink
			s += "<path d='M-3 53 L3 53 L0 62 Z' fill='%s'/>" % ink
			s += "<path d='M-8 -50 L8 -50' stroke='%s' stroke-width='2.5'/>" % ink
			s += "</g>"
			return s
		"orb":
			s = "<circle cx='162' cy='74' r='26' fill='%s' opacity='0.14'/>" % acc
			s += "<circle cx='162' cy='74' r='19' fill='%s' stroke='%s' stroke-width='3'/>" % [p, ink]
			s += "<circle cx='156' cy='68' r='6' fill='#ffffff' opacity='0.6'/>"
			s += "<ellipse cx='162' cy='74' rx='29' ry='9' fill='none' stroke='%s' stroke-width='2.2' transform='rotate(-24 162 74)'/>" % acc
			s += "<ellipse cx='162' cy='74' rx='25' ry='8' fill='none' stroke='%s' stroke-width='1.8' transform='rotate(42 162 74)'/>" % sec
			s += "<circle cx='188' cy='62' r='3' fill='%s'/><circle cx='139' cy='86' r='3' fill='%s'/>" % [acc, acc]
			return s
		"whistle":
			s = "<circle cx='160' cy='84' r='17' fill='%s' stroke='%s' stroke-width='3.4'/>" % [sec, ink]
			s += "<circle cx='160' cy='84' r='6' fill='%s'/>" % INK
			s += "<rect x='172' y='80' width='15' height='9' rx='3' fill='%s' stroke='%s' stroke-width='3'/>" % [acc, ink]
			s += "<path d='M150 56 Q160 44 172 50 M142 46 Q158 28 180 38' fill='none' stroke='%s' stroke-width='3' stroke-linecap='round' opacity='0.85'/>" % acc
			return s
		"database":
			for i in range(3):
				var yy := 58.0 + float(i) * 16.0
				s += "<path d='M138 %.1f L138 %.1f Q138 %.1f 160 %.1f Q182 %.1f 182 %.1f L182 %.1f Q182 %.1f 160 %.1f Q138 %.1f 138 %.1f Z' fill='%s' stroke='%s' stroke-width='3'/>" % [yy, yy + 13.0, yy + 20.0, yy + 20.0, yy + 20.0, yy + 13.0, yy, yy + 8.0, yy + 8.0, yy + 8.0, yy, sec if i % 2 == 0 else p, ink]
				s += "<ellipse cx='160' cy='%.1f' rx='22' ry='7' fill='none' stroke='%s' stroke-width='2'/>" % [yy + 1.0, acc]
			s += "<circle cx='148' cy='66' r='2.5' fill='%s'/><circle cx='172' cy='82' r='2.5' fill='%s'/>" % [acc, acc]
			return s
		"hammer":
			s = "<g transform='translate(158,108) rotate(22)'>"
			s += "<rect x='-5' y='-52' width='10' height='84' rx='4' fill='%s' stroke='%s' stroke-width='3.2'/>" % [acc, ink]
			s += "<rect x='-31' y='-74' width='62' height='25' rx='6' fill='%s' stroke='%s' stroke-width='3.6'/>" % [sec, ink]
			s += "<rect x='-24' y='-68' width='20' height='5' rx='2.5' fill='#ffffff' opacity='0.6'/>"
			s += "<rect x='19' y='-71' width='9' height='19' rx='3' fill='%s' opacity='0.8'/>" % p
			s += "</g>"
			return s
		"laptop":
			s = "<g transform='translate(158,108) rotate(-10)'>"
			s += "<rect x='-25' y='-46' width='50' height='38' rx='4' fill='%s' stroke='%s' stroke-width='3.4'/>" % [ink, ink]
			s += "<rect x='-20' y='-41' width='40' height='28' rx='2' fill='%s'/>" % p
			for i in range(3):
				s += "<rect x='-15' y='%d' width='%d' height='3' rx='1.5' fill='%s'/>" % [-36 + i * 7, 26 - i * 6, acc]
			s += "<path d='M-29 0 L29 0 L24 8 L-24 8 Z' fill='%s' stroke='%s' stroke-width='3'/>" % [sec, ink]
			s += "<circle cx='17' cy='-3.5' r='2' fill='%s'/>" % acc
			s += "</g>"
			return s
		"branch":
			s = "<path d='M158 146 L158 46' stroke='%s' stroke-width='8' stroke-linecap='round'/>" % ink
			s += "<path d='M158 146 L158 46' stroke='%s' stroke-width='4' stroke-linecap='round'/>" % acc
			s += "<path d='M158 86 L182 64 L182 44' fill='none' stroke='%s' stroke-width='5' stroke-linecap='round' stroke-linejoin='round'/>" % ink
			s += "<path d='M158 86 L182 64 L182 44' fill='none' stroke='%s' stroke-width='2.4' stroke-linecap='round' stroke-linejoin='round'/>" % sec
			s += "<circle cx='158' cy='42' r='7' fill='%s' stroke='%s' stroke-width='3'/><circle cx='182' cy='42' r='7' fill='%s' stroke='%s' stroke-width='3'/><circle cx='158' cy='88' r='7' fill='%s' stroke='%s' stroke-width='3'/>" % [sec, ink, acc, ink, sec, ink]
			return s
		"phone":
			s = "<g transform='translate(158,108) rotate(-8)'>"
			s += "<rect x='-19' y='-62' width='38' height='68' rx='7' fill='%s' stroke='%s' stroke-width='3.6'/>" % [ink, ink]
			s += "<rect x='-14' y='-55' width='28' height='50' rx='4' fill='%s'/>" % p
			s += "<rect x='-9' y='-49' width='18' height='5' rx='2.5' fill='%s' opacity='0.8'/>" % sec
			s += "<rect x='-9' y='-40' width='12' height='5' rx='2.5' fill='%s' opacity='0.7'/>" % acc
			s += "<circle cx='0' cy='0' r='2.5' fill='%s'/>" % acc
			s += "<path d='M-26 -44 Q-36 -30 -26 -16 M26 -44 Q36 -30 26 -16' fill='none' stroke='%s' stroke-width='3' stroke-linecap='round'/>" % acc
			s += "</g>"
			return s
		"book":
			s = "<g transform='translate(158,108) rotate(-10)'>"
			s += "<path d='M-32 -22 Q-15 -34 0 -20 Q15 -34 32 -22 L32 12 Q15 0 0 14 Q-15 0 -32 12 Z' fill='#f8fafc' stroke='%s' stroke-width='3.4' stroke-linejoin='round'/>" % ink
			s += "<path d='M0 -20 L0 14' stroke='%s' stroke-width='3'/>" % ink
			var cols := ["#ef4444", "#f59e0b", "#22c55e", "#3b82f6", "#a855f7"]
			for i in range(5):
				s += "<path d='M%d -15 L%d -8' stroke='%s' stroke-width='2.6' stroke-linecap='round'/>" % [-26, -8, cols[i]]
				s += "<path d='M%d -15 L%d -8' stroke='%s' stroke-width='2.6' stroke-linecap='round'/>" % [8, 26, cols[4 - i]]
			s += "</g>"
			return s
		"claws":
			s = ""
			# Garras vermelhas de energia.
			for i in range(3):
				var yy := 92.0 + float(i) * 13.0
				s += "<path d='M156 %.1f Q178 %.1f 188 %.1f' fill='none' stroke='%s' stroke-width='8' stroke-linecap='round'/>" % [yy, yy - 10.0, yy - 22.0, ink]
				s += "<path d='M156 %.1f Q178 %.1f 188 %.1f' fill='none' stroke='#ef4444' stroke-width='4.5' stroke-linecap='round'/>" % [yy, yy - 10.0, yy - 22.0]
				s += "<path d='M158 %.1f Q177 %.1f 185 %.1f' fill='none' stroke='%s' stroke-width='1.8' stroke-linecap='round' opacity='0.85'/>" % [yy, yy - 10.0, yy - 20.0, acc]
			return s
	return ""


func _boss_head(cfg: Dictionary) -> String:
	var p: String = cfg["primary"]
	var sec: String = cfg["secondary"]
	var dk: String = cfg["dark"]
	var acc: String = cfg["accent"]
	var skin: String = cfg["skin"]
	var head: String = cfg["head"]
	var ink := INK
	var s := ""
	# Pescoço.
	s += "<rect x='85' y='74' width='20' height='16' rx='5' fill='%s' stroke='%s' stroke-width='3'/>" % [dk, ink]
	match head:
		"wizard":
			# Chapéu pontudo de mago da matemática.
			s += "<path d='M67 38 Q88 28 100 6 Q106 26 126 38 Z' fill='%s' stroke='%s' stroke-width='3.4' stroke-linejoin='round'/>" % [sec, ink]
			s += "<ellipse cx='96' cy='39' rx='37' ry='8' fill='%s' stroke='%s' stroke-width='3.2'/>" % [p, ink]
			s += "<path d='M72 35 Q96 27 120 35' fill='none' stroke='%s' stroke-width='4'/>" % acc
			s += "<circle cx='102' cy='22' r='5' fill='%s' stroke='%s' stroke-width='2'/>" % [acc, ink]
			s += "<ellipse cx='96' cy='59' rx='21' ry='23' fill='%s' stroke='%s' stroke-width='3'/>" % [skin, ink]
			# Óculos redondos.
			s += "<circle cx='88' cy='57' r='8' fill='#fef9c3' fill-opacity='0.35' stroke='%s' stroke-width='3'/><circle cx='107' cy='57' r='8' fill='#fef9c3' fill-opacity='0.35' stroke='%s' stroke-width='3'/>" % [ink, ink]
			s += "<path d='M96 57 L99 57' stroke='%s' stroke-width='3'/><circle cx='88' cy='57' r='2.4' fill='%s'/><circle cx='107' cy='57' r='2.4' fill='%s'/>" % [ink, ink, ink]
			s += "<path d='M86 78 Q96 86 108 78 L105 89 Q96 95 88 88 Z' fill='#e5e7eb' stroke='%s' stroke-width='2.4' stroke-linejoin='round'/>" % ink
			s += "<path d='M91 83 Q96 86 101 83' fill='none' stroke='%s' stroke-width='2'/>" % ink
		"beret":
			s += "<ellipse cx='96' cy='59' rx='22' ry='24' fill='%s' stroke='%s' stroke-width='3'/>" % [skin, ink]
			s += "<path d='M70 43 Q76 20 106 22 Q128 24 126 42 Q112 34 92 38 Q78 40 70 43 Z' fill='%s' stroke='%s' stroke-width='3.4' stroke-linejoin='round'/>" % [sec, ink]
			s += "<path d='M95 23 Q98 14 106 16' fill='none' stroke='%s' stroke-width='4' stroke-linecap='round'/>" % ink
			s += "<path d='M80 51 L91 54 M104 54 L115 51' stroke='%s' stroke-width='3' stroke-linecap='round'/>" % ink
			s += "<circle cx='86' cy='60' r='2.6' fill='%s'/><circle cx='107' cy='60' r='2.6' fill='%s'/>" % [ink, ink]
			s += "<path d='M98 64 Q101 69 96 70' fill='none' stroke='%s' stroke-width='2' stroke-linecap='round'/>" % dk
			# Bigode imponente.
			s += "<path d='M79 76 Q89 70 97 77 Q105 70 115 76 Q106 84 97 81 Q88 84 79 76 Z' fill='%s' stroke='%s' stroke-width='2'/>" % [dk, ink]
		"android":
			s += "<rect x='72' y='28' width='48' height='52' rx='15' fill='%s' stroke='%s' stroke-width='3.6'/>" % [p, ink]
			s += "<rect x='79' y='42' width='34' height='17' rx='8' fill='%s' stroke='%s' stroke-width='2.4'/>" % [ink, sec]
			s += "<circle cx='88' cy='50.5' r='3.4' fill='%s'/><circle cx='104' cy='50.5' r='3.4' fill='%s'/>" % [acc, acc]
			s += "<path d='M86 67 L95 72 L104 67' fill='none' stroke='%s' stroke-width='2.6' stroke-linecap='round' stroke-linejoin='round'/>" % sec
			s += "<path d='M96 28 L96 15' stroke='%s' stroke-width='3.4' stroke-linecap='round'/><circle cx='96' cy='11' r='5' fill='%s' stroke='%s' stroke-width='2'/>" % [ink, acc, ink]
			s += "<rect x='66' y='50' width='7' height='16' rx='3' fill='%s' stroke='%s' stroke-width='2'/><rect x='119' y='50' width='7' height='16' rx='3' fill='%s' stroke='%s' stroke-width='2'/>" % [sec, ink, sec, ink]
		"coach":
			s += "<ellipse cx='96' cy='60' rx='22' ry='23' fill='%s' stroke='%s' stroke-width='3'/>" % [skin, ink]
			# Boné.
			s += "<path d='M72 44 Q76 24 100 25 Q120 26 123 44 Z' fill='%s' stroke='%s' stroke-width='3.4' stroke-linejoin='round'/>" % [sec, ink]
			s += "<path d='M70 43 Q92 39 128 44 Q132 49 122 50 L72 49 Z' fill='%s' stroke='%s' stroke-width='3' stroke-linejoin='round'/>" % [p, ink]
			s += _pixel_text("EDF", 85.0, 30.0, 1.5, 1.5, "#f8fafc")
			# Faixa de testa.
			s += "<rect x='74' y='50' width='44' height='6' rx='3' fill='%s'/>" % acc
			s += "<path d='M80 61 L90 63 M104 63 L114 61' stroke='%s' stroke-width='3' stroke-linecap='round'/>" % ink
			s += "<circle cx='86' cy='66' r='2.5' fill='%s'/><circle cx='107' cy='66' r='2.5' fill='%s'/>" % [ink, ink]
			s += "<path d='M86 78 Q96 88 108 77' fill='none' stroke='%s' stroke-width='3.2' stroke-linecap='round'/>" % dk
			# Apito na boca.
			s += "<circle cx='113' cy='79' r='5' fill='%s' stroke='%s' stroke-width='2'/>" % [acc, ink]
		"databot":
			# Cabeça de robô com visor e "prateleiras" de banco de dados.
			s += "<rect x='70' y='30' width='52' height='48' rx='12' fill='%s' stroke='%s' stroke-width='3.6'/>" % [sec, ink]
			s += "<rect x='79' y='40' width='34' height='20' rx='5' fill='%s' stroke='%s' stroke-width='2.4'/>" % [ink, p]
			for i in range(3):
				s += "<circle cx='87' cy='%d' r='2.5' fill='%s'/><rect x='93' y='%d' width='15' height='3' rx='1.5' fill='%s' opacity='0.8'/>" % [46 + i * 5, acc, 44 + i * 5, acc]
			for i in range(4):
				s += "<rect x='80' y='%d' width='32' height='3.5' rx='1.7' fill='%s' opacity='0.8'/>" % [66 + i * 4, p]
			s += "<path d='M96 30 L96 18' stroke='%s' stroke-width='3.4' stroke-linecap='round'/><circle cx='96' cy='14' r='5' fill='%s' stroke='%s' stroke-width='2'/>" % [ink, acc, ink]
			s += "<circle cx='68' cy='50' r='6' fill='%s' stroke='%s' stroke-width='2.4'/><circle cx='124' cy='50' r='6' fill='%s' stroke='%s' stroke-width='2.4'/>" % [p, ink, p, ink]
		"designer":
			s += "<ellipse cx='96' cy='60' rx='21' ry='23' fill='%s' stroke='%s' stroke-width='3'/>" % [skin, ink]
			# Cabelo estiloso + boina.
			s += "<path d='M72 46 Q70 24 96 22 Q122 22 124 46 Q112 34 96 36 Q82 36 72 46 Z' fill='%s' stroke='%s' stroke-width='3.2' stroke-linejoin='round'/>" % [sec, ink]
			s += "<path d='M78 34 Q86 18 108 20 Q120 22 120 34 Q104 28 78 34 Z' fill='%s' stroke='%s' stroke-width='3'/>" % [p, ink]
			s += "<path d='M82 52 Q96 46 112 52' fill='none' stroke='%s' stroke-width='4.5' stroke-linecap='round'/>" % ink
			s += "<rect x='81' y='54' width='14' height='9' rx='4' fill='%s' stroke='%s' stroke-width='2'/><rect x='99' y='54' width='14' height='9' rx='4' fill='%s' stroke='%s' stroke-width='2'/>" % [ink, acc, ink, acc]
			s += "<path d='M96 56 L99 56' stroke='%s' stroke-width='3'/>" % ink
			s += "<path d='M90 76 Q97 82 105 75' fill='none' stroke='#7f1d3e' stroke-width='3' stroke-linecap='round'/>"
			s += "<circle cx='119' cy='26' r='3.5' fill='%s'/>" % acc
		"hoodie":
			# Capuz azul ao redor do rosto.
			s += "<path d='M66 64 Q62 30 96 24 Q130 30 126 64 Q126 86 112 92 L80 92 Q66 86 66 64 Z' fill='%s' stroke='%s' stroke-width='3.6'/>" % [p, ink]
			s += "<path d='M78 62 Q78 40 96 38 Q114 40 114 62 Q114 82 96 86 Q78 82 78 62 Z' fill='%s' stroke='%s' stroke-width='3'/>" % [skin, ink]
			s += "<path d='M79 48 Q88 34 108 36 Q118 40 117 50 Q102 42 82 54 Z' fill='%s'/>" % dk
			s += "<path d='M84 57 L92 59 M101 59 L110 57' stroke='%s' stroke-width='2.8' stroke-linecap='round'/>" % ink
			s += "<rect x='85' y='61' width='9' height='6' rx='2' fill='%s'/><rect x='99' y='61' width='9' height='6' rx='2' fill='%s'/>" % [ink, ink]
			s += "<path d='M92 61 L101 61' stroke='%s' stroke-width='2'/>" % sec
			s += "<path d='M92 76 Q97 79 102 76' fill='none' stroke='%s' stroke-width='2.4' stroke-linecap='round'/>" % ink
			s += "<path d='M86 90 Q86 100 84 106 M106 90 Q106 100 108 106' fill='none' stroke='%s' stroke-width='2.4' stroke-linecap='round'/>" % acc
		"hardhat":
			s += "<ellipse cx='96' cy='60' rx='21' ry='23' fill='%s' stroke='%s' stroke-width='3'/>" % [skin, ink]
			# Capacete laranja.
			s += "<path d='M70 44 Q72 22 96 20 Q120 22 122 44 Z' fill='%s' stroke='%s' stroke-width='3.6' stroke-linejoin='round'/>" % [sec, ink]
			s += "<rect x='66' y='40' width='60' height='9' rx='4.5' fill='%s' stroke='%s' stroke-width='3'/>" % [p, ink]
			s += "<path d='M96 21 L96 40' stroke='%s' stroke-width='3'/>" % ink
			s += "<circle cx='96' cy='27' r='3' fill='%s'/>" % acc
			# Óculos de proteção.
			s += "<rect x='79' y='55' width='16' height='10' rx='4' fill='%s' fill-opacity='0.35' stroke='%s' stroke-width='2.4'/><rect x='98' y='55' width='16' height='10' rx='4' fill='%s' fill-opacity='0.35' stroke='%s' stroke-width='2.4'/>" % [acc, ink, acc, ink]
			s += "<path d='M95 59 L98 59' stroke='%s' stroke-width='2.6'/><path d='M90 77 Q97 82 104 76' fill='none' stroke='%s' stroke-width='2.6' stroke-linecap='round'/>" % [ink, dk]
		"phone":
			# Cabeça de smartphone.
			s += "<rect x='71' y='26' width='50' height='56' rx='9' fill='%s' stroke='%s' stroke-width='3.8'/>" % [ink, ink]
			s += "<rect x='77' y='33' width='38' height='42' rx='5' fill='%s' stroke='%s' stroke-width='2'/>" % [p, sec]
			s += "<rect x='90' y='29' width='12' height='3' rx='1.5' fill='%s'/>" % sec
			s += "<circle cx='87' cy='53' r='4' fill='%s'/><circle cx='105' cy='53' r='4' fill='%s'/>" % [acc, acc]
			s += "<path d='M86 65 Q96 71 106 65' fill='none' stroke='%s' stroke-width='3' stroke-linecap='round'/>" % acc
			s += "<path d='M62 40 Q52 54 62 68 M130 40 Q140 54 130 68' fill='none' stroke='%s' stroke-width='3' stroke-linecap='round' opacity='0.85'/>" % sec
			s += "<path d='M56 32 Q42 54 56 76 M136 32 Q150 54 136 76' fill='none' stroke='%s' stroke-width='2.4' stroke-linecap='round' opacity='0.55'/>" % acc
		"jester":
			s += "<ellipse cx='96' cy='61' rx='22' ry='23' fill='%s' stroke='%s' stroke-width='3'/>" % [skin, ink]
			# Chapéu de bobo com três pontas e sinos, em cores diferentes.
			s += "<path d='M74 45 Q66 18 50 22 Q58 36 70 49 Z' fill='#f472b6' stroke='%s' stroke-width='3' stroke-linejoin='round'/>" % ink
			s += "<path d='M84 38 Q84 14 96 4 Q102 20 96 40 Z' fill='%s' stroke='%s' stroke-width='3' stroke-linejoin='round'/>" % ["#facc15", ink]
			s += "<path d='M108 40 Q118 16 140 22 Q124 34 120 49 Z' fill='#22d3ee' stroke='%s' stroke-width='3' stroke-linejoin='round'/>" % ink
			s += "<path d='M73 44 Q96 34 119 44' fill='none' stroke='%s' stroke-width='5' stroke-linecap='round'/>" % ink
			s += "<circle cx='50' cy='21' r='5' fill='#fde047' stroke='%s' stroke-width='2'/><circle cx='96' cy='5' r='5' fill='#f472b6' stroke='%s' stroke-width='2'/><circle cx='140' cy='21' r='5' fill='#22d3ee' stroke='%s' stroke-width='2'/>" % [ink, ink, ink]
			s += "<circle cx='87' cy='60' r='6' fill='#f8fafc' stroke='%s' stroke-width='2.4'/><circle cx='107' cy='60' r='6' fill='#f8fafc' stroke='%s' stroke-width='2.4'/>" % [ink, ink]
			s += "<circle cx='87' cy='60' r='2.4' fill='%s'/><circle cx='107' cy='60' r='2.4' fill='%s'/>" % [ink, ink]
			s += "<path d='M88 77 Q96 83 105 76' fill='none' stroke='%s' stroke-width='2.8' stroke-linecap='round'/>" % ink
		"report":
			# Cabeça de Boletim: folha de papel com notas vermelhas e olhos brilhantes.
			s += "<path d='M70 30 Q96 22 122 30 L126 82 Q108 94 94 88 L84 94 Q72 88 66 80 Z' fill='%s' stroke='%s' stroke-width='3.6' stroke-linejoin='round'/>" % [skin, ink]
			s += "<path d='M116 27 L126 30 L128 44 Z' fill='#d6c6a5' stroke='%s' stroke-width='2.4'/>" % ink
			for i in range(3):
				s += "<path d='M72 %d L120 %d' stroke='#b91c1c' stroke-width='1.8' opacity='0.45'/>" % [42 + i * 13, 42 + i * 13]
			# Olhos vermelhos.
			s += "<path d='M76 50 L92 55 L80 60 Z' fill='%s' stroke='%s' stroke-width='1.5'/><path d='M116 50 L100 55 L112 60 Z' fill='%s' stroke='%s' stroke-width='1.5'/>" % ["#ef4444", ink, "#ef4444", ink]
			s += "<circle cx='86' cy='55' r='2.2' fill='#fde047'/><circle cx='106' cy='55' r='2.2' fill='#fde047'/>"
			# Boca rasgada com dentes.
			s += "<path d='M81 72 Q96 66 111 72 L107 83 Q96 77 85 83 Z' fill='%s' stroke='%s' stroke-width='2.4' stroke-linejoin='round'/>" % [ink, ink]
			for i in range(4):
				s += "<path d='M%d 72 L%d 78' stroke='#f8fafc' stroke-width='3'/>" % [86 + i * 6, 86 + i * 6]
			# Coroa de papel rasgado.
			s += "<path d='M72 30 L70 12 L82 23 L90 8 L98 22 L106 9 L114 23 L122 14 L120 30 Z' fill='%s' stroke='%s' stroke-width='3' stroke-linejoin='round'/>" % [sec, ink]
			s += "<circle cx='90' cy='8' r='3' fill='%s'/><circle cx='106' cy='9' r='3' fill='%s'/><circle cx='70' cy='12' r='3' fill='%s'/><circle cx='122' cy='14' r='3' fill='%s'/>" % [acc, acc, acc, acc]
	return s


# ---------------------------------------------------------------------------
# Arenas
# ---------------------------------------------------------------------------

func _arena_bg(cfg: Dictionary) -> String:
	var id: String = cfg["id"]
	var acc: String = cfg["accent"]
	var pri: String = cfg["primary"]
	var sec: String = cfg["secondary"]
	var s := "<svg xmlns='http://www.w3.org/2000/svg' width='1600' height='720' viewBox='0 0 1600 720'>"
	s += "<defs>"
	s += "<linearGradient id='bg' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='#070b16'/><stop offset='0.55' stop-color='#0c1326'/><stop offset='1' stop-color='#05070f'/></linearGradient>"
	s += "<radialGradient id='glow' cx='0.5' cy='0.45' r='0.55'><stop offset='0' stop-color='%s' stop-opacity='0.42'/><stop offset='0.55' stop-color='%s' stop-opacity='0.14'/><stop offset='1' stop-color='%s' stop-opacity='0'/></radialGradient>" % [sec, pri, pri]
	s += "<linearGradient id='floor' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='#1a2338'/><stop offset='0.25' stop-color='#121a2c'/><stop offset='1' stop-color='#070a13'/></linearGradient>"
	s += "<linearGradient id='side' x1='0' y1='0' x2='1' y2='0'><stop offset='0' stop-color='#04060d'/><stop offset='1' stop-color='#0d1426'/></linearGradient>"
	s += "<linearGradient id='topfade' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='#02040a' stop-opacity='0.95'/><stop offset='1' stop-color='#02040a' stop-opacity='0'/></linearGradient>"
	s += "<pattern id='grid' width='48' height='48' patternUnits='userSpaceOnUse'><path d='M48 0 L0 0 0 48' fill='none' stroke='%s' stroke-width='1' opacity='0.4'/></pattern>" % acc
	s += "</defs>"
	s += "<rect width='1600' height='720' fill='url(#bg)'/>"
	s += "<rect width='1600' height='720' fill='url(#glow)'/>"
	s += "<rect x='130' y='80' width='1340' height='480' fill='url(#grid)' opacity='0.22'/>"

	# Painel central e emblema.
	s += "<rect x='230' y='86' width='1140' height='430' rx='28' fill='#0a1020' opacity='0.72' stroke='%s' stroke-width='3' stroke-opacity='0.55'/>" % acc
	s += "<rect x='250' y='104' width='1100' height='394' rx='20' fill='none' stroke='%s' stroke-width='1.5' stroke-opacity='0.3'/>" % sec
	s += _arena_decor(id, acc, pri, sec)

	# Emblema gigante no centro.
	var emb: String = cfg["emblem"]
	var cw := 8.5 if emb.length() <= 3 else (6.6 if emb.length() == 4 else 5.4)
	var th := 12.0
	s += "<circle cx='800' cy='300' r='142' fill='#080d1a' opacity='0.92' stroke='%s' stroke-width='7'/>" % acc
	s += "<circle cx='800' cy='300' r='124' fill='none' stroke='%s' stroke-width='2' stroke-dasharray='5 9' opacity='0.8'/>" % sec
	s += "<circle cx='800' cy='300' r='112' fill='%s' opacity='0.12'/>" % pri
	s += _center_text(emb, 800.0, 300.0 - th * 3.5, cw, th, "#f8fafc", 1.0, 0.0, 0.96)
	s += "<path d='M680 190 L690 165 L702 184 L716 158 L730 180 L744 162 L752 190 Z' fill='%s' opacity='0.8'/>" % acc
	s += "<path d='M848 190 L860 162 L872 182 L886 160 L900 182 L914 166 L920 190 Z' fill='%s' opacity='0.6'/>" % acc

	# Piso.
	s += "<rect x='0' y='560' width='1600' height='160' fill='url(#floor)'/>"
	s += "<rect x='0' y='556' width='1600' height='8' fill='%s' opacity='0.9'/>" % acc
	s += "<rect x='0' y='552' width='1600' height='6' fill='%s' opacity='0.35'/>" % sec
	s += "<ellipse cx='800' cy='576' rx='650' ry='26' fill='%s' opacity='0.18'/>" % acc
	for tx in [-260, 40, 360, 620, 980, 1240, 1560, 1860]:
		s += "<path d='M800 564 L%d 720' stroke='%s' stroke-width='2.5' opacity='0.28'/>" % [tx, acc]
	for yy in [592, 632, 682]:
		s += "<path d='M0 %d L1600 %d' stroke='%s' stroke-width='2' opacity='0.16'/>" % [yy, yy, acc]
	# Marcações centrais da arena.
	s += "<ellipse cx='800' cy='580' rx='180' ry='22' fill='none' stroke='%s' stroke-width='3' opacity='0.35'/>" % sec

	# Colunas laterais e luzes.
	s += "<rect x='0' y='0' width='126' height='560' fill='url(#side)'/>"
	s += "<rect x='1474' y='0' width='126' height='560' fill='url(#side)' transform='translate(3074,0) scale(-1,1)'/>"
	s += "<rect x='118' y='0' width='8' height='560' fill='%s' opacity='0.85'/>" % acc
	s += "<rect x='1474' y='0' width='8' height='560' fill='%s' opacity='0.85'/>" % acc
	s += "<rect x='138' y='40' width='10' height='470' fill='%s' opacity='0.25'/>" % sec
	s += "<rect x='1452' y='40' width='10' height='470' fill='%s' opacity='0.25'/>" % sec
	for i in range(5):
		s += "<rect x='20' y='%d' width='80' height='8' rx='4' fill='%s' opacity='0.22'/>" % [70 + i * 96, acc]
		s += "<rect x='1500' y='%d' width='80' height='8' rx='4' fill='%s' opacity='0.22'/>" % [70 + i * 96, acc]
	s += "<rect x='0' y='0' width='1600' height='76' fill='url(#topfade)'/>"
	for lx in [250, 500, 800, 1100, 1350]:
		s += "<rect x='%d' y='16' width='96' height='10' rx='5' fill='%s' opacity='0.9'/>" % [lx - 48, acc]
		s += "<ellipse cx='%d' cy='28' rx='90' ry='22' fill='%s' opacity='0.12'/>" % [lx, sec]
	# Vinheta.
	s += "<rect width='1600' height='720' fill='none' stroke='#02040a' stroke-width='32' opacity='0.6'/>"
	s += "</svg>"
	return s


func _arena_decor(id: String, acc: String, pri: String, sec: String) -> String:
	var s := ""
	var ink := INK
	match id:
		"matematica":
			# Lousa com equações e formas geométricas.
			s += "<rect x='430' y='132' width='740' height='330' rx='14' fill='#0c2b26' stroke='#8a6a2f' stroke-width='12'/>"
			s += _pixel_text("X2 + Y2 = ?", 468.0, 170.0, 4.2, 5.2, "#f8fafc", 1.0, 0.0, 0.55)
			s += _pixel_text("A + B = C", 1010.0, 168.0, 3.2, 3.9, "#fde68a", 1.0, 0.0, 0.6)
			s += _pixel_text("3 * 7 = 21", 468.0, 392.0, 3.2, 3.9, "#fde68a", 1.0, 0.0, 0.6)
			s += _pixel_text("X = 42", 1040.0, 392.0, 3.6, 4.4, "#f8fafc", 1.0, 0.0, 0.6)
			s += "<path d='M330 470 L410 190 L490 470 Z' fill='none' stroke='%s' stroke-width='5' opacity='0.75'/>" % acc
			s += "<circle cx='330' cy='200' r='58' fill='none' stroke='%s' stroke-width='5' opacity='0.7'/><path d='M330 142 L330 258' stroke='%s' stroke-width='3' opacity='0.6'/>" % [acc, acc]
			s += "<path d='M1180 470 L1260 190 L1340 470 Z' fill='none' stroke='%s' stroke-width='5' opacity='0.65'/>" % sec
			s += "<path d='M1235 180 L1285 180 L1300 210 L1220 210 Z' fill='%s' opacity='0.5'/>" % sec
			s += _pixel_text("MATEMATICA", 650.0, 486.0, 3.2, 3.6, "#fde68a", 1.0, 0.0, 0.7)
		"portugues":
			# Estantes de livros e citações.
			for side in [0, 1]:
				var bx := 300.0 if side == 0 else 1150.0
				for shelf in range(4):
					s += "<rect x='%.0f' y='%d' width='150' height='78' rx='5' fill='#241016' stroke='%s' stroke-width='3' opacity='0.95'/>" % [bx, 150 + shelf * 88, acc]
					for b in range(7):
						var bh := 42 + (b * 7 + shelf * 5) % 22
						var col: String = ["#ef4444", "#f59e0b", "#f8fafc", "#7f1d1d", "#fca5a5"][(b + shelf) % 5]
						s += "<rect x='%.0f' y='%d' width='15' height='%d' rx='2' fill='%s'/>" % [bx + 10 + b * 19, 228 + shelf * 88 - bh, bh, col]
			s += "<path d='M700 440 Q752 420 800 446 Q848 420 900 440 L900 484 Q848 464 800 490 Q752 464 700 484 Z' fill='#f8fafc' opacity='0.85'/>"
			s += "<path d='M800 446 L800 490' stroke='%s' stroke-width='4'/>" % ink
			s += _pixel_text("VERBO", 520.0, 150.0, 3.6, 4.2, "#fca5a5", 1.0, 0.0, 0.75)
			s += _pixel_text("CRASE", 1010.0, 150.0, 3.6, 4.2, "#fde68a", 1.0, 0.0, 0.75)
			s += _pixel_text("TEXTO", 690.0, 498.0, 3.2, 3.6, "#f8fafc", 1.0, 0.0, 0.55)
			s += "<circle cx='470' cy='120' r='10' fill='%s' opacity='0.7'/><circle cx='1130' cy='120' r='10' fill='%s' opacity='0.7'/>" % [acc, acc]
		"ia":
			# Rede neural no painel.
			var nodes := [Vector2(430, 200), Vector2(400, 320), Vector2(460, 440), Vector2(560, 160), Vector2(590, 470), Vector2(1080, 190), Vector2(1040, 320), Vector2(1140, 440), Vector2(1180, 250), Vector2(1240, 360)]
			for i in range(nodes.size()):
				for j in range(i + 1, nodes.size()):
					if (i + j) % 3 == 0:
						s += "<path d='M%.0f %.0f L%.0f %.0f' stroke='%s' stroke-width='2' opacity='0.35'/>" % [nodes[i].x, nodes[i].y, nodes[j].x, nodes[j].y, acc]
			for i in range(nodes.size()):
				s += "<circle cx='%.0f' cy='%.0f' r='9' fill='%s' stroke='%s' stroke-width='2'/><circle cx='%.0f' cy='%.0f' r='3' fill='#f8fafc'/>" % [nodes[i].x, nodes[i].y, pri, acc, nodes[i].x, nodes[i].y]
			for k in range(6):
				var y := 160.0 + k * 62.0
				s += "<path d='M300 %d L340 %d L372 %d L410 %d' fill='none' stroke='%s' stroke-width='2.5' opacity='0.45'/>" % [y, y, y + 16, y + 16, sec]
				s += "<path d='M1290 %d L1250 %d L1218 %d L1180 %d' fill='none' stroke='%s' stroke-width='2.5' opacity='0.45'/>" % [y, y, y + 16, y + 16, sec]
				s += "<circle cx='300' cy='%d' r='4' fill='%s'/><circle cx='1290' cy='%d' r='4' fill='%s'/>" % [y, acc, y, acc]
			s += _pixel_text("PROMPT", 540.0, 126.0, 3.0, 3.5, "#d8b4fe", 1.0, 0.0, 0.8)
			s += _pixel_text("ALUCINACAO", 970.0, 126.0, 2.5, 3.0, "#d8b4fe", 1.0, 0.0, 0.75)
		"edfisica":
			# Quadra e placar.
			s += "<rect x='570' y='120' width='460' height='96' rx='12' fill='#07130d' stroke='%s' stroke-width='5'/>" % acc
			s += _pixel_text("ALUNO", 594.0, 142.0, 3.4, 4.0, "#f8fafc", 1.0, 0.0, 0.85)
			s += _pixel_text("0", 750.0, 134.0, 5.0, 6.0, "#fde047")
			s += _pixel_text("X", 790.0, 142.0, 3.6, 4.2, "#f472b6")
			s += _pixel_text("99", 840.0, 134.0, 5.0, 6.0, "#fb7185")
			s += _pixel_text("ED. FISICA", 610.0, 184.0, 2.8, 3.2, "#86efac", 1.0, 0.0, 0.8)
			# Linhas de quadra e bolas.
			s += "<path d='M470 500 L470 150 M1130 500 L1130 150' stroke='%s' stroke-width='4' opacity='0.45'/>" % sec
			s += "<path d='M470 330 Q620 250 800 300 Q980 350 1130 250' fill='none' stroke='%s' stroke-width='3' opacity='0.75'/>" % acc
			s += "<circle cx='430' cy='430' r='42' fill='%s' stroke='%s' stroke-width='4'/><path d='M392 430 Q430 400 468 430 M430 388 Q410 430 430 472' fill='none' stroke='%s' stroke-width='3'/>" % [pri, ink, acc]
			s += "<circle cx='1175' cy='160' r='34' fill='%s' stroke='%s' stroke-width='4'/><path d='M1142 160 Q1175 136 1208 160' fill='none' stroke='%s' stroke-width='3'/>" % [sec, ink, ink]
			# Faixas.
			s += "<path d='M300 150 L300 310 L370 290 L370 130 Z' fill='%s' opacity='0.8' stroke='%s' stroke-width='3'/>" % [pri, acc]
			s += _pixel_text("FOCO", 310.0, 170.0, 2.4, 3.0, "#f8fafc")
			s += "<path d='M1300 150 L1300 310 L1230 290 L1230 130 Z' fill='%s' opacity='0.8' stroke='%s' stroke-width='3'/>" % [pri, acc]
			s += _pixel_text("FORCA", 1240.0, 170.0, 2.4, 3.0, "#f8fafc")
		"banco_dados":
			# Racks de servidores laterais e cilindros de banco de dados.
			for side in [0, 1]:
				var bx := 290.0 if side == 0 else 1150.0
				s += "<rect x='%.0f' y='140' width='170' height='360' rx='10' fill='#06181b' stroke='%s' stroke-width='4'/>" % [bx, acc]
				for i in range(8):
					s += "<rect x='%.0f' y='%d' width='140' height='30' rx='5' fill='#0e2f33' stroke='%s' stroke-width='2'/>" % [bx + 15, 156 + i * 42, sec]
					s += "<circle cx='%.0f' cy='%d' r='4' fill='%s'/><circle cx='%.0f' cy='%d' r='4' fill='%s'/><rect x='%.0f' y='%d' width='60' height='6' rx='3' fill='%s' opacity='0.7'/>" % [bx + 34, 171 + i * 42, "#4ade80" if i % 3 != 0 else "#f87171", bx + 52, 171 + i * 42, acc, bx + 70, 168 + i * 42, acc]
			for cx in [520.0, 1080.0]:
				for i in range(3):
					var cy := 160.0 + i * 30.0
					s += "<rect x='%.0f' y='%.0f' width='64' height='24' rx='10' fill='%s' fill-opacity='0.45' stroke='%s' stroke-width='3'/><ellipse cx='%.0f' cy='%.0f' rx='32' ry='12' fill='%s' stroke='%s' stroke-width='3'/>" % [cx - 32.0, cy, sec, acc, cx, cy, sec, acc]
			s += _pixel_text("SELECT *", 650.0, 128.0, 3.4, 4.0, "#99f6e4", 1.0, 0.0, 0.8)
			s += _pixel_text("FROM ALUNOS", 880.0, 464.0, 2.6, 3.0, "#99f6e4", 1.0, 0.0, 0.7)
		"frontend":
			# Janelas de navegador e paleta de cores.
			for w in range(2):
				var wx := 300.0 if w == 0 else 1000.0
				var wy := 140.0 + w * 26.0
				s += "<rect x='%.0f' y='%.0f' width='300' height='220' rx='12' fill='#1a0d18' stroke='%s' stroke-width='3.5'/>" % [wx, wy, acc]
				s += "<rect x='%.0f' y='%.0f' width='300' height='28' rx='12' fill='#2a1426'/>" % [wx, wy]
				s += "<circle cx='%.0f' cy='%.0f' r='5' fill='#fb7185'/><circle cx='%.0f' cy='%.0f' r='5' fill='#fbbf24'/><circle cx='%.0f' cy='%.0f' r='5' fill='#4ade80'/>" % [wx + 18, wy + 14, wx + 36, wy + 14, wx + 54, wy + 14]
				s += "<rect x='%.0f' y='%.0f' width='150' height='96' rx='8' fill='%s' opacity='0.8'/><rect x='%.0f' y='%.0f' width='100' height='14' rx='7' fill='#f8fafc' opacity='0.7'/><rect x='%.0f' y='%.0f' width='120' height='10' rx='5' fill='%s' opacity='0.7'/><rect x='%.0f' y='%.0f' width='90' height='10' rx='5' fill='%s' opacity='0.5'/>" % [wx + 20, wy + 46, 120.0 if w == 0 else 140.0, wx + 20, wy + 154, wx + 146, wy + 154, sec, wx + 20, wy + 176, acc]
			# Paleta de cores.
			var swatches := ["#ec4899", "#f472b6", "#fbcfe8", "#a855f7", "#38bdf8", "#facc15"]
			for i in range(swatches.size()):
				s += "<rect x='%d' y='%d' width='26' height='26' rx='6' fill='%s' stroke='%s' stroke-width='2'/>" % [895 + (i % 2) * 34, 180 + int(i / 2) * 34, swatches[i], ink]
			s += _pixel_text("< / >", 650.0, 128.0, 4.0, 4.8, "#fbcfe8", 1.0, 0.0, 0.85)
			s += "<path d='M700 480 Q800 440 900 480' fill='none' stroke='%s' stroke-width='5' stroke-linecap='round' opacity='0.75'/>" % acc
			s += "<circle cx='540' cy='430' r='38' fill='%s' opacity='0.8' stroke='%s' stroke-width='3'/>" % [sec, ink]
		"backend":
			# Terminais com código e servidores.
			for side in [0, 1]:
				var bx := 286.0 if side == 0 else 1146.0
				s += "<rect x='%.0f' y='140' width='168' height='356' rx='10' fill='#061025' stroke='%s' stroke-width='4'/>" % [bx, acc]
				for i in range(6):
					s += "<rect x='%.0f' y='%d' width='136' height='42' rx='5' fill='#0d1f45' stroke='%s' stroke-width='2'/>" % [bx + 16, 154 + i * 54, sec]
					s += "<circle cx='%.0f' cy='%d' r='4' fill='%s'/><circle cx='%.0f' cy='%d' r='4' fill='%s'/><rect x='%.0f' y='%d' width='58' height='5' rx='2.5' fill='%s' opacity='0.7'/>" % [bx + 32, 175 + i * 54, "#60a5fa" if i % 4 != 0 else "#f87171", bx + 48, 175 + i * 54, acc, bx + 68, 172 + i * 54, acc]
			for w in range(2):
				var wx := 470.0 + w * 330.0
				var wy := 150.0 + w * 140.0
				s += "<rect x='%.0f' y='%.0f' width='300' height='170' rx='10' fill='#060c1c' stroke='%s' stroke-width='3'/>" % [wx, wy, sec]
				s += "<rect x='%.0f' y='%.0f' width='300' height='24' rx='10' fill='#0f1f4d'/>" % [wx, wy]
				s += _pixel_text("API", wx + 12.0, wy + 8.0, 1.6, 1.4, "#93c5fd")
				for k in range(4):
					s += "<rect x='%.0f' y='%d' width='%d' height='7' rx='3.5' fill='%s' opacity='0.72'/>" % [wx + 16.0, wy + 40 + k * 24, 90 + ((k * 37 + w * 21) % 140), [acc, "#60a5fa", "#93c5fd", "#f87171"][k]]
			s += _pixel_text("ERRO 500", 650.0, 128.0, 3.6, 4.2, "#fca5a5", 1.0, 0.0, 0.85)
			s += _pixel_text("GET /APROVAR", 830.0, 470.0, 2.6, 3.0, "#93c5fd", 1.0, 0.0, 0.75)
		"versionamento":
			# Grafo de branches e terminal.
			s += "<rect x='520' y='140' width='560' height='250' rx='12' fill='#150b06' stroke='%s' stroke-width='4'/>" % acc
			s += "<path d='M580 330 L700 330 L780 260 L900 260 L980 190 L1040 190' fill='none' stroke='%s' stroke-width='6' stroke-linecap='round' stroke-linejoin='round'/>" % sec
			s += "<path d='M700 330 L780 260 L820 300 L940 300 L1020 340' fill='none' stroke='%s' stroke-width='5' stroke-linecap='round' stroke-linejoin='round' stroke-dasharray='2 0'/>" % acc
			for p in [Vector2(580, 330), Vector2(700, 330), Vector2(780, 260), Vector2(900, 260), Vector2(980, 190), Vector2(1040, 190), Vector2(820, 300), Vector2(940, 300), Vector2(1020, 340)]:
				s += "<circle cx='%.0f' cy='%.0f' r='11' fill='#1a0c06' stroke='%s' stroke-width='4'/><circle cx='%.0f' cy='%.0f' r='4' fill='%s'/>" % [p.x, p.y, "#f8fafc", p.x, p.y, acc]
			s += _pixel_text("MAIN", 560.0, 160.0, 2.8, 3.2, "#fb923c", 1.0, 0.0, 0.85)
			s += _pixel_text("FEATURE", 938.0, 154.0, 2.8, 3.2, "#fde68a", 1.0, 0.0, 0.85)
			s += "<rect x='330' y='410' width='300' height='92' rx='10' fill='#0b0f1c' stroke='%s' stroke-width='3'/>" % sec
			s += _pixel_text("GIT PUSH", 350.0, 434.0, 2.8, 3.2, "#fde68a", 1.0, 0.0, 0.85)
			s += _pixel_text("--FORCE", 350.0, 466.0, 2.8, 3.2, "#fb923c", 1.0, 0.0, 0.85)
			s += "<rect x='970' y='410' width='300' height='92' rx='10' fill='#0b0f1c' stroke='%s' stroke-width='3'/>" % sec
			s += _pixel_text("MERGE", 992.0, 434.0, 2.8, 3.2, "#fde68a", 1.0, 0.0, 0.85)
			s += _pixel_text("CONFLICT", 992.0, 466.0, 2.8, 3.2, "#fb923c", 1.0, 0.0, 0.85)
		"mobile":
			# Celulares flutuantes e ondas de sinal.
			for side in [0, 1]:
				for k in range(2):
					var px := (300.0 if side == 0 else 1160.0) + float(k) * 70.0 + float(k % 2) * 14.0
					var py := 150.0 + float(k) * 150.0
					s += "<g transform='rotate(%d %.0f %.0f)'><rect x='%.0f' y='%.0f' width='76' height='132' rx='14' fill='#07141c' stroke='%s' stroke-width='4'/><rect x='%.0f' y='%.0f' width='60' height='104' rx='9' fill='%s' opacity='0.75'/><circle cx='%.0f' cy='%.0f' r='8' fill='%s' opacity='0.8'/><rect x='%.0f' y='%.0f' width='28' height='6' rx='3' fill='%s' opacity='0.8'/></g>" % [(-10 if k == 0 else 12), px + 38.0, py + 66.0, px, py, acc, px + 8.0, py + 10.0, pri, px + 38.0, py + 124.0, sec, px + 24.0, py + 24.0, acc]
			for cx in [520.0, 1080.0]:
				s += "<circle cx='%.0f' cy='320' r='36' fill='none' stroke='%s' stroke-width='5' opacity='0.6'/><circle cx='%.0f' cy='320' r='68' fill='none' stroke='%s' stroke-width='4' opacity='0.4'/><circle cx='%.0f' cy='320' r='100' fill='none' stroke='%s' stroke-width='3' opacity='0.25'/><circle cx='%.0f' cy='320' r='10' fill='%s'/>" % [cx, sec, cx, acc, cx, acc, cx, sec]
			s += _pixel_text("NOTIFICACAO", 640.0, 128.0, 3.0, 3.5, "#a5f3fc", 1.0, 0.0, 0.8)
			s += _pixel_text("99+", 742.0, 458.0, 4.4, 5.0, "#22d3ee", 1.0, 0.0, 0.9)
		"multidisciplinar":
			# Dez segmentos coloridos representando as matérias.
			var cols := ["#f59e0b", "#ef4444", "#a855f7", "#22c55e", "#14b8a6", "#ec4899", "#3b82f6", "#f97316", "#06b6d4", "#eab308"]
			for i in range(10):
				var ang := -PI * 0.5 + TAU * float(i) / 10.0
				var ca := cos(ang)
				var sa := sin(ang)
				var x1 := 800.0 + ca * 190.0
				var y1 := 300.0 + sa * 160.0
				var x2 := 800.0 + ca * 275.0
				var y2 := 300.0 + sa * 228.0
				s += "<path d='M%.0f %.0f L%.0f %.0f' stroke='%s' stroke-width='16' stroke-linecap='round' opacity='0.75'/>" % [x1, y1, x2, y2, cols[i]]
				s += "<circle cx='%.0f' cy='%.0f' r='25' fill='#0b1020' stroke='%s' stroke-width='6'/><circle cx='%.0f' cy='%.0f' r='7' fill='%s'/>" % [x2, y2, cols[i], x2, y2, cols[i]]
			for side in [0, 1]:
				var bx := 300.0 if side == 0 else 1160.0
				for k in range(4):
					s += "<rect x='%.0f' y='%d' width='140' height='56' rx='10' fill='#121828' stroke='%s' stroke-width='3' opacity='0.9'/>" % [bx, 150 + k * 74, cols[(k + side * 4) % 10]]
					s += _pixel_text(["MAT", "PORT", "IA", "EDF"][k], bx + 16.0, 168.0 + k * 74, 2.2, 2.6, "#f8fafc", 1.0, 0.0, 0.8)
			s += _pixel_text("PROVA SURPRESA", 618.0, 128.0, 3.2, 3.7, "#fde68a", 1.0, 0.0, 0.85)
		"boletim":
			# Boletins espalhados, notas vermelhas e raios.
			for side in [0, 1]:
				for k in range(3):
					var bx := (285.0 if side == 0 else 1125.0) + float((k * 37) % 45)
					var by := 140.0 + float(k) * 118.0
					s += "<g transform='rotate(%d %.0f %.0f)'><rect x='%.0f' y='%.0f' width='180' height='104' rx='8' fill='#f3e8d2' stroke='%s' stroke-width='3.5'/><rect x='%.0f' y='%.0f' width='180' height='22' rx='8' fill='%s'/>" % [(-8 + k * 7) if side == 0 else (9 - k * 6), bx + 90.0, by + 52.0, bx, by, ink, bx, by, pri]
					for c in range(4):
						s += "<rect x='%.0f' y='%.0f' width='22' height='9' rx='3' fill='#b91c1c' opacity='0.8'/>" % [bx + 16.0 + c * 38.0, by + 42.0]
						s += "<rect x='%.0f' y='%.0f' width='22' height='9' rx='3' fill='#b91c1c' opacity='0.5'/>" % [bx + 16.0 + c * 38.0, by + 64.0]
					s += "<path d='M%.0f %.0f l18 -12 l-8 20 l16 8 l-26 4 Z' fill='#dc2626' opacity='0.9'/></g>" % [bx + 118.0, by + 34.0]
			s += "<path d='M520 130 L570 230 L530 236 L590 340 L560 345 L600 430' fill='none' stroke='%s' stroke-width='5' stroke-linejoin='round' opacity='0.75'/>" % acc
			s += "<path d='M1080 130 L1030 230 L1070 236 L1010 340 L1040 345 L1000 430' fill='none' stroke='%s' stroke-width='5' stroke-linejoin='round' opacity='0.75'/>" % acc
			s += _pixel_text("BOLETIM", 640.0, 128.0, 5.0, 5.8, "#fde68a", 1.0, 0.0, 0.95)
			s += _pixel_text("REPROVADO?", 650.0, 464.0, 3.2, 3.8, "#fca5a5", 1.0, 0.0, 0.8)
	return s


func _arena_fg(cfg: Dictionary) -> String:
	var acc: String = cfg["accent"]
	var pri: String = cfg["primary"]
	var sec: String = cfg["secondary"]
	var s := "<svg xmlns='http://www.w3.org/2000/svg' width='1600' height='720' viewBox='0 0 1600 720'>"
	s += "<defs>"
	s += "<linearGradient id='vleft' x1='0' y1='0' x2='1' y2='0'><stop offset='0' stop-color='#02040a' stop-opacity='0.82'/><stop offset='1' stop-color='#02040a' stop-opacity='0'/></linearGradient>"
	s += "<linearGradient id='vright' x1='1' y1='0' x2='0' y2='0'><stop offset='0' stop-color='#02040a' stop-opacity='0.82'/><stop offset='1' stop-color='#02040a' stop-opacity='0'/></linearGradient>"
	s += "<linearGradient id='vbottom' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='#02040a' stop-opacity='0'/><stop offset='0.55' stop-color='#02040a' stop-opacity='0.7'/><stop offset='1' stop-color='#02040a' stop-opacity='0.95'/></linearGradient>"
	s += "<radialGradient id='spot' cx='0.5' cy='0.5' r='0.5'><stop offset='0' stop-color='%s' stop-opacity='0.22'/><stop offset='1' stop-color='%s' stop-opacity='0'/></radialGradient>" % [sec, acc]
	s += "</defs>"
	# Feixes de luz dos cantos.
	s += "<ellipse cx='180' cy='650' rx='360' ry='170' fill='url(#spot)'/>"
	s += "<ellipse cx='1420' cy='650' rx='360' ry='170' fill='url(#spot)'/>"
	# Pilares em primeiro plano (dão profundidade ao parallax).
	s += "<rect x='0' y='0' width='82' height='720' fill='#05070f'/>"
	s += "<rect x='1518' y='0' width='82' height='720' fill='#05070f'/>"
	s += "<rect x='76' y='0' width='7' height='720' fill='%s' opacity='0.8'/>" % acc
	s += "<rect x='1517' y='0' width='7' height='720' fill='%s' opacity='0.8'/>" % acc
	for i in range(7):
		s += "<rect x='16' y='%d' width='44' height='10' rx='5' fill='%s' opacity='0.35'/>" % [60 + i * 96, acc]
		s += "<rect x='1540' y='%d' width='44' height='10' rx='5' fill='%s' opacity='0.35'/>" % [60 + i * 96, acc]
	# Vigas superiores e cabos.
	s += "<rect x='82' y='0' width='1436' height='30' fill='#04060d'/>"
	for lx in [250, 800, 1350]:
		s += "<path d='M%d 30 L%d 58' stroke='%s' stroke-width='5' stroke-linecap='round' opacity='0.8'/>" % [lx, lx, acc]
		s += "<rect x='%d' y='56' width='72' height='12' rx='6' fill='%s' opacity='0.9'/>" % [lx - 36, sec]
		s += "<ellipse cx='%d' cy='68' rx='90' ry='30' fill='url(#spot)'/>" % lx
	s += "<path d='M82 26 Q420 70 800 28 Q1180 70 1518 26' fill='none' stroke='%s' stroke-width='3' opacity='0.65'/>" % pri
	# Poeira/faíscas decorativas.
	var dots := [[160, 190], [260, 420], [330, 120], [1270, 160], [1360, 310], [1440, 480], [420, 250], [1170, 230], [200, 560], [1400, 590]]
	for i in range(dots.size()):
		var d: Array = dots[i]
		s += "<rect x='%d' y='%d' width='5' height='5' fill='%s' opacity='%.2f' transform='rotate(45 %d %d)'/>" % [d[0], d[1], acc, 0.35 + 0.05 * (i % 5), d[0], d[1]]
	# Vinhetas e base.
	s += "<rect x='0' y='0' width='250' height='720' fill='url(#vleft)'/>"
	s += "<rect x='1350' y='0' width='250' height='720' fill='url(#vright)'/>"
	s += "<rect x='0' y='628' width='1600' height='92' fill='url(#vbottom)'/>"
	s += "</svg>"
	return s


func _menu_fallback_svg() -> String:
	var cfg: Dictionary = BOSSES[BOSSES.size() - 1]
	return _arena_bg(cfg)
