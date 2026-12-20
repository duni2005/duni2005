class_name ChapterBossBuff
extends RefCounted
## 챕터 보스 버프: from chapter 2 the chapter's boss (rank boss) gets more levels and more max HP,
## by chapter, whichever unit the boss is. The step grows each chapter.
const LEVEL = {2: 2, 3: 5, 4: 9}
const HP = {2: .2, 3: .5, 4: .9}
static func level(chapter: int) -> int:return int(LEVEL.get(mini(chapter, 4), 0))
static func hp(chapter: int) -> float:return float(HP.get(mini(chapter, 4), 0.0))
