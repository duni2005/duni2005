class_name StrategyCardTuning
extends RefCounted
## Every number of the strategy card system (rules, selection, hand and swipe). Card effect numbers
## (amount, duration, extra) live in the card definitions under data/strategy.

# ---- Rules ----
## Cards taken into one battle (the loadout / hand).
const LOADOUT_SIZE: int = 5
## Order of the enemy strategy grades a disruption card can reach (일반 < 위험 < 고위험).
const TIER_ORDER: Array[StringName] = [&"normal", &"caution", &"danger", &"high"]
## Unit conditions.
const LOW_HP: float = .3
## A unit counts as 근접형 when its attack reach is below this.
const MELEE_RANGE: float = 100

# ---- Card effects not held by the definitions ----
## 방벽 설치: thickness of the wall and how close a shot must come to it to be stopped.
const WALL_THICKNESS: float = 14
## 덫 지대: the trap's trigger radius, and how far from every enemy it must be placed.
const TRAP_RADIUS: float = 34
const TRAP_CLEAR: float = 120
## 유성 낙하: impact radius. 중력 구슬: pull radius and pull speed (px/s).
const METEOR_RADIUS: float = 110
const GRAVITY_RADIUS: float = 170
const GRAVITY_PULL: float = 150
## 단련의 방패: the most shield it grows to.
const TEMPER_MAX: float = 200
## 현상금 (strategy card): gold for an elite, a 미니보스 and a boss (others: the card's amount).
const BOUNTY_ELITE: int = 400
const BOUNTY_MINIBOSS: int = 600
const BOUNTY_BOSS: int = 800

# ---- Hand and swipe (pixels and seconds) ----
## Cards in the fan: size, overlap, spread and lift.
const HAND_CARD := Vector2(66, 94)
const HAND_FAN_DEG: float = 5.0
const HAND_ARC: float = 2.5
const HAND_LIFT: float = 18.0
## A pressed or lifted card grows into the large card (with its description).
const HAND_GRAB_SCALE: float = 2.3
## A lifted card past the use line (the field stays visible).
const PAST_SCALE: float = 1.15
## A press becomes a lift once it moves this far up and mostly vertically.
const LIFT_START: float = 14.0
const LIFT_VERTICAL: float = 1.25
## The use line: this far above the top of the hand.
const USE_LINE: float = 70.0
## A quick upward flick (pixels per second) also plays the card.
const FLICK_SPEED: float = 900.0
## Follow lag (fraction per frame at 60 fps) and tilt per pixel of motion.
const FOLLOW: float = .35
const TILT: float = .004
const TILT_MAX: float = .3
## The card held over the field shrinks to this.
const FIELD_SCALE: float = .55
## Play and return animation times.
const PLAY_TIME: float = .42
const RETURN_TIME: float = .26
## Haptic tick when the card crosses the use line.
const HAPTIC_MS: int = 18
