extends RefCounted
class_name OrderCatalog
## Ordens taticas vendidas na loja (cartas de uso unico). Cada chamada de
## all() cria instancias novas: duas copias da mesma ordem sao cartas
## diferentes na mao do jogador.

const ICON_PATH := "res://sprites/ordens/%s.png"

static func all() -> Array[OrderDef]:
	var out: Array[OrderDef] = []
	out.append(_make(&"bombardeio", "Bombardeio",
		"Acerta a casa escolhida e as 4 vizinhas sem gastar tiro.", 4, OrderDef.Target.CELL))
	out.append(_make(&"reconhecimento", "Reconhecimento",
		"Revela no sonar a linha inteira da casa escolhida.", 3, OrderDef.Target.CELL))
	out.append(_make(&"sinalizador", "Sinalizador",
		"Revela uma área 3x3 no sonar, até submarino.", 3, OrderDef.Target.CELL))
	out.append(_make(&"caca_minas", "Caça-Minas",
		"Desarma todas as minas da grade.", 3))
	out.append(_make(&"municao", "Munição Extra",
		"+2 tiros no navio selecionado, ou no primeiro da frota.", 3))
	out.append(_make(&"fogo", "Fogo Concentrado",
		"Dobra o mult do próximo acerto.", 3))
	out.append(_make(&"disciplina", "Disciplina",
		"O próximo tiro na água não zera o combo.", 2))
	out.append(_make(&"contrabando", "Contrabando",
		"Dobra seu dinheiro, até +$10.", 4, OrderDef.Target.NONE, false))
	out.append(_make(&"recrutamento", "Recrutamento",
		"Contrata um almirante sorteado, se tiver vaga.", 5, OrderDef.Target.NONE, false))
	return out

static func by_id(id: StringName) -> OrderDef:
	for o in all():
		if o.id == id:
			return o
	return null

static func _make(id: StringName, title: String, desc: String, price: int,
		target: OrderDef.Target = OrderDef.Target.NONE, battle_only: bool = true) -> OrderDef:
	var o := OrderDef.new(id, title, desc, price, target, battle_only)
	var path := ICON_PATH % id
	if ResourceLoader.exists(path):
		o.icon = load(path)
	return o
