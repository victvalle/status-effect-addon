class_name DamageOverTimeResource
extends StatusEffectResource

@export_range(0, 1000000, 1) var damage_per_tick: int = 5
@export_range(0.001, 3600.0, 0.001, "or_greater") var tick_interval: float = 1.0


func on_tick(
	target: Node,
	current_stacks: int,
	delta: float,
	runtime: StatusEffectRuntime
) -> void:
	if not target.has_method("take_damage") or tick_interval <= 0.0:
		return

	var accumulated := float(runtime.get_value(&"tick_accumulator", 0.0)) + delta
	var ticks := floori(accumulated / tick_interval)
	runtime.set_value(&"tick_accumulator", fposmod(accumulated, tick_interval))
	if ticks > 0:
		target.call("take_damage", damage_per_tick * current_stacks * ticks)
