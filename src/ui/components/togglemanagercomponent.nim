import api
import ui/core/uicoretypes

proc togglesNamed(tree: VisualTree, nameId: int16): seq[UIControl] =
  let named = proc (control: UIControl): bool {.closure, raises: [].} =

    let toggle = control.getComponent(ToggleComponent)
    toggle != nil and toggle.getToggleGroup() == nameId
  tree.getControls(named)

proc construct(self: ToggleManagerComponent, owner: UIControl) {.impl: "togglemanagercomponent_construct".} =
  construct(UIComponent(self), owner)
  self.behavior = ToggleManagerBehavior(2)
  self.groupNames = @[]

proc destruct(self: ToggleManagerComponent) {.impl: "togglemanagercomponent_destruct".} = discard

proc clone(self: ToggleManagerComponent, owner: UIControl): UIComponent {.impl: "togglemanagercomponent_clone".} =
  let copy = newToggleManagerComponent(owner)
  copy.behavior = self.behavior
  copy.groupNames = self.groupNames
  copy

proc setGroupNames(self: ToggleManagerComponent, names: var seq[int16]) {.impl: "togglemanagercomponent_setGroupNames".} = self.groupNames = names

proc setBehavior(self: ToggleManagerComponent, behavior: ToggleManagerBehavior) {.impl: "togglemanagercomponent_setBehavior".} = self.behavior = behavior

proc receive(self: ToggleManagerComponent, tree: VisualTree, inputContext: var ScreenInputContext, animationController: var AnimationController, event: ScreenEvent): ComponentReceiveActionType {.impl: "togglemanagercomponent_receive".} =
  if event.kind == 1 and event.data[5] == 0 and event.data[4] == 1:
    case self.behavior
    of ToggleManagerBehavior.Clear: self.updateToggleGroupState(tree, false)
    of ToggleManagerBehavior.Select: self.updateToggleGroupState(tree, true)
    of ToggleManagerBehavior.Gather: self.gatherToggleGroupState(tree)
    of ToggleManagerBehavior.Default: self.defaultToggleGroupState(tree)
  ComponentReceiveActionType(0)

proc updateToggleGroupState(self: ToggleManagerComponent, tree: VisualTree, a1: bool) {.impl: "togglemanagercomponent_updateToggleGroupState".} =
  for nameId in self.groupNames:
    for control in tree.togglesNamed(nameId):
      control.getComponent(ToggleComponent).setChecked(a1)

proc gatherToggleGroupState(self: ToggleManagerComponent, tree: VisualTree) {.impl: "togglemanagercomponent_gatherToggleGroupState".} =
  for nameId in self.groupNames:
    let controls = tree.togglesNamed(nameId)
    if controls.len == 0:
      continue
    var highest = 0'i32
    for control in controls:
      let index = control.getComponent(ToggleComponent).getGroupIndex()
      if highest < index:
        highest = index
    var states = newSeq[bool](highest + 1)
    for control in controls:
      let toggle = control.getComponent(ToggleComponent)
      let index = toggle.getGroupIndex()

      if index >= 0:
        states[index] = toggle.isChecked()
    self.getOwner().getPropertyBag().set($nameId, states)

proc defaultToggleGroupState(self: ToggleManagerComponent, tree: VisualTree) {.impl: "togglemanagercomponent_defaultToggleGroupState".} =
  for nameId in self.groupNames:
    for control in tree.togglesNamed(nameId):
      control.getComponent(ToggleComponent).resetDefaultState()
