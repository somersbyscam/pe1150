import api

proc construct(self: TouchMapper) {.impl: "touchmapper_construct".} =
  construct(InputDeviceMapper(self))
  new(self.controlSet)
  construct(self.controlSet[])
  self.unk14 = 0x7fffffff
  self.unk18 = 0x7fffffff
  self.unk1c = false
  self.unk20 = 1

proc destruct(self: TouchMapper) {.impl: "touchmapper_destruct".} =
  self.unk24 = @[]
  if self.controlSet != nil:
    destruct(self.controlSet[])
  self.controlSet = nil

proc setMapping(self: TouchMapper, queue: var InputEventQueue, bindingFactory: BindingFactory, nameRegistry: var NameRegistry, mapping: InputMapping) {.impl: "touchmapper_setMapping".} =
  let m = mapping.touchMapping
  self.unk20 = if m.unk38: -1 else: 1
  self.controlSet[].clearControls(queue)
  for b in m.glyphButtonBindings:
    self.controlSet[].addGlyphButton(bindingFactory, nameRegistry, b)
  for b in m.textButtonBindings:
    self.controlSet[].addTextButton(bindingFactory, nameRegistry, b)
  for name in m.unk2c:
    self.controlSet[].addGuiPassthrough(bindingFactory, nameRegistry, "binding.area.gui_passthrough", name)
  if m.turnInteractBinding.unk0.len != 0 and m.turnInteractBinding.unk4.len != 0 and m.turnInteractBinding.unk8.len != 0 and m.turnInteractBinding.unkc.len != 0:
    self.controlSet[].addTurnInteract(bindingFactory, nameRegistry, m.turnInteractBinding)

proc tick(self: TouchMapper, queue: var InputEventQueue): bool {.impl: "touchmapper_tick".} =
  self.controlSet[].getTouchIdsWithFlags(self.unk24)
  Multitouch.commit()
  self.controlSet[].clearPointers()
  var ids: ptr UncheckedArray[int32]
  let count = Multitouch.getActivePointerIdsThisUpdate(ids)
  result = false
  for i in 0 ..< int(count):
    let id = ids[i]
    let slot = if id > 11: 11 else: id
    let x = Multitouch.pointers[slot].getX()
    let y = Multitouch.pointers[slot].getY()
    var flagA = false
    var flagB = false
    for entry in self.unk24:
      if entry[0] == id:
        flagA = (entry[1] and 1) != 0
        flagB = ((entry[1] shr 1) and 1) != 0
        break
    if not Multitouch.isEdgeTouch(id):
      if Multitouch.isPointerDown(id) or Multitouch.isPressed(id):
        self.controlSet[].addPointer(id, TouchState(int32(not Multitouch.isPressed(id))), float32(x), float32(y), flagA, flagB)
    result = true
  let first = Multitouch.getFirstActivePointerIdEx()
  if first < 0:
    self.unk1c = false
  else:
    let slot = if first > 11: 11 else: first
    self.unk14 = Multitouch.pointers[slot].getX()
    self.unk18 = Multitouch.pointers[slot].getY()
    self.unk1c = true
  self.controlSet[].tick(queue, self.unk20)

proc clearInputDeviceQueue(self: TouchMapper) {.impl: "touchmapper_clearInputDeviceQueue".} =
  Multitouch.reset()
  Multitouch.resetThisUpdate()

proc getInputMode(self: TouchMapper): int32 {.impl: "touchmapper_getInputMode".} =
  2

proc render(self: TouchMapper, context: InputRenderContext) {.impl: "touchmapper_render".} =
  self.controlSet[].render(context)

proc allowPicking(self: TouchMapper): bool {.impl: "touchmapper_allowPicking".} =
  self.controlSet[].isTurnInteractActive()

proc setWindowSize(self: TouchMapper, width: int32, height: int32) {.impl: "touchmapper_setWindowSize".} =
  InputDeviceMapper_setWindowSize(self, width, height)
  self.controlSet[].setWindowSize(width, height)
