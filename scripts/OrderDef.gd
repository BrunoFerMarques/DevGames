extends RefCounted
class_name OrderDef
## Ordem tatica: carta de uso unico, como as de taro do Balatro. Compra na
## loja, fica guardada na OrderBar (ate Game.MAX_ORDERS) e some quando usada.
## Aqui so ficam os dados; quem aplica o efeito e' o Board (casas, combo,
## tiros) ou o Game (dinheiro, almirante), pelo id.

## CELL: depois de clicar em "Usar", o proximo clique numa casa aplica a ordem.
enum Target { NONE, CELL }

var id: StringName
var display_name: String
var description: String
var price: int = 3
var target: Target = Target.NONE
## So da pra usar com a rodada rolando (mexe no tabuleiro ou nos tiros).
var battle_only: bool = true
var icon: Texture2D = null

func _init(p_id: StringName = &"", p_name: String = "", p_desc: String = "", p_price: int = 3,
		p_target: Target = Target.NONE, p_battle_only: bool = true) -> void:
	id = p_id
	display_name = p_name
	description = p_desc
	price = p_price
	target = p_target
	battle_only = p_battle_only
