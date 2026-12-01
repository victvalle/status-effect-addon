# Status Effect Addon

Addon leve de efeitos de status para Godot 4.7+, baseado em `Resource` (definição) + objetos de runtime (estado) + composição de efeitos. Não exige dependências ou autoload.

## Instalação

Copie `addons/status_effects/` para o projeto Godot. Os scripts usam `class_name`, então o editor os indexa como classes globais após importar o projeto. Você pode criar recursos `.tres` pelos tipos `DamageOverTimeResource`, `SlowEffectResource` e `CompositeStatusEffectResource`.

## Uso

Adicione um nó com `status_effect_manager.gd` como filho do personagem. Por padrão, o alvo é o pai; configure `target_path` se o nó de destino for outro. O alvo de exemplo precisa expor `take_damage(amount)` para DoT e uma propriedade numérica `speed` para lentidão.

```gdscript
@onready var effects: StatusEffectManager = $StatusEffectManager
@export var burning: DamageOverTimeResource

func _ready() -> void:
    effects.effect_applied.connect(_on_effect_applied)
    effects.effect_removed.connect(_on_effect_removed)
    effects.apply_effect(burning)

func _on_effect_applied(active: ActiveStatusEffect) -> void:
    print("Aplicado: ", active.data.effect_name)

func _on_effect_removed(active: ActiveStatusEffect, reason: int) -> void:
    print("Removido: ", active.data.effect_name, " (motivo ", reason, ")")
```

A API também permite `apply_effect(resource, duration_override)`, `remove_effect(resource)` e `clear_effects()`. O override negativo usa a duração padrão. `RemovalReason` informa `EXPIRED`, `DISPELLED` ou `CLEARED`.

### Sinais

- `effect_applied(active)`: efeito recém-ativado, depois de `on_apply`.
- `effect_stacks_changed(active, previous, current)`: mudou o número de stacks.
- `effect_refreshed(active)`: duração renovada por reaplicação.
- `effect_tick(active, elapsed)`: o efeito avançou nesse frame; `elapsed` é limitado ao tempo restante.
- `effect_removed(active, reason)`: remoção após `on_remove`.

## Criar efeitos

Herda de `StatusEffectResource` e sobrescreve `on_apply`, `on_stacks_changed`, `on_tick` e/ou `on_remove`. Os hooks recebem `StatusEffectRuntime`, armazenamento exclusivo da instância ativa. Use `get_value`/`set_value` para temporizadores e dados mutáveis. Não guarde estado por alvo em variáveis do `Resource`: um mesmo `.tres` pode ser compartilhado por várias entidades.

`DamageOverTimeResource` guarda o acumulador no runtime, preserva o excedente de intervalos e aplica o número correto de ticks mesmo se um frame atrasar. `SlowEffectResource` mantém e restaura a velocidade inicial e atualiza o modificador nos acúmulos.

### Composição

Crie um `CompositeStatusEffectResource` e adicione recursos em `sub_effects`. Cada subefeito tem um runtime filho próprio, inclusive em composições aninhadas. A composição propaga aplicação, acúmulo, tick e remoção (em ordem inversa). Use recursos filhos dedicados para cada papel na composição: o mesmo Resource usado duas vezes será chamado duas vezes, porém cada posição tem estado isolado.

## Regras de comportamento

- Uma aplicação nova chama `on_apply` uma vez. Reaplicações aumentam stacks até `max_stacks`, chamam `on_stacks_changed` quando o valor muda e renovam duração quando `refresh_duration_on_reapply` estiver ligado.
- `on_apply` não é chamado novamente ao reaplicar; use `on_stacks_changed` para atualizar modificadores. Isso evita aplicar uma alteração cumulativa repetida sem controlar o estado anterior.
- Os efeitos são identificados pela identidade do Resource e só pode haver uma instância ativa de cada definição por gerenciador.
- A duração padrão é em segundos de tempo de jogo (`_process`); o processamento pode ser pausado com o nó/SceneTree.
- O manager mantém uma cópia ao processar efeitos para permitir remoções durante callbacks sem invalidar a iteração.

## Testes

Com Godot 4.7.2 instalado, na raiz deste projeto:

```sh
godot --headless --editor --path . --quit
godot --headless --path . --script res://tests/test_status_effects.gd
```
