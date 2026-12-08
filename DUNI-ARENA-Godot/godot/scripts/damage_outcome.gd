class_name DamageOutcome
extends RefCounted
## Detached numeric damage stages; no target/source Node references.
## attempted = valid pre-critical input; resolved = rounded post-critical damage;
## hp_damage = actual HP loss (capped by remaining HP); shield_absorbed records absorption.
## Common mode also reports blocked/avoided/invulnerable/reduced outcomes.

var attempted_damage: float = 0.0
var resolved_damage: float = 0.0
var shield_absorbed: float = 0.0
var hp_damage: float = 0.0
var critical: bool = false
var accepted: bool = false

var avoided: bool = false
## 무시: 회피 let the target ignore this attack (avoided is set too).
var ignored: bool = false
var invulnerable: bool = false
var parried: bool = false
var damage_reduced: bool = false
## Presentation only: the hit came from an ultimate.
var ultimate: bool = false
## Presentation only: the element status that dealt this damage (burn, poison, ...), else empty.
var status: StringName = &""
# Reserved stages for later mirror/share/rescue; no invented effects here.
var reflected_damage: float = 0
## The 카운터 시련 that cut this hit (TrialCatalog id), for its block reaction.
var trial_counter: StringName = &""
