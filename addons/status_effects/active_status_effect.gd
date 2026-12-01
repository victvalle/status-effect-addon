class_name ActiveStatusEffect
extends RefCounted

## Estado de runtime de um Resource aplicado a um alvo.
var data: StatusEffectResource
var time_remaining: float = 0.0
var current_stacks: int = 1
var runtime: StatusEffectRuntime = StatusEffectRuntime.new()


func _init(effect_data: StatusEffectResource, duration: float = -1.0) -> void:
	data = effect_data
	if duration >= 0.0:
		time_remaining = duration
	else:
		time_remaining = maxf(0.0, data.default_duration)


## Avança o tempo antes do hook e não deixa o delta ultrapassar a duração restante.
func tick(target: Node, delta: float) -> float:
	var elapsed := minf(maxf(delta, 0.0), maxf(time_remaining, 0.0))
	time_remaining = maxf(0.0, time_remaining - maxf(delta, 0.0))
	if elapsed > 0.0:
		data.on_tick(target, current_stacks, elapsed, runtime)
	return elapsed
