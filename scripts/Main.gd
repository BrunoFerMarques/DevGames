extends Control
## Casca jogavel: abre na tela de inicio (StartScreen), instancia
## Board + FleetBar + Hud, e troca pra
## Shop (mesma cena, so visibilidade) quando a rodada e vencida, passando
## pela animacao do navio atracando (DockTransition) e pela carta nautica
## (LevelMap) com o caminho de fases. Na derrota passa pelo
## naufragio (SinkTransition) antes do GameOver. Toda troca de tela passa
## pela cortina (ScreenFader) em vez de corte seco. Durante a rodada,
## ImpactFx treme a tela e StreakGlow esquenta as bordas com o combo.

const LAST_SHOT_DELAY := 0.6   # explosao/respingo do ultimo tiro duram ~0.45s

@onready var board: Board = $Board
@onready var fleet_bar: FleetBar = $FleetBar
@onready var admiral_bar: AdmiralBar = $AdmiralBar
@onready var order_bar: OrderBar = $OrderBar
@onready var hud: Hud = $Hud
@onready var enemy_fleet: EnemyFleetPanel = $EnemyFleet
@onready var shop: Shop = $Shop
@onready var level_map: LevelMap = $LevelMap
@onready var game_over: GameOver = $GameOver
@onready var dock: DockTransition = $DockTransition
@onready var shot_fx: ShotFx = $ShotFx
@onready var sink: SinkTransition = $SinkTransition
@onready var fader: ScreenFader = $ScreenFader
@onready var start_screen: StartScreen = $StartScreen
@onready var streak_glow: StreakGlow = $StreakGlow
@onready var impact: ImpactFx = $ImpactFx
@onready var tutorial: Tutorial = $Tutorial
@onready var victory: Victory = $Victory

func _ready() -> void:
	board.round_won.connect(_on_round_won)
	board.round_lost.connect(_on_round_lost)
	board.shot_resolved.connect(func(d: Dictionary) -> void: Sfx.shot_result(d, board.streak))

	fleet_bar.bind(board)
	hud.bind(board)
	enemy_fleet.bind(board)
	shot_fx.fleet_bar = fleet_bar
	board.shot_fx = shot_fx
	streak_glow.bind(board)
	impact.bind(board, shot_fx)
	shop.closed.connect(_on_shop_closed)
	level_map.closed.connect(_on_map_closed)
	level_map.resume_requested.connect(_on_resume_checkpoint)
	dock.finished.connect(_open_map)
	sink.finished.connect(_show_game_over)
	admiral_bar.sell_requested.connect(_on_sell_admiral)
	order_bar.bind(board)
	order_bar.sell_requested.connect(func(o: OrderDef) -> void:
		if Game.sell_order(o):
			Sfx.play(&"sell")
	)
	game_over.restart.connect(_on_game_over_restart)
	game_over.resume.connect(_on_resume_checkpoint)
	start_screen.play.connect(_on_start_play)
	start_screen.resume.connect(_on_resume_checkpoint)
	start_screen.tutorial.connect(_on_start_tutorial)
	tutorial.bind(shop, board, fleet_bar, hud, level_map, enemy_fleet)
	tutorial.finished.connect(_on_tutorial_finished)
	tutorial.screen_requested.connect(_on_tutorial_screen)
	victory.continue_run.connect(func():
		victory.visible = false
		_go_dock()
	)
	victory.to_menu.connect(_on_victory_menu)
	# Abre na tela de inicio; "Jogar" leva pra carta nautica (parada 1) e de
	# la pra loja comprar tiros.
	_set_board_visible(false)
	_set_side_bars(false)
	start_screen.open()

## "Jogar" na tela de inicio: run do zero (apaga o checkpoint antigo) e carta
## nautica na parada 1.
func _on_start_play() -> void:
	fader.swap(func():
		start_screen.close()
		Game.start_new_run()
		Game.configure_round()
		_show_map(false)
	)

## Treino: tabuleiro fixo e guiado (Tutorial). Pula o mapa: vai direto pra
## loja comprar os tiros.
func _on_start_tutorial() -> void:
	fader.swap(func():
		start_screen.close()
		Game.setup_tutorial()
		_show_shop()
		tutorial.begin()
	)

## Fim do treino (concluido ou pulado): campanha nova ou volta pro menu.
func _on_tutorial_finished(play: bool) -> void:
	Game.finish_tutorial()
	if play:
		_on_start_play()
		return
	fader.swap(func():
		_set_board_visible(false)
		shop.visible = false
		level_map.visible = false
		_set_side_bars(false)
		start_screen.open()
	)

## Tour do fim do treino: loja e carta nautica so pra mostrar. O Tutorial
## barra os cliques, entao nada e' comprado nem escolhido (e a carta, com a
## rota ainda por escolher, nao deixa ir pra loja).
func _on_tutorial_screen(screen: StringName) -> void:
	fader.swap(func():
		match screen:
			&"shop":
				_show_shop()
			&"map":
				_show_map(false)
	)

func _on_round_lost() -> void:
	await get_tree().create_timer(LAST_SHOT_DELAY).timeout
	Sfx.stop_music()
	fader.swap(func():
		_set_board_visible(false)
		_set_side_bars(false)
		sink.play()
		Sfx.play(&"gameover")
	)

## Navio afundou (ou o jogador pulou): painel de fim de jogo por cima do mar.
func _show_game_over() -> void:
	Sfx.play(&"lose")
	game_over.visible = true
	game_over.open(board.score, board.target)

## So aqui a run reseta de verdade (dinheiro, almirantes, ante voltam ao
## inicio e o checkpoint antigo e' apagado) - ate clicar "Novo Jogo" a tela
## de fim de jogo fica congelada mostrando o resultado da tentativa que
## acabou de perder (e o "Voltar ao checkpoint" ainda funciona).
func _on_game_over_restart() -> void:
	fader.swap(func():
		game_over.visible = false
		sink.stop()
		Game.start_new_run()
		Game.configure_round()
		_show_map(false)
	)

## Volta pro inicio do ante seguinte ao ultimo chefe vencido, com o dinheiro,
## almirantes e navios daquele momento (fim de jogo ou inicio do jogo).
func _on_resume_checkpoint() -> void:
	fader.swap(func():
		start_screen.close()
		game_over.visible = false
		sink.stop()
		Game.load_checkpoint()
		Game.configure_round()
		_show_map(false)
	)

## Atalhos de teste, so rodando pelo editor (build de debug):
## F1 +$20, F2 vence a rodada atual, F3 revela os navios no sonar.
func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build() or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_F1:
			Game.add_money(20)
		KEY_F2:
			if board.visible:
				board.debug_win()
		KEY_F3:
			if board.visible:
				board.debug_reveal()

## Venda confirmada no painel do almirante (AdmiralBar) - e' definitiva: o
## Almirante sai da frota e pode nao voltar a aparecer na loja.
func _on_sell_admiral(adm: Effect) -> void:
	if Game.sell_admiral(adm):
		Sfx.play(&"sell")

func _on_round_won() -> void:
	# Deixa a animacao do ultimo tiro (explosao/respingo) terminar antes da doca.
	await get_tree().create_timer(LAST_SHOT_DELAY).timeout
	Sfx.play(&"win")
	# Treino nao tem doca: o proprio Tutorial segue (recompensa e tour da
	# loja e do mapa, via screen_requested).
	if Game.tutorial:
		tutorial.notify_won()
		return
	# Chefe do ultimo ante: tela de vitoria antes da doca (nivel liberado).
	if Game.run_won:
		Game.run_won = false
		victory.open()
		return
	_go_dock()

func _go_dock() -> void:
	fader.swap(func():
		_set_board_visible(false)
		_set_side_bars(false)
		dock.play(Game.last_stars)
		Sfx.play_music(&"porto")
	)

## Vitoria -> menu: a run para aqui, mas o checkpoint do ante seguinte ja
## esta salvo ("Continuar" no menu retoma sem fim).
func _on_victory_menu() -> void:
	fader.swap(func():
		victory.visible = false
		_set_board_visible(false)
		_set_side_bars(false)
		start_screen.open()
	)

## Navio atracou (ou o jogador pulou a animacao): avanca a rodada e abre a
## carta nautica ja com a rodada seguinte configurada; o navio navega da
## parada vencida ate a nova.
func _open_map() -> void:
	fader.swap(func():
		dock.stop()
		Game.advance_round()
		Game.configure_round()
		_show_map(true)
	)

func _show_map(sail: bool) -> void:
	_set_board_visible(false)
	shop.visible = false
	_set_side_bars(false)
	level_map.visible = true
	level_map.open(sail)
	Sfx.play_music(&"porto")

func _on_map_closed() -> void:
	fader.swap(func():
		level_map.visible = false
		_show_shop()
	)

func _show_shop() -> void:
	_set_board_visible(false)
	shop.visible = true
	_set_side_bars(true)
	admiral_bar.set_sellable(true)
	order_bar.set_shop_mode(true)
	shop.open()
	Sfx.play_music(&"porto")

## "Zarpar": buzina do navio saindo do porto e musica de batalha.
func _on_shop_closed() -> void:
	Sfx.play(&"horn")
	Sfx.play_music(&"batalha")
	fader.swap(func():
		shop.visible = false
		_set_board_visible(true)
		admiral_bar.set_sellable(false)
		order_bar.set_shop_mode(false)
		board.start_round()
	)

## Tela de jogo: tabuleiro + frota + painel da direita andam juntos.
func _set_board_visible(v: bool) -> void:
	board.visible = v
	fleet_bar.visible = v
	hud.visible = v
	enemy_fleet.visible = v
	streak_glow.visible = v

## Colunas da esquerda (almirantes em cima, ordens taticas embaixo): aparecem
## juntas no jogo e na loja.
func _set_side_bars(v: bool) -> void:
	admiral_bar.visible = v
	order_bar.visible = v
