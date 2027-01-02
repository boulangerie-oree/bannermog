class_name Team
extends RefCounted
## Une armée : ordres, formation et étendard.

enum Order { FOLLOW, HOLD, CHARGE }
enum Banner { CARRIED, PLANTED, FALLEN }

var index: int
var emblem: String = "piece"   ## image de son étendard
var army: String
var name: String
var color: Color
var boon: String = "fer"
var leader: int = -1
var champion: int = -1            ## joute : celui qui court la lice, les autres regardent
var heroes: Array[int] = []       ## le chef puis les capitaines joués par les amis
var revive: Array = []             ## relevage en cours : [à terre, sauveteur, secondes restantes]
var bearer: int = -1              ## qui porte l'étendard
var guides: Dictionary = {"melee": -1, "ranged": -1, "riders": -1}  ## qui chaque groupe suit
var start_count: int = 0
var orders: Dictionary = {"melee": Order.FOLLOW, "ranged": Order.FOLLOW, "riders": Order.FOLLOW}
var formation: String = "line"
var anchors: Dictionary = {"melee": Vector2.ZERO, "ranged": Vector2.ZERO, "riders": Vector2.ZERO}
var facings: Dictionary = {"melee": 0.0, "ranged": 0.0, "riders": 0.0}
var counts: Dictionary = {"melee": 0, "ranged": 0, "riders": 0}
var commander: CommanderAi        ## nul quand un joueur commande
var banner: Banner = Banner.CARRIED
var banner_pos: Vector2 = Vector2.ZERO
var banner_health: float = 100.0
var planting: float = 0.0
var aura_radius: float = 12.0
