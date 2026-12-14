import api
import ui/components/controlhelpers
import ui/core/uicoretypes

proc clampUnit(v: float32): float32 =
  if 1.0'f32 < v: 1.0'f32 else: maxss(0.0'f32, v)

proc clampUnitFirst(v: float32): float32 =
  if 1.0'f32 < v: 1.0'f32 else: maxss(v, 0.0'f32)

proc clampStep(v: int32, count: int32): int32 =
  if -1 < v:
    result = v
  if count <= v:
    result = count - 1

proc sliderDirectionOf(x: float32, y: float32): uint8 =
  const epsilon = cast[float32](0x34000000'u32)
  let ax = abs(x)
  let ay = abs(y)
  if not (ax > epsilon) or not (ax > ay):
    if ax < ay and epsilon < ay:
      result = uint8(not (y > 0.0'f32)) + 1
  else:
    result = uint8(0.0'f32 < x) + 3

proc construct(self: SliderComponent, owner: UIControl) {.impl: "slidercomponent_construct".} =
  construct(UIComponent(self), owner)
  self.sliderDirection = UiOrientationType(2)
  self.numberSteps = 1
  self.sliderNameId = -1
  self.sliderCollectionName = ""

proc destruct(self: SliderComponent) {.impl: "slidercomponent_destruct".} = discard

proc clone(self: SliderComponent, owner: UIControl): UIComponent {.impl: "slidercomponent_clone".} =
  let copy = newSliderComponent(owner)
  copy.sliderBoxTrackButton = self.sliderBoxTrackButton
  copy.sliderDirection = self.sliderDirection
  copy.numberSteps = self.numberSteps
  copy.sliderSpeed = self.sliderSpeed
  copy.sliderTimeout = self.sliderTimeout
  copy.stepped = self.stepped
  copy.sliderNameId = self.sliderNameId
  copy.sliderCollectionName = self.sliderCollectionName
  copy

proc getSliderBoxControl(self: SliderComponent): WeakRef[UIControl] {.impl: "slidercomponent_getSliderBoxControl".} = self.sliderBoxControl

proc setSliderBoxControl(self: SliderComponent, control: WeakRef[UIControl]) {.impl: "slidercomponent_setSliderBoxControl".} =
  self.sliderBoxControl = control
  if not self.trackActive:
    self.finalizeSliderBox()

proc finalizeSliderBox(self: SliderComponent) {.impl: "slidercomponent_finalizeSliderBox".} =
  let box = self.sliderBoxControl.lock()
  if box == nil:
    return
  let layout = box.getComponent(LayoutComponent)
  if layout == nil:
    return
  let size = self.getOwner().getSize()
  var offset = layout.getOffset()
  var layoutX = false
  var layoutY = false
  if int32(self.sliderDirection) == 1:
    offset.y.setLen(0)
    offset.y.add initUiAxisOffset(UiLayoutAxisType(2), self.percentage, UiLayoutAxisOperation(0))
    offset.y.add initUiAxisOffset(UiLayoutAxisType(0), size.y * 0.5'f32, UiLayoutAxisOperation(1))
    offset.yType = UiLayoutAxisOffsetContainerType(1)
    layoutY = true
    if offset.x.len != 0:
      offset.x.setLen(0)
      layoutX = true
  elif int32(self.sliderDirection) == 0:
    offset.x.setLen(0)
    offset.x.add initUiAxisOffset(UiLayoutAxisType(1), self.percentage, UiLayoutAxisOperation(0))
    offset.x.add initUiAxisOffset(UiLayoutAxisType(0), size.x * 0.5'f32, UiLayoutAxisOperation(1))
    offset.xType = UiLayoutAxisOffsetContainerType(1)
    layoutX = true
    if offset.y.len != 0:
      offset.y.setLen(0)
      layoutY = true
  let delta = layout.getOffsetDelta()
  let movedX = delta.x < 0.0'f32 or delta.x > 0.0'f32
  let movedY = delta.y < 0.0'f32 or delta.y > 0.0'f32
  layout.setOffset(offset)
  if movedX or movedY:
    layout.setOffsetDelta(GlmVec2(x: 0.0'f32, y: 0.0'f32), nil)
  if layoutX:
    let variable = layout.getVariable(LayoutVariableType(0))
    if variable != nil:
      variable[].initialize()
    layout.layout(@[LayoutVariableType(0)], false)
  if layoutY:
    let variable = layout.getVariable(LayoutVariableType(1))
    if variable != nil:
      variable[].initialize()
    layout.layout(@[LayoutVariableType(1)], false)
  if movedX:
    layout.layout(@[LayoutVariableType(4)], false)
  if movedY:
    layout.layout(@[LayoutVariableType(5)], false)

proc receive(self: SliderComponent, tree: VisualTree, inputContext: var ScreenInputContext, animationController: var AnimationController, event: ScreenEvent): ComponentReceiveActionType {.impl: "slidercomponent_receive".} =
  if event.kind == 9 and not self.trackActive:
    self.finalizeSliderBox()
  if self.isLocked():
    return ComponentReceiveActionType(0)
  case event.kind
  of 1:
    return ComponentReceiveActionType(int32(self.handleButtonEvent(tree, inputContext, eventPayload[ButtonScreenEventData](event))))
  of 2:
    self.handleHoverEvent(tree, eventPayload[HoverScreenEventData](event))
    return ComponentReceiveActionType(0)
  of 3:
    if not self.trackActive:
      return ComponentReceiveActionType(0)
    self.updateSliderFromPosition(GlmVec2(x: event.getF32(0), y: event.getF32(4)), false)
    self.sendSliderChangeEvent(inputContext, false)
  of 0xe:
    let x = event.getF32(4)
    let y = event.getF32(8)
    let controller = event.getI32(0)
    let direction = sliderDirectionOf(x, y)
    let now = getTimeS()
    var timedOut = false
    var sameDirection = false
    if self.stepped:
      timedOut = now < float64(self.sliderTimeout) + self.lastInputTime
      sameDirection = self.lastDirection == direction
    self.lastDirection = direction
    if controller != 0 or timedOut or sameDirection:
      return ComponentReceiveActionType(0)
    self.updateSliderFromDirection(UiCardinalDirection(int32(direction)))
    self.lastInputTime = now
    self.sendSliderChangeEvent(inputContext, true)
  else:
    discard
  ComponentReceiveActionType(0)

proc handleButtonEvent(self: SliderComponent, tree: VisualTree, inputContext: var ScreenInputContext, data: ButtonScreenEventData): bool {.impl: "slidercomponent_handleButtonEvent".} =
  let pos = data.position
  let active = self.trackActive
  if data.toButton == self.sliderBoxTrackButton:
    if data.state == data.previousState:
      result = false
    elif data.state == 1 and not active:
      self.trackActive = true
      self.updateSliderFromPosition(pos, false)
      self.sendSliderChangeEvent(inputContext, false)
      result = false
    else:
      result = false
      if data.state == 0 and active:
        self.trackActive = false
        self.updateSliderFromPosition(pos, true)
        self.sendSliderChangeEvent(inputContext, true)
        result = true
  elif data.state == 0:
    result = active
    if result:
      self.updateSliderFromPosition(pos, true)
      self.sendSliderChangeEvent(inputContext, true)
    self.trackActive = false
  else:
    result = false

proc handlePointerMoveEvent(self: SliderComponent, tree: VisualTree, inputContext: var ScreenInputContext, data: PointerMoveScreenEventData) {.impl: "slidercomponent_handlePointerMoveEvent".} =
  if self.trackActive:
    self.updateSliderFromPosition(data.position, false)
    self.sendSliderChangeEvent(inputContext, false)

proc handleControllerDirectionEvent(self: SliderComponent, tree: VisualTree, inputContext: var ScreenInputContext, data: ControllerDirectionEventData) {.impl: "slidercomponent_handleControllerDirectionEvent".} =
  let direction = sliderDirectionOf(data.x, data.y)
  let now = getTimeS()
  var timedOut = false
  var sameDirection = false
  if self.stepped:
    timedOut = now < float64(self.sliderTimeout) + self.lastInputTime
    sameDirection = self.lastDirection == direction
  self.lastDirection = direction
  if data.controller == 0 and not timedOut and not sameDirection:
    self.updateSliderFromDirection(UiCardinalDirection(int32(direction)))
    self.lastInputTime = now
    self.sendSliderChangeEvent(inputContext, true)

proc handleHoverEvent(self: SliderComponent, tree: VisualTree, data: HoverScreenEventData) {.impl: "slidercomponent_handleHoverEvent".} =
  if self.hover != data.hover:
    self.hover = data.hover
    self.lastInputTime = getTimeS()
    self.lastDirection = 0
    let control = self.sliderBoxControl.lock()
    if control != nil:
      let box = control.getComponent(SliderBoxComponent)
      if box != nil:
        box.setHover(self.hover)
        box.updateControlVisibility()

proc receive(self: SliderComponent, event: ScreenEvent): ComponentReceiveActionType {.impl: "slidercomponent_receiveV2".} =
  if event.kind == 0x12:
    let box = self.sliderBoxControl.lock()
    if box != nil:
      let sliderBox = box.getComponent(SliderBoxComponent)
      if sliderBox != nil:
        sliderBox.updateControlVisibility()
  ComponentReceiveActionType(0)

proc setSliderBoxTrackButton(self: SliderComponent, buttonId: int16) {.impl: "slidercomponent_setSliderBoxTrackButton".} = self.sliderBoxTrackButton = buttonId

proc setSliderDirection(self: SliderComponent, direction: UiOrientationType) {.impl: "slidercomponent_setSliderDirection".} = self.sliderDirection = direction

proc getSliderDirection(self: SliderComponent): UiOrientationType {.impl: "slidercomponent_getSliderDirection".} = self.sliderDirection

proc setNumberSteps(self: SliderComponent, steps: int32) {.impl: "slidercomponent_setNumberSteps".} =
  if self.numberSteps != steps:
    self.numberSteps = steps
    self.stepped = 1 < steps
    var value: float32
    if steps < 2:
      self.currentStep = 1
      value = clampUnit(self.percentage)
      self.percentage = value
    else:
      let step = clampStep(self.currentStep, steps)
      self.currentStep = step
      value = float32(step)
      self.percentage = value / float32(steps - 1)
    self.setSliderValue2(value)
    self.finalizeSliderBox()

proc updateSliderFromDirection(self: SliderComponent, direction: UiCardinalDirection) {.impl: "slidercomponent_updateSliderFromDirection".} =
  var delta = 0'i32
  let orientation = int32(self.sliderDirection)
  let dir = int32(direction)
  if orientation == 1:
    delta = if dir == 1: -1 elif dir == 2: 1 else: 0
  elif orientation == 0:
    delta = if dir == 3: -1 elif dir == 4: 1 else: 0
  var value: float32
  if not self.stepped:
    self.currentStep = 1
    value = clampUnit(float32(delta) * 0.01'f32 * self.sliderSpeed + self.percentage)
    self.percentage = value
  else:
    let step = clampStep(delta + self.currentStep, self.numberSteps)
    self.currentStep = step
    value = float32(step)
    self.percentage = value / float32(self.numberSteps - 1)
  self.setSliderValue2(value)
  self.finalizeSliderBox()

proc getNumberSteps(self: SliderComponent): int32 {.impl: "slidercomponent_getNumberSteps".} = self.numberSteps

proc setSliderSpeed(self: SliderComponent, speed: float32) {.impl: "slidercomponent_setSliderSpeed".} = self.sliderSpeed = speed

proc setSliderTimeout(self: SliderComponent, timeout: float32) {.impl: "slidercomponent_setSliderTimeout".} = self.sliderTimeout = timeout

proc getSliderGroup(self: SliderComponent): int16 {.impl: "slidercomponent_getSliderGroup".} = self.sliderNameId

proc setSliderNameId(self: SliderComponent, nameId: int16) {.impl: "slidercomponent_setSliderNameId".} = self.sliderNameId = nameId

proc setSliderCollectionName(self: SliderComponent, name: string) {.impl: "slidercomponent_setSliderCollectionName".} = self.sliderCollectionName = name

proc findGroupIndex(self: SliderComponent): int32 {.impl: "slidercomponent_findGroupIndex".} =
  if self.sliderCollectionName.len == 0:
    return 0
  self.getOwnerConst().findCollectionIndex(self.sliderCollectionName)

proc setSliderValue(self: SliderComponent, value: float32) {.impl: "slidercomponent_setSliderValue".} =
  if not self.trackActive:
    var shown: float32
    if not self.stepped:
      let first = clampUnitFirst(value)
      self.currentStep = 1
      shown = clampUnit(first)
      self.percentage = shown
    else:
      let count = self.numberSteps
      let step = clampStep(clampStep(ftoi(value), count), count)
      self.currentStep = step
      shown = float32(step)
      self.percentage = shown / float32(count - 1)
    self.setSliderValue2(shown)
    self.finalizeSliderBox()

proc setCurrentStep(self: SliderComponent, step: int32) {.impl: "slidercomponent_setCurrentStep".} =
  let count = self.numberSteps
  var shown: float32
  self.currentStep = clampStep(step, count)
  if not self.stepped:
    self.currentStep = 1
    shown = clampUnit(self.percentage)
    self.percentage = shown
  else:
    let current = clampStep(self.currentStep, count)
    self.currentStep = current
    shown = float32(current)
    self.percentage = shown / float32(count - 1)
  self.setSliderValue2(shown)
  self.finalizeSliderBox()

proc setPercentage(self: SliderComponent, percentage: float32) {.impl: "slidercomponent_setPercentage".} =
  self.percentage = clampUnitFirst(percentage)
  var shown: float32
  if not self.stepped:
    self.currentStep = 1
    shown = clampUnit(self.percentage)
    self.percentage = shown
  else:
    let current = clampStep(self.currentStep, self.numberSteps)
    self.currentStep = current
    shown = float32(current)
    self.percentage = shown / float32(self.numberSteps - 1)
  self.setSliderValue2(shown)
  self.finalizeSliderBox()

proc getSliderValue(self: SliderComponent): float32 {.impl: "slidercomponent_getSliderValue".} =
  if not self.stepped:
    return self.percentage
  float32(self.currentStep)

proc getCurrentStep(self: SliderComponent): int32 {.impl: "slidercomponent_getCurrentStep".} = self.currentStep

proc getPercentage(self: SliderComponent): float32 {.impl: "slidercomponent_getPercentage".} = self.percentage

proc getSliderProgress(self: SliderComponent): float32 {.impl: "slidercomponent_getSliderProgress".} = self.percentage

proc updateSliderFromPosition(self: SliderComponent, position: GlmVec2, finished: bool) {.impl: "slidercomponent_updateSliderFromPosition".} =
  let owner = self.getOwner()
  let box = self.sliderBoxControl.lock()
  if box == nil:
    return
  let pos = owner.getPosition()
  let size = owner.getSize()
  let boxSize = box.getSize()
  var x = 0.0'f32
  var y = 0.0'f32
  if int32(self.sliderDirection) == 1:
    let m = maxss(pos.y, position.y)
    let top = size.y + pos.y
    let clamped = if top < position.y: top else: m
    y = (clamped - boxSize.y * 0.5'f32) + ((boxSize.y - size.y) * 0.5'f32 - pos.y)
    self.percentage = y / size.y + 0.5'f32
  elif int32(self.sliderDirection) == 0:
    let m = maxss(pos.x, position.x)
    let right = size.x + pos.x
    let clamped = if right < position.x: right else: m
    x = (clamped - boxSize.x * 0.5'f32) + ((boxSize.x - size.x) * 0.5'f32 - pos.x)
    self.percentage = x / size.x + 0.5'f32
  var shown: float32
  if not self.stepped:
    self.currentStep = 1
    shown = clampUnit(self.percentage)
    self.percentage = shown
  else:
    let f = self.percentage * float32(self.numberSteps - 1) + 0.5'f32
    var step = ftoi(f)
    if f < float32(step):
      step = step -% 1
    self.currentStep = step
    shown = float32(step)
    self.percentage = shown / float32(self.numberSteps - 1)
  self.setSliderValue2(shown)
  if finished:
    self.finalizeSliderBox()
  else:
    self.moveSliderBox(GlmVec2(x: x, y: y))

proc sendSliderChangeEvent(self: SliderComponent, inputContext: var ScreenInputContext, finished: bool) {.impl: "slidercomponent_sendSliderChangeEvent".} =
  var ev = newEvent(0x10)
  ev.putI16(0, self.sliderNameId)
  var index = 0'i32
  if self.sliderCollectionName.len != 0:
    index = self.getOwnerConst().findCollectionIndex(self.sliderCollectionName)
  ev.putI32(4, index)
  ev.putF32(8, self.getSliderValue())
  ev.putBool(0xc, finished)
  ev.putPtr(0x10, cast[pointer](self.getOwner().getPropertyBag()))
  inputContext.enqueueEvent(ev)

proc setSliderValue2(self: SliderComponent, value: float32) {.impl: "slidercomponent_setSliderValue2".} =
  setBagFloat(self.getOwner().getPropertyBag(), "#slider_value", value)

proc moveSliderBox(self: SliderComponent, position: GlmVec2) {.impl: "slidercomponent_moveSliderBox".} =
  let box = self.sliderBoxControl.lock()
  if box == nil:
    return
  let layoutComponent = box.getComponent(LayoutComponent)
  if layoutComponent == nil:
    return
  var offset = layoutComponent.getOffset()
  let delta = layoutComponent.getOffsetDelta()
  let xSet = offset.x.len != 0
  let ySet = offset.y.len != 0
  offset.x.setLen(0)
  offset.y.setLen(0)
  layoutComponent.setOffset(offset)
  layoutComponent.setOffsetDelta(position, nil)
  if xSet:
    let variable = layoutComponent.getVariable(LayoutVariableType(0))
    if variable != nil:
      variable[].initialize()
    layoutComponent.layout(@[LayoutVariableType(0)], false)
  if ySet:
    let variable = layoutComponent.getVariable(LayoutVariableType(1))
    if variable != nil:
      variable[].initialize()
    layoutComponent.layout(@[LayoutVariableType(1)], false)
  if zfNe(delta.x, position.x):
    layoutComponent.layout(@[LayoutVariableType(4)], false)
  if zfNe(delta.y, position.y):
    layoutComponent.layout(@[LayoutVariableType(5)], false)

proc setTrackActive(self: SliderComponent, active: bool) {.impl: "slidercomponent_setTrackActive".} = self.trackActive = active
