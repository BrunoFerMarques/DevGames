## Anuncios (AdMob, plugin da Poing Studios em addons/admob).
##
## Um intersticial (tela cheia, com botao de fechar) a cada ROUNDS_BETWEEN_ADS
## rodadas vencidas, mostrado na pausa natural entre a doca e a carta nautica.
## Nunca no meio da batalha nem no treino.
##
## So funciona no Android. No PC e na Web o plugin nativo nao existe e tudo
## aqui vira "segue direto". Para ver o fluxo no PC (anuncio falso do plugin),
## rode pelo editor com o argumento `-- --mock-ads`.
##
## Sem internet, ou se o anuncio nao carregar, o jogo segue normal: nada
## espera pelo anuncio.
extends Node

const ROUNDS_BETWEEN_ADS := 3

## IDs de teste do Google: sempre entregam anuncio de teste, sem risco de
## clique invalido. Na hora de publicar, trocar pelo ID do bloco intersticial
## criado no AdMob (e o ID do app em Projeto > Configuracoes > admob).
const INTERSTITIAL_ID := "ca-app-pub-3940256099942544/1033173712"

const UMP_SINGLETON := "PoingGodotAdMobUserMessagingPlatform"

var _enabled := false
var _ready_to_load := false
var _ad: InterstitialAd
var _loader: InterstitialAdLoader
var _loading := false
var _wins := 0
var _next: Callable
var _was_muted := false
var _screen := FullScreenContentCallback.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var mock := OS.has_feature("editor") and OS.get_cmdline_user_args().has("--mock-ads")
	_enabled = OS.get_name() == "Android" or mock
	if not _enabled:
		return
	_screen.on_ad_dismissed_full_screen_content = func() -> void:
		_finish.call_deferred()
	_screen.on_ad_failed_to_show_full_screen_content = func(_error: AdError) -> void:
		_finish.call_deferred()
	if Engine.has_singleton(UMP_SINGLETON):
		_ask_consent()
	else:
		_start_ads()


## Chamado quando a doca termina. Se for a vez do anuncio e ele ja estiver
## carregado, mostra e so chama `next` quando o jogador fechar. Senao chama
## `next` na hora. Se o anuncio ainda nao carregou na vez dele, o contador
## nao zera: ele aparece na proxima rodada vencida em que estiver pronto.
func between_rounds(next: Callable) -> void:
	_wins += 1
	if not _enabled or _ad == null or _wins < ROUNDS_BETWEEN_ADS:
		_load()
		next.call()
		return
	_wins = 0
	_next = next
	_was_muted = AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, true)
	_ad.show()


func is_showing() -> bool:
	return _next.is_valid()


## Aviso de consentimento do Google (UMP). So aparece para quem esta onde a
## lei exige (Europa, Reino Unido...). Os anuncios so comecam depois dele.
func _ask_consent() -> void:
	UserMessagingPlatform.consent_information.update(ConsentRequestParameters.new(),
		_on_consent_info, _on_consent_error)


func _on_consent_info() -> void:
	var info := UserMessagingPlatform.consent_information
	if info.get_is_consent_form_available() \
			and info.get_consent_status() == ConsentInformation.ConsentStatus.REQUIRED:
		UserMessagingPlatform.load_consent_form(_on_consent_form, _on_consent_error)
	else:
		_start_ads()


func _on_consent_form(form: ConsentForm) -> void:
	form.show(_on_consent_error)


## Erro ou formulario fechado: segue. O SDK do Google respeita o que o
## jogador escolheu (ou mostra so anuncio nao personalizado).
func _on_consent_error(_error: FormError = null) -> void:
	_start_ads()


func _start_ads() -> void:
	if _ready_to_load:
		return
	_ready_to_load = true
	MobileAds.initialize()
	_load()


func _load() -> void:
	if not _enabled or not _ready_to_load or _ad != null or _loading:
		return
	_loading = true
	var callback := InterstitialAdLoadCallback.new()
	callback.on_ad_loaded = func(ad: InterstitialAd) -> void:
		_loading = false
		_ad = ad
		_ad.full_screen_content_callback = _screen
	callback.on_ad_failed_to_load = func(_error: LoadAdError) -> void:
		_loading = false
	_loader = InterstitialAdLoader.new()
	_loader.load(INTERSTITIAL_ID, AdRequest.new(), callback)


## Jogador fechou o anuncio (ou ele falhou ao abrir): devolve o som, segue o
## jogo e ja carrega o proximo.
func _finish() -> void:
	if _ad:
		_ad.destroy()
		_ad = null
	AudioServer.set_bus_mute(0, _was_muted)
	var next := _next
	_next = Callable()
	if next.is_valid():
		next.call()
	_load()
