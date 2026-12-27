class_name ChapterBossBuff
extends RefCounted
## 챕터 보스 버프: from chapter 2 the chapter's boss (rank boss) and its 미니보스 get more levels and
## more max HP, by chapter, whichever unit they are. The step grows each chapter.
const LEVEL = {2: 2, 3: 5, 4: 9}
const HP = {2: .2, 3: .5, 4: .9}
static func level(chapter: int) -> int:return int(LEVEL.get(mini(chapter, 4), 0))
static func hp(chapter: int) -> float:return float(HP.get(mini(chapter, 4), 0.0))
## 미니보스: a smaller share of the same growth.
const MINI_LEVEL = {2: 1, 3: 3, 4: 6}
const MINI_HP = {2: .15, 3: .35, 4: .65}
static func mini_level(chapter: int) -> int:return int(MINI_LEVEL.get(mini(chapter, 4), 0))
static func mini_hp(chapter: int) -> float:return float(MINI_HP.get(mini(chapter, 4), 0.0))
## 0.116.141: every 미니보스 (all chapters) also gets MINI_EXTRA_HP more HP and MINI_EXTRA_DAMAGE more damage.
const MINI_EXTRA_HP: float = 1.12
const MINI_EXTRA_DAMAGE: float = 1.06
