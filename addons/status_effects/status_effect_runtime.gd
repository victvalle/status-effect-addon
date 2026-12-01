class_name StatusEffectRuntime
extends RefCounted

## Pequeno armazenamento exclusivo da instância ativa (ou de um filho composto).
var _values: Dictionary = {}
var _children: Array[StatusEffectRuntime] = []


func get_value(key: StringName, default_value: Variant = null) -> Variant:
	return _values.get(key, default_value)


func set_value(key: StringName, value: Variant) -> void:
	_values[key] = value


func has_value(key: StringName) -> bool:
	return _values.has(key)


## Dá a cada subefeito composto um contexto próprio, inclusive em composições aninhadas.
func get_child(index: int) -> StatusEffectRuntime:
	if index < 0:
		return null
	while _children.size() <= index:
		_children.append(StatusEffectRuntime.new())
	return _children[index]
