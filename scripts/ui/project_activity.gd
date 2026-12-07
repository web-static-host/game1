class_name ProjectActivity
extends RefCounted
## Короткое объяснение текущего состояния для карточки постройки.


static func describe(colony: Colony, p: Project, blocked_passage: bool) -> Dictionary:
	if p.paused:
		if p.blocked.begins_with("Геолог:") or p.blocked.ends_with("Продолжить на свой риск?"):
			return _note("Опасность у забоя. Прочитайте предупреждение перед тем, как продолжить.")
		return _note("Работа на паузе. Нажмите «Продолжить».")
	if blocked_passage:
		return _note("Проход завален. Нажмите «Разобрать завал».")
	if colony.output_full(p):
		var store := "амбаре" if p.purpose == RoomType.FARM else "складе"
		return _note("Ящики с готовым полны. Освободите место в %s и проверьте проход к нему." % store)
	if not p.blocked.is_empty():
		if p.blocked.begins_with("Не хватает: "):
			return _note("Соберите недостающие материалы — " + p.blocked.trim_prefix("Не хватает: ") + ".")
		if p.blocked.begins_with("Нет доступа"):
			return _note("Гаврики не могут дойти. Соедините стройку с поселением ходом, лестницей или мостом.")
		return _note(p.blocked)
	if p.phase != Project.Phase.DONE or p.repairing:
		return _site(colony, p)
	if colony.is_workplace(p):
		return _workplace(colony, p)
	return {}


static func _site(colony: Colony, p: Project) -> Dictionary:
	var on_the_way: Unit
	var supplier: Unit
	for u in colony.units:
		if u.project_id != p.id:
			continue
		if u.task == Unit.Task.HAUL and u.carry_amount > 0 and not u.to_store and u.gather_room == 0:
			supplier = u
		if u.task in [Unit.Task.DIG, Unit.Task.BUILD, Unit.Task.EQUIP, Unit.Task.REPAIR, Unit.Task.SUPPORT, Unit.Task.HARVEST]:
			if u.state == Unit.State.WORK:
				return {}
			if u.state == Unit.State.MOVE:
				on_the_way = u
	if supplier != null:
		return _note("%s несёт материалы — %s ×%d." % [
			supplier.name, Mat.resource_name(supplier.carry_key).to_lower(), supplier.carry_amount], true)
	if on_the_way != null:
		return _note("%s идёт к месту работы." % on_the_way.name, true)
	var need := colony._needed_now(p, true)
	for key in need:
		if int(p.delivered.get(key, 0)) < int(need[key]):
			return _note("Материалы ждут доставки. Освободите гаврика для переноски через «Гаврики».")
	if colony.can_prioritize(p) and not p.priority:
		return _note("Ждёт рабочих. Нажмите «Приоритет», чтобы заняться этой стройкой первой.")
	return _note("Ждёт свободных рабочих. Проверьте, кто занят, в меню «Гаврики».")


static func _workplace(colony: Colony, p: Project) -> Dictionary:
	if p.purpose == RoomType.FARM and not colony.farm_warm(p):
		return _note("Ферма мёрзнет. Постройте рядом очаг или генератор.")
	if p.purpose == RoomType.LAB and colony.research.current.is_empty():
		if colony.research.can_choose_next():
			return _note("Исследование не выбрано. Откройте «Наука» и выберите, что изучить.")
		return _note("Доступные исследования завершены.", true)
	var assigned := colony.assigned_to(p)
	if assigned.is_empty():
		return _note("Рабочее место свободно. Нажмите «Свободно», чтобы назначить гаврика.")
	if p.purpose == RoomType.FORGE and colony.recipe(p).is_empty():
		return _note("Кузница ждёт заказ. Проверьте нормы металлов и запас подходящей руды.")
	var missing := colony.missing_inputs(p)
	if not missing.is_empty():
		var items: PackedStringArray = []
		for key in missing:
			items.append(Mat.resource_name(key).to_lower())
		return _note("На цикл нужны " + ", ".join(items) + ". Пополните запасы сырья или топлива.")
	for u in assigned:
		if u.project_id == p.id and u.state == Unit.State.WORK:
			return {}
	for u in assigned:
		if u.project_id == p.id and u.state == Unit.State.MOVE:
			return _note("%s идёт к рабочему месту." % u.name, true)
	if RoomType.is_store(p.purpose) and colony.storage_deficit(p).is_empty():
		return _note("Запасы по норме. Для дополнительного сбора повысьте норму в карточке.", true)
	for u in assigned:
		var activity: String = {
			Unit.Task.SLEEP: "отдыхает",
			Unit.Task.EAT: "ест",
			Unit.Task.WARM: "греется",
		}.get(u.task, "")
		if not activity.is_empty():
			return _note("%s %s. Дождитесь возвращения." % [u.name, activity], true)
	return _note("Работник назначен. Проверьте его текущую задачу в списке справа.")


static func _note(message: String, active := false) -> Dictionary:
	return {"text": message, "active": active}
