class_name SlowEffectResource
extends StatusEffectResource

@export_range(0.01, 1.0, 0.01) var speed_multiplier: float = 0.5
@export var speed_property: StringName = &"speed"

const _REGISTRY_META: StringName = &"_status_effect_slow_registry"


func on_apply(target: Node, current_stacks: int, runtime: StatusEffectRuntime) -> void:
	if not _has_property(target, speed_property):
		return
	var original_speed: Variant = target.get(speed_property)
	if typeof(original_speed) != TYPE_INT and typeof(original_speed) != TYPE_FLOAT:
		return

	var registry: Dictionary = target.get_meta(_REGISTRY_META, {})
	var property_key := String(speed_property)
	if not registry.has(property_key):
		registry[property_key] = {
			"base": original_speed,
			"modifiers": {},
		}
	var entry: Dictionary = registry[property_key]
	var modifiers: Dictionary = entry["modifiers"]
	modifiers[runtime] = pow(speed_multiplier, current_stacks)
	entry["modifiers"] = modifiers
	registry[property_key] = entry
	target.set_meta(_REGISTRY_META, registry)
	runtime.set_value(&"slow_active", true)
	_recalculate_speed(target, entry)


func on_stacks_changed(
	target: Node,
	_previous_stacks: int,
	current_stacks: int,
	runtime: StatusEffectRuntime
) -> void:
	if not runtime.get_value(&"slow_active", false):
		return
	var entry := _get_entry(target)
	if entry.is_empty():
		return
	var modifiers: Dictionary = entry["modifiers"]
	modifiers[runtime] = pow(speed_multiplier, current_stacks)
	entry["modifiers"] = modifiers
	_save_entry(target, entry)
	_recalculate_speed(target, entry)


func on_remove(target: Node, runtime: StatusEffectRuntime) -> void:
	if not runtime.get_value(&"slow_active", false):
		return
	var entry := _get_entry(target)
	if entry.is_empty():
		return
	var modifiers: Dictionary = entry["modifiers"]
	modifiers.erase(runtime)
	if modifiers.is_empty():
		if _has_property(target, speed_property):
			target.set(speed_property, entry["base"])
		var registry: Dictionary = target.get_meta(_REGISTRY_META, {})
		registry.erase(String(speed_property))
		if registry.is_empty():
			target.remove_meta(_REGISTRY_META)
		else:
			target.set_meta(_REGISTRY_META, registry)
		return

	entry["modifiers"] = modifiers
	_save_entry(target, entry)
	_recalculate_speed(target, entry)


func _get_entry(target: Node) -> Dictionary:
	var registry: Dictionary = target.get_meta(_REGISTRY_META, {})
	return registry.get(String(speed_property), {})


func _save_entry(target: Node, entry: Dictionary) -> void:
	var registry: Dictionary = target.get_meta(_REGISTRY_META, {})
	registry[String(speed_property)] = entry
	target.set_meta(_REGISTRY_META, registry)


func _recalculate_speed(target: Node, entry: Dictionary) -> void:
	if not _has_property(target, speed_property):
		return
	var multiplier := 1.0
	var modifiers: Dictionary = entry["modifiers"]
	for value in modifiers.values():
		multiplier *= float(value)
	target.set(speed_property, float(entry["base"]) * multiplier)


func _has_property(target: Object, property_name: StringName) -> bool:
	for property in target.get_property_list():
		if property.name == String(property_name):
			return true
	return false
