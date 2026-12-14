import gamemath
import api
import ui/components/controlhelpers
import ui/core/uicoretypes

proc construct(self: InputComponent, owner: UIControl) {.impl: "inputcomponent_construct".} =
  construct(UIComponent(self), owner)
  self.pressStats = initHashMap[int16, InputComponentPressStats]()

proc destruct(self: InputComponent) {.impl: "inputcomponent_destruct".} = discard

proc clone(self: InputComponent, owner: UIControl): UIComponent {.impl: "inputcomponent_clone".} =
  let copy = newInputComponent(owner)
  copy.buttonMappings = self.buttonMappings
  copy.hoverMappings = self.hoverMappings
  copy.remappingScope = self.remappingScope
  copy.alwaysHandlePointer = self.alwaysHandlePointer
  copy.hasRemappingMapping = self.hasRemappingMapping
  copy.alwaysListensToInput = self.alwaysListensToInput
  copy.modal = self.modal
  copy.inlineModal = self.inlineModal
  copy.pressStats = self.pressStats
  copy

proc addButtonMapping(self: InputComponent, fromButtonId: int16, toButtonId: int16, mappingType: ButtonMappingType, scope: ScreenEventScope, a4: bool, a5: bool, a6: bool, a7: bool) {.impl: "inputcomponent_addButtonMapping".} =
  self.buttonMappings.add InputComponentScreenButtonMapping(fromButton: fromButtonId, toButton: toButtonId,
    mappingType: mappingType, scope: uint8(int32(scope)), lastState: 0, flagA: a4, flagB: a5, flagC: a6, contentPanel: a7)

proc addHoverButtonMapping(self: InputComponent, buttonId: int16, scope: ScreenEventScope) {.impl: "inputcomponent_addHoverButtonMapping".} =
  self.hoverMappings.add InputComponentScreenHoverButtonMapping(buttonId: buttonId, scope: uint8(int32(scope)))

proc addRemappingMapping(self: InputComponent, scope: ScreenEventScope) {.impl: "inputcomponent_addRemappingMapping".} =
  self.hasRemappingMapping = true
  self.remappingScope = scope

proc handleButtonEvent(self: InputComponent, tree: VisualTree, animationController: var AnimationController, inputContext: var ScreenInputContext, buttonId: int16, state: ButtonState, position: GlmVec2, inputMode: InputMode): bool {.impl: "inputcomponent_handleButtonEvent".} =
  var handled = self.hasRemappingMapping
  if self.hasRemappingMapping:
    let remap = InputComponentScreenButtonMapping(fromButton: buttonId, toButton: buttonId, mappingType: ButtonMappingType(2),
      scope: uint8(int32(self.remappingScope)), lastState: 2)
    discard self.sendScreenEvent(inputContext, remap, state, position, tree, animationController)
  let doubleClick = self.detectDoubleClick(buttonId, state, position)
  for index in 0 ..< self.buttonMappings.len:
    let mapping = self.buttonMappings[index]
    if mapping.fromButton != buttonId:
      continue
    let kind = int32(mapping.mappingType)
    var accepted = false
    if not doubleClick:
      if kind == 1:
        continue
      if kind == 3:
        accepted = self.getOwner().getHover()
      elif kind == 2:
        accepted = self.shouldHandlePressedMapping(mapping, 0, state, position, inputMode)
      else:
        accepted = true
    else:
      if kind != 1:
        continue
      accepted = self.shouldHandlePressedMapping(mapping, 0, state, position, inputMode)
    if not accepted:
      self.buttonMappings[index].lastState = 2
      handled = false
      continue
    if int32(state) == 1 and mapping.flagA:
      inputContext.requestButtonUpRightOfFirstRefusal(buttonId, self.getOwner())
    handled = self.sendScreenEvent(inputContext, mapping, state, position, tree, animationController)
    self.buttonMappings[index].lastState = uint8(int32(state))
    return handled
  handled

proc sendScreenEvent(self: InputComponent, inputContext: var ScreenInputContext, mapping: InputComponentScreenButtonMapping, state: ButtonState, position: GlmVec2, tree: VisualTree, animationController: var AnimationController): bool {.impl: "inputcomponent_sendScreenEvent".} =
  var ev = newEvent(1)
  setEventPayload(ev, ButtonScreenEventData(toButton: mapping.toButton, fromButton: mapping.fromButton,
    previousState: mapping.lastState, state: uint8(int32(state)), flagC: mapping.flagC, flagB: mapping.flagB,
    propertyBag: cast[pointer](self.getOwner().getPropertyBag()), position: position))
  ev.setScope(mapping.scope)
  let action = self.getOwner().broadcastEvent(tree, inputContext, animationController, self, ev)
  inputContext.enqueueEvent(ev)
  (int32(action) and 1) == 0

proc detectDoubleClick(self: InputComponent, buttonId: int16, state: ButtonState, position: GlmVec2): bool {.impl: "inputcomponent_detectDoubleClick".} =
  var found = false
  for mapping in self.buttonMappings:
    if mapping.fromButton == buttonId and int32(mapping.mappingType) == 1:
      found = true
      break
  if not found:
    return false
  let stats = addr self.pressStats.mgetOrPut(buttonId, InputComponentPressStats())
  if int32(state) == 1:
    let now = getTimeMs()
    if stats.state == 0:
      stats.state = 1
    else:
      let dx = position.x - stats.position.x
      let dy = position.y - stats.position.y
      if 0xf9'i32 < now -% stats.timeMs or 10.0'f32 <= sqrt(dy * dy + dx * dx):
        stats.state = 1
      else:
        stats.state = 2
    stats.timeMs = now
    stats.position = position
  if stats.state == 2:
    result = true
    if int32(state) == 0:
      stats.timeMs = 0
      stats.state = 0

proc shouldHandleMapping(self: InputComponent, mapping: InputComponentScreenButtonMapping, pressType: InputComponentPressType, buttonId: int16, state: ButtonState, position: GlmVec2, inputMode: InputMode): bool {.impl: "inputcomponent_shouldHandleMapping".} =
  let kind = int32(mapping.mappingType)
  if kind == 1:
    if int32(pressType) != 1:
      return false
  elif kind != 2:
    if kind == 3:
      return self.getOwner().getHover()
    return true
  elif int32(pressType) != 0:
    return false
  self.shouldHandlePressedMapping(mapping, 0, state, position, inputMode)

proc handleInputModeChange(self: InputComponent, tree: VisualTree, animationController: var AnimationController, inputContext: var ScreenInputContext, inputMode: InputMode) {.impl: "inputcomponent_handleInputModeChange".} =
  var ev = newEvent(7)
  setEventPayload(ev, int32(inputMode))
  discard self.getOwner().broadcastEvent(tree, inputContext, animationController, self, ev)

proc handleHoloInputModeChange(self: InputComponent, tree: VisualTree, animationController: var AnimationController, inputContext: var ScreenInputContext, inputMode: HoloUIInputMode) {.impl: "inputcomponent_handleHoloInputModeChange".} =
  var ev = newEvent(8)
  setEventPayload(ev, int32(inputMode))
  discard self.getOwner().broadcastEvent(tree, inputContext, animationController, self, ev)

proc handleScrollDirection(self: InputComponent, tree: VisualTree, animationController: var AnimationController, inputContext: var ScreenInputContext, a3: GlmVec2, a4: GlmVec2, a5: bool): bool {.impl: "inputcomponent_handleScrollDirection".} =
  let owner = self.getOwner()
  let hover = owner.getHover()
  var inside = false
  var changed = true
  if a5 or not owner.getVisible() or self.isLocked():
    changed = hover
  else:
    inside = owner.containsPoint(a3)
    changed = hover != inside
  if changed:
    owner.setHover(inside)
    var ev = newEvent(2)
    setEventPayload(ev, HoverScreenEventData(hover: inside, propertyBag: cast[pointer](owner.getPropertyBag())))
    discard owner.broadcastEvent(tree, inputContext, animationController, self, ev)
    for mapping in self.hoverMappings:
      var hoverEvent = newEvent(1)
      setEventPayload(hoverEvent, ButtonScreenEventData(toButton: mapping.buttonId, state: uint8(inside),
        propertyBag: cast[pointer](owner.getPropertyBag()), position: a3))
      hoverEvent.setScope(mapping.scope)
      inputContext.enqueueEvent(hoverEvent)
  inside or a5

proc handlePointerLocation(self: InputComponent, tree: VisualTree, animationController: var AnimationController, inputContext: var ScreenInputContext, a3: GlmVec2, a4: GlmVec2, a5: bool): bool {.impl: "inputcomponent_handlePointerLocation".} =
  let owner = self.getOwner()
  var inside = false
  var changed = true
  var action = 0'i32
  if a5 or not owner.getVisible() or self.isLocked() or not owner.containsPoint(a3):
    inside = false
    changed = owner.getHover()
  else:
    inside = self.isWithinClipRegion(a3)
    changed = owner.getHover() != inside
  if changed:
    owner.setHover(inside)
    var ev = newEvent(2)
    setEventPayload(ev, HoverScreenEventData(hover: inside, propertyBag: cast[pointer](owner.getPropertyBag())))
    action = int32(owner.broadcastEvent(tree, inputContext, animationController, self, ev))
    for mapping in self.hoverMappings:
      var hoverEvent = newEvent(1)
      setEventPayload(hoverEvent, ButtonScreenEventData(toButton: mapping.buttonId, state: uint8(inside),
        propertyBag: cast[pointer](owner.getPropertyBag()), position: a3))
      hoverEvent.setScope(mapping.scope)
      inputContext.enqueueEvent(hoverEvent)
  if not a5 or self.alwaysHandlePointer:
    var ev = newEvent(3)
    setEventPayload(ev, PointerMoveScreenEventData(position: a3, delta: a4))
    action = int32(owner.broadcastEvent(tree, inputContext, animationController, self, ev))
  (action and 1) == 0 and (inside or a5)

proc isWithinClipRegion(self: InputComponent, point: GlmVec2): bool {.impl: "inputcomponent_isWithinClipRegion".} =
  var parent = self.getOwnerConst().getParentConst()
  result = true
  while parent != nil:
    if parent.getClipsChildren():
      result = parent.containsPoint(point)
      break
    parent = parent.getParentConst()

proc handleFocusLocation(self: InputComponent, tree: VisualTree, animationController: var AnimationController, inputContext: var ScreenInputContext, position: GlmVec2, a4: bool): bool {.impl: "inputcomponent_handleFocusLocation".} =
  let owner = self.getOwner()
  var inside = false
  var changed = true
  if a4 or not owner.getVisible() or self.isLocked() or not owner.containsPoint(position):
    inside = false
    changed = owner.getHover()
  else:
    inside = self.isWithinClipRegion(position)
    changed = owner.getHover() != inside
  if changed:
    owner.setHover(inside)
    var ev = newEvent(2)
    setEventPayload(ev, HoverScreenEventData(hover: inside, propertyBag: cast[pointer](owner.getPropertyBag())))
    discard owner.broadcastEvent(tree, inputContext, animationController, self, ev)
    for mapping in self.hoverMappings:
      var hoverEvent = newEvent(1)
      setEventPayload(hoverEvent, ButtonScreenEventData(toButton: mapping.buttonId, state: uint8(inside),
        propertyBag: cast[pointer](owner.getPropertyBag()), position: position))
      hoverEvent.setScope(mapping.scope)
      inputContext.enqueueEvent(hoverEvent)
  if not a4 or self.alwaysHandlePointer:
    var ev = newEvent(5)
    setEventPayload(ev, GlmVec2(x: position.x, y: position.y))
    discard owner.broadcastEvent(tree, inputContext, animationController, self, ev)
    inputContext.enqueueEvent(ev)
  inside or a4

proc handleControllerDirection(self: InputComponent, tree: VisualTree, animationController: var AnimationController, inputContext: var ScreenInputContext, direction: DirectionId, value: GlmVec2, a5: bool): bool {.impl: "inputcomponent_handleControllerDirection".} =
  result = true
  if not a5:
    if not self.shouldHandleControllerDirection(direction, value):
      return false
    var ev = newEvent(0xe)
    setEventPayload(ev, ControllerDirectionEventData(controller: int32(direction), x: value.x, y: value.y))
    discard self.getOwner().broadcastEvent(tree, inputContext, animationController, self, ev)
    inputContext.enqueueEvent(ev)

proc shouldHandleControllerDirection(self: InputComponent, direction: DirectionId, value: GlmVec2): bool {.impl: "inputcomponent_shouldHandleControllerDirection".} =
  if self.isLocked():
    return false
  let owner = self.getOwner()
  if not owner.getHover():
    return false
  let slider = owner.getComponent(SliderComponent)
  if slider == nil:
    return false
  let axis = int32(slider.getSliderDirection())
  let ax = abs(value.x)
  let ay = abs(value.y)
  let epsilon = 1.1920929e-07'f32
  var inRange = false
  if axis == 1:
    inRange = epsilon < ay and ax < ay
  elif axis == 0:
    inRange = epsilon < ax and ay < ax
  (not (ax > epsilon) and zfEq(ax, ay)) or inRange

proc getModal(self: InputComponent): bool {.impl: "inputcomponent_getModal".} = self.modal

proc setModal(self: InputComponent, modal: bool) {.impl: "inputcomponent_setModal".} =
  if modal != self.modal:
    self.modal = modal
    self.getOwner().getScreenAction().updateControlCollectionFromRoot()

proc getInlineModal(self: InputComponent): bool {.impl: "inputcomponent_getInlineModal".} = self.inlineModal

proc setInlineModal(self: InputComponent, modal: bool) {.impl: "inputcomponent_setInlineModal".} = self.inlineModal = modal

proc getAlwaysHandlePointer(self: InputComponent): bool {.impl: "inputcomponent_getAlwaysHandlePointer".} = self.alwaysHandlePointer

proc setAlwaysHandlePointer(self: InputComponent, value: bool) {.impl: "inputcomponent_setAlwaysHandlePointer".} = self.alwaysHandlePointer = value

proc getAlwaysListensToInput(self: InputComponent): bool {.impl: "inputcomponent_getAlwaysListensToInput".} = self.alwaysListensToInput

proc setAlwaysListensToInput(self: InputComponent, value: bool) {.impl: "inputcomponent_setAlwaysListensToInput".} = self.alwaysListensToInput = value

proc getContentPanelHover(self: InputComponent, point: GlmVec2): bool {.impl: "inputcomponent_getContentPanelHover".} =
  let parent = self.getOwner().getParent()
  if parent == nil:
    return false
  let scroll = parent.getComponent(ScrollViewComponent)
  if scroll != nil and not scroll.isPointInViewPort(point):
    return false
  let owner = self.getOwner()
  if not owner.getVisible():
    return true
  not owner.containsPoint(point)

proc shouldDetectDoubleClickFor(self: InputComponent, buttonId: int16): bool {.impl: "inputcomponent_shouldDetectDoubleClickFor".} =
  for mapping in self.buttonMappings:
    if mapping.fromButton == buttonId and int32(mapping.mappingType) == 1:
      return true
  false

proc shouldHandlePressedMapping(self: InputComponent, mapping: InputComponentScreenButtonMapping, buttonId: int16, state: ButtonState, position: GlmVec2, inputMode: InputMode): bool {.impl: "inputcomponent_shouldHandlePressedMapping".} =
  var inside = false
  if not mapping.contentPanel:
    if not self.getOwner().getHover():
      if not self.alwaysListensToInput:
        inside = false
      else:
        inside = self.getOwner().containsPoint(position)
        if not (int32(inputMode) == 3 or int32(inputMode) == 4) and inside:
          inside = self.isWithinClipRegion(position)
    else:
      if int32(inputMode) == 3 or int32(inputMode) == 4:
        return true
      inside = self.isWithinClipRegion(position)
  else:
    inside = self.getContentPanelHover(position)
    if not (int32(inputMode) == 3 or int32(inputMode) == 4) and inside:
      inside = self.isWithinClipRegion(position)
  if inside:
    return true
  if int32(state) == 0 and mapping.flagA:
    return mapping.lastState == 1
  false

proc isWithinInputScope(self: InputComponent, mapping: InputComponentScreenButtonMapping, position: GlmVec2, a2: bool): bool {.impl: "inputcomponent_isWithinInputScope".} =
  var inside = false
  if not mapping.contentPanel:
    if self.getOwner().getHover():
      if a2:
        return true
      return self.isWithinClipRegion(position)
    if not self.alwaysListensToInput:
      return false
    inside = self.getOwner().containsPoint(position)
  else:
    inside = self.getContentPanelHover(position)
  if a2:
    return inside
  if not inside:
    return false
  self.isWithinClipRegion(position)

proc onVisibilityChanged(self: InputComponent, visible: bool) {.impl: "inputcomponent_onVisibilityChanged".} =
  if self.modal:
    self.getOwner().getScreenAction().updateControlCollectionFromRoot()
