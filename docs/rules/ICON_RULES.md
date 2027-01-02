# 아이콘 제작 규칙

## 유닛 아이콘 (`assets/ui/unit-icons/NN.png`, NN = 유닛 번호)
- 크기 96×96 PNG, 원형으로 자르고 원 밖은 투명.
- **테두리(링)는 유닛 등급색으로 한다.** 링은 반지름 약 43~48 위치. 링 옆의 강조 표시(느낌표 같은 작은 선)도 같은 등급색.
  - 등급색 (`UnitRarity.COLORS`): 일반 `aab4c8` · 고급 `6fd58a` · 희귀 `5fb0ff` · 영웅 `b884ff` · 전설 `ffc34a`
  - 받은 그림의 링 색이 등급과 다르면 링만 등급색으로 바꾼다. 캐릭터 그림의 색은 건드리지 않는다.
  - 유닛 등급이 바뀌면 아이콘 링 색도 같이 바꾼다.
  - 테스트(`unit_icon_rims`)가 모든 유닛 아이콘의 링 색을 등급과 비교한다.
- 받은 그림은 원본 채도와 색감을 그대로 유지한다(색 보정 금지).
- 이모지는 쓰지 않는다. 아이콘은 한 가지 그림체로 통일한다.
- 그림이 아직 없으면 임시 아이콘을 넣고 사용자에게 요청한다.

## 시너지 아이콘 (`assets/ui/synergy/<시너지 키>.svg`)
- 흰색 단색 SVG, `viewBox="0 0 64 64"`. 게임이 시너지 색으로 칠한다.
- 파일 이름은 `SynergyCatalog`의 시너지 키(예: `echo_main`, `flare`).
- 새 시너지를 만들면 아이콘도 같이 만든다. 아이콘이 없으면 글자(glyph)가 대신 나온다.
- 작은 크기에서도 알아볼 수 있게 굵고 단순한 모양으로 그린다.

## 스탯 아이콘 (`assets/ui/stat_color/<키>.png`)
- 최대 HP ~ 모든 스탯(hp, attack, defense, armor, magic_def, atk_speed, move, range, crit, crit_dmg, evade, luck, pierce, heal_out, heal_in, ult_dmg, ult_charge, element(모든 속성), tag(모든 스탯))은 사용자가 준 컬러 그림을 쓴다. 128×128, 배경 투명.
- 컬러 그림은 색을 입히지 않고 그대로 그린다. 그림이 있으면 `StatGlyph`가 어디서나(도감, 아이템·카드 설명, 유닛 정보) 자동으로 그 그림을 쓴다.
- 피해 태그·속성(physical, magic, basic, passive, transcend, melee, projectile, vortex, targeting, summon, explosion, area, dot, fire, ice, poison, wind, light, dark, lightning, bleed)도 컬러 그림을 쓴다.
- 예외: 유닛 정보창의 스킬 버튼(패시브·기본공격·궁극기·초월 스킬 칸과 스킬 제목 옆 아이콘)은 컬러 그림을 쓰지 않고 단색 SVG를 그대로 쓴다(`StatGlyph.draw_flat`).
- 컬러 그림이 없는 키는 기존 단색 SVG(`assets/ui/stat/`)에 색을 입혀 쓴다.
- 상태 아이콘(보호막, 회복, 화상, 빙결, 동상, 감전, 침식, 기절, 둔화, 속박, 실명, 매혹, 도발, 넉백, 놓침, 마법 토큰)은 `assets/ui/status/<키>.png` 컬러 그림을 아이콘 키 `status/<키>`로 쓴다(설명 글, 도감 상태이상 탭, 유닛 상태 칸). 색을 입히지 않는다.
- 골드·토큰 아이콘은 바꾸지 않는다.

- 제단의 저주 아이콘은 사용자 그림(`assets/ui/symbols/altarCurse.png`)을 배경만 지워 128×128로 쓴다.

## 소환수·기타 이미지
- 받은 이미지에서 잘라 쓸 때도 원본 비율과 해상도를 지킨다. 늘리거나 흐리게 만들지 않는다.

## 지도 방 버튼
- 방 버튼은 살짝 녹빛이 도는 반투명한 어두운 회색 원(외곽선·점선·방별 색 없음) 위에 방 아이콘을 올리고, 아이콘 뒤에 아이콘 색의 은은한 빛을 넣는다. 방 이름표는 아이콘과 겹치지 않게 아이콘 아래에 둔다. 방 번호는 표시하지 않는다.
- 모든 방(전투, 미탐험 ?, 다음 층 계단 포함)은 그림 아이콘을 쓴다. 클리어한 방도 아이콘을 흐리게 하지 않고 체크 표시만 붙인다.
- 지도에는 방 사이 길을 그리지 않는다.

## 플레이어 HP

- 플레이어 HP와 플레이어 HP 회복에는 붉은 보석 하트 그림(`assets/ui/symbols/player_hp.png`, 아이콘 키 `player_hp`)을 쓴다. 유닛 회복은 사용자가 준 회복 그림(`status/heal`)을 쓴다 (`heal` · `vital`도 이 그림).
- 플레이어 HP 숫자와 바(멀티 결과 연출의 HP 바 포함)는 붉은색(`ArenaUI.PLAYER_HP`)이다.

## 사용자가 준 그림이 먼저

- 사용자가 같은 뜻의 그림을 주면, 옛 아이콘을 쓰던 곳을 전부 그 그림으로 바꾸고 옛 파일은 지운다. 지운 옛 아이콘은 다시 쓰지 않는다.
- `ArenaIcon`의 별칭으로 옛 키를 새 그림에 잇는다: 전략카드 `card` → `term_card`, 깃발 `flag` → 하얀 깃발 `give_up`, 길드 인원 `guild` → `roster`, 주사위 `dice` → `room_gambler`, 모루 `anvil` → `room_blacksmith`, 전투 `battle` → `room_battle`, 이벤트 `event` → `room_hidden`, 회복 `heal` → `status/heal`, 번개 `lightning` → `status/shock`. 방 키(`boss`, `shop`, `rest` …)는 `room_*` 그림이다.
- 한 유닛이 주는 고유 효과(공용 효과가 아닌 것: 분열, 구조 대기, 축소 저주, 말뚝 속박, 부패 …)는 그 유닛의 아이콘(`unit/<번호>`, `assets/ui/unit-icons`)을 쓴다. 공용 효과(`StatusCatalog.COMMON`) · 아이템 · 전략카드 · 시련 효과는 각자의 그림을 쓴다.
- 뜻이 딱 맞는 사용자 그림이 없으면 다른 그림을 억지로 끼우지 않는다. 지금 아이콘을 그대로 두고 사용자에게 그림을 요청한다.
- 전략카드 · 아이템 이름과 같은 키(`shield`, `taunt`, `charge`, `mango` …)는 그 카드 · 아이템의 그림이므로 별칭으로 바꾸지 않는다. 상태 · 효과 쪽에서만 `status/*` 그림을 직접 쓴다.

## 배치 도구와 사망 유닛

- 배치 화면의 되돌리기·다시하기 화살표(`undo`, `redo`: 같은 그림을 좌우로 뒤집음), 지우개(`eraser`), 쓰레기통(`clear_all`)은 그린 그림(`assets/ui/symbols/*.png`)을 색 그대로 쓴다. 쓸 수 없을 때는 흐리게만 한다.
- 사망 유닛은 해골 그림(`dead_unit`)을 쓴다: 유닛 카드의 초상 위, 결과 줄의 "사망".
- 해골 아이콘은 모두 사용자가 준 해골 그림(`dead_unit`)을 쓴다. `ArenaIcon`이 "skull"을 `dead_unit`으로 바꿔 그린다 (결과 화면, 상태이상, 치유불가, 이벤트 결과 등).
- 이벤트 방 아이콘은 사용자가 준 그림(`assets/ui/symbols/room_<이벤트>.png`, 128×128, 배경만 지움)을 쓴다. 배경을 지울 때 그림의 어두운 외곽선은 절대 지우지 않는다(배경과 색이 비슷해도 외곽선 두께만큼 남긴다): 버려진 상점(`room_abandonedShop`), 버섯 동굴(`room_mushroom`), 마녀 오두막(`room_witchHut`), 제단(`room_altar`). 점성술사의 방(`room_astrologer`). 내면의 거울(`room_innerMirror`), 붉은 계약서(`room_redContract`, 붉은 계약 상태 아이콘으로도 쓴다), 성당(`room_cathedral`). 다음 이벤트용으로 받아 둔 그림: 용광로(`room_furnace`). 아티팩트 아이콘은 사용자가 준 그림(`assets/ui/symbols/artifact_<id>.png`, 128×128, 배경만 지우고 외곽선은 남김): 거짓된 평온, 푸른 구, 귀환, 십자 팬던트, 마음의 상흔, 시선 회피, 진화, 조커, 작은 금 목걸이, 증표, 저울, 결말, 성과, 주인 잃은 성배. 사파이어 원석은 보석 아이콘(`gem`)을 쓴다. 투기장 방 아이콘은 `room_arena`이다. 초록 · 붉은 약물 아이콘도 사용자가 준 그림(`potion_green.png`, `potion_red.png`)이다.
- 부활은 날개 달린 십자가 그림(`revive`, `assets/ui/symbols/revive.png`)을 쓴다: 사망 유닛 부활 선택지(휴식소 · 토큰 상점 · 망고나무)와 부활 버튼.

## Synergy badges

- 메인 시너지 badges (lit): two matching colours (`SynergyCatalog.MAIN_DUO`, top and bottom, e.g. 용병단 orange to yellow, 야생 green to blue), a glow around them and a light sheen on top.
- 보조 시너지 badges (lit): silver base, a muted tint of their colour (low saturation) glowing in from below as a soft gradient.
- Every lit frame shades toward the bottom: the outer line brightens in a matching tone, the dark band inside it darkens toward the bottom, and the face darkens slightly.
- A tint rises from the bottom of every lit face in a neighbouring hue of the synergy colour (보조: barely saturated and fainter).
- Unlit badges stay a dark outline. All drawn by `SynergyCatalog.draw_badge`.
- 보스 icons use a red rim (ff4d4d), 소환수 icons a white rim (f4f6fa) (`UnitRarity.SPECIAL_COLORS`).
- Synergy emblems are cut to their drawing and centred; sparse drawings are scaled up toward the typical inked area so every emblem looks about the same size.

## 성장 아이콘

- 경험치 아이콘: `exp` (assets/ui/symbols/exp.png, 반지 두른 별). EXP 바 왼쪽 등 경험치를 나타내는 곳에 쓴다.
- 장비칸 아이콘: `equip_slot` (assets/ui/symbols/equip_slot.png, 배낭).
- 유닛 HP는 `stat/hp`를 쓴다 (플레이어 HP는 `player_hp`).

## 그림 크기
- 아이템 · 꾸러미 그림은 칸, 배지, 그림틀 밖으로 나가지 않게 그 칸의 아이콘 크기 그대로 그린다 (크게 키우지 않는다).
- 치유불가 아이콘은 사용자 그림(금 간 십자가, `assets/ui/symbols/term_noheal.png`, 아이콘 키 `term_noheal`)을 배경만 지워 128×128로 쓴다. 용어 아이콘과 상태 아이콘 모두 이 그림을 쓴다.
