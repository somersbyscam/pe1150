import gamemath
import api
import ui/core/uicoretypes

proc focusComponentOf(control: UIControl): FocusComponent =
  control.getComponent(FocusComponent)

proc construct(self: FocusManager) {.impl: "focusmanager_construct".} =
  self.controls = @[]
  self.active = false
  self.focusResetRequested = false
  self.focusPositionCaptured = false
  self.defaultFocusNeeded = false
  self.focusedIndex = 0
  self.focusedControl.reset()
  self.modalRoot.reset()

proc destruct(self: FocusManager) {.impl: "focusmanager_destruct".} =
  self.controls = @[]
  self.focusedControl.reset()
  self.modalRoot.reset()

proc isActive(self: FocusManager): bool {.impl: "focusmanager_isActive".} =
  self.active

proc setActive(self: FocusManager, active: bool) {.impl: "focusmanager_setActive".} =
  self.active = active

proc hasFocusedControl(self: FocusManager): bool {.impl: "focusmanager_hasFocusedControl".} =
  self.focusedControl.lock() != nil

proc getFocusedControl(self: FocusManager): UIControl {.impl: "focusmanager_getFocusedControl".} =
  self.focusedControl.lock()

proc defaultFocus(self: FocusManager) {.impl: "focusmanager_defaultFocus".} =
  if not self.active:
    return
  var precedence = 0'i32
  for control in self.controls:
    let focus = focusComponentOf(control)
    if focus != nil:
      precedence = max(precedence, focus.getDefaultFocusPrecedence())
  if self.controls.len == 0:
    return
  var candidates: seq[UIControl] = @[]
  for control in self.controls:
    let focus = focusComponentOf(control)
    if focus != nil and focus.getDefaultFocusPrecedence() == precedence:
      candidates.add control
  var best: UIControl = nil
  var bestDistance = high(float32)
  for control in candidates:
    let position = control.getPosition()
    let distance = position.y * position.y + position.x
    if not (distance >= bestDistance):
      best = control
      bestDistance = distance
  if best != nil:
    self.setFocusControlInternal(best)

proc setFocusControlInternal(self: FocusManager, control: UIControl) {.impl: "focusmanager_setFocusControlInternal".} =
  self.setFocusControlFromIndex(int32(self.findFocusControlIndex(control)))

proc updateDefaultFocusIfNeeded(self: FocusManager) {.impl: "focusmanager_updateDefaultFocusIfNeeded".} =
  if self.defaultFocusNeeded:
    self.defaultFocusNeeded = false
    self.defaultFocus()

proc moveFocus(self: FocusManager, direction: UiCardinalDirection) {.impl: "focusmanager_moveFocus".} =
  if self.active:
    self.validateFocusControl()
    if self.active:
      self.sweepToNextFocusObject(direction, false, Vec2())

proc validateFocusControl(self: FocusManager) {.impl: "focusmanager_validateFocusControl".} =
  let focused = self.focusedControl.lock()
  var found = false
  for i in 0 ..< self.controls.len:
    if focused == self.controls[i]:
      self.focusedIndex = uint32(i)
      found = true
  if not found and self.controls.len != 0:
    self.defaultFocus()

proc sweepToNextFocusObject(self: FocusManager, direction: UiCardinalDirection, usePosition: bool, position: Vec2) {.impl: "focusmanager_sweepToNextFocusObject".} =
  let focused = self.focusedControl.lock()
  if (usePosition or self.active) and focused != nil:
    var sweep = SweepDescription(unk8: 0.5'f32)
    let size = focused.getSize()
    let halfWidth = size.x * 0.5'f32
    let halfHeight = 0.5'f32 * size.y
    if not usePosition:
      let corner = focused.getPosition()
      sweep.position = Vec2(x: corner.x + halfWidth, y: corner.y + halfHeight)
      sweep.control = focused
    else:
      sweep.position = position
      sweep.control = nil
    sweep.direction = direction
    sweep.wrapRight = 0'f32
    sweep.wrapLeft = self.size.x
    sweep.wrapDown = 0'f32
    sweep.wrapUp = self.size.y
    sweep.minXEdge = sweep.position.x - halfWidth
    sweep.maxXEdge = sweep.position.x + halfWidth
    sweep.minYEdge = sweep.position.y - halfHeight
    sweep.maxYEdge = sweep.position.y + halfHeight
    sweep.wrapped = true
    sweep.clipCheck = true
    var parent = focused.getParent()
    var found = self.sweepForControlFocusOverride(sweep, self.controls, false)
    if found != nil:
      discard self.setFocusControl(found)
      return
    var inScrollContent = false
    while true:
      if parent == nil:
        inScrollContent = false
        found = nil
        break
      found = nil
      let scroll = parent.getComponent(ScrollViewComponent)
      if scroll != nil:
        let content = scroll.getScrollContent().lock()
        if content != nil:
          let tree = newVisualTree()
          tree.initRootControl(content)
          let visible = tree.getVisibleControls(proc (control: UIControl): bool {.closure, raises: [].} =
            let focus = control.getComponent(FocusComponent)
            focus != nil and focus.getFocusEnabled())
          sweep.wrapped = false
          sweep.clipCheck = false
          let contentSize = content.getSize()
          let contentCorner = content.getPosition()
          sweep.wrapRight = contentCorner.x
          sweep.wrapLeft = contentCorner.x + contentSize.x
          sweep.wrapDown = contentCorner.y
          sweep.wrapUp = contentCorner.y + contentSize.y
          if int32(sweep.direction) == 0:
            found = self.getControlAtFocusPoint(sweep, visible)
          else:
            found = self.sweepForControlDirectional(sweep, visible, false)
          destruct(tree)
      parent = parent.getParentConst()
      inScrollContent = true
      if found != nil:
        break
    let grid = focused.getAncestorWhere(proc (control: UIControl): bool {.closure, raises: [].} =
      control.getComponent(GridComponent) != nil)
    if grid != nil:
      sweep.wrapped = false
    if not inScrollContent:
      sweep.control = focused
      sweep.wrapRight = 0'f32
      sweep.wrapLeft = self.size.x
      sweep.wrapDown = 0'f32
      sweep.wrapUp = self.size.y
      sweep.clipCheck = true
      if int32(sweep.direction) == 0:
        found = self.getControlAtFocusPoint(sweep, self.controls)
      else:
        found = self.sweepForControlDirectional(sweep, self.controls, false)
    if found != nil:
      let count = uint32(self.controls.len)
      var index = self.focusedIndex
      var search = count != 0
      if cast[int32](index) < cast[int32](count):
        search = count != 0 and self.controls[index] != found
      if search:
        var i = 0'u32
        while i < count:
          if self.controls[i] == found:
            index = i
            break
          inc i
      self.setFocusControlFromIndex(cast[int32](index))
    return
  if self.active:
    self.setFocusControlFromIndex(cast[int32](self.focusedIndex))

proc addControl(self: FocusManager, control: UIControl) {.impl: "focusmanager_addControl".} =
  var focus = focusComponentOf(control)
  if focus == nil or control.hasControlCollectionFlag(0x200) or not focus.getFocusEnabled():
    return
  self.controls.add control
  control.addControlCollectionFlag(0x200)
  self.initializeFocusControl(control)
  for component in control.components:
    if component of GridComponent:
      let item = GridComponent(component).getGridItemTemplate()
      if item != nil:
        self.initializeFocusControl(item)
      break
  for component in control.components:
    if component of FactoryComponent:
      let item = FactoryComponent(component).getControlTemplate()
      if item != nil:
        self.initializeFocusControl(item)
      break

proc initializeFocusControl(self: FocusManager, control: UIControl) {.impl: "focusmanager_initializeFocusControl".} =
  let focus = focusComponentOf(control)
  if focus != nil:
    focus.initialize(self)

proc addControlSorted(self: FocusManager, control: UIControl) {.impl: "focusmanager_addControlSorted".} =
  let focus = focusComponentOf(control)
  if focus == nil or control.hasControlCollectionFlag(0x200) or not focus.getFocusEnabled():
    return
  var index = self.controls.len
  for i in 0 ..< self.controls.len:
    let other = self.controls[i]
    if feq(other.getPosition().y, control.getPosition().y):
      if control.getPosition().x < other.getPosition().x:
        index = i
        break
    elif control.getPosition().y < other.getPosition().y:
      index = i
      break
  self.controls.insert(control, index)
  control.addControlCollectionFlag(0x200)

proc removeControl(self: FocusManager, control: UIControl, removed: var SortedMap[ptr seq[UIControl], seq[UIControl]]) {.impl: "focusmanager_removeControl".} =
  if not control.hasControlCollectionFlag(0x200):
    return
  removed.mgetOrPut(addr self.controls, @[]).add control
  control.removeControlCollectionFlag(0x200)
  if self.focusedControl.lock() == control and self.controls.len != 0:
    self.focusedControl.reset()
    self.focusedIndex = 0
    self.defaultFocusNeeded = true

proc setSize(self: FocusManager, size: Vec2) {.impl: "focusmanager_setSize".} =
  self.size = size

proc setFocusPosition(self: FocusManager, position: Vec2) {.impl: "focusmanager_setFocusPosition".} =
  self.validateFocusControl()
  self.sweepToNextFocusObject(UiCardinalDirection(0), true, position)
  self.focusResetRequested = true

proc doesPositionIntersectFocusedControl(self: FocusManager, position: Vec2): bool {.impl: "focusmanager_doesPositionIntersectFocusedControl".} =
  let focused = self.focusedControl.lock()
  if focused == nil:
    return false
  let point = Vec2(x: position.x + -1'f32, y: -1'f32 + position.y)
  let corner = focused.getPosition()
  let size = focused.size
  self.intersectAABB(Vec2(x: corner.x, y: corner.y), Vec2(x: size.x, y: size.y), point, Vec2(x: 3'f32, y: 3'f32))

proc intersectAABB(self: FocusManager, minA: Vec2, maxA: Vec2, minB: Vec2, maxB: Vec2): bool {.impl: "focusmanager_intersectAABB".} =
  let ax = ftoi(round(minA.x))
  let ay = ftoi(round(minA.y))
  let aw = ftoi(round(maxA.x))
  let ah = ftoi(round(maxA.y))
  let bx = ftoi(round(minB.x))
  let by = ftoi(round(minB.y))
  let right = ftoi(round(maxB.x)) +% bx
  let bottom = ftoi(round(maxB.y)) +% by
  if ax >= right or bottom < ay or aw +% ax < bx or ay == bottom:
    return false
  by < ah +% ay and aw +% ax != bx

proc requestFocusReset(self: FocusManager, reset: bool) {.impl: "focusmanager_requestFocusReset".} =
  self.focusResetRequested = reset

proc hasRequestedFocusReset(self: FocusManager): bool {.impl: "focusmanager_hasRequestedFocusReset".} =
  self.focusResetRequested

proc setFocusPositionCaptured(self: FocusManager, captured: bool) {.impl: "focusmanager_setFocusPositionCaptured".} =
  self.focusPositionCaptured = captured

proc focusPositionCaptured(self: FocusManager): bool {.impl: "focusmanager_focusPositionCaptured".} =
  self.focusPositionCaptured

proc setFocusControl(self: FocusManager, control: UIControl): bool {.impl: "focusmanager_setFocusControl".} =
  self.setFocusControlInternal(control)
  self.focusedControl.lock() == control

proc getCurrentModalRoot(self: FocusManager): UIControl {.impl: "focusmanager_getCurrentModalRoot".} =
  self.modalRoot.lock()

proc setModalRoot(self: FocusManager, root: var UIControl) {.impl: "focusmanager_setModalRoot".} =
  self.modalRoot = weak(root)

proc sweepForControlFocusOverride(self: FocusManager, sweep: SweepDescription, controls: seq[UIControl], a2: bool): UIControl {.impl: "focusmanager_sweepForControlFocusOverride".} =
  let focused = self.focusedControl.lock()
  if focused == nil:
    return nil
  let focus = focused.getComponent(FocusComponent)
  if focus == nil:
    return nil
  if not focus.hasFocusChangeOverride(sweep.direction):
    return nil
  for control in controls:
    if control != sweep.control and control.getEnabled() and control.areAllAncestorsEnabled() and control.getVisible():
      let sameSection = GlobalScope.haveSameScrollSection(self.focusedControl, weak(control))
      if a2 and sameSection:
        continue
      let other = control.getComponent(FocusComponent)
      if focus.checkFocusChangeOverride(sweep.direction, other.getFocusIdentifier()):
        return control
  nil

proc sweepForControl(self: FocusManager, sweep: SweepDescription, controls: seq[UIControl], a2: bool): UIControl {.impl: "focusmanager_sweepForControl".} =
  if int32(sweep.direction) == 0:
    return self.getControlAtFocusPoint(sweep, controls)
  self.sweepForControlDirectional(sweep, controls, a2)

proc setFocusControlFromIndex(self: FocusManager, index: int32) {.impl: "focusmanager_setFocusControlFromIndex".} =
  if self.controls.len == 0:
    self.focusedControl.reset()
    self.focusedIndex = 0
  elif index < 0 or index >= int32(self.controls.len):
    self.defaultFocus()
  else:
    self.focusedIndex = uint32(index)
    self.focusedControl = weak(self.controls[index])

proc getControlAtFocusPoint(self: FocusManager, sweep: SweepDescription, controls: seq[UIControl]): UIControl {.impl: "focusmanager_getControlAtFocusPoint".} =
  let point = Vec2(x: sweep.position.x + -1'f32, y: -1'f32 + sweep.position.y)
  let extent = Vec2(x: 3'f32, y: 3'f32)
  for control in controls:
    if control != sweep.control and control.getEnabled() and control.areAllAncestorsEnabled():
      let corner = control.getPosition()
      let size = control.getSize()
      if self.intersectAABB(Vec2(x: corner.x, y: corner.y), Vec2(x: size.x, y: size.y), point, extent):
        return control
  nil

proc sweepForControlDirectional(self: FocusManager, sweep: SweepDescription, controls: seq[UIControl], a2: bool): UIControl {.impl: "focusmanager_sweepForControlDirectional".} =
  let dir = int32(sweep.direction)
  var cornerX, cornerY, dirX, dirY: float32
  case dir
  of 0:
    return nil
  of 1:
    cornerX = sweep.minXEdge - sweep.position.x
    cornerY = sweep.minYEdge - sweep.position.y
    dirX = 0'f32
    dirY = -1'f32
  of 2:
    cornerX = sweep.maxXEdge - sweep.position.x
    cornerY = sweep.maxYEdge - sweep.position.y
    dirX = 0'f32
    dirY = 1'f32
  of 3:
    cornerX = sweep.minXEdge - sweep.position.x
    cornerY = sweep.minYEdge - sweep.position.y
    dirX = -1'f32
    dirY = 0'f32
  of 4:
    cornerX = sweep.maxXEdge - sweep.position.x
    cornerY = sweep.maxYEdge - sweep.position.y
    dirX = 1'f32
    dirY = 0'f32
  else:
    discard
  let length = sqrt(cornerY * cornerY + cornerX * cornerX)
  if length > 0.0001'f32:
    let inverse = 1'f32 / length
    cornerX = cornerX * inverse
    cornerY = cornerY * inverse
  var angle: float32
  if dir == 3 or dir == 4:
    angle = cornerX * dirX
  elif dir == 1 or dir == 2:
    angle = cornerY * dirY
  else:
    angle = 1'f32
  var best: UIControl = nil
  var fallback: UIControl = nil
  if controls.len != 0:
    let minAngle = if angle < 0.02'f32: angle else: 0.02'f32
    var bestDistance = 1000000'f32
    var bestFallback = 1000000'f32
    for control in controls:
      if control == sweep.control or not control.getEnabled() or not control.areAllAncestorsEnabled() or not control.getVisible():
        continue
      let sameSection = GlobalScope.haveSameScrollSection(self.focusedControl, weak(control))
      if sameSection and a2:
        continue
      let corner = control.getPosition()
      let size = control.getSize()
      var center = GlmVec2(x: size.x * 0.5'f32 + corner.x, y: size.y * 0.5'f32 + corner.y)
      let extent = control.getSize()
      case dir
      of 1: center.y = extent.y * 0.5'f32 + center.y
      of 2: center.y = extent.y * -0.5'f32 + center.y
      of 3: center.x = extent.x * 0.5'f32 + center.x
      of 4: center.x = extent.x * -0.5'f32 + center.x
      else: discard
      let input = control.getComponent(InputComponent)
      let dx = center.x - sweep.position.x
      let dy = center.y - sweep.position.y
      let distance = sqrt(dy * dy + dx * dx)
      let inverse = 1'f32 / distance
      let toControl = dy * inverse * dirY + inverse * dx * dirX
      var inside = toControl > minAngle
      if input != nil and sweep.clipCheck:
        let within = input.isWithinClipRegion(center)

        inside = within and toControl > minAngle
      if inside:
        if toControl >= angle:
          if not (distance >= bestDistance):
            best = control
            bestDistance = distance
        else:
          let off = 1'f32 - toControl
          if not (off >= bestFallback):
            fallback = control
            bestFallback = off
  if fallback != nil or best != nil or not sweep.wrapped:
    if best == nil:
      return fallback
    return best
  var wrap = sweep
  case dir
  of 1: wrap.position.y = wrap.wrapUp
  of 2: wrap.position.y = wrap.wrapDown
  of 3: wrap.position.x = wrap.wrapLeft
  of 4: wrap.position.x = wrap.wrapRight
  else: discard
  wrap.wrapped = false
  self.sweepForControlDirectional(wrap, controls, true)

proc calculateSweepDirectionAngleAndCorner(self: FocusManager, sweep: SweepDescription, direction: var Vec2, angle: var float32, corner: var Vec2): bool {.impl: "focusmanager_calculateSweepDirectionAngleAndCorner".} =
  case int32(sweep.direction)
  of 0:
    return false
  of 1:
    direction = Vec2(x: 0'f32, y: -1'f32)
    corner = Vec2(x: sweep.minXEdge - sweep.position.x, y: sweep.minYEdge - sweep.position.y)
  of 2:
    direction = Vec2(x: 0'f32, y: 1'f32)
    corner = Vec2(x: sweep.maxXEdge - sweep.position.x, y: sweep.maxYEdge - sweep.position.y)
  of 3:
    direction = Vec2(x: -1'f32, y: 0'f32)
    corner = Vec2(x: sweep.minXEdge - sweep.position.x, y: sweep.minYEdge - sweep.position.y)
  of 4:
    direction = Vec2(x: 1'f32, y: 0'f32)
    corner = Vec2(x: sweep.maxXEdge - sweep.position.x, y: sweep.maxYEdge - sweep.position.y)
  else:
    discard
  let length = sqrt(corner.y * corner.y + corner.x * corner.x)
  if length > 0.0001'f32:
    let inverse = 1'f32 / length
    corner.x = corner.x * inverse
    corner.y = inverse * corner.y
  case int32(sweep.direction)
  of 3, 4:
    angle = corner.x * direction.x
  of 1, 2:
    angle = corner.y * direction.y
  else:
    discard
  true

proc findFocusToControlAngleAndDist(self: FocusManager, sweep: SweepDescription, a1: Vec2, a2: Vec2, a3: var Vec2, a4: var float32): float32 {.impl: "focusmanager_findFocusToControlAngleAndDist".} =
  case int32(sweep.direction)
  of 1:
    a3.y = a2.y * 0.5'f32 + a3.y
  of 2:
    a3.y = a2.y * -0.5'f32 + a3.y
  of 3:
    a3.x = a2.x * 0.5'f32 + a3.x
  of 4:
    a3.x = a2.x * -0.5'f32 + a3.x
  else:
    discard
  let dx = a3.x - sweep.position.x
  let dy = a3.y - sweep.position.y
  a4 = sqrt(dy * dy + dx * dx)
  let inverse = 1'f32 / a4
  a1.y * (dy * inverse) + a1.x * (inverse * dx)

proc prepareForWrap(self: FocusManager, sweep: var SweepDescription): bool {.impl: "focusmanager_prepareForWrap".} =
  case int32(sweep.direction)
  of 0:
    return false
  of 1:
    sweep.position.y = sweep.wrapUp
  of 2:
    sweep.position.y = sweep.wrapDown
  of 3:
    sweep.position.x = sweep.wrapLeft
  of 4:
    sweep.position.x = sweep.wrapRight
  else:
    discard
  sweep.wrapped = false
  true

proc findFocusControlIndex(self: FocusManager, control: UIControl): uint32 {.impl: "focusmanager_findFocusControlIndex".} =
  let n = uint32(self.controls.len)
  if cast[int32](self.focusedIndex) < cast[int32](n) and self.controls[self.focusedIndex] == control:
    return self.focusedIndex
  for i in 0'u32 ..< n:
    if self.controls[i] == control:
      return i
  self.focusedIndex
