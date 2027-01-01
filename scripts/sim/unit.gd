class_name Unit
extends Fighter
## Un combattant au sein d'une armée : équipe, moral, place dans la formation.

var index: int = 0
var team: int = 0
var group: String = "melee"   ## hero, melee ou ranged
var morale: float = 70.0
var routed: bool = false
var fled: bool = false
var slot: int = 0
var target: int = -1
var shooting: bool = false     ## le geste en cours est un tir
var kills: int = 0
var revives: int = 2          ## fois où un ami peut encore le relever
var brain: SoldierAi
var cmd := Command.new()
var melee_stats: Dictionary
var ranged_stats: Dictionary = {}


func _init(unit_id: String, balance: Dictionary) -> void:
	super(unit_id, balance)
	melee_stats = stats
	group = stats["group"]
	if stats.has("ranged"):
		ranged_stats = stats.duplicate()
		ranged_stats.merge(stats["ranged"], true)


## En état de se battre.
func active() -> bool:
	return state != State.DEAD and not fled and not routed


## Présent sur le terrain (même en fuite).
func present() -> bool:
	return state != State.DEAD and not fled


func use_ranged(on: bool) -> void:
	if ranged_stats.is_empty() or state in [State.WINDUP, State.RELEASE, State.RECOVERY]:
		return
	shooting = on
	stats = ranged_stats if on else melee_stats
