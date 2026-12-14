import api
import ui/core/uicoretypes

proc controlsInternal(found: var seq[UIControl], predicate: proc (a0: UIControl): bool {.closure, raises: [].}, control: UIControl) =
  if predicate(control):
    found.add control.weakRef()
  var i = 0
  while i < control.getChildren().len:
    controlsInternal(found, predicate, control.getChildren()[i])
    inc i

proc invisibleControlsInternal(found: var seq[UIControl], predicate: proc (a0: UIControl): bool {.closure, raises: [].}, control: UIControl, hidden: bool) =
  let invisible = not control.getVisible() or hidden
  if invisible and predicate(control):
    found.add control.weakRef()
  var i = 0
  while i < control.getChildren().len:
    invisibleControlsInternal(found, predicate, control.getChildren()[i], invisible)
    inc i

proc visibleControlsInternal(callback: proc (a0: UIControl) {.closure, raises: [].}, control: UIControl) =
  if control.getVisible():
    callback(control)
    var i = 0
    while i < control.getChildren().len:
      visibleControlsInternal(callback, control.getChildren()[i])
      inc i

proc firstVisibleControlInternal(found: var UIControl, predicate: proc (a0: UIControl): bool {.closure, raises: [].}, control: UIControl) =
  if control.getVisible():
    if predicate(control):
      found = control.weakRef()
    else:
      var i = 0
      while i < control.getChildren().len:
        firstVisibleControlInternal(found, predicate, control.getChildren()[i])
        if found != nil:
          break
        inc i

proc visitTreeInternal(control: UIControl, visitor: proc (a0: UIControl, a1: int32, a2: bool): bool {.closure, raises: [].}, depth: int32, visible: bool) =
  let childDepth = control.getLayer() +% depth
  let childVisible = control.getVisible() and visible
  if visitor(control, childDepth, childVisible):
    var i = 0
    while i < control.getChildren().len:
      visitTreeInternal(control.getChildren()[i], visitor, childDepth, childVisible)
      inc i

proc construct(self: VisualTree) {.impl: "visualtree_construct".} =
  self.dirtyFlags = 7
  self.clearPersistantMeshes = true
  self.controlCollectionUpdateFromRoot = true
  self.bindUpdateFromRoot = true

proc destruct(self: VisualTree) {.impl: "visualtree_destruct".} = discard

proc initRootControl(self: VisualTree, root: UIControl) {.impl: "visualtree_initRootControl".} =
  self.rootControl = root

proc getRootControl(self: VisualTree): UIControl {.impl: "visualtree_getRootControl".} = self.rootControl

proc getControls(self: VisualTree, predicate: proc (a0: UIControl): bool {.closure, raises: [].}): seq[UIControl] {.impl: "visualtree_getControls".} =
  controlsInternal(result, predicate, self.rootControl)

proc getVisibleControls(self: VisualTree, predicate: proc (a0: UIControl): bool {.closure, raises: [].}): seq[UIControl] {.impl: "visualtree_getVisibleControls".} =
  var found: seq[UIControl]
  let collect = proc (control: UIControl) {.closure, raises: [].} =
    if predicate(control):
      found.add control.weakRef()
  visibleControlsInternal(collect, self.rootControl)
  result = found

proc getFirstVisibleControl(self: VisualTree, predicate: proc (a0: UIControl): bool {.closure, raises: [].}): UIControl {.impl: "visualtree_getFirstVisibleControl".} =
  firstVisibleControlInternal(result, predicate, self.rootControl)

proc foreachVisibleControls(self: VisualTree, callback: proc (a0: UIControl) {.closure, raises: [].}) {.impl: "visualtree_foreachVisibleControls".} =
  visibleControlsInternal(callback, self.rootControl)

proc getControlByName(self: VisualTree, name: string): UIControl {.impl: "visualtree_getControlByName".} =
  let found = self.getControls(proc (control: UIControl): bool {.closure, raises: [].} = control.getName() == name)
  if found.len != 0:
    result = found[0]

proc getInvisibleControls(self: VisualTree, predicate: proc (a0: UIControl): bool {.closure, raises: [].}): seq[UIControl] {.impl: "visualtree_getInvisibleControls".} =
  invisibleControlsInternal(result, predicate, self.rootControl, false)

proc visitTree(self: VisualTree, control: UIControl, visitor: proc (a0: UIControl, a1: int32, a2: bool): bool {.closure, raises: [].}) {.impl: "visualtree_visitTree".} =
  var start = control
  if start == nil:
    start = self.rootControl
  visitTreeInternal(start, visitor, 0, true)

proc getDirty(self: VisualTree): bool {.impl: "visualtree_getDirty".} = self.dirtyFlags != 0 or self.controlsToUpdate.len != 0 or self.controlsToRemoveFromCollections.len != 0 or self.controlsToUpdateBack.len != 0 or self.controlCollectionUpdateFromRoot

proc hasControlsToUpdate(self: VisualTree): bool {.impl: "visualtree_hasControlsToUpdate".} = self.controlsToUpdate.len != 0 or self.controlsToRemoveFromCollections.len != 0 or self.controlsToUpdateBack.len != 0 or self.controlCollectionUpdateFromRoot

proc getDirty(self: VisualTree, flag: UiDirtyFlag): bool {.impl: "visualtree_getDirtyV2".} = (cast[uint32](int32(flag)) and self.dirtyFlags) != 0

proc getDirtyValue(self: VisualTree): uint32 {.impl: "visualtree_getDirtyValue".} = self.dirtyFlags

proc setDirty(self: VisualTree, dirty: bool) {.impl: "visualtree_setDirty".} = self.dirtyFlags = if dirty: 7 else: 0

proc addDirtyFlag(self: VisualTree, flag: UiDirtyFlag) {.impl: "visualtree_addDirtyFlag".} = self.dirtyFlags = self.dirtyFlags or cast[uint32](int32(flag))

proc removeDirtyFlag(self: VisualTree, flag: UiDirtyFlag) {.impl: "visualtree_removeDirtyFlag".} = self.dirtyFlags = self.dirtyFlags and not cast[uint32](int32(flag))

proc getClearPersistantMeshes(self: VisualTree): bool {.impl: "visualtree_getClearPersistantMeshes".} = self.clearPersistantMeshes

proc setClearPersistantMeshes(self: VisualTree, value: bool) {.impl: "visualtree_setClearPersistantMeshes".} = self.clearPersistantMeshes = value

proc setMeasureStrategy(self: VisualTree, strategy: UIMeasureStrategy) {.impl: "visualtree_setMeasureStrategy".} = self.measureStrategy = strategy

proc measureControls(self: VisualTree, control: UIControl) {.impl: "visualtree_measureControls".} =
  if self.measureStrategy != nil:
    let tree {.cursor.} = self
    self.visitTree(control, proc (node: UIControl, depth: int32, visible: bool): bool {.closure, raises: [].} =
      if not visible:
        return false
      if node.hasRenderableComponent():
        node.foreachRenderableComponents(proc (component: RenderableComponent) {.closure, raises: [].} =
          discard component.update(tree.measureStrategy))
      true)

proc markToRemoveDeadDependencies(self: VisualTree, control: UIControl) {.impl: "visualtree_markToRemoveDeadDependencies".} =
  let key = cast[pointer](control)
  for entry in self.deadDependencies:
    if entry.key == key and cast[pointer](entry.control.lock()) == key:
      return
  self.deadDependencies.add VisualTreeDependency(key: key, control: weak(control))

proc removeDeadDependencies(self: VisualTree) {.impl: "visualtree_removeDeadDependencies".} =
  var i = 0
  while i < self.deadDependencies.len:
    let control = self.deadDependencies[i].control.lock()
    if control != nil:
      let layout = control.getComponent(LayoutComponent)
      if layout != nil:
        layout.removeDeadDependencies()
    inc i
  self.deadDependencies.setLen(0)

proc updateControlCollection(self: VisualTree, control: UIControl) {.impl: "visualtree_updateControlCollection".} =
  if control notin self.controlsToUpdateBack:
    self.controlsToUpdateBack.add control

proc getControlsToUpdate(self: VisualTree): var seq[UIControl] {.impl: "visualtree_getControlsToUpdate".} =
  swap(self.controlsToUpdate, self.controlsToUpdateBack)
  self.controlsToUpdate

proc clearControlsUpdate(self: VisualTree, a0: bool) {.impl: "visualtree_clearControlsUpdate".} =
  self.controlsToUpdate.setLen(0)
  if a0:
    self.controlsToUpdateBack.setLen(0)

proc updateControlCollectionFromRoot(self: VisualTree) {.impl: "visualtree_updateControlCollectionFromRoot".} = self.controlCollectionUpdateFromRoot = true

proc needsControlCollectionUpdateFromRoot(self: VisualTree): bool {.impl: "visualtree_needsControlCollectionUpdateFromRoot".} = self.controlCollectionUpdateFromRoot

proc clearControlCollectionUpdateFromRoot(self: VisualTree) {.impl: "visualtree_clearControlCollectionUpdateFromRoot".} = self.controlCollectionUpdateFromRoot = false

proc removeFromControlCollection(self: VisualTree, control: UIControl) {.impl: "visualtree_removeFromControlCollection".} =
  if control notin self.controlsToRemoveFromCollections:
    self.controlsToRemoveFromCollections.add control

proc getControlsToRemoveFromCollections(self: VisualTree): var seq[UIControl] {.impl: "visualtree_getControlsToRemoveFromCollections".} = self.controlsToRemoveFromCollections

proc clearControlsToRemoveFromCollections(self: VisualTree) {.impl: "visualtree_clearControlsToRemoveFromCollections".} = self.controlsToRemoveFromCollections.setLen(0)

proc updateControlBinds(self: VisualTree, control: UIControl) {.impl: "visualtree_updateControlBinds".} =
  if control notin self.controlsToBind:
    self.controlsToBind.add control

proc getControlsToBind(self: VisualTree): var seq[UIControl] {.impl: "visualtree_getControlsToBind".} = self.controlsToBind

proc updateBindsFromRoot(self: VisualTree) {.impl: "visualtree_updateBindsFromRoot".} = self.bindUpdateFromRoot = true

proc clearControlsToBind(self: VisualTree) {.impl: "visualtree_clearControlsToBind".} = self.controlsToBind.setLen(0)

proc clearBindUpdateFromRoot(self: VisualTree) {.impl: "visualtree_clearBindUpdateFromRoot".} = self.bindUpdateFromRoot = false

proc hasControlsToBind(self: VisualTree): bool {.impl: "visualtree_hasControlsToBind".} = self.bindUpdateFromRoot or self.controlsToBind.len != 0

proc needsControlBindsFromRoot(self: VisualTree): bool {.impl: "visualtree_needsControlBindsFromRoot".} = self.bindUpdateFromRoot
