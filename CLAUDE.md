# CLAUDE.md

Behavioral guidelines to reduce common LLM coding mistakes. Merge with project-specific instructions as needed.

**Tradeoff:** These guidelines bias toward caution over speed. For trivial tasks, use judgment.

## 1. Think Before Coding

**Don't assume. Don't hide confusion. Surface tradeoffs.**

Before implementing:
- State your assumptions explicitly. If uncertain, ask.
- If multiple interpretations exist, present them - don't pick silently.
- If a simpler approach exists, say so. Push back when warranted.
- If something is unclear, stop. Name what's confusing. Ask.

## 2. Simplicity First

**Minimum code that solves the problem. Nothing speculative.**

- No features beyond what was asked.
- No abstractions for single-use code.
- No "flexibility" or "configurability" that wasn't requested.
- No error handling for impossible scenarios.
- If you write 200 lines and it could be 50, rewrite it.

Ask yourself: "Would a senior engineer say this is overcomplicated?" If yes, simplify.

## 3. Surgical Changes

**Touch only what you must. Clean up only your own mess.**

When editing existing code:
- Don't "improve" adjacent code, comments, or formatting.
- Don't refactor things that aren't broken.
- Match existing style, even if you'd do it differently.
- If you notice unrelated dead code, mention it - don't delete it.

When your changes create orphans:
- Remove imports/variables/functions that YOUR changes made unused.
- Don't remove pre-existing dead code unless asked.

The test: Every changed line should trace directly to the user's request.

## 4. Goal-Driven Execution

**Define success criteria. Loop until verified.**

Transform tasks into verifiable goals:
- "Add validation" → "Write tests for invalid inputs, then make them pass"
- "Fix the bug" → "Write a test that reproduces it, then make it pass"
- "Refactor X" → "Ensure tests pass before and after"

For multi-step tasks, state a brief plan:
```
1. [Step] → verify: [check]
2. [Step] → verify: [check]
3. [Step] → verify: [check]
```

Strong success criteria let you loop independently. Weak criteria ("make it work") require constant clarification.

---

**These guidelines are working if:** fewer unnecessary changes in diffs, fewer rewrites due to overcomplication, and clarifying questions come before implementation rather than after mistakes.

---

## DUNI ARENA UI rules

- **Rules folder.** All making rules live in `docs/rules/` (start at `docs/rules/README.md`): workflow, UI, icons, units, ultimates, synergies, strategy cards, items, descriptions, balance. Read the matching rule file before making or changing that kind of thing, and add every new rule the user sets to the matching file there.

- **Icon rules.** Unit icon rims use the unit's grade colour (`UnitRarity.COLORS`); see `docs/rules/ICON_RULES.md`.

- **No screen scrolling.** Design every screen and dialog so it fits without scrolling on a phone (check 360×740 and 390×844) and on 1280×720. Only genuine lists may scroll: unit lists/strips, inventories, card hands, the character library. If content does not fit, change the layout (columns, compact cards, shorter text, one result at a time), never add a scroll.

- **UI rules (ArenaUI v2).** Follow `docs/rules/UI_RULES.md` for every new or changed screen. The no-scroll rule above wins over it.

- **Design document.** `docs/DUNI_ARENA_GAME_DESIGN_DOCUMENT.md` is the reference design doc. Do not update it while making game changes; update it only when the user asks for a design-doc update.

- **Description rules.** Every item, strategy card, unit and status description follows `docs/rules/DESCRIPTION_RULES.md`: game terms written exactly as listed there (their colour and icon come from `scripts/presentation/keywords.gd`), the number right after the term ("보호막 20"). Add a new stat or status to `Keywords.TERMS`.

- **Item rules.** Every new or changed item, and every item plan, follows `docs/rules/ITEM_DESIGN_RULES.md`: stat lines on every item, a named effect (`[이름]` then the text on the next line), grade budgets, cooldowns on on-hit effects, and effects that match the real game systems (tags never change an attack's shape).
