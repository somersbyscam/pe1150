import api

proc construct(self: var TouchControlSet) {.impl: "touchcontrolset_construct".} =
  self = default(TouchControlSet)

proc destruct(self: var TouchControlSet) {.impl: "touchcontrolset_destruct".} =
  self.controls = @[]
  self.pointResults.points = @[]

proc clearControls(self: var TouchControlSet, queue: var InputEventQueue) {.impl: "touchcontrolset_clearControls".} =
  for c in self.controls:
    c.release(queue)
  self.controls.setLen(0)
  self.turnInteractControl = nil

proc addGlyphButton(self: var TouchControlSet, bindingFactory: BindingFactory, nameRegistry: var NameRegistry, binding: TouchGlyphButtonBinding) {.impl: "touchcontrolset_addGlyphButton".} =
  let area = bindingFactory.getAreaBinding(binding.unk4)
  let visible = bindingFactory.getBooleanBinding(binding.unk8)
  let id = nameRegistry.getNameId(binding.unk0)
  self.controls.add newTouchGlyphButtonControl(area, visible, id, binding.colors, binding.unk2c, binding.unk30, binding.unk34, binding.unk38, binding.unk3c, binding.unk40, binding.unk44, binding.unk0, binding.unk48)

proc addTextButton(self: var TouchControlSet, bindingFactory: BindingFactory, nameRegistry: var NameRegistry, binding: TouchTextButtonBinding) {.impl: "touchcontrolset_addTextButton".} =
  let position = bindingFactory.getPointBinding(binding.unk4)
  let visible = bindingFactory.getBooleanBinding(binding.unk8)
  let text = bindingFactory.getStringBinding(binding.unkc)
  let id = nameRegistry.getNameId(binding.unk0)
  self.controls.add newTouchTextButtonControl(position, visible, text, id, binding.colors, binding.unk30, binding.unk34, binding.unk38, binding.unk3c, binding.unk40, binding.unk44)

proc addTurnInteract(self: var TouchControlSet, bindingFactory: BindingFactory, nameRegistry: var NameRegistry, binding: TouchTurnInteractBinding) {.impl: "touchcontrolset_addTurnInteract".} =
  let area = bindingFactory.getAreaBinding(binding.unkc)
  let id0 = nameRegistry.getNameId(binding.unk0)
  let id1 = nameRegistry.getNameId(binding.unk4)
  let id2 = nameRegistry.getNameId(binding.unk8)
  let scale = (binding.unk10 + -0.5'f32) * 0.2'f32 + 1.0'f32
  let control = newTouchTurnInteractControl(area, id0, id1, id2, 4.0'f32, scale)
  control.windowWidth = self.windowWidth
  control.windowHeight = self.windowHeight
  self.turnInteractControl = control
  self.controls.add control

proc addGuiPassthrough(self: var TouchControlSet, bindingFactory: BindingFactory, nameRegistry: var NameRegistry, a2: string, a3: string) {.impl: "touchcontrolset_addGuiPassthrough".} =
  let area = bindingFactory.getAreaBinding(a2)
  let id = nameRegistry.getNameId(a3)
  self.controls.add newTouchGuiPassthroughControl(area, id)

proc clearPointers(self: var TouchControlSet) {.impl: "touchcontrolset_clearPointers".} =
  self.pointResults.points.setLen(0)

proc addPointer(self: var TouchControlSet, id: int32, state: TouchState, x: float32, y: float32, a4: bool, a5: bool) {.impl: "touchcontrolset_addPointer".} =
  self.pointResults.addPointer(id, state, x, y, a4, a5)

proc getTouchIdsWithFlags(self: var TouchControlSet, ids: var seq[(int32, int32)]) {.impl: "touchcontrolset_getTouchIdsWithFlags".} =
  ids.setLen(0)
  for p in self.pointResults.points:
    var flags = int32(ord(p.unk14 == 1))
    if p.unk10:
      flags = flags or 2
    elif p.unk14 != 1:
      continue
    ids.add((p.id, flags))

proc isTurnInteractActive(self: TouchControlSet): bool {.impl: "touchcontrolset_isTurnInteractActive".} =
  if self.turnInteractControl == nil:
    return false
  self.turnInteractControl.activePointerId != -1

proc tick(self: var TouchControlSet, queue: var InputEventQueue, a1: int32) {.impl: "touchcontrolset_tick".} =
  for c in self.controls:
    c.tick(queue, self.pointResults, a1)
  for p in self.pointResults.points.mitems:
    if int32(p.state) == 0:
      p.state = TouchState(1)

proc render(self: TouchControlSet, context: InputRenderContext) {.impl: "touchcontrolset_render".} =
  for c in self.controls:
    c.render(context)

proc setWindowSize(self: var TouchControlSet, width: int32, height: int32) {.impl: "touchcontrolset_setWindowSize".} =
  self.windowWidth = width
  self.windowHeight = height
  for c in self.controls:
    c.windowWidth = width
    c.windowHeight = height
