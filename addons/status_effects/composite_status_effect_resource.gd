class_name CompositeStatusEffectResource
extends StatusEffectResource

@export var sub_effects: Array[StatusEffectResource] = []


func on_apply(target: Node, current_stacks: int, runtime: StatusEffectRuntime) -> void:
	for index in sub_effects.size():
		var effect := sub_effects[index]
		if effect != null:
			effect.on_apply(target, current_stacks, runtime.get_child(index))


func on_stacks_changed(
	target: Node,
	previous_stacks: int,
	current_stacks: int,
	runtime: StatusEffectRuntime
) -> void:
	for index in sub_effects.size():
		var effect := sub_effects[index]
		if effect != null:
			effect.on_stacks_changed(
				target, previous_stacks, current_stacks, runtime.get_child(index)
			)


func on_tick(
	target: Node,
	current_stacks: int,
	delta: float,
	runtime: StatusEffectRuntime
) -> void:
	for index in sub_effects.size():
		var effect := sub_effects[index]
		if effect != null:
			effect.on_tick(target, current_stacks, delta, runtime.get_child(index))


func on_remove(target: Node, runtime: StatusEffectRuntime) -> void:
	for index in range(sub_effects.size() - 1, -1, -1):
		var effect := sub_effects[index]
		if effect != null:
			effect.on_remove(target, runtime.get_child(index))
