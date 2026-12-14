import api

proc construct(self: GazeGestureVoiceMapper) {.impl: "gazegesturevoicemapper_construct".} =
  construct(InputDeviceMapper(self))
  self.unk10 = -1
  self.unk12 = -1
  self.unk14 = -1

proc destruct(self: GazeGestureVoiceMapper) {.impl: "gazegesturevoicemapper_destruct".} =
  discard

proc setMapping(self: GazeGestureVoiceMapper, queue: var InputEventQueue, bindingFactory: BindingFactory, nameRegistry: var NameRegistry, mapping: InputMapping) {.impl: "gazegesturevoicemapper_setMapping".} =
  self.unk10 = nameRegistry.getNameId("button.pointer_pressed")
  self.unk12 = nameRegistry.getNameId("button.menu_select")
  self.unk14 = nameRegistry.getNameId("button.dictationEvent")

proc clearInputDeviceQueue(self: GazeGestureVoiceMapper) {.impl: "gazegesturevoicemapper_clearInputDeviceQueue".} =
  GGVDeviceManager.getGGDevice(0)[].clearEvents()

proc tick(self: GazeGestureVoiceMapper, queue: var InputEventQueue): bool {.impl: "gazegesturevoicemapper_tick".} =
  let device = GGVDeviceManager.getGGDevice(0)
  let voice = GGVDeviceManager.getVoiceDevice()
  result = true
  if device[].events.len == 0:
    result = voice != nil and voice.voiceEventPresent()
  while device[].events.len != 0:
    let ev = device[].getNextGGEvent()
    let kind = cast[uint32](int32(ev.event))
    if kind < 0xc'u32:
      queue.enqueueVector(int16(kind), ev.x, ev.y, ev.z, FocusImpact(0))
    elif kind == 0xf'u32:
      queue.enqueueButton(self.unk10, ButtonState(1), false, FocusImpact(0), -1)
      queue.enqueueButton(self.unk12, ButtonState(1), false, FocusImpact(0), -1)
    elif kind == 0x10'u32:
      queue.enqueueButton(self.unk10, ButtonState(0), false, FocusImpact(0), -1)
      queue.enqueueButton(self.unk12, ButtonState(0), false, FocusImpact(0), -1)
  if voice != nil:
    while voice.voiceEventPresent():
      var id = voice.getNextVoiceEvent()
      if id == -1:
        id = self.unk14
      queue.enqueueButtonPressAndRelease(id, FocusImpact(0))
    voice.clearEvents()
  device[].clearEvents()

proc getInputMode(self: GazeGestureVoiceMapper): int32 {.impl: "gazegesturevoicemapper_getInputMode".} =
  0
