extends SceneTree


class TestTarget:
	extends Node

	var speed: float = 100.0
	var damage_received: int = 0

	func take_damage(amount: int) -> void:
		damage_received += amount


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := 0
	var target := TestTarget.new()
	var manager := StatusEffectManager.new()
	manager.target = target

	# Estado de tick separado por alvo, mesmo usando o mesmo Resource.
	var dot := DamageOverTimeResource.new()
	dot.default_duration = 2.5
	dot.damage_per_tick = 5
	dot.tick_interval = 1.0
	var other_target := TestTarget.new()
	var other_manager := StatusEffectManager.new()
	other_manager.target = other_target
	manager.apply_effect(dot)
	other_manager.apply_effect(dot)
	manager._process(0.5)
	other_manager._process(0.25)
	manager._process(0.5)
	if not _check(target.damage_received == 5, "DoT deve aplicar um tick após o intervalo"):
		failed += 1
	if not _check(other_target.damage_received == 0, "Acumulador DoT deve ser independente por alvo"):
		failed += 1

	# Stacks de lentidão atualizam o modificador e a remoção restaura o valor original.
	var slow := SlowEffectResource.new()
	slow.speed_multiplier = 0.5
	slow.max_stacks = 2
	manager.apply_effect(slow)
	if not _check(is_equal_approx(target.speed, 50.0), "Lentidão inicial deve reduzir a velocidade"):
		failed += 1
	manager.apply_effect(slow)
	if not _check(is_equal_approx(target.speed, 25.0), "Stack deve recalcular lentidão a partir do valor original"):
		failed += 1
	manager.remove_effect(slow)
	if not _check(is_equal_approx(target.speed, 100.0), "Remoção deve restaurar a velocidade original"):
		failed += 1

	# Composto propaga stacks e expiração aos recursos filhos.
	var composite := CompositeStatusEffectResource.new()
	composite.default_duration = 1.0
	composite.max_stacks = 2
	var composite_slow := SlowEffectResource.new()
	composite_slow.speed_multiplier = 0.5
	var composite_dot := DamageOverTimeResource.new()
	composite_dot.damage_per_tick = 3
	composite_dot.tick_interval = 0.5
	composite.sub_effects = [composite_slow, composite_dot]
	var removed_reasons: Array[StatusEffectManager.RemovalReason] = []
	manager.effect_removed.connect(
		func(_active: ActiveStatusEffect, reason: StatusEffectManager.RemovalReason) -> void:
			removed_reasons.append(reason)
	)
	var damage_before_composite := target.damage_received
	manager.apply_effect(composite)
	manager.apply_effect(composite)
	if not _check(is_equal_approx(target.speed, 25.0), "Composto deve propagar stacks ao subefeito lento"):
		failed += 1
	manager._process(0.5)
	if not _check(
		target.damage_received >= damage_before_composite + 6,
		"DoT composto deve usar stacks e runtime próprios"
	):
		failed += 1
	manager._process(0.5)
	if not _check(is_equal_approx(target.speed, 100.0), "Expiração do composto deve restaurar o modificador"):
		failed += 1
	if not _check(
		removed_reasons.size() == 1
		and removed_reasons[0] == StatusEffectManager.RemovalReason.EXPIRED,
		"Expiração deve emitir effect_removed com o motivo EXPIRED"
	):
		failed += 1

	# Slow effects distintos agregam multiplicadores e restauram corretamente fora de ordem.
	var slow_a := SlowEffectResource.new()
	slow_a.speed_multiplier = 0.5
	var slow_b := SlowEffectResource.new()
	slow_b.speed_multiplier = 0.25
	manager.apply_effect(slow_a)
	manager.apply_effect(slow_b)
	if not _check(is_equal_approx(target.speed, 12.5), "Lentidões independentes devem compor"):
		failed += 1
	manager.remove_effect(slow_a)
	if not _check(is_equal_approx(target.speed, 25.0), "Remover uma lentidão deve preservar a outra"):
		failed += 1
	manager.remove_effect(slow_b)
	if not _check(is_equal_approx(target.speed, 100.0), "Última lentidão deve restaurar o valor inicial"):
		failed += 1

	# Modo manual: _process não avança; advance controla durações e timers.
	var manual_target := TestTarget.new()
	var manual_manager := StatusEffectManager.new()
	manual_manager.target = manual_target
	manual_manager.update_mode = StatusEffectManager.UpdateMode.MANUAL
	var manual_dot := DamageOverTimeResource.new()
	manual_dot.default_duration = 1.0
	manual_dot.damage_per_tick = 7
	manual_dot.tick_interval = 0.5
	var manual_active := manual_manager.apply_effect(manual_dot)
	manual_manager._process(0.5)
	if not _check(
		is_equal_approx(manual_active.time_remaining, 1.0)
		and manual_target.damage_received == 0,
		"_process não deve avançar efeitos no modo manual"
	):
		failed += 1
	var duration_before_rejected_advance := manager.active_effects[0].time_remaining
	manager.advance(0.1)
	if not _check(
		is_equal_approx(manager.active_effects[0].time_remaining, duration_before_rejected_advance),
		"advance não deve atualizar efeitos no modo automático"
	):
		failed += 1
	manual_manager.advance(0.25)
	if not _check(
		is_equal_approx(manual_active.time_remaining, 0.75)
		and manual_target.damage_received == 0,
		"advance deve avançar duração sem adiantar o timer do DoT"
	):
		failed += 1

	var nested_advance_time_remaining: Array[float] = []
	manual_manager.effect_tick.connect(func(_active: ActiveStatusEffect, _elapsed: float) -> void:
		manual_manager.advance(0.1)
		nested_advance_time_remaining.append(manual_active.time_remaining)
	)
	manual_manager.advance(0.25)
	if not _check(
		manual_target.damage_received == 7,
		"Timer de execução ativa deve avançar com advance"
	):
		failed += 1
	if not _check(
		nested_advance_time_remaining.size() == 1
		and is_equal_approx(nested_advance_time_remaining[0], 0.5),
		"Avanço reentrante no mesmo processamento deve ser recusado"
	):
		failed += 1
	var duration_before_invalid_delta := manual_active.time_remaining
	manual_manager.advance(-0.1)
	manual_manager.advance(INF)
	if not _check(
		is_equal_approx(manual_active.time_remaining, duration_before_invalid_delta),
		"advance deve recusar delta inválido ou negativo"
	):
		failed += 1
	manual_manager.advance(0.5)
	if not _check(
		manual_manager.active_effects.is_empty(),
		"advance deve expirar e remover o efeito ao completar a duração"
	):
		failed += 1

	manager.clear_effects()
	other_manager.clear_effects()
	manual_manager.clear_effects()
	manager.free()
	other_manager.free()
	manual_manager.free()
	target.free()
	other_target.free()
	manual_target.free()
	if failed == 0:
		print("Todos os testes de status effects passaram.")
	quit(1 if failed > 0 else 0)


func _check(condition: bool, message: String) -> bool:
	if not condition:
		push_error(message)
	return condition
