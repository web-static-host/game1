class_name RewardBoost
extends RefCounted

enum Kind { NONE, BUILD, HARVEST, SCIENCE }

const DURATION := 300.0
const COOLDOWN := 900.0
const TITLES := {Kind.BUILD: "Стройка", Kind.HARVEST: "Урожай", Kind.SCIENCE: "Наука"}

var kind := Kind.NONE
var project_id := 0
var research_id := ""
var remaining := 0.0
var cooldown := 0.0


func start(next: Kind, target: int, technology := "") -> bool:
	if kind != Kind.NONE or cooldown > 0.0 or next == Kind.NONE or target <= 0:
		return false
	kind = next
	project_id = target
	research_id = technology
	remaining = DURATION
	return true


func applies(effect: Kind, target: int, technology := "") -> bool:
	return kind == effect and remaining > 0.0 and project_id == target and research_id == technology


func finish() -> void:
	kind = Kind.NONE
	project_id = 0
	research_id = ""
	remaining = 0.0
	cooldown = COOLDOWN


func tick(seconds: float) -> void:
	if kind == Kind.NONE:
		cooldown = maxf(0.0, cooldown - seconds)
		return
	remaining = maxf(0.0, remaining - seconds)
	if remaining <= 0.0:
		finish()


func time_text(seconds: float) -> String:
	var total := ceili(seconds)
	@warning_ignore("integer_division")
	return "%d:%02d" % [total / 60, total % 60]


func to_dict() -> Dictionary:
	return {"kind": kind, "project": project_id, "research": research_id,
		"remaining": remaining, "cooldown": cooldown}


func load_dict(data: Dictionary) -> void:
	var saved_kind := int(data.get("kind", Kind.NONE))
	kind = Kind.NONE
	project_id = int(data.get("project", 0))
	research_id = str(data.get("research", ""))
	remaining = clampf(float(data.get("remaining", 0.0)), 0.0, DURATION)
	cooldown = clampf(float(data.get("cooldown", 0.0)), 0.0, COOLDOWN)
	if TITLES.has(saved_kind) and remaining > 0.0 and project_id > 0:
		kind = saved_kind as Kind
