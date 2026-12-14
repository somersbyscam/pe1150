import api
import ui/core/uicoretypes
import ui/components/controlhelpers
import ui/core/uicoretypes

proc construct(self: DropdownComponent, owner: UIControl) {.impl: "dropdowncomponent_construct".} =
  construct(UIComponent(self), owner)
  self.dropdownNameId = 0

proc destruct(self: DropdownComponent) {.impl: "dropdowncomponent_destruct".} = discard

proc clone(self: DropdownComponent, owner: UIControl): UIComponent {.impl: "dropdowncomponent_clone".} =
  let copy = newDropdownComponent(owner)
  copy.dropdownNameId = self.dropdownNameId
  copy.dropdownContentControl = self.dropdownContentControl
  copy.dropdownAreaControl = self.dropdownAreaControl
  copy

proc receive(self: DropdownComponent, event: ScreenEvent): ComponentReceiveActionType {.impl: "dropdowncomponent_receive".} =
  if not self.isLocked() and event.kind == 0xd and event.getI16(0) == self.dropdownNameId and event.data[8] != 0:
    self.positionContent()
  ComponentReceiveActionType(0)

proc handleToggleEvent(self: DropdownComponent, data: ToggleChangeEventData) {.impl: "dropdowncomponent_handleToggleEvent".} =
  if data.id == self.dropdownNameId and data.state:
    self.positionContent()

proc setDropdownNameId(self: DropdownComponent, nameId: int16) {.impl: "dropdowncomponent_setDropdownNameId".} = self.dropdownNameId = nameId

proc setDropdownContentControl(self: DropdownComponent, control: WeakRef[UIControl]) {.impl: "dropdowncomponent_setDropdownContentControl".} = self.dropdownContentControl = control

proc setDropdownAreaControl(self: DropdownComponent, control: WeakRef[UIControl]) {.impl: "dropdowncomponent_setDropdownAreaControl".} = self.dropdownAreaControl = control

proc positionContent(self: DropdownComponent) {.impl: "dropdowncomponent_positionContent".} =
  let owner = self.getOwner()
  let parent = owner.getParent()
  let content = self.dropdownContentControl.lock()
  let area = self.dropdownAreaControl.lock()
  if parent == nil or content == nil or area == nil:
    return
  let contentHeight = content.getSize().y
  let ownerY = owner.getPosition().y
  let areaHeight = area.getSize().y
  let areaY = area.getPosition().y
  var y: float32
  if areaHeight <= contentHeight:
    y = (areaHeight - contentHeight) * 0.5'f32 + areaY
  else:
    let bottom = areaHeight + areaY
    y = if bottom < contentHeight + ownerY: bottom - contentHeight else: ownerY
    if not (y > areaY):
      y = areaY
  discard parent.getPosition()
  y = y - ownerY
  let layout = content.getComponent(LayoutComponent)
  if layout == nil:
    return
  var offset = layout.getOffset()
  offset.y.setLen(0)
  offset.y.add initUiAxisOffset(UiLayoutAxisType(0), y, UiLayoutAxisOperation(0))
  offset.yType = UiLayoutAxisOffsetContainerType(1)
  layout.setOffset(offset)
  let variable = layout.getVariable(LayoutVariableType(1))
  if variable != nil:
    variable[].initialize()
  layout.layout(@[LayoutVariableType(1)], false)
  let delta = layout.getOffsetDelta()
  if delta.y < 0.0'f32 or delta.y > 0.0'f32:
    layout.setOffsetDelta(GlmVec2(x: delta.x, y: 0.0'f32), nil)
    layout.layout(@[LayoutVariableType(5)], false)
