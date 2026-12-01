class_name StatusEffectResource
extends Resource

## Receita imutável de um efeito. O estado de runtime pertence a ActiveStatusEffect.
@export var effect_name: String = "Novo Efeito"
@export var icon: Texture2D
@export_range(0.0, 86400.0, 0.1, "or_greater") var default_duration: float = 5.0
@export_group("Acúmulo")
@export_range(1, 999, 1) var max_stacks: int = 1
@export var refresh_duration_on_reapply: bool = true


## Chamado uma vez, quando este efeito passa a ficar ativo.
func on_apply(_target: Node, _current_stacks: int, _runtime: StatusEffectRuntime) -> void:
	pass


## Chamado quando uma aplicação aumenta os acúmulos existentes.
func on_stacks_changed(
	_target: Node,
	_previous_stacks: int,
	_current_stacks: int,
	_runtime: StatusEffectRuntime
) -> void:
	pass


## Chamado a cada frame ativo, com delta limitado ao tempo de vida restante.
func on_tick(_target: Node, _current_stacks: int, _delta: float, _runtime: StatusEffectRuntime) -> void:
	pass


## Chamado uma vez ao remover o efeito, inclusive por dispel/clear.
func on_remove(_target: Node, _runtime: StatusEffectRuntime) -> void:
	pass
