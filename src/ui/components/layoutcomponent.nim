import api
import ui/components/controlhelpers
import ui/core/uicoretypes

const allVariableTypes = [0'i32, 1, 2, 3, 4, 5, 6, 7, 8, 9]

proc construct(self: LayoutComponent, owner: UIControl) {.impl: "layoutcomponent_construct".} =
  construct(UIComponent(self), owner)
  for i in 0 ..< 10:
    construct(self.variables[i], owner, LayoutVariableType(i))
  self.anchorFrom = UiAnchorPoint(4)
  self.anchorTo = UiAnchorPoint(4)
  construct(self.offset)
  construct(self.size)
  construct(self.minSize)
  construct(self.maxSize)
  self.draggable = UiDraggable(0)
  self.active = true

proc destruct(self: LayoutComponent) {.impl: "layoutcomponent_destruct".} = discard

proc clone(self: LayoutComponent, owner: UIControl): UIComponent {.impl: "layoutcomponent_clone".} =
  let copy = newLayoutComponent(owner)
  copy.anchorFrom = self.anchorFrom
  copy.anchorTo = self.anchorTo
  copy.offset = self.offset
  copy.size = self.size
  copy.offsetDelta = self.offsetDelta
  copy.unk31c = self.unk31c
  copy.unk324 = self.unk324
  copy.draggable = self.draggable
  copy.beingDragged = self.beingDragged
  copy.contained = self.contained
  copy.followsCursor = self.followsCursor
  copy

proc recursiveInitialize(self: LayoutComponent, variables: var LayoutVariables, a1: bool): int32 {.impl: "layoutcomponent_recursiveInitialize".} =
  let parent = self.getOwner().getParent()
  if parent == nil:
    return self.recursiveInitialize(variables, a1, false)
  var parentVariables = parent.getComponent(LayoutComponent).layoutVariables.lock()
  if parentVariables == nil:
    return 0
  self.recursiveInitialize(variables, a1, false)

proc recursiveInitialize(self: LayoutComponent, variables: var LayoutVariables, a1: bool, a2: bool): int32 {.impl: "layoutcomponent_recursiveInitializeV2".} =
  let owner = self.getOwner()
  var templated = a2
  if not a1:
    if owner.getComponent(GridItemComponent) != nil and not owner.getVisible() and not self.active:
      return 0
  if not templated and owner.isTemplate():
    let parent = owner.getParent()
    if parent != nil and parent.getComponent(GridComponent) == nil:
      return 0
    templated = true
  discard self.initialize(variables, a1)
  result = 1
  let grid = owner.getComponent(GridComponent)
  if grid != nil:
    let itemTemplate = grid.getGridItemTemplate()
    if itemTemplate != nil:
      let layout = itemTemplate.getComponent(LayoutComponent)
      if layout != nil:
        result = layout.recursiveInitialize(variables, a1, templated) + 1
  let factory = owner.getComponent(FactoryComponent)
  if factory != nil:
    let controlTemplate = factory.getControlTemplate()
    if controlTemplate != nil:
      let layout = controlTemplate.getComponent(LayoutComponent)
      if layout != nil:
        result = result +% layout.recursiveInitialize(variables, a1, templated)
  if self.active or (a1 and owner.getVisible()):
    for child in owner.getChildren():
      let layout = child.getComponent(LayoutComponent)
      if layout != nil:
        result = result +% layout.recursiveInitialize(variables, a1, templated)

proc isActive(self: LayoutComponent): bool {.impl: "layoutcomponent_isActive".} = self.active

proc initialize(self: LayoutComponent, variables: var LayoutVariables, a1: bool): bool {.impl: "layoutcomponent_initialize".} =
  let owner = self.getOwner()
  if not self.active:
    if a1 or owner.getVisible():
      self.variables[2].clearOverrideValue()
      self.variables[3].clearOverrideValue()
      self.active = true
  self.layoutVariables = weak(variables)
  self.initializeVariables()
  variables.add(owner)
  true

proc layout(self: LayoutComponent, types: seq[LayoutVariableType], a1: bool) {.impl: "layoutcomponent_layout".} =
  var variables = self.getLayoutVariables()
  if variables != nil:
    if not self.active:
      discard self.recursiveInitialize(variables, true, false)
    for variableType in types:
      var variable: VariableRef
      construct(variable, self.getOwner(), variableType)
      variables.invalidate(variable, a1)
    discard variables.solve()

proc getLayoutVariables(self: LayoutComponent): LayoutVariables {.impl: "layoutcomponent_getLayoutVariables".} =
  result = self.layoutVariables.lock()
  if result == nil:
    let parent = self.getOwner().getParent()
    if parent != nil and parent.isVisibleInTree():
      let parentLayout = parent.getComponent(LayoutComponent)
      if parentLayout != nil:
        result = parentLayout.layoutVariables.lock()

proc reinitialize(self: LayoutComponent, types: seq[LayoutVariableType]) {.impl: "layoutcomponent_reinitialize".} =
  let variables = self.layoutVariables.lock()
  if variables != nil:
    for variableType in types:
      var variable: VariableRef
      construct(variable, self.getOwner(), variableType)
      variables.reinitialize(variable)

proc getAnchorFrom(self: LayoutComponent): UiAnchorPoint {.impl: "layoutcomponent_getAnchorFrom".} = self.anchorFrom

proc setAnchorFrom(self: LayoutComponent, anchor: UiAnchorPoint) {.impl: "layoutcomponent_setAnchorFrom".} = self.anchorFrom = anchor

proc getAnchorTo(self: LayoutComponent): UiAnchorPoint {.impl: "layoutcomponent_getAnchorTo".} = self.anchorTo

proc setAnchorTo(self: LayoutComponent, anchor: UiAnchorPoint) {.impl: "layoutcomponent_setAnchorTo".} = self.anchorTo = anchor

proc getOffset(self: LayoutComponent): UiLayoutOffset {.impl: "layoutcomponent_getOffset".} = self.offset

proc setOffset(self: LayoutComponent, offset: UiLayoutOffset) {.impl: "layoutcomponent_setOffset".} = self.offset = offset

proc getSize(self: LayoutComponent): UiLayoutOffset {.impl: "layoutcomponent_getSize".} = self.size

proc setSize(self: LayoutComponent, size: UiLayoutOffset) {.impl: "layoutcomponent_setSize".} = self.size = size

proc getMinSize(self: LayoutComponent): UiLayoutOffset {.impl: "layoutcomponent_getMinSize".} = self.minSize

proc setMinSize(self: LayoutComponent, size: UiLayoutOffset) {.impl: "layoutcomponent_setMinSize".} = self.minSize = size

proc getMaxSize(self: LayoutComponent): UiLayoutOffset {.impl: "layoutcomponent_getMaxSize".} = self.maxSize

proc setMaxSize(self: LayoutComponent, size: UiLayoutOffset) {.impl: "layoutcomponent_setMaxSize".} = self.maxSize = size

proc getOffsetDelta(self: LayoutComponent): GlmVec2 {.impl: "layoutcomponent_getOffsetDelta".} = self.offsetDelta

proc setOffsetDelta(self: LayoutComponent, delta: GlmVec2, parent: UIControl) {.impl: "layoutcomponent_setOffsetDelta".} =
  self.offsetDelta = delta
  if parent != nil:
    self.clampOffsetDeltaToParentSize(parent)
  self.variables[4].setOverrideValue(self.offsetDelta.x)
  self.variables[5].setOverrideValue(self.offsetDelta.y)

proc clampOffsetDeltaToParentSize(self: LayoutComponent, parent: UIControl) {.impl: "layoutcomponent_clampOffsetDeltaToParentSize".} =
  if parent != nil and self.contained:
    let size = self.getOwner().getSize()
    let parentSize = parent.getSize()

    let x = minss(maxss(0.0'f32, self.offsetDelta.x), parentSize.x - size.x)

    let y = minss(maxss(0.0'f32, self.offsetDelta.y), parentSize.y - size.y)
    self.offsetDelta.x = x
    self.offsetDelta.y = y
    if not (parentSize.x >= size.x):
      self.offsetDelta.x = (size.x - parentSize.x) * -0.5'f32
    if not (parentSize.y >= size.y):
      self.offsetDelta.y = (size.y - parentSize.y) * -0.5'f32

proc getPositionMinusOffsetDelta(self: LayoutComponent): GlmVec2 {.impl: "layoutcomponent_getPositionMinusOffsetDelta".} =
  let position = self.getOwnerConst().getPosition()
  GlmVec2(x: position.x - self.offsetDelta.x, y: position.y - self.offsetDelta.y)

proc getDraggable(self: LayoutComponent): UiDraggable {.impl: "layoutcomponent_getDraggable".} = self.draggable

proc setDraggable(self: LayoutComponent, draggable: UiDraggable) {.impl: "layoutcomponent_setDraggable".} = self.draggable = draggable

proc getVariable(self: LayoutComponent, variableType: LayoutVariableType): ptr LayoutVariable {.impl: "layoutcomponent_getVariable".} =
  if self.isVariableIsSupported(variableType):
    result = addr self.variables[int32(variableType)]

proc isVariableIsSupported(self: LayoutComponent, variableType: LayoutVariableType): bool {.impl: "layoutcomponent_isVariableIsSupported".} =
  let kind = int32(variableType)
  if (kind or 1) == 9:
    return self.getOwnerConst().getComponent(GridComponent) != nil
  if (kind or 1) != 7:
    return true
  self.getOwnerConst().getComponent(GridItemComponent) != nil

proc setVariableOverrideValue(self: LayoutComponent, variableType: LayoutVariableType, value: float32) {.impl: "layoutcomponent_setVariableOverrideValue".} =
  if self.isVariableIsSupported(variableType):
    self.variables[int32(variableType)].setOverrideValue(value)

proc isBeingDragged(self: LayoutComponent): bool {.impl: "layoutcomponent_isBeingDragged".} = self.beingDragged

proc getFollowsCursor(self: LayoutComponent): bool {.impl: "layoutcomponent_getFollowsCursor".} = self.followsCursor

proc setFollowsCursor(self: LayoutComponent, follows: bool) {.impl: "layoutcomponent_setFollowsCursor".} = self.followsCursor = follows

proc getContained(self: LayoutComponent): bool {.impl: "layoutcomponent_getContained".} = self.contained

proc setContained(self: LayoutComponent, contained: bool) {.impl: "layoutcomponent_setContained".} = self.contained = contained

proc hasSizeAxisType(self: LayoutComponent, variableType: LayoutVariableType, containerType: UiLayoutAxisOffsetContainerType): bool {.impl: "layoutcomponent_hasSizeAxisType".} =
  var axisType = 3'i32
  if int32(variableType) == 3:
    axisType = int32(self.size.yType)
  elif int32(variableType) == 2:
    axisType = int32(self.size.xType)
  axisType == int32(containerType)

proc hasOffsetAxisType(self: LayoutComponent, variableType: LayoutVariableType, containerType: UiLayoutAxisOffsetContainerType): bool {.impl: "layoutcomponent_hasOffsetAxisType".} =
  var axisType = 3'i32
  if int32(variableType) == 1:
    axisType = int32(self.offset.yType)
  elif int32(variableType) == 0:
    axisType = int32(self.offset.xType)
  axisType == int32(containerType)

proc hasMinSize(self: LayoutComponent): bool {.impl: "layoutcomponent_hasMinSize".} = int32(self.minSize.xType) == 1

proc hasMaxSize(self: LayoutComponent): bool {.impl: "layoutcomponent_hasMaxSize".} = int32(self.maxSize.xType) == 1

proc initializeVariables(self: LayoutComponent) {.impl: "layoutcomponent_initializeVariables".} =
  for kind in allVariableTypes:
    if self.isVariableIsSupported(LayoutVariableType(kind)):
      self.variables[kind].initialize()

proc receive(self: LayoutComponent, tree: VisualTree, inputContext: var ScreenInputContext, animationController: var AnimationController, event: ScreenEvent): ComponentReceiveActionType {.impl: "layoutcomponent_receive".} =
  case event.kind
  of 5:
    if self.followsCursor:
      let pointer = eventPayload[GlmVec2](event)
      let position = self.getOwner().getPosition()
      let x = (self.offsetDelta.x - position.x) + pointer.x
      let y = (pointer.y - position.y) + self.offsetDelta.y
      self.offsetDelta.x = x
      self.offsetDelta.y = y
      self.variables[4].setOverrideValue(x)
      self.variables[5].setOverrideValue(self.offsetDelta.y)
      self.layout(@[LayoutVariableType(4), LayoutVariableType(5)], false)
  of 3:
    let pointer = eventPayload[PointerMoveScreenEventData](event).position
    let parent = self.getOwner().getParent()
    if parent == nil or not self.beingDragged:
      if self.followsCursor:
        let size = self.getOwner().getSize()
        let halfX = size.x * -0.5'f32
        let halfY = -0.5'f32 * size.y
        let position = self.getOwner().getPosition()
        let x = (self.offsetDelta.x - position.x) + (pointer.x + halfX)
        self.offsetDelta.y = ((halfY + pointer.y) - position.y) + self.offsetDelta.y
        self.offsetDelta.x = x
        self.variables[4].setOverrideValue(x)
        self.variables[5].setOverrideValue(self.offsetDelta.y)
        self.layout(@[LayoutVariableType(4), LayoutVariableType(5)], false)
    else:
      var dx = pointer.x - self.unk324.x
      var dy = pointer.y - self.unk324.y

      discard self.getOwner().getPosition()
      discard parent.getPosition()
      if int32(self.draggable) == 1:
        dy = 0.0'f32
      elif int32(self.draggable) == 2:
        dx = 0.0'f32
      self.offsetDelta.x = dx + self.offsetDelta.x
      self.offsetDelta.y = dy + self.offsetDelta.y
      self.clampOffsetDeltaToParentSize(parent)
      self.variables[4].setOverrideValue(self.offsetDelta.x)
      self.variables[5].setOverrideValue(self.offsetDelta.y)
      self.layout(@[LayoutVariableType(4), LayoutVariableType(5)], false)
      self.unk324 = pointer
  of 1:
    if event.data[5] == 0:
      self.beingDragged = false
    elif event.data[5] == 1 and int32(self.draggable) != 0:
      if self.getOwner().getHover() and not self.beingDragged:
        self.beingDragged = true
        self.unk324 = eventPayload[ButtonScreenEventData](event).position
  else:
    discard
  ComponentReceiveActionType(0)

proc onNotifyChildAdded(self: LayoutComponent) {.impl: "layoutcomponent_onNotifyChildAdded".} =
  self.reinitialize(@[LayoutVariableType(0), LayoutVariableType(1), LayoutVariableType(2), LayoutVariableType(3)])
  self.layout(@[LayoutVariableType(0), LayoutVariableType(1), LayoutVariableType(2), LayoutVariableType(3)], false)

proc onAdded(self: LayoutComponent) {.impl: "layoutcomponent_onAdded".} =
  var variables = self.getLayoutVariables()
  if variables != nil:
    discard self.recursiveInitialize(variables, false)
    self.getOwner().getScreenAction().measureControls(self.getOwner())
    discard variables.solve()

proc onRemoved(self: LayoutComponent) {.impl: "layoutcomponent_onRemoved".} = self.removeReferencesToMe()

proc removeReferencesToMe(self: LayoutComponent) {.impl: "layoutcomponent_removeReferencesToMe".} =
  for kind in allVariableTypes:
    if self.isVariableIsSupported(LayoutVariableType(kind)):
      self.variables[kind].removeDependsOnMeEntries()

proc removeDeadDependencies(self: LayoutComponent) {.impl: "layoutcomponent_removeDeadDependencies".} =
  for kind in allVariableTypes:
    if self.isVariableIsSupported(LayoutVariableType(kind)):
      self.variables[kind].removeDeadDependencies()

proc removeDependencies(self: LayoutComponent) {.impl: "layoutcomponent_removeDependencies".} =
  for kind in allVariableTypes:
    if self.isVariableIsSupported(LayoutVariableType(kind)):
      self.variables[kind].removeDependencies()
  self.layoutVariables.reset()

proc setInactive(self: LayoutComponent) {.impl: "layoutcomponent_setInactive".} =
  self.active = false
  self.variables[2].setOverrideValue(0.0'f32)
  self.variables[3].setOverrideValue(0.0'f32)
