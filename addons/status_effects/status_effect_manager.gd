class_name StatusEffectManager
extends Node

## Modos de atualização do gerenciador.
enum UpdateMode { AUTOMATIC, MANUAL }

## Motivos enviados em effect_removed.
enum RemovalReason { EXPIRED, DISPELLED, CLEARED }

signal effect_applied(active: ActiveStatusEffect)
signal effect_stacks_changed(active: ActiveStatusEffect, previous_stacks: int, current_stacks: int)
signal effect_refreshed(active: ActiveStatusEffect)
signal effect_tick(active: ActiveStatusEffect, elapsed: float)
signal effect_removed(active: ActiveStatusEffect, reason: int)

@export var target_path: NodePath
@export var update_mode: UpdateMode = UpdateMode.AUTOMATIC

var active_effects: Array[ActiveStatusEffect] = []
var target: Node
var _is_advancing: bool = false


func _ready() -> void:
	target = get_node_or_null(target_path) if not target_path.is_empty() else get_parent()


## Aplica ou reaplica um efeito. duration_override negativo usa a duração do Resource.
func apply_effect(
	effect_resource: StatusEffectResource,
	duration_override: float = -1.0
) -> ActiveStatusEffect:
	if effect_resource == null or not is_instance_valid(target):
		return null

	for active in active_effects:
		if active.data == effect_resource:
			var previous_stacks := active.current_stacks
			if active.current_stacks < maxi(1, effect_resource.max_stacks):
				active.current_stacks += 1
				active.data.on_stacks_changed(
					target, previous_stacks, active.current_stacks, active.runtime
				)
				effect_stacks_changed.emit(active, previous_stacks, active.current_stacks)
			if effect_resource.refresh_duration_on_reapply or duration_override >= 0.0:
				active.time_remaining = _resolve_duration(effect_resource, duration_override)
				effect_refreshed.emit(active)
			return active

	var active := ActiveStatusEffect.new(
		effect_resource, _resolve_duration(effect_resource, duration_override)
	)
	active_effects.append(active)
	effect_resource.on_apply(target, active.current_stacks, active.runtime)
	effect_applied.emit(active)
	return active


## Remove a instância ativa correspondente ao Resource.
func remove_effect(effect_resource: StatusEffectResource) -> bool:
	for active in active_effects.duplicate():
		if active.data == effect_resource:
			return _remove_active(active, RemovalReason.DISPELLED)
	return false


## Remove todos os efeitos e executa os hooks de limpeza.
func clear_effects() -> void:
	for active in active_effects.duplicate():
		_remove_active(active, RemovalReason.CLEARED)


## Avança efeitos, durações e timers somente no modo MANUAL.
## Retorna false se o modo não for MANUAL, se houver avanço reentrante ou delta negativo.
func advance(delta: float) -> bool:
	if update_mode != UpdateMode.MANUAL or _is_advancing or delta < 0.0:
		return false
	_advance_effects(delta)
	return true


func _process(delta: float) -> void:
	if update_mode != UpdateMode.AUTOMATIC:
		return
	_advance_effects(delta)


func _advance_effects(delta: float) -> void:
	if _is_advancing:
		return
	_is_advancing = true
	if not is_instance_valid(target):
		_is_advancing = false
		return

	# Uma cópia permite que hooks e listeners alterem a lista com segurança.
	for active in active_effects.duplicate():
		if not active_effects.has(active):
			continue
		var elapsed: float = active.tick(target, delta)
		if elapsed > 0.0 and active_effects.has(active):
			effect_tick.emit(active, elapsed)
		if active_effects.has(active) and active.time_remaining <= 0.0:
			_remove_active(active, RemovalReason.EXPIRED)
	_is_advancing = false


func _exit_tree() -> void:
	clear_effects()


func _resolve_duration(effect_resource: StatusEffectResource, duration_override: float) -> float:
	if duration_override >= 0.0:
		return duration_override
	return maxf(0.0, effect_resource.default_duration)


func _remove_active(active: ActiveStatusEffect, reason: RemovalReason) -> bool:
	if not active_effects.has(active):
		return false
	active_effects.erase(active)
	if is_instance_valid(target):
		active.data.on_remove(target, active.runtime)
	effect_removed.emit(active, reason)
	return true
