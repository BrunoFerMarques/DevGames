extends VBoxContainer
class_name OrderBar
## Ordens taticas guardadas (cartas de uso unico), na quina de baixo da
## coluna esquerda, embaixo dos Almirantes. Visivel no jogo e na loja.
## Clicar na carta abre um painel com o que ela faz e "Usar" (na loja tambem
## "Vender"). Ordem de alvo entra na mira do Board: o proximo clique numa casa
## aplica; clicar na carta de novo, botao direito ou Esc cancela.
## Embaixo das cartas aparece o que esta valendo (Fogo Concentrado, Disciplina).

signal sell_requested(order: OrderDef)

const CARD_MARGIN := 4
const CARD_SIZE := Vector2(64 + CARD_MARGIN * 2, 64 + CARD_MARGIN * 2)
const VIOLET := Color("#b48cf0")
const VIOLET_DIM := Color(0.71, 0.55, 0.94, 0.3)
const RED := Color("#e43c4f")
const CARD_BG := Color("#1e1840")

var _board: Board = null
var _shop_mode: bool = false
var _status: Label

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_END
	Game.orders_changed.connect(_refresh)
	_refresh()

func bind(board: Board) -> void:
	_board = board
	board.order_pending_changed.connect(func(_o): _refresh())
	board.order_used.connect(func(_o): _refresh())
	board.round_started.connect(_refresh)
	board.shot_resolved.connect(func(_d): _refresh_status())
	_refresh()

## Loja: painel ganha "Vender"; ordens de batalha nao dao pra usar.
func set_shop_mode(v: bool) -> void:
	_shop_mode = v
	if v and _board:
		_board.cancel_order()
	_refresh()

func _refresh() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var header := Label.new()
	header.text = "Ordens %d/%d" % [Game.orders.size(), Game.MAX_ORDERS]
	header.add_theme_color_override("font_color", VIOLET)
	add_child(header)
	for i in Game.MAX_ORDERS:
		add_child(_make_card(Game.orders[i]) if i < Game.orders.size() else _make_slot())
	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 12)
	_status.add_theme_color_override("font_color", VIOLET)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(CARD_SIZE.x + 20, 0)
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_status)
	_refresh_status()

## O que esta valendo agora (ordens ja usadas esperando o tiro certo).
func _refresh_status() -> void:
	if _status == null or not is_instance_valid(_status):
		return
	var lines: PackedStringArray = []
	if _board and not _shop_mode:
		if _board.pending_order:
			lines.append("Mira: %s" % _board.pending_order.display_name)
		if _board.double_next_hit:
			lines.append("Fogo Concentrado")
		if _board.combo_guard:
			lines.append("Disciplina")
	_status.text = "\n".join(lines)

func _card_style(border: Color, width: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = CARD_BG
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(6)
	return sb

## Espaco vazio: mostra que cabe mais uma ordem.
func _make_slot() -> Control:
	var slot := Panel.new()
	slot.custom_minimum_size = CARD_SIZE
	slot.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var sb := _card_style(VIOLET_DIM, 2)
	sb.bg_color = Color(CARD_BG, 0.35)
	slot.add_theme_stylebox_override("panel", sb)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return slot

func _make_card(order: OrderDef) -> Control:
	var aiming := _board != null and _board.pending_order == order
	var sb := _card_style(Color.WHITE if aiming else VIOLET, 3 if aiming else 2)
	var btn := Button.new()
	btn.custom_minimum_size = CARD_SIZE
	btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	for slot in ["normal", "hover", "pressed", "focus", "disabled"]:
		btn.add_theme_stylebox_override(slot, sb)
	btn.tooltip_text = "%s\n%s" % [order.display_name, order.description]
	btn.pressed.connect(func():
		if aiming:
			_board.cancel_order()
		else:
			_show_info(order, btn)
	)
	var content: Control
	if order.icon:
		var icon := TextureRect.new()
		icon.texture = order.icon
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		content = icon
	else:
		var name_lbl := Label.new()
		name_lbl.text = order.display_name
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_lbl.add_theme_font_size_override("font_size", 10)
		content = name_lbl
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(content)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, CARD_MARGIN)
	return btn

func _block_reason(order: OrderDef) -> String:
	if not order.battle_only:
		return Game.global_order_block(order)
	if _shop_mode or _board == null or not _board.visible:
		return "Só durante a rodada."
	return _board.order_block(order)

## Painel colado a direita da carta: nome, efeito, motivo de nao dar pra usar
## agora e os botoes. Clique fora fecha.
func _show_info(order: OrderDef, card: Control) -> void:
	var popup := PopupPanel.new()
	add_child(popup)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	popup.add_child(box)

	var title := Label.new()
	title.text = order.display_name
	title.add_theme_color_override("font_color", VIOLET)
	box.add_child(title)
	var desc := Label.new()
	desc.text = order.description
	desc.custom_minimum_size = Vector2(220, 0)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	box.add_child(desc)
	var reason := _block_reason(order)
	if reason != "":
		var why := Label.new()
		why.text = reason
		why.add_theme_color_override("font_color", RED)
		box.add_child(why)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var use_btn := Button.new()
	use_btn.text = "Mirar" if order.target == OrderDef.Target.CELL else "Usar"
	use_btn.disabled = reason != ""
	use_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	use_btn.pressed.connect(func():
		popup.hide()
		_use(order)
	)
	row.add_child(use_btn)
	if _shop_mode:
		var sell_btn := Button.new()
		sell_btn.text = "Vender $%d" % Game.ORDER_SELL_REFUND
		sell_btn.add_theme_color_override("font_color", RED)
		sell_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sell_btn.pressed.connect(func():
			popup.hide()
			sell_requested.emit(order)
		)
		row.add_child(sell_btn)
	var cancel_btn := Button.new()
	cancel_btn.text = "Fechar"
	cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel_btn.pressed.connect(popup.hide)
	row.add_child(cancel_btn)

	popup.popup_hide.connect(popup.queue_free)
	var r := card.get_global_rect()
	# Painel abre pra cima: a carta fica no pe da tela.
	popup.popup(Rect2i(Vector2i(int(r.end.x) + 8, int(r.position.y) - 60), Vector2i(260, 0)))

func _use(order: OrderDef) -> void:
	if order.battle_only:
		_board.use_order(order)
		return
	if Game.use_global_order(order):
		Sfx.play(&"coin" if order.id == &"contrabando" else &"buy")
		if _board and _board.visible:
			_board.order_used.emit(order)

## Mira ligada: botao direito ou Esc cancela (as casas engolem o clique
## direito, entao escuta antes delas).
func _input(event: InputEvent) -> void:
	if _board == null or _board.pending_order == null:
		return
	var cancel := false
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		cancel = true
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		cancel = true
	if cancel:
		_board.cancel_order()
		get_viewport().set_input_as_handled()
