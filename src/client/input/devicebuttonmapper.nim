import api

proc construct(self: DeviceButtonMapper) {.impl: "devicebuttonmapper_construct".} =
  construct(InputDeviceMapper(self))

proc setMapping(self: DeviceButtonMapper, queue: var InputEventQueue, bindingFactory: BindingFactory, nameRegistry: var NameRegistry, mapping: InputMapping) {.impl: "devicebuttonmapper_setMapping".} =
  self.buttonBindings.clear()
  for b in mapping.deviceButtonMappings:
    let id = nameRegistry.getNameId(b.name)
    self.buttonBindings.mgetOrPut(b.button, @[]).add id

proc getInputMode(self: DeviceButtonMapper): int32 {.impl: "devicebuttonmapper_getInputMode".} =
  0

proc tick(self: DeviceButtonMapper, queue: var InputEventQueue): bool {.impl: "devicebuttonmapper_tick".} =
  if not DeviceButtons.next():
    return false
  while true:
    let ev = DeviceButtons.getNextEvent()
    let ids = self.buttonBindings.getOrDefault(ev.button)
    for i in countdown(ids.high, 0):
      queue.enqueueButton(ids[i], ButtonState(int32(int32(ev.state) == 1)), false, FocusImpact(0), -1)
    if not DeviceButtons.next():
      return true

proc handleButtonEvent(self: DeviceButtonMapper, queue: var InputEventQueue, event: DeviceButtonEvent) {.impl: "devicebuttonmapper_handleButtonEvent".} =
  let ids = self.buttonBindings.getOrDefault(event.button)
  for i in countdown(ids.high, 0):
    queue.enqueueButton(ids[i], ButtonState(int32(int32(event.state) == 1)), false, FocusImpact(0), -1)

proc destruct(self: DeviceButtonMapper) {.impl: "devicebuttonmapper_destruct".} =
  self.buttonBindings.clear()
