import api

proc construct(self: BehaviorActionMapper, game: MinecraftGame) {.impl: "behavioractionmapper_construct".} =
  construct(InputDeviceMapper(self))

proc setMapping(self: BehaviorActionMapper, queue: var InputEventQueue, bindingFactory: BindingFactory, nameRegistry: var NameRegistry, mapping: InputMapping) {.impl: "behavioractionmapper_setMapping".} =
  self.actionBindings.clear()
  for b in mapping.testAutoMapping.bindings:
    let id = nameRegistry.getNameId(b.name)
    self.actionBindings.mgetOrPut(b.action, @[]).add id

proc clearInputDeviceQueue(self: BehaviorActionMapper) {.impl: "behavioractionmapper_clearInputDeviceQueue".} =
  discard

proc tick(self: BehaviorActionMapper, queue: var InputEventQueue): bool {.impl: "behavioractionmapper_tick".} =
  false

proc convertActionStateToButtonState(self: BehaviorActionMapper, state: ActionEventActionState): ButtonState {.impl: "behavioractionmapper_convertActionStateToButtonState".} =
  if int32(state) == 1: ButtonState(1)
  elif int32(state) == 2: ButtonState(0)
  else: ButtonState(2)

proc getInputMode(self: BehaviorActionMapper): int32 {.impl: "behavioractionmapper_getInputMode".} =
  0

proc destruct(self: BehaviorActionMapper) {.impl: "behavioractionmapper_destruct".} =
  self.actionBindings.clear()
