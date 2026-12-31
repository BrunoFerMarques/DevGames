extends Control
class_name PauseMenu
## Tela de pausa: congela o jogo (get_tree().paused) e oferece continuar, as
## opcoes de som e tremor (as mesmas do menu inicial) e voltar ao menu.
## Roda com process_mode ALWAYS (na cena), entao continua respondendo com a
## arvore pausada. Quem decide quando pode pausar e' o Main (Esc, botao voltar
## do Android e o botao de pausa na tela).
## Voltar ao menu pede confirmacao: o jogo so salva no checkpoint (chefe
## vencido), entao o que foi feito depois dele se perde.

## Confirmou "Voltar ao menu" (o jogo ja saiu da pausa; Main troca a tela).
signal to_menu

@onready var panel: PanelContainer = $Panel
@onready var main_box: VBoxContainer = $Panel/Main
@onready var confirm_box: VBoxContainer = $Panel/Confirm
@onready var resume_btn: Button = $Panel/Main/Resume
@onready var music_toggle: CheckButton = $Panel/Main/Music
@onready var sfx_toggle: CheckButton = $Panel/Main/Effects
@onready var shake_toggle: CheckButton = $Panel/Main/Shake
@onready var menu_btn: Button = $Panel/Main/Menu
@onready var confirm_text: Label = $Panel/Confirm/Text
@onready var confirm_yes: Button = $Panel/Confirm/Buttons/Yes
@onready var confirm_no: Button = $Panel/Confirm/Buttons/No

func _ready() -> void:
	visible = false
	resume_btn.pressed.connect(close)
	music_toggle.toggled.connect(Game.set_music_on)
	sfx_toggle.toggled.connect(Game.set_sfx_on)
	shake_toggle.toggled.connect(Game.set_screen_shake)
	menu_btn.pressed.connect(_ask_menu)
	confirm_no.pressed.connect(_show_main)
	confirm_yes.pressed.connect(func():
		close()
		to_menu.emit()
	)

func open() -> void:
	if visible:
		return
	visible = true
	get_tree().paused = true
	music_toggle.set_pressed_no_signal(Game.music_on)
	sfx_toggle.set_pressed_no_signal(Game.sfx_on)
	shake_toggle.set_pressed_no_signal(Game.screen_shake)
	_show_main()
	# Entra com "pop", como o fim de jogo.
	panel.pivot_offset = panel.size / 2.0
	panel.scale = Vector2.ONE * 0.9
	panel.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(panel, "modulate:a", 1.0, 0.15)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func close() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = false

## Esc / botao voltar: sai da confirmacao, ou fecha a pausa.
func back() -> void:
	if confirm_box.visible:
		_show_main()
	else:
		close()

func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		back()
		get_viewport().set_input_as_handled()

func _show_main() -> void:
	confirm_box.visible = false
	main_box.visible = true
	resume_btn.grab_focus()

func _ask_menu() -> void:
	if Game.has_checkpoint():
		confirm_text.text = "O jogo só salva quando você vence um chefe. O que você fez depois disso se perde, e \"Continuar\" no menu volta para o Setor %d." % Game.checkpoint["ante"]
	else:
		confirm_text.text = "Você ainda não venceu nenhum chefe, então esta partida se perde."
	main_box.visible = false
	confirm_box.visible = true
	confirm_no.grab_focus()
