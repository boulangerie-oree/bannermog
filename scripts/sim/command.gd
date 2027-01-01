class_name Command
extends RefCounted
## Intentions d'un combattant pour un tick. Rempli par le joueur, l'IA ou (étape 3) le réseau.

var move: Vector2 = Vector2.ZERO  ## direction dans le monde (x, z), longueur <= 1
var face: float = 0.0             ## orientation voulue (radians)
var dir: int = 1                  ## Fighter.Dir visé
var attack_held: bool = false
var block_held: bool = false
var sprint: bool = false
var dodge: bool = false
