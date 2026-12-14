import api
import ui/components/controlhelpers
import ui/core/uicoretypes

proc construct(self: ScrollViewComponent, owner: UIControl) {.impl: "scrollviewcomponent_construct".} =
  construct(UIComponent(self), owner)
  self.touchButtonState = 0
  self.scrollBoxPressed = ButtonState(0)
  self.scrollbarBoxTrackButton = 0
  self.scrollbarTouchButton = 0
  self.scrollbarActiveEventId = 0
  self.scrollbarReleasedEventId = 0
  self.unk3c = 5.0'f32
  self.scrollSpeed = 5.0'f32
  self.gestureControlMode = false
  self.touchMode = false
  self.dynamics = ScrollbarDynamics()
  self.dynamics.maxDisplacementPastMinMax = 25.0'f32
  self.dynamics.targetPointMoved = 1.0'f32
  self.unk8c = false
  self.unk90 = 0
  self.jumpToBottomOnUpdate = false
  self.unk98 = 0
  setBagBool(owner.getPropertyBag(), "#scrollbar_hit_bottom", false)

proc destruct(self: ScrollViewComponent) {.impl: "scrollviewcomponent_destruct".} = discard

proc clone(self: ScrollViewComponent, owner: UIControl): UIComponent {.impl: "scrollviewcomponent_clone".} =
  let copy = newScrollViewComponent(owner)
  copy.scrollbarBoxTrackButton = self.scrollbarBoxTrackButton
  copy.scrollbarTouchButton = self.scrollbarTouchButton
  copy.scrollbarActiveEventId = self.scrollbarActiveEventId
  copy.scrollbarReleasedEventId = self.scrollbarReleasedEventId
  copy.unk3c = self.unk3c
  copy.scrollSpeed = self.scrollSpeed
  copy

proc receive(self: ScrollViewComponent, tree: VisualTree, inputContext: var ScreenInputContext, animationController: var AnimationController, event: ScreenEvent): ComponentReceiveActionType {.impl: "scrollviewcomponent_receive".} =
  let self {.cursor.} = self
  var action = ComponentReceiveActionType(0)
  var current = event
  case event.kind
  of 1:
    let id = event.getI16(0)
    if id == self.scrollbarBoxTrackButton:
      discard self.handleTrackScrollButton(tree, inputContext, animationController, current, action)
    elif id == self.scrollbarTouchButton:
      action = ComponentReceiveActionType(1)
      let state = event.data[5]
      if state == 0 or state == 2:
        self.unk8c = false
        self.dynamics.setTargetPointActive(false)
        if self.unk3c < self.dynamics.targetPointMovedDistance():
          action = ComponentReceiveActionType(0)
      elif state == 1:
        self.makeScrollBarVisible()
        self.dynamics.setTargetPointActive(true)
        self.touchButtonState = 1
        return ComponentReceiveActionType(1)
      self.touchButtonState = state
  of 3:
    discard self.handlePointerMove(tree, inputContext, animationController, current, action)
  of 9:
    self.updateScrollBoxSize()
    removeComponentAnimationCallback(animationController, self.getOwner())
    addComponentAnimationCallback(animationController, self.getOwner(),
      proc (step: MceTimeStep): int32 {.closure, raises: [].} = int32(self.animationScrollingTick(step)), 1)
  of 10:
    discard self.handleScrollDirection(tree, inputContext, animationController, current, action)
  of 0xb:
    discard self.handleScrollRequest(tree, inputContext, animationController, current, action)
  else:
    discard
  action

proc handleTrackScrollButton(self: ScrollViewComponent, tree: VisualTree, inputContext: var ScreenInputContext, animationController: var AnimationController, event: var ScreenEvent, action: var ComponentReceiveActionType): bool {.impl: "scrollviewcomponent_handleTrackScrollButton".} =
  let box = self.scrollBox.lock()
  let track = self.scrollTrack.lock()
  let content = self.scrollContent.lock()
  let viewPort = self.scrollViewPort.lock()
  if box == nil or track == nil:
    action = ComponentReceiveActionType(0)
    return true
  let layout = box.getComponent(LayoutComponent)
  if layout == nil:
    action = ComponentReceiveActionType(0)
    return true
  let trackPos = track.getPosition()

  let pressPos = eventPayload[ButtonScreenEventData](event).position
  let dx = pressPos.x - trackPos.x
  let dy = pressPos.y - trackPos.y
  var size = track.getSize().x
  var rel = dx
  if int32(layout.getDraggable()) == 2:
    size = track.getSize().y
    rel = dy
  var ratio = 1.0'f32
  if size > 0.5'f32:
    ratio = rel / size
  let contentSize = content.getSize()
  let viewSize = viewPort.getSize()
  var target: GlmVec2
  if int32(layout.getDraggable()) == 1:
    target.x = viewSize.x * -0.5'f32 + contentSize.x * ratio
  else:
    target.y = viewSize.y * -0.5'f32 + contentSize.y * ratio
  self.updateScroll(target, true)
  false

proc handleTouchScrollButton(self: ScrollViewComponent, tree: VisualTree, inputContext: var ScreenInputContext, animationController: var AnimationController, event: var ScreenEvent, action: var ComponentReceiveActionType) {.impl: "scrollviewcomponent_handleTouchScrollButton".} =
  action = ComponentReceiveActionType(1)
  let state = event.data[5]
  if state == 0 or state == 2:
    self.unk8c = false
    self.dynamics.setTargetPointActive(false)
    if self.unk3c < self.dynamics.targetPointMovedDistance():
      action = ComponentReceiveActionType(0)
  elif state == 1:
    self.makeScrollBarVisible()
    self.dynamics.setTargetPointActive(true)
  self.touchButtonState = state

proc handlePointerMove(self: ScrollViewComponent, tree: VisualTree, inputContext: var ScreenInputContext, animationController: var AnimationController, event: var ScreenEvent, action: var ComponentReceiveActionType): bool {.impl: "scrollviewcomponent_handlePointerMove".} =
  if self.touchButtonState != 1:
    return false
  let box = self.scrollBox.lock()
  let track = self.scrollTrack.lock()
  let content = self.scrollContent.lock()
  if box == nil or track == nil or content == nil:
    action = ComponentReceiveActionType(0)
    return true
  let layout = box.getComponent(LayoutComponent)
  if layout == nil:
    action = ComponentReceiveActionType(0)
    return true
  if int32(self.scrollBoxPressed) == 1:
    self.updateScrollFromScrollBox(event)
  elif self.gestureControlMode:
    var delta = event.getF32(0xc)
    if int32(layout.getDraggable()) == 1:
      delta = event.getF32(8)
    self.dynamics.adjustTargetPos(-delta)
    action = ComponentReceiveActionType(0)
    return false
  true

func clampBoxRatio(ratio: float32): float32 =
  if 1.0'f32 < ratio: 1.0'f32
  elif ratio > 0.1'f32: ratio
  else: 0.1'f32

func ceilSize(value: float32): float32 =
  let whole = ftoi(value)
  float32(whole +% int32(zfNe(float32(whole), value)))

proc updateScrollBoxSize(self: ScrollViewComponent) {.impl: "scrollviewcomponent_updateScrollBoxSize".} =
  let track = self.scrollTrack.lock()
  let box = self.scrollBox.lock()
  let content = self.scrollContent.lock()
  let viewPort = self.scrollViewPort.lock()
  let panel = self.boxAndTrackPanel.lock()
  if track == nil or box == nil or content == nil or viewPort == nil or panel == nil:
    return
  let contentSize = self.getContentSize()
  let viewSize = viewPort.getSize()
  let layout = box.getComponent(LayoutComponent)
  let draggable = int32(layout.getDraggable())
  var boxSize = box.getSize()
  var ratio = 1.0'f32
  if self.unk98 > 0.0'f32:
    ratio = clampBoxRatio((if draggable == 1: viewSize.x else: viewSize.y) / self.unk98)
  if (draggable == 1 or draggable == 2) and not (ratio < 1.0'f32 or ratio > 1.0'f32):
    panel.setVisible(false, true, true)
    setBagBool(self.getOwner().getPropertyBag(), "#scrollbar_hit_bottom", true)
    return
  panel.setVisible(true, true, true)
  let trackSize = track.getSize()
  let oldBoxSize = boxSize
  ratio = 1.0'f32
  if self.unk98 > 0.0'f32:
    if draggable == 1:
      ratio = clampBoxRatio(viewSize.x / contentSize.x)
    else:
      ratio = clampBoxRatio(viewSize.y / contentSize.y)
  if draggable == 2 and not (0.0'f32 >= contentSize.y):
    boxSize.y = ratio * trackSize.y
    if boxSize.y < oldBoxSize.y or boxSize.y > oldBoxSize.y:
      box.setSize(boxSize)
      layout.setVariableOverrideValue(LayoutVariableType(3), ceilSize(boxSize.y))
      layout.layout(@[LayoutVariableType(3)], false)
  elif draggable == 1 and not (0.0'f32 >= contentSize.x):
    boxSize.x = ratio * trackSize.x
    if boxSize.x < oldBoxSize.x or boxSize.x > oldBoxSize.x:
      box.setSize(boxSize)
      layout.setVariableOverrideValue(LayoutVariableType(2), ceilSize(boxSize.x))
      layout.layout(@[LayoutVariableType(2)], false)

proc animationScrollingTick(self: ScrollViewComponent, timeStep: MceTimeStep): int16 {.impl: "scrollviewcomponent_animationScrollingTick".} =
  self.updateTouchScrollbarVisibility(timeStep)
  int16(self.updateDynamicsAndScrollPosition(timeStep))

proc handleScrollRequest(self: ScrollViewComponent, tree: VisualTree, inputContext: var ScreenInputContext, animationController: var AnimationController, event: var ScreenEvent, action: var ComponentReceiveActionType): bool {.impl: "scrollviewcomponent_handleScrollRequest".} =
  action = ComponentReceiveActionType(0)
  let box = self.scrollBox.lock()
  if box != nil:
    let layout = box.getComponent(LayoutComponent)
    if layout != nil:
      let current = self.dynamics.getCurrentPos()
      var target: GlmVec2
      if int32(layout.getDraggable()) == 1:
        target.x = current + event.getF32(0)
      else:
        target.y = current + event.getF32(4)
      self.updateScroll(target, true)
      return false
  true

proc handleScrollDirection(self: ScrollViewComponent, tree: VisualTree, inputContext: var ScreenInputContext, animationController: var AnimationController, event: var ScreenEvent, action: var ComponentReceiveActionType): bool {.impl: "scrollviewcomponent_handleScrollDirection".} =
  if not ScrollViewComponent.scrollDirectionSpeedReady:
    ScrollViewComponent.scrollDirectionSpeed = -self.scrollSpeed
    ScrollViewComponent.scrollDirectionSpeedReady = true
  let box = self.scrollBox.lock()
  if box != nil and box.getComponent(LayoutComponent) != nil:
    let dx = event.getF32(8)
    let dy = event.getF32(0xc) * ScrollViewComponent.scrollDirectionSpeed
    let current = self.dynamics.getCurrentPos()
    self.updateScroll(GlmVec2(x: dx + current, y: dy + current), true)
    return false
  action = ComponentReceiveActionType(0)
  true

proc updateScroll(self: ScrollViewComponent, delta: GlmVec2, a1: bool) {.impl: "scrollviewcomponent_updateScroll".} =
  let track = self.scrollTrack.lock()
  let box = self.scrollBox.lock()
  let viewPort = self.scrollViewPort.lock()
  let content = self.scrollContent.lock()
  if viewPort == nil or track == nil or box == nil or content == nil:
    return
  let layout = box.getComponent(LayoutComponent)
  if layout == nil or not a1:
    return
  let contentSize = content.getSize()
  let viewSize = viewPort.getSize()
  var pos: float32
  if int32(layout.getDraggable()) == 1:
    let limit = maxss(contentSize.x - viewSize.x, 0.0'f32)
    let wanted = delta.x

    pos = if limit < wanted: limit else: maxss(0.0'f32, wanted)
  else:
    let limit = maxss(contentSize.y - viewSize.y, 0.0'f32)
    let wanted = delta.y

    pos = if limit < wanted: limit else: maxss(0.0'f32, wanted)
    if MceMathUtility.floatEqualsEpsilon(pos, limit, 0.1'f32):
      setBagBool(self.getOwner().getPropertyBag(), "#scrollbar_hit_bottom", true)
  self.dynamics.setPos(pos)
  var step: MceTimeStep
  self.updateTouchScrollbarVisibility(step)
  discard self.updateDynamicsAndScrollPosition(step)

proc makeScrollBarVisible(self: ScrollViewComponent) {.impl: "scrollviewcomponent_makeScrollBarVisible".} =
  self.unk8c = true
  if self.unk90 < 1.0'f32:
    let box = self.scrollBox.lock()
    if self.touchMode and box != nil:
      for child in box.getChildren():
        child.setAlpha(1.0'f32)
      box.setVisible(true, true, true)
  self.unk90 = 1.0'f32

proc updateScrollFromScrollBox(self: ScrollViewComponent, event: var ScreenEvent) {.impl: "scrollviewcomponent_updateScrollFromScrollBox".} =
  if self.touchButtonState != 1:
    return
  let track = self.scrollTrack.lock()
  let box = self.scrollBox.lock()
  let content = self.scrollContent.lock()
  if track == nil or box == nil or content == nil:
    return
  let layout = box.getComponent(LayoutComponent)
  if layout == nil:
    return
  let trackSize = track.getSize()
  let contentSize = content.getSize()
  var delta: float32
  if int32(layout.getDraggable()) == 1:
    delta = (contentSize.x / trackSize.x) * event.getF32(8)
  else:
    delta = (contentSize.y / trackSize.y) * event.getF32(0xc)
  let current = self.dynamics.getCurrentPos()
  var target: GlmVec2
  if int32(layout.getDraggable()) == 1:
    target.x = current + delta
  else:
    target.y = current + delta
  self.updateScroll(target, true)

proc allowsTouchScrolling(self: ScrollViewComponent): bool {.impl: "scrollviewcomponent_allowsTouchScrolling".} = self.gestureControlMode

proc handleScrollDirection(self: ScrollViewComponent, tree: VisualTree, animationController: var AnimationController, inputContext: var ScreenInputContext, a3: GlmVec2, a4: GlmVec2, a5: bool): bool {.impl: "scrollviewcomponent_handleScrollDirectionV2".} =
  let viewPort = self.scrollViewPort.lock()
  let track = self.scrollTrack.lock()
  if a5:
    return true
  if not (viewPort != nil and viewPort.getVisible() and viewPort.containsPoint(a3) and viewPort.getEnabled()):
    if track == nil or not track.getVisible() or not track.containsPoint(a3) or not track.getEnabled():
      return false
  var event = newEvent(10)
  event.putF32(0, a3.x)
  event.putF32(4, a3.y)
  event.putF32(8, a4.x)
  event.putF32(0xc, a4.y)
  discard self.receive(tree, inputContext, animationController, event)
  true

proc isPointInViewPort(self: ScrollViewComponent, point: GlmVec2): bool {.impl: "scrollviewcomponent_isPointInViewPort".} =
  let viewPort = self.scrollViewPort.lock()
  if viewPort == nil:
    return false
  viewPort.containsPoint(point)

proc getScrollViewPort(self: ScrollViewComponent): WeakRef[UIControl] {.impl: "scrollviewcomponent_getScrollViewPort".} = self.scrollViewPort

proc setScrollViewPort(self: ScrollViewComponent, control: WeakRef[UIControl]) {.impl: "scrollviewcomponent_setScrollViewPort".} = self.scrollViewPort = control

proc getScrollContent(self: ScrollViewComponent): WeakRef[UIControl] {.impl: "scrollviewcomponent_getScrollContent".} = self.scrollContent

proc setScrollContent(self: ScrollViewComponent, control: WeakRef[UIControl]) {.impl: "scrollviewcomponent_setScrollContent".} = self.scrollContent = control

proc getScrollTrack(self: ScrollViewComponent): WeakRef[UIControl] {.impl: "scrollviewcomponent_getScrollTrack".} = self.scrollTrack

proc setScrollTrack(self: ScrollViewComponent, control: WeakRef[UIControl]) {.impl: "scrollviewcomponent_setScrollTrack".} = self.scrollTrack = control

proc getScrollBox(self: ScrollViewComponent): WeakRef[UIControl] {.impl: "scrollviewcomponent_getScrollBox".} = self.scrollBox

proc setScrollBox(self: ScrollViewComponent, control: WeakRef[UIControl]) {.impl: "scrollviewcomponent_setScrollBox".} = self.scrollBox = control

proc getBoxAndTrackPanel(self: ScrollViewComponent): WeakRef[UIControl] {.impl: "scrollviewcomponent_getBoxAndTrackPanel".} = self.boxAndTrackPanel

proc setBoxAndTrackPanel(self: ScrollViewComponent, control: WeakRef[UIControl]) {.impl: "scrollviewcomponent_setBoxAndTrackPanel".} = self.boxAndTrackPanel = control

proc setScrollbarBoxTrackButton(self: ScrollViewComponent, buttonId: int16) {.impl: "scrollviewcomponent_setScrollbarBoxTrackButton".} = self.scrollbarBoxTrackButton = buttonId

proc getScrollbarBoxTrackButton(self: ScrollViewComponent): int16 {.impl: "scrollviewcomponent_getScrollbarBoxTrackButton".} = self.scrollbarBoxTrackButton

proc setScrollbarTouchButton(self: ScrollViewComponent, buttonId: int16) {.impl: "scrollviewcomponent_setScrollbarTouchButton".} = self.scrollbarTouchButton = buttonId

proc setScrollbarActiveEventId(self: ScrollViewComponent, eventId: int16) {.impl: "scrollviewcomponent_setScrollbarActiveEventId".} = self.scrollbarActiveEventId = eventId

proc setScrollbarReleasedEventId(self: ScrollViewComponent, eventId: int16) {.impl: "scrollviewcomponent_setScrollbarReleasedEventId".} = self.scrollbarReleasedEventId = eventId

proc getScrollBarBottomEventId(self: ScrollViewComponent): int16 {.impl: "scrollviewcomponent_getScrollBarBottomEventId".} = self.scrollBarBottomEventId

proc setScrollBarBottomEventId(self: ScrollViewComponent, eventId: int16) {.impl: "scrollviewcomponent_setScrollBarBottomEventId".} = self.scrollBarBottomEventId = eventId

proc setTouchMode(self: ScrollViewComponent, touchMode: bool) {.impl: "scrollviewcomponent_setTouchMode".} = self.touchMode = touchMode

proc setScrollSpeed(self: ScrollViewComponent, speed: float32) {.impl: "scrollviewcomponent_setScrollSpeed".} = self.scrollSpeed = speed

proc setScrollBoxPressed(self: ScrollViewComponent, state: ButtonState) {.impl: "scrollviewcomponent_setScrollBoxPressed".} = self.scrollBoxPressed = state

proc updateTouchScrollbarVisibility(self: ScrollViewComponent, timeStep: MceTimeStep) {.impl: "scrollviewcomponent_updateTouchScrollbarVisibility".} =
  if not self.unk8c and not self.dynamics.isMoving() and not (0.0'f32 >= self.unk90):
    let dt = timeStep.dt
    let box = self.scrollBox.lock()
    if self.touchMode and box != nil:
      for child in box.getChildren():
        var alpha = child.getAlpha() - dt
        if not (alpha > 0.0'f32):
          alpha = 0.0'f32
          box.setVisible(false, true, true)
        else:
          child.setAlpha(alpha)
        self.unk90 = alpha

proc updateDynamicsAndScrollPosition(self: ScrollViewComponent, timeStep: MceTimeStep): int32 {.impl: "scrollviewcomponent_updateDynamicsAndScrollPosition".} =
  let track = self.scrollTrack.lock()
  let box = self.scrollBox.lock()
  let content = self.scrollContent.lock()
  let viewPort = self.scrollViewPort.lock()
  if track == nil or box == nil or content == nil or viewPort == nil:
    return 1
  let contentLayout = content.getComponent(LayoutComponent)
  if contentLayout == nil:
    return 1
  let draggable = int32(contentLayout.getDraggable())
  let contentSize = content.getSize()
  let viewSize = viewPort.getSize()
  let diffX = contentSize.x - viewSize.x
  let diffY = contentSize.y - viewSize.y
  var limit = if draggable == 1: diffX else: diffY
  let oldLimit = self.dynamics.getMaxRange()
  if 0.0'f32 > limit:
    limit = 0.0'f32
  self.dynamics.setMinMaxRange(0.0'f32, limit)
  let past = (if draggable == 1: viewSize.x else: viewSize.y) * 0.25'f32
  self.dynamics.setMaxDisplacementPastMinMax(if 0.0'f32 > past: 0.0'f32 else: past)
  if (limit < oldLimit or limit > oldLimit) and self.jumpToBottomOnUpdate:
    self.dynamics.setPos(limit)
  let last = self.dynamics.getLastPos()
  self.dynamics.update(timeStep.dt)
  let current = self.dynamics.getCurrentPos()
  let step = ftoi(8.0'f32 * current)
  if step == ftoi(last * 8.0'f32):
    return 0
  let trackSize = track.getSize()
  let boxSize = box.getSize()
  let boxLayout = box.getComponent(LayoutComponent)
  let pos = float32(step) * 0.125'f32
  if pos >= diffY:
    setBagBool(self.getOwner().getPropertyBag(), "#scrollbar_hit_bottom", true)
  let anchor = int32(contentLayout.getAnchorFrom())
  let anchorRight = anchor < 9 and ((0x124'u32 shr uint32(anchor)) and 1) != 0
  let anchorBottom = anchor == 8 or (anchor or 1) == 7
  if draggable == 1:
    var offset = GlmVec2(x: -pos, y: 0.0'f32)
    if anchorRight and diffX > 0.0'f32:
      offset.x = offset.x + diffX
    if anchorBottom and diffY > 0.0'f32:
      offset.y = diffY + offset.y
    contentLayout.setOffsetDelta(offset, nil)
    contentLayout.layout(@[LayoutVariableType(4)], false)
    let ratio = if diffX > 0.5'f32: pos / diffX else: 1.0'f32
    boxLayout.setOffsetDelta(GlmVec2(x: (trackSize.x - boxSize.x) * ratio, y: 0.0'f32), nil)
    boxLayout.layout(@[LayoutVariableType(4)], false)
  else:
    var offset = GlmVec2(x: 0.0'f32, y: -pos)
    if anchorRight and diffX > 0.0'f32:
      offset.x = diffX + offset.x
    if anchorBottom and diffY > 0.0'f32:
      offset.y = offset.y + diffY
    contentLayout.setOffsetDelta(offset, nil)
    contentLayout.layout(@[LayoutVariableType(5)], false)
    let ratio = if diffY > 0.5'f32: pos / diffY else: 1.0'f32
    boxLayout.setOffsetDelta(GlmVec2(x: 0.0'f32, y: (trackSize.y - boxSize.y) * ratio), nil)
    boxLayout.layout(@[LayoutVariableType(5)], false)
  0

proc setContentOffset(self: ScrollViewComponent, layout: LayoutComponent, a1: GlmVec2, a2: GlmVec2, a3: GlmVec2) {.impl: "scrollviewcomponent_setContentOffset".} =
  var offset = a1
  let anchor = int32(layout.getAnchorFrom())
  if anchor < 9 and ((0x124'u32 shr uint32(anchor)) and 1) != 0 and 0.0'f32 < a2.x - a3.x:
    offset.x = (a2.x - a3.x) + offset.x
  if anchor == 8 or (anchor or 1) == 7:
    if 0.0'f32 < a2.y - a3.y:
      offset.y = (a2.y - a3.y) + offset.y
  layout.setOffsetDelta(offset, nil)

proc getContentSize(self: ScrollViewComponent): GlmVec2 {.impl: "scrollviewcomponent_getContentSize".} =
  let content = self.scrollContent.lock()
  if content != nil:
    result = content.getSize()

proc setGestureControlMode(self: ScrollViewComponent, value: bool) {.impl: "scrollviewcomponent_setGestureControlMode".} = self.gestureControlMode = value

proc setJumpToBottomOnUpdate(self: ScrollViewComponent, value: bool) {.impl: "scrollviewcomponent_setJumpToBottomOnUpdate".} = self.jumpToBottomOnUpdate = value

proc onNotifyChildRemoved(self: ScrollViewComponent) {.impl: "scrollviewcomponent_onNotifyChildRemoved".} = self.onLayoutChange()

proc onLayoutChange(self: ScrollViewComponent) {.impl: "scrollviewcomponent_onLayoutChange".} =
  let panel = self.boxAndTrackPanel.lock()
  let viewPort = self.scrollViewPort.lock()
  let box = self.scrollBox.lock()
  if panel == nil or viewPort == nil or box == nil:
    return
  let draggable = int32(box.getComponent(LayoutComponent).getDraggable())
  let wasVisible = panel.getVisible()
  panel.setVisible(false, false, true)
  let viewLayout = viewPort.getComponent(LayoutComponent)
  if viewLayout != nil:
    viewLayout.layout(@[LayoutVariableType(2), LayoutVariableType(3)], false)
    if draggable == 1:
      self.unk98 = self.getContentSize().x
    else:
      self.unk98 = self.getContentSize().y
  panel.setVisible(wasVisible, false, true)
