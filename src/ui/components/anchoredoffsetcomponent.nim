import api
import ui/core/uicoretypes
import game/components/componentstypes

proc construct(self: AnchoredOffsetComponent, owner: UIControl) {.impl: "anchoredoffsetcomponent_construct".} =
  construct(UIComponent(self), owner)
  self.unk8 = 3.4028235e38'f32

proc destruct(self: AnchoredOffsetComponent) {.impl: "anchoredoffsetcomponent_destruct".} = discard

proc clone(self: AnchoredOffsetComponent, owner: UIControl): UIComponent {.impl: "anchoredoffsetcomponent_clone".} = newAnchoredOffsetComponent(owner)

proc updateLayoutFromPropertyValue(self: AnchoredOffsetComponent) {.impl: "anchoredoffsetcomponent_updateLayoutFromPropertyValue".} =
  let owner = self.getOwner()
  let layout = owner.getComponent(LayoutComponent)
  if layout == nil:
    return
  let bag = owner.getPropertyBag()
  var value = 0.0'f32
  if not isNull(bag.bag.json) and isObject(bag.bag.json):

    let member = unsafeAddr bag.bag.json.cget("#anchored_offset_value")
    if isNumeric(member[]):
      value = asFloat(member[], 0.0'f32)

  value = if 1.0'f32 < value: 1.0'f32 else: maxss(0.0'f32, value)
  if not (value < self.unk8 or value > self.unk8):
    return
  self.unk8 = value
  var offset = layout.getOffset()
  let anchorPoint = layout.getAnchorFrom()
  let anchor = int32(anchorPoint)
  layout.setAnchorTo(anchorPoint)
  let left = anchor == 0 or anchor == 3 or anchor == 6
  let right = anchor == 2 or anchor == 5 or anchor == 8
  let top = anchor == 2 or (anchor or 1) == 1
  let bottom = anchor == 8 or (anchor or 1) == 7
  let changeX = left or right
  if changeX:
    offset.x.setLen(0)
    offset.x.add initUiAxisOffset(UiLayoutAxisType(1), value, UiLayoutAxisOperation(if left: 0 else: 1))
    offset.xType = UiLayoutAxisOffsetContainerType(1)
  let changeY = top or bottom
  if changeY:
    offset.y.setLen(0)
    offset.y.add initUiAxisOffset(UiLayoutAxisType(2), value, UiLayoutAxisOperation(if top: 0 else: 1))
    offset.yType = UiLayoutAxisOffsetContainerType(1)
  layout.setOffset(offset)
  if changeX:
    layout.reinitialize(@[LayoutVariableType(0)])
    layout.layout(@[LayoutVariableType(0)], false)
  if changeY:
    layout.reinitialize(@[LayoutVariableType(1)])
    layout.layout(@[LayoutVariableType(1)], false)
