# Status Effect Addon

Infraestrutura reutilizável de efeitos de status para Godot 4.7+, baseada em `Resource` (definição), objetos de runtime (estado) e composição. Não exige dependências ou autoload. O core não inclui efeitos de gameplay específicos: DoT e lentidão ficam em `examples/effects/` e servem apenas como referência.

## Instalação

Copie somente `addons/status_effects/` para o projeto Godot; essa pasta é o addon reutilizável. Os scripts usam `class_name`, então o editor os indexa como classes globais após importar o projeto. O core fornece `StatusEffectResource`, `StatusEffectRuntime`, `ActiveStatusEffect`, `StatusEffectManager` e `CompositeStatusEffectResource`. Os exemplos em `examples/effects/` não são dependência do addon e não precisam ser copiados. Se quiser usá-los, copie-os separadamente e adapte-os ao seu jogo.

## Uso

Adicione um nó com `status_effect_manager.gd` como filho do personagem. Por padrão, o alvo é o pai; configure `target_path` se o nó de destino for outro. O `StatusEffectResource` é a classe-base abstrata por convenção: crie sua própria subclasse para implementar o comportamento do jogo.

```gdscript
@onready var effects: StatusEffectManager = $StatusEffectManager
@export var burning: StatusEffectResource

func _ready() -> void:
    effects.effect_applied.connect(_on_effect_applied)
    effects.effect_removed.connect(_on_effect_removed)
    effects.apply_effect(burning)

func _on_effect_applied(active: ActiveStatusEffect) -> void:
    print("Aplicado: ", active.data.effect_name)

func _on_effect_removed(
    active: ActiveStatusEffect,
    reason: StatusEffectManager.RemovalReason
) -> void:
    print("Removido: ", active.data.effect_name, " (motivo ", reason, ")")
```

A API também permite `apply_effect(resource, duration_override)`, `remove_effect(resource)` e `clear_effects()`. O override negativo usa a duração padrão. `RemovalReason` informa `EXPIRED`, `DISPELLED` ou `CLEARED`.

### Atualização automática ou manual

Por padrão, `update_mode` é `StatusEffectManager.UpdateMode.AUTOMATIC`, e o manager avança os efeitos em `_process`. Para controlar o avanço pelo seu próprio loop (por exemplo, determinismo, turnos ou pausa própria), defina `update_mode = StatusEffectManager.UpdateMode.MANUAL` e chame `advance(delta)`:

```gdscript
func _physics_process(delta: float) -> void:
    if effects.update_mode == StatusEffectManager.UpdateMode.MANUAL:
        effects.advance(delta)
```

No modo manual, `_process` não avança nada; `advance(delta)` atualiza durações e chama os hooks `on_tick`, permitindo que timers/cooldowns mantidos pelo efeito em `StatusEffectRuntime` também progridam. `advance` retorna `void`; no modo automático emite um aviso e não atualiza. Avanços reentrantes e valores de `delta` negativos ou não finitos são ignorados, evitando que callbacks provoquem um segundo avanço dentro do mesmo processamento. Não chame `_process` manualmente para atualizar efeitos.

### Sinais

- `effect_applied(active)`: efeito recém-ativado, depois de `on_apply`.
- `effect_stacks_changed(active, previous, current)`: mudou o número de stacks.
- `effect_refreshed(active)`: duração renovada por reaplicação.
- `effect_tick(active, elapsed)`: o efeito avançou nesse frame; `elapsed` é limitado ao tempo restante.
- `effect_removed(active, reason)`: remoção após `on_remove`.

## Criar efeitos

Herda de `StatusEffectResource` e sobrescreve `on_apply`, `on_stacks_changed`, `on_tick` e/ou `on_remove`. Os hooks recebem `StatusEffectRuntime`, armazenamento exclusivo da instância ativa. Use `get_value`/`set_value` para temporizadores e dados mutáveis. Não guarde estado por alvo em variáveis do `Resource`: um mesmo `.tres` pode ser compartilhado por várias entidades.

Os exemplos disponíveis em `examples/effects/` demonstram hooks de DoT e lentidão sem fazer parte do core. O DoT guarda o acumulador no runtime e preserva ticks excedentes; a lentidão mantém a velocidade inicial, atualiza os acúmulos e agrega multiplicadores de efeitos simultâneos. Adapte os contratos (`take_damage`, propriedade `speed`) às APIs do seu projeto.

### Composição

Crie um `CompositeStatusEffectResource` e adicione recursos em `sub_effects`. Cada subefeito tem um runtime filho próprio, inclusive em composições aninhadas. A composição propaga aplicação, acúmulo, tick e remoção (em ordem inversa). Use recursos filhos dedicados para cada papel na composição: o mesmo Resource usado duas vezes será chamado duas vezes, porém cada posição tem estado isolado.

## Regras de comportamento

- Uma aplicação nova chama `on_apply` uma vez. Reaplicações aumentam stacks até `max_stacks`, chamam `on_stacks_changed` quando o valor muda e renovam duração quando `refresh_duration_on_reapply` estiver ligado.
- `on_apply` não é chamado novamente ao reaplicar; use `on_stacks_changed` para atualizar modificadores. Isso evita aplicar uma alteração cumulativa repetida sem controlar o estado anterior.
- Os efeitos são identificados pela identidade do Resource e só pode haver uma instância ativa de cada definição por gerenciador.
- A duração padrão é em segundos de tempo de jogo (`_process`); o processamento pode ser pausado com o nó/SceneTree.
- O manager mantém uma cópia ao processar efeitos para permitir remoções durante callbacks sem invalidar a iteração.

## Exemplos

- `examples/effects/damage_over_time_resource.gd`: dano periódico com timer isolado por instância ativa.
- `examples/effects/slow_effect_resource.gd`: modificador de velocidade com suporte a stacks e outros modificadores simultâneos.

A composição continua no core porque é infraestrutura genérica. Use `CompositeStatusEffectResource` para combinar recursos próprios ou os exemplos. A pasta `tests/` testa a infraestrutura junto com esses exemplos.

## Testes

Com Godot 4.7.2 instalado, na raiz deste projeto:

```sh
godot --headless --editor --path . --quit
godot --headless --path . --script res://tests/test_status_effects.gd
```
