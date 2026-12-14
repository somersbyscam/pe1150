import api
import gamemath
import game/components/componentstypes
import ui/core/uicoretypes

proc controlBreadthFirst(start: UIControl, name: string): UIControl =
  if start == nil:
    return nil
  var queue = @[start]
  var head = 0
  while head < queue.len:
    let node = queue[head]
    inc head
    if node.name == name:
      return node.weakRef()
    for child in node.children:
      queue.add child
  result = nil

proc construct(self: UIControl, screenAction: ControlScreenAction) {.impl: "uicontrol_construct".} =
  self.name = "Undefined"
  self.alpha = 1.0'f32
  self.visible = true
  self.visibleInTree = true
  self.enabled = true
  self.allAncestorsEnabled = true
  self.allowClipping = true
  self.renderOnlyWhenTopmost = true
  self.positionDirty = true
  self.screenAction = screenAction

proc destruct(self: UIControl) {.impl: "uicontrol_destruct".} =
  discard

proc clone(self: UIControl, parent: UIControl): UIControl {.impl: "uicontrol_clone".} =
  let copy = newUIControl(self.screenAction)
  copy.name = self.name
  copy.cachedPosition = self.cachedPosition
  copy.parentRelativePosition = self.parentRelativePosition
  copy.size = self.size
  copy.minSize = self.minSize
  copy.maxSize = self.maxSize
  copy.alpha = self.alpha
  copy.zOrder = self.zOrder
  copy.layer = self.layer
  copy.clipOffset = self.clipOffset
  copy.hover = false
  copy.visible = self.visible
  copy.enabled = self.enabled
  copy.allAncestorsEnabled = self.allAncestorsEnabled
  copy.selected = self.selected
  copy.clipsChildren = self.clipsChildren
  copy.allowClipping = self.allowClipping
  copy.enableClippingScissorTest = self.enableClippingScissorTest
  copy.renderOnlyWhenTopmost = self.renderOnlyWhenTopmost
  copy.propertyBag = if self.propertyBag == nil: nil else: self.propertyBag.clone()
  if parent == nil:
    copy.parent.reset()
  else:
    copy.parent = weak(parent.weakRef())
  copy.componentMask = self.componentMask
  copy.positionDirty = true
  copy.propagateAlphaFlag = self.propagateAlphaFlag
  copy.components.setLen(self.components.len)
  for i in 0 ..< self.components.len:
    if self.components[i] != nil:
      copy.components[i] = self.components[i].clone(copy)
      copy.storeComponentInLookup(copy.components[i])
  for info in self.controlResolutionInfos:
    copy.controlResolutionInfos.add info
  for callback in self.postCreateCallbacks:
    copy.postCreateCallbacks.add callback
  for child in self.children:
    copy.children.add child.clone(copy)
  result = copy

proc weakRef(self: UIControl): UIControl {.impl: "uicontrol_weakRef".} =
  self

proc storeComponentInLookup(self: UIControl, component: UIComponent) {.impl: "uicontrol_storeComponentInLookup".} =
  if component.isRenderableComponent():
    self.renderableComponents.add unowned(RenderableComponent(component))

proc getName(self: UIControl): string {.impl: "uicontrol_getName".} =
  self.name

proc getPathedName(self: UIControl): string {.impl: "uicontrol_getPathedName".} =
  var names: seq[string]
  var node = self
  while node != nil:
    names.add node.name
    node = node.parent.lock()
  var path = ""
  var i = names.len
  while i > 0:
    path.add '/'
    path.add names[i - 1]
    dec i
  result = path

proc setName(self: UIControl, name: string) {.impl: "uicontrol_setName".} =
  self.name = name

proc getPosition(self: UIControl): GlmVec2 {.impl: "uicontrol_getPosition".} =
  if self.positionDirty:
    self.setCachedPosition()
  self.cachedPosition

proc setCachedPosition(self: UIControl) {.impl: "uicontrol_setCachedPosition".} =
  var x = 0.0'f32
  var y = 0.0'f32
  let parent = self.parent.lock()
  if parent != nil:
    if parent.positionDirty:
      parent.setCachedPosition()
    x = parent.cachedPosition.x
    y = parent.cachedPosition.y
  self.cachedPosition.x = x + self.parentRelativePosition.x
  self.cachedPosition.y = y + self.parentRelativePosition.y
  self.positionDirty = false

proc getParentRelativePosition(self: UIControl): GlmVec2 {.impl: "uicontrol_getParentRelativePosition".} =
  self.parentRelativePosition

proc setParentRelativePosition(self: UIControl, position: GlmVec2) {.impl: "uicontrol_setParentRelativePosition".} =
  if zfEq(self.parentRelativePosition.x, position.x) and zfEq(self.parentRelativePosition.y, position.y):
    return
  self.parentRelativePosition = position
  self.setPositionDiry()

proc setPositionDiry(self: UIControl) {.impl: "uicontrol_setPositionDiry".} =
  self.positionDirty = true
  for child in self.children:
    if not child.positionDirty:
      child.setPositionDiry()

proc getSize(self: UIControl): GlmVec2 {.impl: "uicontrol_getSize".} =
  self.size

proc setSize(self: UIControl, size: GlmVec2) {.impl: "uicontrol_setSize".} =
  self.size = size

proc getMinSize(self: UIControl): GlmVec2 {.impl: "uicontrol_getMinSize".} =
  self.minSize

proc setMinSize(self: UIControl, size: GlmVec2) {.impl: "uicontrol_setMinSize".} =
  self.minSize = size

proc getMaxSize(self: UIControl): GlmVec2 {.impl: "uicontrol_getMaxSize".} =
  self.maxSize

proc setMaxSize(self: UIControl, size: GlmVec2) {.impl: "uicontrol_setMaxSize".} =
  self.maxSize = size

proc getZOrder(self: UIControl): int32 {.impl: "uicontrol_getZOrder".} =
  self.zOrder

proc setZOrder(self: UIControl, zOrder: int32) {.impl: "uicontrol_setZOrder".} =
  self.zOrder = zOrder

proc getLayer(self: UIControl): int32 {.impl: "uicontrol_getLayer".} =
  self.layer

proc setLayer(self: UIControl, layer: int32) {.impl: "uicontrol_setLayer".} =
  self.layer = layer

proc getHover(self: UIControl): bool {.impl: "uicontrol_getHover".} =
  self.hover

proc setHover(self: UIControl, hover: bool) {.impl: "uicontrol_setHover".} =
  self.hover = hover

proc getVisible(self: UIControl): bool {.impl: "uicontrol_getVisible".} =
  self.visible

proc setVisible(self: UIControl, visible: bool, a1: bool, a2: bool) {.impl: "uicontrol_setVisible".} =
  if self.visible == visible:
    return
  self.visible = visible
  self.screenAction.updateControlCollection(self)
  if a2:
    let layoutComponent = self.getComponent(LayoutComponent)
    if layoutComponent != nil:
      for variableType in [2'i32, 3]:
        let variable = layoutComponent.getVariable(LayoutVariableType(variableType))
        if variable != nil:
          if not self.visible:
            variable[].setOverrideValue(0.0'f32)
          else:
            variable[].clearOverrideValue()
      layoutComponent.layout(@[LayoutVariableType(2), LayoutVariableType(3)], false)
      if self.visible:
        self.screenAction.measureControls(self)
        layoutComponent.layout(@[LayoutVariableType(2), LayoutVariableType(3)], false)
  for component in self.components:
    component.onVisibilityChanged(self.visible)
  if a1:
    self.screenAction.addDirtyFlag(UiDirtyFlag(8))
  self.screenAction.updateControlBinds(self)

proc getScreenAction(self: UIControl): ControlScreenAction {.impl: "uicontrol_getScreenAction".} =
  self.screenAction

proc isVisibleInTree(self: UIControl): bool {.impl: "uicontrol_isVisibleInTree".} =
  self.visibleInTree

proc setVisibleInTree(self: UIControl, visible: bool) {.impl: "uicontrol_setVisibleInTree".} =
  self.visibleInTree = visible

proc getAlpha(self: UIControl): float32 {.impl: "uicontrol_getAlpha".} =
  self.alpha

proc setAlpha(self: UIControl, alpha: float32) {.impl: "uicontrol_setAlpha".} =
  self.alpha = alpha

proc getEnabled(self: UIControl): bool {.impl: "uicontrol_getEnabled".} =
  self.enabled

proc setEnabled(self: UIControl, enabled: bool, a1: bool) {.impl: "uicontrol_setEnabled".} =
  let wasLocked = if self.enabled: not self.allAncestorsEnabled else: true
  let ancestorsDisabled = not self.allAncestorsEnabled
  self.enabled = enabled
  if not (enabled and not ancestorsDisabled):
    self.selected = false
  for component in self.components:
    component.onEnabledChanged(self.enabled)
  if wasLocked != (not enabled or ancestorsDisabled):
    self.propagateLockStateChange(a1)

proc setSelected(self: UIControl, selected: bool) {.impl: "uicontrol_setSelected".} =
  self.selected = selected

proc propagateLockStateChange(self: UIControl, a0: bool) {.impl: "uicontrol_propagateLockStateChange".} =
  var queue = @[self.weakRef()]
  var i = 0
  while i < queue.len:
    let node = queue[i]
    for child in node.children:
      if child.enabled:
        queue.add child
      let parent = child.parent.lock()
      var value = true
      if parent != nil:
        value = if parent.enabled: parent.allAncestorsEnabled else: false
      child.allAncestorsEnabled = value
      if not (child.enabled and child.allAncestorsEnabled):
        child.selected = false
    inc i
  if a0:
    var event = ScreenEvent()
    event.kind = 0x12
    event.data[0] = uint8(if self.enabled: not self.allAncestorsEnabled else: true)
    for node in queue:
      for component in node.components:
        if component != nil:
          discard component.receive(event)

proc getChildren(self: UIControl): var seq[UIControl] {.impl: "uicontrol_getChildren".} =
  self.children

proc recalculateAllAncestorsEnabled(self: UIControl, a0: bool): bool {.impl: "uicontrol_recalculateAllAncestorsEnabled".} =
  if a0:
    self.allAncestorsEnabled = true
    var node = self.parent.lock()
    while node != nil:
      if not node.enabled:
        self.allAncestorsEnabled = false
        break
      node = node.parent.lock()
  else:
    var value = true
    let parent = self.parent.lock()
    if parent != nil:
      value = if parent.enabled: parent.allAncestorsEnabled else: false
    self.allAncestorsEnabled = value
  result = self.allAncestorsEnabled

proc areAllAncestorsEnabled(self: UIControl): bool {.impl: "uicontrol_areAllAncestorsEnabled".} =
  self.allAncestorsEnabled

proc broadcastEvent(self: UIControl, sender: UIComponent, event: ScreenEvent): ComponentReceiveActionType {.impl: "uicontrol_broadcastEvent".} =
  var action = 0'i32
  for component in self.components:
    if component != nil and component != sender:
      action = action or int32(component.receive(event))
  ComponentReceiveActionType(action)

proc getSelected(self: UIControl): bool {.impl: "uicontrol_getSelected".} =
  self.selected

proc getClipsChildren(self: UIControl): bool {.impl: "uicontrol_getClipsChildren".} =
  self.clipsChildren

proc setClipsChildren(self: UIControl, clips: bool) {.impl: "uicontrol_setClipsChildren".} =
  self.clipsChildren = clips

proc getAllowClipping(self: UIControl): bool {.impl: "uicontrol_getAllowClipping".} =
  self.allowClipping

proc setAllowClipping(self: UIControl, allow: bool) {.impl: "uicontrol_setAllowClipping".} =
  self.allowClipping = allow

proc getEnableScissorTestForClipping(self: UIControl): bool {.impl: "uicontrol_getEnableScissorTestForClipping".} =
  self.enableClippingScissorTest

proc setEnableClippingScissorTest(self: UIControl, enable: bool) {.impl: "uicontrol_setEnableClippingScissorTest".} =
  self.enableClippingScissorTest = enable

proc getClipOffset(self: UIControl): Vec2 {.impl: "uicontrol_getClipOffset".} =
  self.clipOffset

proc setClipOffset(self: UIControl, offset: Vec2) {.impl: "uicontrol_setClipOffset".} =
  self.clipOffset = offset

proc getRenderOnlyWhenTopmost(self: UIControl): bool {.impl: "uicontrol_getRenderOnlyWhenTopmost".} =
  self.renderOnlyWhenTopmost

proc setRenderOnlyWhenTopmost(self: UIControl, value: bool) {.impl: "uicontrol_setRenderOnlyWhenTopmost".} =
  self.renderOnlyWhenTopmost = value

proc propagateAlpha(self: UIControl): bool {.impl: "uicontrol_propagateAlpha".} =
  self.propagateAlphaFlag

proc setPropagateAlpha(self: UIControl, value: bool) {.impl: "uicontrol_setPropagateAlpha".} =
  self.propagateAlphaFlag = value

proc createPropertyBag(self: UIControl, bag: UIPropertyBag) {.impl: "uicontrol_createPropertyBag".} =
  self.propertyBag = bag

proc getPropertyBag(self: UIControl): UIPropertyBag {.impl: "uicontrol_getPropertyBag".} =
  if self.propertyBag == nil:
    self.propertyBag = newUIPropertyBag(newJsonValue(jvNull))
  result = self.propertyBag

proc getPropertyBagConst(self: UIControl): UIPropertyBag {.impl: "uicontrol_getPropertyBagConst".} =
  if self.propertyBag == nil:
    self.propertyBag = newUIPropertyBag(newJsonValue(jvNull))
  result = self.propertyBag

proc setPropertyBag(self: UIControl, bag: UIPropertyBag) {.impl: "uicontrol_setPropertyBag".} =
  var version = 0'i32
  if self.propertyBag != nil:
    version = self.propertyBag.bag.getChangeVersion()
  self.propertyBag = bag.clone()
  self.propertyBag.bag.setChangeVersion(version)

proc broadcastEvent(self: UIControl, tree: VisualTree, inputContext: var ScreenInputContext, animationController: var AnimationController, sender: UIComponent, event: ScreenEvent): ComponentReceiveActionType {.impl: "uicontrol_broadcastEventV2".} =
  var action = 0'i32
  for component in self.components:
    if component != nil and component != sender:
      action = action or int32(component.receive(tree, inputContext, animationController, event))
  ComponentReceiveActionType(action)

proc getParent(self: UIControl): UIControl {.impl: "uicontrol_getParent".} =
  self.parent.lock()

proc getParentConst(self: UIControl): UIControl {.impl: "uicontrol_getParentConst".} =
  self.parent.lock()

proc getModalAncestor(self: UIControl): UIControl {.impl: "uicontrol_getModalAncestor".} =
  self.modalAncestor.lock()

proc getModalAncestorConst(self: UIControl): UIControl {.impl: "uicontrol_getModalAncestorConst".} =
  self.modalAncestor.lock()

proc getModalAncestorWeak(self: UIControl): WeakRef[UIControl] {.impl: "uicontrol_getModalAncestorWeak".} =
  self.modalAncestor

proc setModalAncestor(self: UIControl, ancestor: WeakRef[UIControl]) {.impl: "uicontrol_setModalAncestor".} =
  self.modalAncestor = ancestor

proc addChild(self: UIControl, child: UIControl, position: ChildInsertPosition) {.impl: "uicontrol_addChild".} =
  let wasUnlocked = child.enabled and child.allAncestorsEnabled
  child.parent = weak(self.weakRef())
  child.allAncestorsEnabled = if self.enabled: self.allAncestorsEnabled else: false
  if child.enabled and wasUnlocked != child.allAncestorsEnabled:
    child.propagateLockStateChange(true)
  if int32(position) == 1:
    self.children.add child
  else:
    self.children.insert(child, 0)

proc getChildrenConst(self: UIControl): seq[UIControl] {.impl: "uicontrol_getChildrenConst".} =
  self.children

proc applyToChildren(self: UIControl, fn: proc (a0: UIControl) {.closure, raises: [].}) {.impl: "uicontrol_applyToChildren".} =
  var i = 0
  while i < self.children.len:
    let child = self.children[i]
    fn(child)
    child.applyToChildren(fn)
    inc i

proc applyToChildren2(self: UIControl, fn: proc (a0: UIControl) {.closure, raises: [].}) {.impl: "uicontrol_applyToChildren2".} =
  var i = 0
  while i < self.children.len:
    let child = self.children[i]
    fn(child)
    child.applyToChildren2(fn)
    inc i

proc removeParentByName(self: UIControl, name: string): bool {.impl: "uicontrol_removeParentByName".} =
  var node = self
  while node != nil and node.name != name:
    node = node.parent.lock()
  if node == nil:
    return false
  let parent = node.parent.lock()
  if parent == nil:
    return false
  for i in 0 ..< parent.children.len:
    let child = parent.children[i]
    if child == node:
      node.onRemoved()
      parent.children.delete(i)
      parent.notifyChildRemoved()
      return true

proc onRemoved(self: UIControl) {.impl: "uicontrol_onRemoved".} =
  self.screenAction.removeFromControlCollection(self)
  for component in self.components:
    component.onRemoved()

proc notifyChildRemoved(self: UIControl) {.impl: "uicontrol_notifyChildRemoved".} =
  for component in self.components:
    component.onNotifyChildRemoved()

proc notifyChildAdded(self: UIControl) {.impl: "uicontrol_notifyChildAdded".} =
  for component in self.components:
    component.onNotifyChildAdded()

proc notifyLayoutChange(self: UIControl) {.impl: "uicontrol_notifyLayoutChange".} =
  for component in self.components:
    component.onLayoutChange()

proc onAdded(self: UIControl) {.impl: "uicontrol_onAdded".} =
  for component in self.components:
    component.onAdded()

proc removeChild(self: UIControl, child: UIControl): bool {.impl: "uicontrol_removeChild".} =
  for i in 0 ..< self.children.len:
    let current = self.children[i]
    if current == child:
      current.onRemoved()
      self.children.delete(i)
      self.notifyChildRemoved()
      return true

proc removeChild(self: UIControl, index: int32) {.impl: "uicontrol_removeChildV2".} =
  let child = self.children[index]
  child.onRemoved()
  self.children.delete(index)
  self.notifyChildRemoved()

proc popFrontChild(self: UIControl) {.impl: "uicontrol_popFrontChild".} =
  let child = self.children[0]
  child.onRemoved()
  self.children.delete(0)
  self.notifyChildRemoved()

proc popBackChild(self: UIControl) {.impl: "uicontrol_popBackChild".} =
  let child = self.children[^1]
  child.onRemoved()
  self.children.setLen(self.children.len - 1)
  self.notifyChildRemoved()

proc containsPoint(self: UIControl, point: GlmVec2): bool {.impl: "uicontrol_containsPoint".} =
  if self.positionDirty:
    self.setCachedPosition()
  self.cachedPosition.x <= point.x and not (point.x > self.cachedPosition.x + self.size.x) and
    self.cachedPosition.y <= point.y and not (point.y > self.cachedPosition.y + self.size.y)

proc setIsTemplate(self: UIControl, isTemplate: bool) {.impl: "uicontrol_setIsTemplate".} =
  self.isTemplateFlag = isTemplate
  for child in self.children:
    child.setIsTemplate(isTemplate)

proc isTemplate(self: UIControl): bool {.impl: "uicontrol_isTemplate".} =
  self.isTemplateFlag

proc construct(self: var UIControlControlResolutionInfo) {.impl: "uicontrol_constructV2".} =
  self.name = ""
  self.callback = nil

proc construct(self: var UIControlControlResolutionInfo, name: string, scope: NameResolutionScope, callback: proc (a0: UIControl, a1: UIControl) {.closure, raises: [].}) {.impl: "uicontrol_constructV3".} =
  self.name = name
  self.scope = scope
  self.callback = callback

proc registerControlNameResolver(self: UIControl, name: string, scope: NameResolutionScope, callback: proc (a0: UIControl, a1: UIControl) {.closure, raises: [].}) {.impl: "uicontrol_registerControlNameResolver".} =
  self.controlResolutionInfos.add UIControlControlResolutionInfo(name: name, scope: scope, callback: callback)

proc resolveControlNames(self: UIControl, root: UIControl) {.impl: "uicontrol_resolveControlNames".} =
  var i = 0
  while i < self.controlResolutionInfos.len:
    let info = self.controlResolutionInfos[i]
    if info.name.len != 0:
      var start: UIControl = nil
      case int32(info.scope)
      of 2: start = self.parent.lock()
      of 1: start = self
      of 0: start = root
      else: discard
      let found = controlBreadthFirst(start, info.name)
      if found != nil:
        info.callback(self, found)
    inc i
  i = 0
  while i < self.children.len:
    self.children[i].resolveControlNames(root)
    inc i

proc registerPostCreateCallback(self: UIControl, callback: proc (a0: UIControl) {.closure, raises: [].}) {.impl: "uicontrol_registerPostCreateCallback".} =
  self.postCreateCallbacks.add callback

proc resolvePostCreate(self: UIControl) {.impl: "uicontrol_resolvePostCreate".} =
  var i = 0
  while i < self.postCreateCallbacks.len:
    self.postCreateCallbacks[i](self)
    inc i
  i = 0
  while i < self.children.len:
    self.children[i].resolvePostCreate()
    inc i

proc getComponentIndex(self: UIControl, typeId: uint16): int32 {.impl: "uicontrol_getComponentIndex".} =
  var bit = 1'u32
  if typeId != 0:
    let limit = 1'u32 shl (typeId and 0x1f)
    while true:
      if (self.componentMask and bit) == bit:
        inc result
      bit = bit * 2
      if bit >= limit:
        break

proc hasComponent(self: UIControl, typeId: uint16): bool {.impl: "uicontrol_hasComponent".} =
  ((self.componentMask shr (typeId and 0x1f)) and 1) != 0

proc findCollectionIndex(self: UIControl, collectionName: string): int32 {.impl: "uicontrol_findCollectionIndex".} =
  var node = self
  while node != nil:
    let gridItem = node.getComponent(GridItemComponent)
    let collectionItem = node.getComponent(CollectionItemComponent)
    let parent = node.parent.lock()
    if gridItem != nil:
      if parent == nil:
        return 0
      let grid = parent.getComponent(GridComponent)
      if grid != nil and grid.getCollectionName() == collectionName:
        return gridItem.getCollectionIndex()
    elif collectionItem != nil:
      if parent == nil:
        return 0
      let collection = parent.getComponent(CollectionComponent)
      if collection != nil and collection.getCollectionName() == collectionName:
        return collectionItem.getCollectionIndex()
    node = parent
  result = 0

proc findAllCollectionIndices(self: UIControl, callback: proc (a0: string, a1: int32) {.closure, raises: [].}) {.impl: "uicontrol_findAllCollectionIndices".} =
  var node = self
  while node != nil:
    let gridItem = node.getComponent(GridItemComponent)
    let collectionItem = node.getComponent(CollectionItemComponent)
    let parent = node.parent.lock()
    if gridItem != nil:
      if parent == nil:
        return
      let grid = parent.getComponent(GridComponent)
      if grid != nil and grid.getCollectionName().len != 0:
        callback(grid.getCollectionName(), gridItem.getCollectionIndex())
    elif collectionItem != nil:
      if parent == nil:
        return
      let collection = parent.getComponent(CollectionComponent)
      if collection != nil and collection.getCollectionName().len != 0:
        callback(collection.getCollectionName(), collectionItem.getCollectionIndex())
    node = parent

proc getAABB(self: UIControl): RectangleArea {.impl: "uicontrol_getAABB".} =
  var width = self.size.x
  var height = self.size.y
  if self.positionDirty:
    self.setCachedPosition()
  let x = ftoi(round(self.cachedPosition.x))
  let y = ftoi(round(self.cachedPosition.y))
  width = round(width)
  height = round(height)
  construct(result, float32(x), float32(y), float32(ftoi(width) +% x), float32(ftoi(height) +% y), true)

proc getAncestorWhere(self: UIControl, predicate: proc (a0: UIControl): bool {.closure, raises: [].}): UIControl {.impl: "uicontrol_getAncestorWhere".} =
  var node = self.weakRef()
  while node != nil:
    if predicate(node):
      return node
    node = node.parent.lock()
  result = nil

proc hasRenderableComponent(self: UIControl): bool {.impl: "uicontrol_hasRenderableComponent".} =
  self.renderableComponents.len != 0

proc foreachRenderableComponents(self: UIControl, fn: proc (a0: RenderableComponent) {.closure, raises: [].}) {.impl: "uicontrol_foreachRenderableComponents".} =
  var i = 0
  while i < self.renderableComponents.len:
    fn(self.renderableComponents[i])
    inc i

proc markToRemoveDeadDependencies(self: UIControl) {.impl: "uicontrol_markToRemoveDeadDependencies".} =
  self.screenAction.markToRemoveDeadDependencies(self)

proc forEachChildAndTemplate(self: UIControl, fn: proc (a0: UIControl): bool {.closure, raises: [].}) {.impl: "uicontrol_forEachChildAndTemplate".} =
  if fn(self):
    var i = 0
    while i < self.children.len:
      self.children[i].forEachChildAndTemplate(fn)
      inc i
    let grid = self.getComponent(GridComponent)
    if grid != nil:
      let gridTemplate = grid.getGridItemTemplate()
      if gridTemplate != nil:
        gridTemplate.forEachChildAndTemplate(fn)
    let factory = self.getComponent(FactoryComponent)
    if factory != nil:
      let factoryTemplate = factory.getControlTemplate()
      if factoryTemplate != nil:
        factoryTemplate.forEachChildAndTemplate(fn)

proc addControlCollectionFlag(self: UIControl, flag: int32) {.impl: "uicontrol_addControlCollectionFlag".} =
  self.controlCollectionFlags = self.controlCollectionFlags or cast[uint32](flag)

proc removeControlCollectionFlag(self: UIControl, flag: int32) {.impl: "uicontrol_removeControlCollectionFlag".} =
  self.controlCollectionFlags = self.controlCollectionFlags and not cast[uint32](flag)

proc clearControlCollectionFlag(self: UIControl) {.impl: "uicontrol_clearControlCollectionFlag".} =
  self.controlCollectionFlags = 0

proc hasControlCollectionFlag(self: UIControl, flag: int32): bool {.impl: "uicontrol_hasControlCollectionFlag".} =
  (self.controlCollectionFlags and cast[uint32](flag)) == cast[uint32](flag)

proc eraseComponentFromLookup(self: UIControl, component: UIComponent) {.impl: "uicontrol_eraseComponentFromLookup".} =
  if component.isRenderableComponent():
    for i in 0 ..< self.renderableComponents.len:
      if UIComponent(self.renderableComponents[i].get) == component:
        self.renderableComponents.delete(i)
        break
