extends Control
class_name TouchHint
## Toque longo mostra a descricao (tooltip_text) do que esta debaixo do dedo:
## no celular nao existe "passar o mouse por cima". Segurou parado HOLD_TIME,
## acha o controle no ponto, sobe pelos pais ate um tooltip e mostra num balao
## acima do dedo; soltou, o balao some. O botao debaixo do dedo nao dispara
## (senao segurar pra ler selecionaria o navio).
## So escuta toque de verdade (InputEventScreenTouch): no PC continua o
## tooltip normal do mouse.

const HOLD_TIME := 0.45
const MOVE_TOLERANCE := 16.0   # px que o dedo pode tremer sem cancelar
const MAX_WIDTH := 320.0
const FINGER_GAP := 56.0       # balao acima do dedo, pra mao nao cobrir
const EDGE := 8.0              # distancia minima da borda da tela

var _holding: bool = false
var _hold_pos: Vector2 = Vector2.ZERO
var _elapsed: float = 0.0
var _panel: PanelContainer
var _label: Label

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.039, 0.106, 0.2, 0.97)
	sb.border_color = Color(0.952941, 0.768627, 0.294118, 1)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10)
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.visible = false
	add_child(_panel)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 18)
	_panel.add_child(_label)
	set_process(false)

## Balao aberto agora (teste e Main).
func is_showing() -> bool:
	return _panel.visible

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.index == 0:
		if event.pressed:
			_holding = true
			_hold_pos = event.position
			_elapsed = 0.0
			set_process(true)
		else:
			_holding = false
			set_process(false)
			_panel.visible = false
	elif event is InputEventScreenDrag and event.index == 0 and _holding and not _panel.visible:
		if event.position.distance_to(_hold_pos) > MOVE_TOLERANCE:
			_holding = false
			set_process(false)

func _process(delta: float) -> void:
	if not _holding:
		set_process(false)
		return
	_elapsed += delta
	if _elapsed >= HOLD_TIME:
		set_process(false)
		_show_at(_hold_pos)

func _show_at(pos: Vector2) -> void:
	var hit := _pick(get_parent(), pos)
	if hit == null:
		return
	var owner_ctrl: Control = null
	var tip := ""
	var c: Control = hit
	while c:
		tip = c.get_tooltip(c.get_global_transform().affine_inverse() * pos)
		if tip != "":
			owner_ctrl = c
			break
		# Como o tooltip do mouse: so atravessa controles que deixam o clique passar.
		if c.mouse_filter == Control.MOUSE_FILTER_STOP:
			break
		c = c.get_parent() as Control
	if owner_ctrl == null:
		return
	_cancel_press(hit)
	_label.text = _wrap(tip)
	_panel.visible = true
	_panel.size = Vector2.ZERO
	_panel.size = _panel.get_combined_minimum_size()
	var view := get_viewport_rect().size
	var p := Vector2(pos.x - _panel.size.x / 2.0, pos.y - FINGER_GAP - _panel.size.y)
	# Sem espaco em cima (dedo perto do topo): vai pra baixo do dedo.
	if p.y < EDGE:
		p.y = pos.y + FINGER_GAP
	p.x = clampf(p.x, EDGE, view.x - _panel.size.x - EDGE)
	p.y = clampf(p.y, EDGE, view.y - _panel.size.y - EDGE)
	_panel.position = p

## Quebra a linha na mao em MAX_WIDTH: o autowrap do Label mede a altura na
## largura que ele tem antes do layout e o balao nascia com uma palavra por
## linha. Linha curta fica do tamanho dela.
func _wrap(text: String) -> String:
	var font := _label.get_theme_font("font")
	var font_size := _label.get_theme_font_size("font_size")
	var out := PackedStringArray()
	for para in text.split("\n"):
		var line := ""
		for word in para.split(" ", false):
			var attempt := word if line == "" else line + " " + word
			if line != "" and font.get_string_size(attempt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > MAX_WIDTH:
				out.append(line)
				line = word
			else:
				line = attempt
		out.append(line)
	return "\n".join(out)

## O botao segurado nao pode disparar quando o dedo soltar: desligar e ligar
## de novo zera o "clique em andamento" do BaseButton.
func _cancel_press(hit: Control) -> void:
	var c: Control = hit
	while c:
		if c is BaseButton:
			var b := c as BaseButton
			if not b.disabled:
				b.disabled = true
				b.disabled = false
			return
		c = c.get_parent() as Control

## Controle visivel mais de cima no ponto (os filhos desenham por cima do pai,
## e o ultimo irmao por cima dos anteriores).
func _pick(node: Node, pos: Vector2) -> Control:
	if node == self:
		return null
	var ctrl := node as Control
	if ctrl and ctrl.clip_contents and not ctrl.get_global_rect().has_point(pos):
		return null
	for i in range(node.get_child_count() - 1, -1, -1):
		var child := node.get_child(i) as Control
		if child == null or not child.visible:
			continue
		var hit := _pick(child, pos)
		if hit:
			return hit
	if ctrl and ctrl.mouse_filter != Control.MOUSE_FILTER_IGNORE and ctrl.get_global_rect().has_point(pos):
		return ctrl
	return null
