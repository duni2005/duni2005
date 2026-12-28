class_name GradeOddsRow
extends HBoxContainer
## One line of item grade odds (% of the rolls), each grade in its colour: "일반 55%  희귀 32% ...".
## Grades at 0% are left out (but 고대, when the table has it).
static func make(odds: Dictionary) -> GradeOddsRow:
	var row := GradeOddsRow.new();row.name = "GradeOdds";row.alignment = BoxContainer.ALIGNMENT_CENTER;row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var total: float = 0
	for grade in odds:total += maxf(0, float(odds[grade]))
	if total <= 0:return row
	for grade in odds:
		var share: float = maxf(0, float(odds[grade])) * 100 / total
		if share <= 0 and grade != &"ancient":continue
		var label := Label.new();label.text = "%s %s%%" % [ItemTuning.GRADE_NAMES[grade], str(roundi(share)) if absf(share - roundf(share)) < .05 else String.num(share, 1)]
		label.add_theme_font_size_override("font_size", 11);label.add_theme_color_override("font_color", ItemTuning.GRADE_COLORS[grade]);row.add_child(label)
	return row
## Unit grade odds for recruiting (GrowthRules.recruit_odds: tier -> %), every grade in its colour.
static func units(odds: Dictionary) -> GradeOddsRow:
	var row := GradeOddsRow.new();row.name = "UnitOdds";row.alignment = BoxContainer.ALIGNMENT_CENTER;row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for tier in odds:
		var label := Label.new();label.text = "%s %d%%" % [UnitRarity.NAMES[tier], int(odds[tier])]
		label.add_theme_font_size_override("font_size", 11);label.add_theme_color_override("font_color", UnitRarity.COLORS[tier]);row.add_child(label)
	return row
