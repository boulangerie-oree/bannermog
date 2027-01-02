class_name Wire
extends RefCounted
## Traduction de l'état d'une bataille en octets, et retour. Aucune décision ici.

const UNIT_BYTES: int = 18
const PER_PART: int = 66          ## soldats par paquet, pour rester sous la taille d'un paquet internet
const CMD_BYTES: int = 9


static func unit_parts(battle: Battle) -> Array[PackedByteArray]:
	var parts: Array[PackedByteArray] = []
	var all: Array[Unit] = battle.units
	for from in range(0, all.size(), PER_PART):
		var n: int = mini(PER_PART, all.size() - from)
		var b := PackedByteArray()
		b.resize(n * UNIT_BYTES)
		for i in n:
			var u: Unit = all[from + i]
			var o: int = i * UNIT_BYTES
			b.encode_s16(o, clampi(roundi(u.pos.x * 100.0), -32000, 32000))
			b.encode_s16(o + 2, clampi(roundi(u.pos.y * 100.0), -32000, 32000))
			b.encode_u16(o + 4, roundi(fposmod(u.yaw, TAU) / TAU * 65535.0))
			b.encode_u8(o + 6, u.state | (u.dir << 4))
			b.encode_u8(o + 7, int(u.routed) | (int(u.fled) << 1) | (int(u.shooting) << 2) | (u.steed << 3))
			b.encode_u16(o + 8, mini(65000, roundi(u.state_time * 1000.0)))
			b.encode_u16(o + 10, mini(65000, roundi(u.state_length * 1000.0)))
			b.encode_u16(o + 12, clampi(roundi(u.health * 100.0), 0, 65000))
			b.encode_u8(o + 14, u.target if u.target >= 0 and u.target < 255 else 255)
			b.encode_u16(o + 15, roundi(fposmod(u.course, TAU) / TAU * 65535.0))
			b.encode_u8(o + 17, clampi(ceili(u.steed_health), 0, 255))
		parts.append(b)
	return parts


## Ce qui concerne les armées et les joueurs.
static func header(battle: Battle, acks: Dictionary) -> PackedByteArray:
	var teams: Array = []
	for t in battle.teams:
		teams.append([t.banner, t.bearer, t.banner_pos, t.banner_health, t.planting, t.orders["melee"], t.orders["ranged"], t.formation, battle.average_morale(t.index), t.guides["melee"], t.guides["ranged"], t.revive, t.orders["riders"], t.guides["riders"]])
	var stamina: Dictionary = {}
	for t in battle.teams:
		for i in t.heroes:
			stamina[i] = battle.units[i].stamina
	return var_to_bytes([battle.time, acks, stamina, teams, [battle.fort.gate, battle.fort.ram, battle.fort.swing, battle.fort.pushers, PackedFloat32Array(battle.fort.up), PackedFloat32Array(battle.fort.shove)] if battle.fort != null else []])


static func read_teams(battle: Battle, teams: Array) -> void:
	for i in mini(teams.size(), battle.teams.size()):
		var t: Team = battle.teams[i]
		var d: Array = teams[i]
		t.banner = d[0]
		t.bearer = d[1]
		t.banner_pos = d[2]
		t.banner_health = d[3]
		t.planting = d[4]
		t.orders = {"melee": d[5], "ranged": d[6], "riders": d[12]}
		t.formation = d[7]
		t.guides = {"melee": d[9], "ranged": d[10], "riders": d[13]}
		t.revive = d[11]
		for u in battle.units:
			if u.team == i:
				u.morale = d[8]


static func pos(b: PackedByteArray, i: int) -> Vector2:
	var o: int = i * UNIT_BYTES
	return Vector2(b.decode_s16(o), b.decode_s16(o + 2)) * 0.01


static func write_cmd(b: PackedByteArray, o: int, seq: int, c: Command) -> void:
	b.encode_u32(o, seq)
	b.encode_s8(o + 4, roundi(clampf(c.move.x, -1.0, 1.0) * 100.0))
	b.encode_s8(o + 5, roundi(clampf(c.move.y, -1.0, 1.0) * 100.0))
	b.encode_u16(o + 6, roundi(fposmod(c.face, TAU) / TAU * 65535.0))
	b.encode_u8(o + 8, (c.dir & 3) | (int(c.attack_held) << 2) | (int(c.block_held) << 3) | (int(c.sprint) << 4) | (int(c.dodge) << 5))


static func read_cmd(b: PackedByteArray, o: int) -> Command:
	var c := Command.new()
	c.move = Vector2(b.decode_s8(o + 4), b.decode_s8(o + 5)).limit_length(100.0) * 0.01
	c.face = b.decode_u16(o + 6) / 65535.0 * TAU
	var f: int = b.decode_u8(o + 8)
	c.dir = f & 3
	c.attack_held = f & 4 != 0
	c.block_held = f & 8 != 0
	c.sprint = f & 16 != 0
	c.dodge = f & 32 != 0
	return c


# --- Code d'invitation : une adresse IPv4 en sept lettres et chiffres --------

const LETTERS: String = "0123456789ABCDEFGHJKMNPQRSTVWXYZ"


static func code_of(ip: String) -> String:
	var bytes: PackedStringArray = ip.split(".")
	if bytes.size() != 4:
		return ""
	var n: int = 0
	for part in bytes:
		n = n * 256 + int(part)
	var out: String = ""
	for i in 7:
		out = LETTERS[n % 32] + out
		n = n / 32
	return out


## Accepte un code ou une adresse. Renvoie "" si ce n'est ni l'un ni l'autre.
static func address_of(text: String) -> String:
	var t: String = text.strip_edges().to_upper().replace(" ", "").replace("-", "")
	if t.is_valid_ip_address() and not t.contains(":"):
		return t
	t = t.replace("O", "0").replace("I", "1").replace("L", "1")
	if t.length() != 7:
		return ""
	var n: int = 0
	for c in t:
		var v: int = LETTERS.find(c)
		if v < 0:
			return ""
		n = n * 32 + v
	if n > 0xFFFFFFFF:
		return ""
	return "%d.%d.%d.%d" % [(n >> 24) & 255, (n >> 16) & 255, (n >> 8) & 255, n & 255]
