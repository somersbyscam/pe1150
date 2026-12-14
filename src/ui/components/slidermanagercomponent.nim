import api
import ui/core/uicoretypes

proc construct(self: SliderManagerComponent, owner: UIControl) {.impl: "slidermanagercomponent_construct".} =
  construct(UIComponent(self), owner)
  self.behavior = SliderManagerBehavior(0)
  self.groupNames = @[]

proc destruct(self: SliderManagerComponent) {.impl: "slidermanagercomponent_destruct".} = discard

proc clone(self: SliderManagerComponent, owner: UIControl): UIComponent {.impl: "slidermanagercomponent_clone".} =
  let copy = newSliderManagerComponent(owner)
  copy.behavior = self.behavior
  copy.groupNames = self.groupNames
  copy

proc setGroupNames(self: SliderManagerComponent, names: seq[int16]) {.impl: "slidermanagercomponent_setGroupNames".} = self.groupNames = names

proc setBehavior(self: SliderManagerComponent, behavior: SliderManagerBehavior) {.impl: "slidermanagercomponent_setBehavior".} = self.behavior = behavior

proc receive(self: SliderManagerComponent, tree: VisualTree, inputContext: var ScreenInputContext, animationController: var AnimationController, event: ScreenEvent): ComponentReceiveActionType {.impl: "slidermanagercomponent_receive".} =
  if event.kind == 1 and event.data[5] == 0 and event.data[4] == 1 and int32(self.behavior) == 0:
    self.gatherSliderGroupState(tree)
  ComponentReceiveActionType(0)

proc gatherSliderGroupState(self: SliderManagerComponent, tree: VisualTree) {.impl: "slidermanagercomponent_gatherSliderGroupState".} =
  for groupName in self.groupNames:
    let wanted = groupName
    let controls = tree.getControls(proc (control: UIControl): bool {.closure, raises: [].} =

      let slider = control.getComponent(SliderComponent)
      slider != nil and slider.sliderNameId == wanted)
    if controls.len == 0:
      continue
    var last = 0'i32
    for control in controls:
      let slider = control.getComponent(SliderComponent)
      var index = 0'i32
      if slider.sliderCollectionName.len != 0:
        index = slider.getOwnerConst().findCollectionIndex(slider.sliderCollectionName)
      if last < index:
        last = index
    var values = newSeq[int32](last + 1)
    for control in controls:
      let slider = control.getComponent(SliderComponent)
      var index = 0'i32
      if slider.sliderCollectionName.len != 0:
        index = slider.getOwnerConst().findCollectionIndex(slider.sliderCollectionName)
      let value = if not slider.stepped: slider.percentage else: float32(slider.currentStep)
      if index >= 0 and index < int32(values.len):
        values[index] = ftoi(value)
    self.getOwner().getPropertyBag().set($int32(wanted), values)
