import api
import ui/core/uicoretypes

proc construct(self: StackPanelComponent, owner: UIControl) {.impl: "stackpanelcomponent_construct".} =
  construct(UIComponent(self), owner)
  self.orientation = UiOrientationType(1)

proc destruct(self: StackPanelComponent) {.impl: "stackpanelcomponent_destruct".} = discard

proc clone(self: StackPanelComponent, owner: UIControl): UIComponent {.impl: "stackpanelcomponent_clone".} =
  let copy = newStackPanelComponent(owner)
  copy.orientation = self.orientation
  copy

proc getOrientation(self: StackPanelComponent): UiOrientationType {.impl: "stackpanelcomponent_getOrientation".} = self.orientation

proc setOrientation(self: StackPanelComponent, orientation: UiOrientationType) {.impl: "stackpanelcomponent_setOrientation".} = self.orientation = orientation

proc onNotifyChildRemoved(self: StackPanelComponent) {.impl: "stackpanelcomponent_onNotifyChildRemoved".} =
  let layout = self.getOwner().getComponent(LayoutComponent)
  if layout == nil:
    return
  let orientation = int32(self.orientation)
  if orientation == 0 or orientation == 1:
    for child in self.getOwner().getChildren():
      let childLayout = child.getComponent(LayoutComponent)
      if childLayout != nil:
        childLayout.reinitialize(@[LayoutVariableType(orientation)])
  if orientation == 0:
    layout.layout(@[LayoutVariableType(2)], true)
  elif orientation == 1:
    layout.layout(@[LayoutVariableType(3)], true)
  if self.getOwner().getChildren().len != 0:
    let first = self.getOwner().getChildren()[0].getComponent(LayoutComponent)
    if orientation == 0 or orientation == 1:
      first.layout(@[LayoutVariableType(orientation)], true)
