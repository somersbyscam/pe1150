import api
import ui/components/controlhelpers

proc construct(self: GestureComponent, owner: UIControl) {.impl: "gesturecomponent_construct".} =
  construct(UIComponent(self), owner)
  self.unk8 = false

proc clone(self: GestureComponent, owner: UIControl): UIComponent {.impl: "gesturecomponent_clone".} =
  let copy = newGestureComponent(owner)
  copy.trackpadButtonId = self.trackpadButtonId
  copy

proc receive(self: GestureComponent, tree: VisualTree, inputContext: var ScreenInputContext, animationController: var AnimationController, event: ScreenEvent): ComponentReceiveActionType {.impl: "gesturecomponent_receive".} =
  if event.kind == 3:
    if not self.unk8:
      return ComponentReceiveActionType(0)
    let bag = self.getOwner().getPropertyBag()
    setBagFloat(bag, "#gesture_mouse_delta_x", event.getF32(8))
    setBagFloat(self.getOwner().getPropertyBag(), "#gesture_mouse_delta_y", event.getF32(12))
    return ComponentReceiveActionType(0)
  if event.kind != 1:
    return ComponentReceiveActionType(0)
  self.unk8 = false
  if event.getI16(0) != self.trackpadButtonId:
    return ComponentReceiveActionType(0)
  if event.data[5] == 1:
    self.unk8 = true
    return ComponentReceiveActionType(0)
  setBagInt(self.getOwner().getPropertyBag(), "#gesture_mouse_delta_x", 0)
  setBagInt(self.getOwner().getPropertyBag(), "#gesture_mouse_delta_y", 0)
  ComponentReceiveActionType(0)

proc setTrackpadButtonId(self: GestureComponent, buttonId: int16) {.impl: "gesturecomponent_setTrackpadButtonId".} = self.trackpadButtonId = buttonId

proc destruct(self: GestureComponent) {.impl: "gesturecomponent_destruct".} = discard
