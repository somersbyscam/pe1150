import api
import ui/core/uicoretypes

proc collectionIndex(flag: int32): int =
  case flag
  of 1: 0
  of 2: 1
  of 0x20: 2
  of 8: 4
  of 0x10: 5
  of 4: 6
  of 0x100: 7
  of 0x40: 8
  of 0x80: 9
  else: 0

proc addSortedToCollection(self: ScreenView, control: UIControl, flag: int32) =
  if control.hasControlCollectionFlag(flag):
    return
  let index = collectionIndex(flag)
  var position = self.controlCollections[index].len
  for i in 0 ..< self.controlCollections[index].len:
    if self.controlCollections[index][i].getZOrder() <= control.getZOrder():
      position = i
      break
  self.controlCollections[index].insert(control.weakRef(), position)
  control.addControlCollectionFlag(flag)

proc deferRemoveFromCollection(self: ScreenView, control: UIControl, flag: int32) =
  if not control.hasControlCollectionFlag(flag):
    return
  let key = addr self.controlCollections[collectionIndex(flag)]
  self.pendingRemovals.mgetOrPut(key, @[]).add control.weakRef()
  control.removeControlCollectionFlag(flag)

const pointerJitter = 5.0'f32

const pixelDeltaPrecision = 0.10000000149011612'f32

const secondsPerNanosecond = 9.999999717180685e-10'f32

proc dispatchEvents(self: ScreenView) =
  while self.eventQueue.len > 0:
    var event = self.eventQueue[0]
    discard self.controller.handleEvent(event)
    self.eventQueue.delete(0)

proc construct(self: ScreenView, nameRegistry: var NameRegistry, keyboardManager: KeyboardManager, controller: ScreenController, visualTree: VisualTree, controlFactory: UIControlFactory, measureStrategy: var UIMeasureStrategy) {.impl: "screenview_construct".} =
  construct(BaseScreen(self))
  self.controlFactory = controlFactory
  self.nameRegistry = addr nameRegistry
  self.controller = controller
  self.visualTree = visualTree
  new(self.renderBatch)
  construct(self.renderBatch[])
  new(self.animationController)
  construct(self.animationController[])
  new(self.layoutManager)
  construct(self.layoutManager[])
  self.focusManager = newFocusManager()
  self.unk18c = 0.30000001192092896'f32
  self.unk190 = 0.30000001192092896'f32
  self.unk1c0 = systemClockNowNs()
  self.unk1c8 = systemClockNowNs()
  self.unk1d8 = 0.05000000074505806'f32
  self.keyboardManager = keyboardManager
  self.measureStrategy = measureStrategy
  self.unk1fc = true
  construct(self.renderingAABB)
  let names = ["button.menu_up", "button.menu_down", "button.menu_left", "button.menu_right", "button.menu_tab_left", "button.menu_tab_right"]
  self.unk6c = int32(nameRegistry.getNameId(names[0]))
  self.unk70 = int32(nameRegistry.getNameId(names[1]))
  self.unk74 = int32(nameRegistry.getNameId(names[2]))
  self.unk78 = int32(nameRegistry.getNameId(names[3]))
  self.unk7c = int32(nameRegistry.getNameId(names[4]))
  self.unk80 = int32(nameRegistry.getNameId(names[5]))
  self.controller.setSuspendInput(false)
  self.setupControlFactoryCallbacks()
  self.passViewCommand()
  self.initSelectedControl()
proc setupControlFactoryCallbacks(self: ScreenView) {.impl: "screenview_setupControlFactoryCallbacks".} =
  let self {.cursor.} = self
  self.controller.setControlFactoryCreateCallback(proc (name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    let count = self.controlCollections[5].len
    for i in 0 ..< count:
      let control = self.controlCollections[5][i]
      let factory = control.getComponent(FactoryComponent)
      if control.getName() == name or factory.getFactoryName() == name:
        discard factory.create(bag, false)
        self.visualTree.addDirtyFlag(UiDirtyFlag(1)))
  self.controller.setControlFactoryDestroyCallback(proc (name: string, target: string) {.closure, raises: [].} =
    let count = self.controlCollections[5].len
    for i in 0 ..< count:
      let control = self.controlCollections[5][i]
      if control.getName() == name:
        let factory = control.getComponent(FactoryComponent)
        if factory != nil:
          factory.destroy(target)
          self.visualTree.addDirtyFlag(UiDirtyFlag(1)))
  self.controller.setControlFactoryDestroyAllCallback(proc (name: string) {.closure, raises: [].} =
    let count = self.controlCollections[5].len
    for i in 0 ..< count:
      let control = self.controlCollections[5][i]
      let factory = control.getComponent(FactoryComponent)
      if control.getName() == name or factory.getFactoryName() == name:
        factory.destroyAll()
        self.visualTree.addDirtyFlag(UiDirtyFlag(1)))

proc flyingItemTarget(control: UIControl, transfer: ContainerScreenControllerItemTransfer, origin: var Vec2): bool =
  if not control.getVisible():
    return false
  let bag = control.getPropertyBag()
  if bagGetString(bag.bag.json, "#collection_name", Util.EMPTY_STRING) == transfer.toCollection:
    for index in transfer.toIndices:
      if bagGetInt(bag.bag.json, "#collection_index", -1) == index:
        if control.getComponent(DataBindingComponent) != nil and control.isVisibleInTree():
          return true
  if bagGetString(bag.bag.json, "#collection_name", Util.EMPTY_STRING) != transfer.fromCollection:
    return false
  if bagGetInt(bag.bag.json, "#collection_index", -1) == transfer.fromIndex:
    let position = control.getPosition()
    origin = Vec2(x: position.x, y: position.y)
  false

proc flyingItemCommand(self: ScreenView, transfer: var ContainerScreenControllerItemTransfer) =
  var origin = Vec2()
  let request = transfer
  let controls = self.visualTree.getControls(proc (control: UIControl): bool {.closure, raises: [].} =
    flyingItemTarget(control, request, origin))
  if self.controlCollections[9].len == 0 or controls.len == 0:
    return
  let bag = self.controlCollections[9][0].getPropertyBag()
  bagSet(bag, "flying_item_count", int32(controls.len))
  bagSet(bag, "flying_item_id_aux", transfer.itemId)
  bagSet(bag, "flying_item_custom_color", transfer.color)
  bagSet(bag, "flying_item_origin_position_x", origin.x)
  bagSet(bag, "flying_item_origin_position_y", origin.y)
  for i in 0 ..< controls.len:
    let position = controls[i].getPosition()
    bagSet(bag, "flying_item_destination_position_x" & $int32(i), position.x)
    bagSet(bag, "flying_item_destination_position_y" & $int32(i), position.y)

proc switchTabCommand(self: ScreenView, request: var ScreenViewTabSwitch) =
  request.found = false
  let registry = self.nameRegistry
  var tabs = self.visualTree.getVisibleControls(proc (control: UIControl): bool {.closure, raises: [].} =
    let toggle = control.getComponent(ToggleComponent)
    toggle != nil and toggle.getToggleGroup() == registry[].getNameId("navigation_tab"))
  for control in tabs:
    let group = control.getComponent(ToggleComponent).getGroupIndex()
    if request.index == group:
      request.found = true
      self.switchTabToTargetIndex(tabs, group)
      return
  if request.found:
    self.switchTabToTargetIndex(tabs, request.index)

proc focusGridItemCommand(self: ScreenView, name: string, index: int32) =
  let grid = self.visualTree.getFirstVisibleControl(proc (control: UIControl): bool {.closure, raises: [].} =
    let component = control.getComponent(GridComponent)
    component != nil and component.getCollectionName() == name)
  if grid == nil:
    return
  let gridTree = newVisualTree()
  gridTree.initRootControl(grid)
  let item = gridTree.getFirstVisibleControl(proc (control: UIControl): bool {.closure, raises: [].} =
    let component = control.getComponent(GridItemComponent)
    component != nil and component.getCollectionIndex() == index)
  if item == nil:
    return
  let itemTree = newVisualTree()
  itemTree.initRootControl(item)
  let target = itemTree.getFirstVisibleControl(proc (control: UIControl): bool {.closure, raises: [].} =
    if not control.getEnabled() or not control.areAllAncestorsEnabled():
      return false
    let focus = control.getComponent(FocusComponent)
    focus != nil and focus.getFocusEnabled())
  if target != nil and self.focusManager.getFocusedControl() != target:
    if self.focusManager.setFocusControl(target):
      self.updateFocusControl(true)

proc passViewCommand(self: ScreenView) {.impl: "screenview_passViewCommand".} =
  let self {.cursor.} = self
  var command: ScreenViewCommand
  command.flyingItem = proc (transfer: var ContainerScreenControllerItemTransfer) {.closure, raises: [].} =
    self.flyingItemCommand(transfer)
  command.switchTab = proc (request: var ScreenViewTabSwitch) {.closure, raises: [].} =
    self.switchTabCommand(request)
  command.showKeyboard = proc () {.closure, raises: [].} =
    self.unk1e0 = true
    self.unk1e1 = true
    self.updateKeyboardVisibility()
  command.hideKeyboard = proc () {.closure, raises: [].} =
    self.unk1e0 = false
    self.unk1e1 = true
    self.updateKeyboardVisibility()
  command.selectControl = proc (name: string) {.closure, raises: [].} =
    let control = self.visualTree.getControlByName(name)
    if control != nil:
      self.selectControl(control)
  command.setSelectedText = proc (text: string) {.closure, raises: [].} =
    if self.unk144:
      let control = self.selectedControl.lock()
      if control != nil:
        let edit = control.getComponent(TextEditComponent)
        if edit != nil:
          edit.setText(text)
  command.focusHasAncestor = proc (name: string): bool {.closure, raises: [].} =
    let focused = self.focusedControl.lock()
    if focused == nil:
      return false
    focused.getAncestorWhere(proc (control: UIControl): bool {.closure, raises: [].} =
      control.getName() == name) != nil
  command.scrollToControl = proc (name: string) {.closure, raises: [].} =
    let controls = self.visualTree.getVisibleControls(proc (control: UIControl): bool {.closure, raises: [].} =
      control.getName() == name)
    if controls.len == 1:
      self.adjustScrollToFocusedControl(controls[0])
  command.focusGridItem = proc (name: string, index: int32) {.closure, raises: [].} =
    self.focusGridItemCommand(name, index)
  self.controller.setViewCommand(command)

proc initSelectedControl(self: ScreenView) {.impl: "screenview_initSelectedControl".} =
  let control = self.controlFactory.getInitSelectedControl().lock()
  if control != nil:
    self.selectControl(control)

proc destruct(self: ScreenView) {.impl: "screenview_destruct".} =
  self.deselectControl()
  self.stickCardinals.clear()
  self.focusedControl.reset()
  if self.focusManager != nil:
    destruct(self.focusManager)
  self.focusManager = nil
  self.layoutManager = nil
  self.selectedControl.reset()
  self.buttonUpLists.clear()
  if self.animationController != nil:
    destruct(self.animationController[])
  self.animationController = nil
  if self.renderBatch != nil:
    destruct(self.renderBatch[])
  self.renderBatch = nil
  self.pendingRemovals.clear()
  for i in countdown(9, 0):
    self.controlCollections[i].setLen(0)
  if self.visualTree != nil:
    self.visualTree.destruct()
  self.visualTree = nil
  self.controller = nil
  self.eventQueue.setLen(0)
  self.controlFactory = nil
  BaseScreen_destruct(self)

proc deselectControl(self: ScreenView) {.impl: "screenview_deselectControl".} =
  if self.unk144:
    let control = self.selectedControl.lock()
    if control != nil:
      let edit = control.getComponent(TextEditComponent)
      if edit != nil and edit.canBeDeselected():
        edit.deselectControl()
        control.setSelected(false)
        self.unk144 = false
        let id = edit.getTextEditComponentId()
        let index = edit.getCollectionIndex()
        let bag = edit.getLabelPropertyBag()
        self.fireTextChangedEvent(true, TextCharEventResult(0), id, index, bag)
        self.selectedControl.reset()
  self.unk1e0 = false
  self.unk1e1 = true
  self.updateKeyboardVisibility()
  self.controller.setSuspendInput(false)

proc setSize(self: ScreenView, size: Vec2) {.impl: "screenview_setSize".} =
  self.size = size

proc resize(self: ScreenView) {.impl: "screenview_resize".} =
  self.focusManager.setSize(self.size)
  self.layoutManager[].setSize(GlmVec2(x: self.size.x, y: self.size.y))
  self.visualTree.addDirtyFlag(UiDirtyFlag(5))
  self.visualTree.updateControlCollectionFromRoot()
  ScreenView_handleDirtyVisualTree(self, true)

proc handleDirtyVisualTree(self: ScreenView, force: bool) {.impl: "screenview_handleDirtyVisualTree".} =
  if not self.visualTree.getDirty():
    return
  let initialFocus = self.focusManager.getFocusedControl()
  if self.visualTree.getDirty(UiDirtyFlag(1)):
    self.visualTree.removeDirtyFlag(UiDirtyFlag(1))
    self.visualTree.updateBindsFromRoot()
  var updated = false
  while self.visualTree.hasControlsToUpdate() or self.visualTree.hasControlsToBind() or
      self.visualTree.getDirty(UiDirtyFlag(2)) or self.visualTree.getDirty(UiDirtyFlag(4)):
    if self.visualTree.hasControlsToUpdate():
      let changed = self.updateControlCollections(false)
      updated = updated or changed
    if self.visualTree.getDirty(UiDirtyFlag(2)):
      self.visualTree.removeDirtyFlag(UiDirtyFlag(2))
      if initialFocus == self.focusManager.getFocusedControl():
        self.selectNextFocusObject(UiCardinalDirection(0))
    if self.visualTree.getDirty(UiDirtyFlag(1)):
      self.visualTree.removeDirtyFlag(UiDirtyFlag(1))
      self.visualTree.updateBindsFromRoot()
    if self.visualTree.hasControlsToBind():
      self.bindData()
    while self.visualTree.hasControlsToUpdate():
      let changed = self.updateControlCollections(false)
      self.visualTree.updateBindsFromRoot()
      self.bindData()
      updated = updated or changed
    self.updateMeasureStrategy(self.measureStrategy)
    if self.visualTree.getDirty(UiDirtyFlag(4)) and self.layoutManager[].update(self.visualTree) == 0:
      self.visualTree.removeDirtyFlag(UiDirtyFlag(4))
      self.visualTree.addDirtyFlag(UiDirtyFlag(8))
    self.updateMeasureStrategy(self.measureStrategy)
    let pending = self.visualTree.getDirty(UiDirtyFlag(1)) or self.visualTree.hasControlsToUpdate()
    if updated:
      self.updateFocusControl(force)
      if not pending and (self.visualTree.getDirty(UiDirtyFlag(1)) or self.visualTree.hasControlsToUpdate()):
        break
    if self.visualTree.getDirty(UiDirtyFlag(1)):
      self.visualTree.removeDirtyFlag(UiDirtyFlag(1))
      self.visualTree.updateBindsFromRoot()
  if self.visualTree.getDirty(UiDirtyFlag(8)):
    self.visualTree.removeDirtyFlag(UiDirtyFlag(8))
    self.notifyLayoutChange()
  self.focusManager.requestFocusReset(false)
  self.visualTree.setDirty(false)
  discard self.handleScreenViewRefresh()
  if self.focusManager.hasRequestedFocusReset():
    self.updateFocusControl(true)
    self.visualTree.addDirtyFlag(UiDirtyFlag(1))

proc onSetKeyboardHeight(self: ScreenView, height: float32) {.impl: "screenview_onSetKeyboardHeight".} =
  self.setKeyboardHeight(height)

proc setKeyboardHeight(self: ScreenView, height: float32) {.impl: "screenview_setKeyboardHeight".} =
  let root = self.visualTree.getRootControl()
  let position = root.getParentRelativePosition()
  var moved = position
  if not (height > 0.0'f32):
    moved.y = 0.0'f32
  elif self.unk144:
    let control = self.selectedControl.lock()
    var bottom = 0.0'f32
    let edit = control.getComponent(TextEditComponent)
    if edit != nil:
      let textPos = edit.getTextPos()
      bottom = textPos.y + edit.getCaretHeightOffset()
    if not (bottom >= 0.0'f32):
      moved.y = 0.0'f32
    let visible = float32(ftoi(self.size.y)) - height
    if visible < bottom:
      moved.y = (-2.0'f32 - bottom) + visible + moved.y
  if fne(position.x, moved.x) or fne(position.y, moved.y):
    root.setParentRelativePosition(moved)
    self.visualTree.setDirty(true)
  if fne(height, self.unk1dc):
    self.unk1dc = height
    self.visualTree.addDirtyFlag(UiDirtyFlag(4))

proc onFocusLost(self: ScreenView) {.impl: "screenview_onFocusLost".} =
  discard

proc onInternetUpdate(self: ScreenView) {.impl: "screenview_onInternetUpdate".} =
  self.bindData()

proc bindData(self: ScreenView) {.impl: "screenview_bindData".} =
  if self.visualTree.needsControlBindsFromRoot():
    self.visualTree.clearControlsToBind()
    self.visualTree.updateControlBinds(self.visualTree.getRootControl())
    self.visualTree.clearBindUpdateFromRoot()
  let controls = self.visualTree.getControlsToBind()
  self.visualTree.clearControlsToBind()
  let controller = self.controller
  for control in controls:
    let binding = control.getComponent(DataBindingComponent)
    if binding != nil:
      binding.bindHighPriorityBinds(controller, control.isVisibleInTree())
    control.applyToChildren2(proc (child: UIControl) {.closure, raises: [].} =
      let childBinding = child.getComponent(DataBindingComponent)
      if childBinding != nil:
        childBinding.bindHighPriorityBinds(controller, child.isVisibleInTree()))
  if not self.visualTree.hasControlsToUpdate():
    for control in controls:
      let binding = control.getComponent(DataBindingComponent)
      if binding != nil:
        binding.bindLowPriorityBinds(controller, control.isVisibleInTree())
      control.applyToChildren2(proc (child: UIControl) {.closure, raises: [].} =
        let childBinding = child.getComponent(DataBindingComponent)
        if childBinding != nil:
          childBinding.bindLowPriorityBinds(controller, child.isVisibleInTree()))
  else:
    for control in controls:
      self.visualTree.updateControlBinds(control)

proc terminate(self: ScreenView) {.impl: "screenview_terminate".} =
  self.controller.onTerminate()

proc onFocusGained(self: ScreenView) {.impl: "screenview_onFocusGained".} =
  self.focusManager.setSize(self.size)
  self.layoutManager[].setSize(GlmVec2(x: self.size.x, y: self.size.y))
  self.visualTree.addDirtyFlag(UiDirtyFlag(5))
  self.visualTree.updateControlCollectionFromRoot()
  ScreenView_handleDirtyVisualTree(self, true)
  self.visualTree.setClearPersistantMeshes(true)
  self.unk1c0 = self.unk1c8
  self.unk1c8 = systemClockNowNs()
  self.unk1d0 = (self.unk1c8 -% self.unk1c0) +% self.unk1d0
  let delta = float32(self.unk1d0) * secondsPerNanosecond
  let step = MceTimeStep(dt: delta, dtSquared: delta * delta, resumed: true, startTime: self.unk1c0)
  var events: seq[ScreenEvent]
  let fixedChanged = self.animationController[].tickFixedTimestep(step, events)
  let renderChanged = self.animationController[].tickRenderTimestep(step, events)
  self.unk1d0 = 0
  if fixedChanged or renderChanged:
    self.visualTree.updateControlCollectionFromRoot()
  for event in events:
    self.eventQueue.add event
  ScreenView_handleDirtyVisualTree(self, true)
  if cast[uint32](int32(self.inputMode) -% 3) < 2'u32:
    self.resetDirection()
    self.defaultFocusImpact = FocusImpact(1)
    if int32(self.holoInputMode) != 2:
      self.focusManager.setActive(true)
    self.defaultFocusImpact = FocusImpact(0)
    self.focusManager.validateFocusControl()
    self.updateFocusControl(false)
    ScreenView_handleDirtyVisualTree(self, true)
  self.controller.onOpen()
  self.notifyLayoutChange()
  self.visualTree.addDirtyFlag(UiDirtyFlag(1))

proc resetDirection(self: ScreenView) {.impl: "screenview_resetDirection".} =
  for i in 0 ..< 4:
    self.stickDirections[i] = Vec2()

proc updateFocusActivationState(self: ScreenView) {.impl: "screenview_updateFocusActivationState".} =
  if int32(self.defaultFocusImpact) == 2:
    self.focusManager.setActive(false)
  elif int32(self.defaultFocusImpact) == 1:
    if not (cast[uint32](int32(self.inputMode) -% 3) < 2'u32 and int32(self.holoInputMode) == 2):
      self.focusManager.setActive(true)
  self.defaultFocusImpact = FocusImpact(0)

proc updateFocusControl(self: ScreenView, force: bool) {.impl: "screenview_updateFocusControl".} =
  if self.focusManager == nil:
    return
  let current = self.focusedControl.lock()
  let focused = self.focusManager.getFocusedControl()
  if (current != focused or force) and not self.unk144:
    var context: ScreenInputContext
    construct(context)
    if self.focusManager.isActive() and focused != nil:
      self.adjustScrollToFocusedControl(focused)
      let position = focused.getPosition()
      let size = focused.getSize()
      let center = GlmVec2(x: size.x * 0.5'f32 + position.x, y: 0.5'f32 * size.y + position.y)
      var handled = false
      for collection in [1, 7]:
        var i = 0
        while i < self.controlCollections[collection].len:
          let input = self.controlCollections[collection][i].getComponent(InputComponent)
          if input != nil:
            handled = input.handleFocusLocation(self.visualTree, self.animationController[], context, center, handled)
          inc i
    self.processEvents(context)
    if focused == nil:
      self.focusedControl.reset()
    else:
      self.focusedControl = weak(focused.weakRef())

proc notifyLayoutChange(self: ScreenView) {.impl: "screenview_notifyLayoutChange".} =
  var i = 0
  while i < self.controlCollections[2].len:
    self.controlCollections[2][i].notifyLayoutChange()
    inc i

proc onGameEventNotification(self: ScreenView, notification: UiGameEventNotification) {.impl: "screenview_onGameEventNotification".} =
  self.controller.handleGameEventNotification(notification)

proc update(self: ScreenView) {.impl: "screenview_update".} =
  self.updateMeasureStrategy(self.measureStrategy)
  self.updateFocusActivationState()
  let dirty = self.controller.tick()
  self.visualTree.addDirtyFlag(UiDirtyFlag(cast[int32](dirty)))
  self.bindAlwaysBinds()
  self.processControllerDirection(DirectionId(0))
  self.processControllerDirection(DirectionId(1))
  let now = float32(getTimeS())
  self.unk54 = now - self.unk50
  self.unk50 = now
  if self.unk4c:
    self.sendPointerHeldEvents()
  self.dispatchEvents()
  if self.layoutManager[].hasDelayedLayout():
    self.layoutManager[].processDelayedLayout()
  ScreenView_handleDirtyVisualTree(self, true)
  self.visualTree.removeDeadDependencies()
  self.unk1bc = false
  self.updateKeyboardVisibility()
  self.unk1fc = true

proc updateMeasureStrategy(self: ScreenView, strategy: var UIMeasureStrategy) {.impl: "screenview_updateMeasureStrategy".} =
  let measure = strategy
  var i = 0
  while i < self.controlCollections[8].len:
    self.controlCollections[8][i].foreachRenderableComponents(proc (component: RenderableComponent) {.closure, raises: [].} =
      discard component.update(measure))
    inc i

proc bindAlwaysBinds(self: ScreenView) {.impl: "screenview_bindAlwaysBinds".} =
  var i = 0
  while i < self.controlCollections[0].len:
    let control = self.controlCollections[0][i]
    let binding = control.getComponent(DataBindingComponent)
    binding.bindAlwaysBinds(self.controller, control.isVisibleInTree())
    inc i

proc processControllerDirection(self: ScreenView, direction: DirectionId) {.impl: "screenview_processControllerDirection".} =
  if not self.unk1fc:
    return
  let now = getTimeMs()
  let stick = int32(direction)
  let cardinal = int32(self.getControllerDirection(direction))
  let previous = self.stickCardinals.mgetOrPut(stick, 0'i32)
  let lastChange = self.unk184
  let lastRepeat = self.unk188
  var magnitude = 0.0'f32
  if cardinal == 3 or cardinal == 4:
    magnitude = self.stickDirections[stick].x
  elif cardinal == 1 or cardinal == 2:
    magnitude = self.stickDirections[stick].y
  if stick == 0 and (cardinal == 3 or cardinal == 4):
    let focused = self.focusedControl.lock()
    if focused != nil and focused.getComponent(SliderComponent) != nil:
      return
  if cardinal == 0 or previous != cardinal or not (abs(magnitude) >= 0.800000011920929'f32):
    if previous != cardinal:
      if (stick == 0 and cardinal != 0) or cardinal == 4 or cardinal == 2:
        self.selectNextFocusObject(UiCardinalDirection(cardinal))
      self.unk184 = now
  elif 0xf9 < now -% lastChange and 0x41 < now -% lastRepeat:
    if stick == 0 or cardinal == 4 or cardinal == 2:
      self.selectNextFocusObject(UiCardinalDirection(cardinal))
    self.unk188 = now
  self.stickCardinals[stick] = cardinal

proc sendPointerHeldEvents(self: ScreenView) {.impl: "screenview_sendPointerHeldEvents".} =
  self.unk44 = self.unk44 - self.unk54
  if not (self.unk44 >= 0.0'f32) or self.unk1bc:
    var event: ScreenEvent
    construct(event)
    event.unk1c = false
    event.kind = 4
    event.data[0x10] = uint8(pointerJitter < abs(self.unk40 - self.pointerLocation.y) or pointerJitter < abs(self.unk3c - self.pointerLocation.x))
    var context: ScreenInputContext
    construct(context)
    context.enqueueEvent(event)
    self.processEvents(context)
    self.unk44 = self.unk48
    self.visualTree.addDirtyFlag(UiDirtyFlag(1))

proc sendAnimationEvents(self: ScreenView) {.impl: "screenview_sendAnimationEvents".} =
  self.dispatchEvents()

proc updateKeyboardVisibility(self: ScreenView) {.impl: "screenview_updateKeyboardVisibility".} =
  if not self.unk144:
    self.unk1e0 = false
  else:
    let control = self.selectedControl.lock()
    if control != nil:
      let edit = control.getComponent(TextEditComponent)
      if edit != nil:
        edit.updateCaretBlink(self.unk54)
  if self.unk1e1:
    if not self.unk1e0 or not self.unk144:
      self.keyboardManager.disableKeyboard()
      self.setKeyboardHeight(0.0'f32)
    else:
      let control = self.selectedControl.lock()
      if control != nil:
        let edit = control.getComponent(TextEditComponent)
        if edit != nil:
          let position = control.getPosition()
          let below = Vec2(x: position.x, y: position.y + control.getSize().y)
          let text = edit.getText()
          let maxLength = edit.getMaxLength()
          let numbersOnly = edit.isNumbersOnly()
          let newline = edit.getEnabledNewline()
          self.keyboardManager.enableKeyboard(text, cast[int32](maxLength), true, numbersOnly, newline, self.getScreenPosFromClient(below))
    self.unk1e1 = false
  if self.unk1e0:
    self.setKeyboardHeight(self.keyboardManager.getKeyboardHeight())

proc render(self: ScreenView, context: var ScreenContext) {.impl: "screenview_render".} =
  self.setupForRendering(context)
  ScreenView_setupAndRender(self, context.uiScreenContext)
  self.cleanupForRendering(context)

proc setupAndRender(self: ScreenView, context: var UIScreenContext) {.impl: "screenview_setupAndRender".} =
  self.update()
  self.unk1c0 = self.unk1c8
  self.unk1c8 = systemClockNowNs()
  let elapsed = self.unk1c8 -% self.unk1c0
  let fixedDt = self.unk1d8
  let stepNs = ftoi64(1000000000.0'f32 * fixedDt)
  let limit = stepNs *% 5
  let delta = if elapsed >= limit: limit else: elapsed
  let accumulated = self.unk1d0 +% delta
  self.unk1d0 = accumulated
  var step = MceTimeStep(dt: fixedDt, dtSquared: fixedDt * fixedDt)
  var events: seq[ScreenEvent]
  var changed = false
  if accumulated >= stepNs:
    while true:
      self.unk1d0 = self.unk1d0 -% stepNs
      if self.animationController[].tickFixedTimestep(step, events):
        changed = true
      if not (self.unk1d0 >= stepNs):
        break
  else:

    step.remainder = float32(accumulated) * secondsPerNanosecond
    step.alpha = step.remainder / fixedDt
    if self.animationController[].tickFixedTimestep(step, events):
      changed = true
  let renderDt = float32(delta) * secondsPerNanosecond
  let renderStep = MceTimeStep(dt: renderDt, dtSquared: renderDt * renderDt)
  if self.animationController[].tickRenderTimestep(renderStep, events) or changed:
    self.visualTree.updateControlCollectionFromRoot()
  for event in events:
    self.eventQueue.add event
  if self.visualTree.getClearPersistantMeshes():
    context.renderContext.removePersistentMeshes()
    self.visualTree.setClearPersistantMeshes(false)
  context.renderContext.resetStencilRef()
  self.renderBatch[].update(self.visualTree.getRootControl(), context.renderContext)
  var area: RectangleArea
  construct(area)
  self.renderBatches(context.renderContext, self.renderBatch[], area, renderDt)
  if area.isEmpty():
    var empty: RectangleArea
    construct(empty)
    self.renderingAABB = empty
  else:

    let rx = rcpss(self.size.x)
    let ry = rcpss(self.size.y)
    let nx = (1.0'f32 - self.size.x * rx) * rx + rx
    let ny = (1.0'f32 - self.size.y * ry) * ry + ry
    self.renderingAABB.x0 = nx * area.x0
    self.renderingAABB.x1 = nx * area.x1
    self.renderingAABB.y0 = ny * area.y0
    self.renderingAABB.y1 = ny * area.y1
  context.renderContext.resetStencilRef()

proc renderBatches(self: ScreenView, context: var UIRenderContext, batch: var ScreenRenderBatch, area: var RectangleArea, alpha: float32) {.impl: "screenview_renderBatches".} =
  for entry in batch.batches.mitems:
    var clip: RectangleArea
    construct(clip, entry.clippingState.unk0, entry.clippingState.unk4, entry.clippingState.unk8, entry.clippingState.unkc, true)
    let filled = entry.spriteInstances.len != 0 or entry.customRenderInstances.len != 0 or entry.textInstances.len != 0
    if filled and entry.clippingState.enabled:
      context.increaseStencilRef()
      context.fillRectangleStencil(clip)
      if entry.clippingState.unk11:
        context.enableScissorTest(clip)
    if entry.spriteInstances.len != 0:
      for sprite in entry.spriteInstances:
        sprite.render(context)
        self.growRenderAABB(UIComponent(sprite.get).getOwner(), area)
      context.flushImages(entry.color, entry.unkc, entry.unk34)
    if entry.customRenderInstances.len != 0:
      entry.begin(context)
      if entry.unk50:
        for custom in entry.customRenderInstances:
          var bounds: RectangleArea
          construct(bounds)
          custom.render(context, cast[int32](entry.unk54), bounds)
          if not bounds.isEmpty():
            area = area.unionRects(bounds)
      entry.`end`(context)
    if entry.textInstances.len != 0:
      context.setTextAlpha(entry.unkc)
      for text in entry.textInstances:
        text.render(context)
        self.growRenderAABB(UIComponent(text.get).getOwner(), area)
      context.flushText(alpha)
    if filled and entry.clippingState.enabled:
      context.decreaseStencilRef()
      context.fillRectangleStencil(clip)
      if entry.clippingState.unk11:
        context.disableScissorTest()
  if ScreenView.sRenderDebugControls:
    self.debugRenderControl(context, self.visualTree.getRootControl())
    context.flushText(alpha)
  batch.batches.setLen(0)
  batch.renderControls.setLen(0)

proc applyInput(self: ScreenView, alpha: float32) {.impl: "screenview_applyInput".} =
  if int32(self.inputMode) != 2:
    self.handleStickScrolling(DirectionId(3))
    self.handleSliderMovement()
    self.lastInputTime = getTimeS()

proc handleStickScrolling(self: ScreenView, direction: DirectionId) {.impl: "screenview_handleStickScrolling".} =
  var context: ScreenInputContext
  construct(context)
  let stick = int32(direction)
  var value = GlmVec2(x: self.stickDirections[stick].x, y: self.stickDirections[stick].y)
  if stick == 3:
    let elapsed = float32(getTimeS() - self.lastInputTime)
    let scale = if 0.5'f32 < elapsed: 0.0'f32 else: elapsed * 20.0'f32
    value.x = value.x * scale
    value.y = scale * value.y
  let focused = self.focusedControl.lock()
  if focused != nil and focused.getHover():
    let scrollOwner = focused.getAncestorWhere(proc (control: UIControl): bool {.closure, raises: [].} =
      control.getComponent(ScrollViewComponent) != nil)
    if scrollOwner != nil:
      let position = scrollOwner.getPosition()
      let size = scrollOwner.getSize()
      let center = GlmVec2(x: size.x * 0.5'f32 + position.x, y: 0.5'f32 * size.y + position.y)
      let scroll = scrollOwner.getComponent(ScrollViewComponent)
      if scroll != nil:
        discard scroll.handleScrollDirection(self.visualTree, self.animationController[], context, center, value, false)
    self.processEvents(context)
    return
  let modalRoot = self.focusManager.getCurrentModalRoot()
  let modalInput = modalRoot.getComponent(InputComponent)
  let inlineModal = modalInput != nil and modalInput.getInlineModal()
  let pointer = GlmVec2(x: self.pointerLocation.x, y: self.pointerLocation.y)
  var handled = false
  let count = self.controlCollections[2].len
  for i in 0 ..< count:
    let control = self.controlCollections[2][i]
    if not inlineModal and control.getModalAncestor() != modalRoot:
      continue
    let scroll = control.getComponent(ScrollViewComponent)
    if scroll != nil:
      handled = scroll.handleScrollDirection(self.visualTree, self.animationController[], context, pointer, value, handled)
  self.processEvents(context)

proc handleSliderMovement(self: ScreenView) {.impl: "screenview_handleSliderMovement".} =
  let control = self.focusedControl.lock()
  if control == nil:
    return
  if control.getComponent(SliderComponent) == nil:
    return
  var context: ScreenInputContext
  construct(context)
  var value = GlmVec2(x: self.stickDirections[0].x, y: self.stickDirections[0].y)
  let elapsed = float32(getTimeS() - self.lastInputTime)
  let scale = if 0.5'f32 < elapsed: 0.0'f32 else: elapsed * 20.0'f32
  value.x = value.x * scale
  value.y = scale * value.y
  let input = control.getComponent(InputComponent)
  if input.handleControllerDirection(self.visualTree, self.animationController[], context, DirectionId(0), value, false):
    self.unk1fc = false
  self.processEvents(context)

proc getJoystickScrollingDeltaTime(self: ScreenView): float32 {.impl: "screenview_getJoystickScrollingDeltaTime".} =
  let elapsed = float32(getTimeS() - self.lastInputTime)
  result = if 0.5'f32 < elapsed: 0.0'f32 else: elapsed

proc getFocusedControl(self: ScreenView): UIControl {.impl: "screenview_getFocusedControl".} =
  self.focusedControl.lock()

proc processEvents(self: ScreenView, context: var ScreenInputContext) {.impl: "screenview_processEvents".} =
  var pending = context.getEventQueue()
  var forwarded: seq[ScreenEvent]
  for event in pending:
    if event.kind == 1:
      self.forwardEventToAnimationControls(event)
    if event.unk1c:
      ScreenView_handleControlEvent(self, event)
    else:
      forwarded.add event
  for event in forwarded:
    var current = event
    let flags = self.controller.handleEvent(current)
    if (flags and 8) != 0:
      self.deselectControl()
      self.updateKeyboardVisibility()
      self.handlePointerLocation(Vec2(x: self.unk3c, y: self.unk40), FocusImpact(0), true)
      discard self.focusManager.doesPositionIntersectFocusedControl(Vec2(x: self.unk3c, y: self.unk40))
      break
    if (flags and 2) == 0:
      if (flags and 4) != 0:
        self.unk4c = false
    else:
      self.unk4c = true
      self.unk44 = 0.30000001192092896'f32
      self.unk3c = self.pointerLocation.x
      self.unk40 = self.pointerLocation.y
      self.unk48 = self.controller.getCallbackInterval()
    let dirty = if (flags and 7) != 0: 1'i32 else: int32((flags shr 3) and 1)
    self.visualTree.addDirtyFlag(UiDirtyFlag(dirty))

proc handleInputModeChanged(self: ScreenView, mode: InputMode) {.impl: "screenview_handleInputModeChanged".} =
  self.inputMode = mode
  var event: ScreenEvent
  construct(event)
  event.kind = 7
  cast[ptr int32](addr event.data[0])[] = int32(mode)
  var context: ScreenInputContext
  construct(context)
  context.enqueueEvent(event)
  var i = 0
  while i < self.controlCollections[1].len:
    let input = self.controlCollections[1][i].getComponent(InputComponent)
    if input != nil:
      input.handleInputModeChange(self.visualTree, self.animationController[], context, mode)
    inc i
  self.processEvents(context)

proc shouldSuppressActivateFocus(self: ScreenView): bool {.impl: "screenview_shouldSuppressActivateFocus".} =
  cast[uint32](int32(self.inputMode) -% 3) < 2'u32 and int32(self.holoInputMode) == 2

proc handleHoloInputModeChanged(self: ScreenView, mode: HoloUIInputMode) {.impl: "screenview_handleHoloInputModeChanged".} =
  self.holoInputMode = mode
  var event: ScreenEvent
  construct(event)
  event.kind = 8
  cast[ptr int32](addr event.data[0])[] = int32(mode)
  var context: ScreenInputContext
  construct(context)
  context.enqueueEvent(event)
  var i = 0
  while i < self.controlCollections[1].len:
    let input = self.controlCollections[1][i].getComponent(InputComponent)
    if input != nil:
      input.handleHoloInputModeChange(self.visualTree, self.animationController[], context, mode)
    inc i
  if cast[uint32](int32(self.inputMode) -% 3) < 2'u32 and int32(self.holoInputMode) != 2:
    self.focusManager.setActive(true)
  else:
    self.focusManager.setActive(false)
  self.processEvents(context)

proc handleButtonEvent(self: ScreenView, button: int16, state: ButtonState, focusImpact: FocusImpact) {.impl: "screenview_handleButtonEvent".} =
  if int32(focusImpact) != 0:
    self.defaultFocusImpact = focusImpact
  var context: ScreenInputContext
  construct(context)
  let released = int32(state) == 0
  let pointer = GlmVec2(x: self.pointerLocation.x, y: self.pointerLocation.y)
  if released and self.unk144:
    let handled = self.updateSelectedControl(context, button, ButtonState(0))
    let selected = self.selectedControl.lock()
    let edit = if selected == nil: nil else: selected.getComponent(TextEditComponent)
    if not handled:
      if edit == nil or edit.canBeDeselected():
        self.deselectControl()
      else:
        let cancel = self.nameRegistry[].getNameId("button.menu_cancel")
        let select = self.nameRegistry[].getNameId("button.menu_select")
        if cancel == button or select == button:
          self.deselectControl()
        else:
          self.processEvents(context)
          return
    elif edit == nil or edit.canBeDeselected():
      self.processEvents(context)
      return
  var claimed = false
  if released and self.buttonUpLists.contains(button):
    let reserved = self.buttonUpLists.getOrDefault(button)
    for entry in reserved:
      let control = entry.lock()
      if control != nil:
        let input = control.getComponent(InputComponent)
        if input != nil:
          claimed = input.handleButtonEvent(self.visualTree, self.animationController[], context, button, ButtonState(0), pointer, self.inputMode)
      if claimed:
        break
    self.buttonUpLists.del(button)
  if not claimed:
    let count = self.controlCollections[1].len
    for i in 0 ..< count:
      let control = self.controlCollections[1][i]
      let input = control.getComponent(InputComponent)
      if input == nil:
        continue
      if released and self.unk144 and control == self.selectedControl.lock():
        continue
      let before = control.getSelected()
      let handled = input.handleButtonEvent(self.visualTree, self.animationController[], context, button, state, pointer, self.inputMode)
      if handled:
        if released:
          for editable in self.controlCollections[6]:
            if editable == control:
              if before != control.getSelected():
                self.selectControl(control)
              break
        break
  let listenerCount = self.controlCollections[7].len
  for i in 0 ..< listenerCount:
    let input = self.controlCollections[7][i].getComponent(InputComponent)
    if input != nil:
      discard input.handleButtonEvent(self.visualTree, self.animationController[], context, button, state, pointer, self.inputMode)
  self.prepResevedButtonUpLists(context)
  self.processEvents(context)

proc updateSelectedControl(self: ScreenView, context: var ScreenInputContext, button: int16, state: ButtonState): bool {.impl: "screenview_updateSelectedControl".} =
  if self.unk144:
    let control = self.selectedControl.lock()
    let input = control.getComponent(InputComponent)
    if input != nil:
      let before = control.getSelected()
      if input.handleButtonEvent(self.visualTree, self.animationController[], context, button, state,
          GlmVec2(x: self.pointerLocation.x, y: self.pointerLocation.y), self.inputMode):
        result = true
        if before != control.getSelected():
          self.deselectControl()

proc checkIsTextEditControl(self: ScreenView, control: UIControl): bool {.impl: "screenview_checkIsTextEditControl".} =
  for entry in self.controlCollections[6]:
    if entry == control:
      return true

proc selectControl(self: ScreenView, control: UIControl) {.impl: "screenview_selectControl".} =
  if control.getEnabled() and control.areAllAncestorsEnabled():
    self.selectedControl = weak(control.weakRef())
    self.unk144 = true
    self.controller.setSuspendInput(true)
    let edit = control.getComponent(TextEditComponent)
    if edit != nil:
      edit.selectControl()
      control.setSelected(true)
      self.unk1e0 = true
      self.unk1e1 = true

proc reservedBefore(a, b: WeakRef[UIControl]): bool =
  let first = a.lock()
  if first == nil:
    return false
  let second = b.lock()
  if second == nil:
    return true
  first.getZOrder() > second.getZOrder()

proc prepResevedButtonUpLists(self: ScreenView, context: var ScreenInputContext) {.impl: "screenview_prepResevedButtonUpLists".} =
  for request in context.getButtonUpRightOfFirstRefusalRequests():
    if self.buttonUpLists.contains(request.buttonId):
      self.buttonUpLists.mgetOrPut(request.buttonId, @[]).add request.control
    else:
      self.buttonUpLists[request.buttonId] = @[request.control]
  for list in self.buttonUpLists.mvalues:
    stdSort(list, reservedBefore)

proc handleRawInputEvent(self: ScreenView, id: int32, inputType: RawInputType, state: ButtonState, a3: bool) {.impl: "screenview_handleRawInputEvent".} =
  var context: ScreenInputContext
  construct(context)
  var event: ScreenEvent
  construct(event)
  event.kind = 0xf
  cast[ptr int32](addr event.data[0])[] = id
  event.data[4] = uint8(int32(inputType) and 0xff)
  event.data[5] = uint8(int32(state) and 0xff)
  event.data[6] = uint8(a3)
  context.enqueueEvent(event)
  self.processEvents(context)

proc handlePointerLocation(self: ScreenView, pos: Vec2, a1: bool, focusImpact: FocusImpact): bool {.impl: "screenview_handlePointerLocation".} =
  self.handlePointerLocation(pos, focusImpact, a1)
  result = self.focusManager.doesPositionIntersectFocusedControl(pos)

proc handlePointerLocation(self: ScreenView, pos: Vec2, focusImpact: FocusImpact, a2: bool) {.impl: "screenview_handlePointerLocationV2".} =
  if int32(focusImpact) != 0:
    self.defaultFocusImpact = focusImpact
  var context: ScreenInputContext
  construct(context)
  let delta = GlmVec2(x: pos.x - self.pointerLocation.x, y: pos.y - self.pointerLocation.y)
  if fne(pos.x, self.pointerLocation.x) or a2 or fne(pos.y, self.pointerLocation.y):
    self.pointerLocation = pos
    self.focusManager.setFocusPosition(pos)
    self.updateFocusControl(false)
    let position = GlmVec2(x: pos.x, y: pos.y)
    var handled = false
    for collection in [1, 7]:
      var i = 0
      while i < self.controlCollections[collection].len:
        let input = self.controlCollections[collection][i].getComponent(InputComponent)
        if input != nil:
          handled = input.handlePointerLocation(self.visualTree, self.animationController[], context, position, delta, handled)
        inc i
    self.processEvents(context)

proc handleDirection(self: ScreenView, direction: DirectionId, x: float32, y: float32, focusImpact: FocusImpact) {.impl: "screenview_handleDirection".} =
  if int32(focusImpact) != 0:
    self.defaultFocusImpact = focusImpact
  var context: ScreenInputContext
  construct(context)
  let stick = int32(direction)
  if stick == 0 and 1.1920928955078125e-07'f32 < abs(x) and abs(y) < abs(x):
    self.stickDirections[0] = Vec2(x: x, y: y)
    let focused = self.focusedControl.lock()
    if focused != nil and focused.getComponent(SliderComponent) != nil:
      return
  if (stick or 1) == 3:
    self.stickDirections[stick] = Vec2(x: x, y: y)
    if stick == 2:
      self.handleStickScrolling(DirectionId(2))
  elif (stick or 1) == 1:
    MenuGamePad.mStickValuesX[stick] = x
    MenuGamePad.mStickValuesY[stick] = y
    var handled = false
    for collection in [1, 7]:
      let count = self.controlCollections[collection].len
      for i in 0 ..< count:
        let input = self.controlCollections[collection][i].getComponent(InputComponent)
        if input != nil:
          handled = input.handleControllerDirection(self.visualTree, self.animationController[], context, direction, GlmVec2(x: x, y: y), handled)
          if handled:
            break
    self.processEvents(context)
    if handled:
      self.stickDirections[stick] = Vec2()
    else:
      self.stickDirections[stick] = Vec2(x: x, y: y)
  self.adjustFocusedControlToScrollRegion()

proc isValidControllerStick(self: ScreenView, direction: DirectionId): bool {.impl: "screenview_isValidControllerStick".} =
  (int32(direction) or 1) == 1

proc adjustFocusedControlToScrollRegion(self: ScreenView) {.impl: "screenview_adjustFocusedControlToScrollRegion".} =
  let focused = self.focusedControl.lock()
  let modalRoot = self.focusManager.getCurrentModalRoot()
  var scrollable = false
  let count = self.controlCollections[2].len
  for i in 0 ..< count:
    if self.controlCollections[2][i].getModalAncestor() == modalRoot:
      scrollable = true
      break
  if focused == nil or not scrollable:
    return
  var parent = focused.getParent()
  while parent != nil:
    if parent.getClipsChildren():
      let top = focused.getPosition().y - parent.getPosition().y
      let above = minss(top, 0.0'f32)
      let below = maxss((top + focused.getSize().y) - parent.getSize().y, 0.0'f32)
      if not (abs(above) > pixelDeltaPrecision) or pixelDeltaPrecision <= abs(below):
        if pixelDeltaPrecision <= abs(above) or not (abs(below) > pixelDeltaPrecision):
          break
        self.findAndSetFocusOnFocusableControlNotClippedVertical(parent, false)
      else:
        self.findAndSetFocusOnFocusableControlNotClippedVertical(parent, true)
      break
    parent = parent.getParent()

proc handleGazeGestureInput(self: ScreenView, a0: int16, a1: float32, a2: float32, a3: float32, focusImpact: FocusImpact) {.impl: "screenview_handleGazeGestureInput".} =
  if int32(focusImpact) != 0:
    self.defaultFocusImpact = focusImpact

proc handleDictationEvent(self: ScreenView, text: string) {.impl: "screenview_handleDictationEvent".} =
  self.controller.onDictationEvent(text)

proc handleCommandEvent(self: ScreenView, command: VoiceCommand) {.impl: "screenview_handleCommandEvent".} =
  discard

proc handleTextChar(self: ScreenView, text: string, a1: bool, focusImpact: FocusImpact) {.impl: "screenview_handleTextChar".} =
  if int32(focusImpact) != 0:
    self.defaultFocusImpact = focusImpact
  self.fireTextChangedEvent(false, TextCharEventResult(0), -1, -1, nil)
  if self.unk144:
    let control = self.selectedControl.lock()
    let edit = control.getComponent(TextEditComponent)
    if edit != nil:
      let outcome = edit.handleTextCharEvent(self.visualTree, text, a1)
      self.fireTextChangedEvent(false, outcome, edit.getTextEditComponentId(), edit.getCollectionIndex(), edit.getLabelPropertyBag())
      if int32(outcome) == 1 and edit.canBeDeselected():
        if not edit.getEnabledNewline():
          self.deselectControl()

proc fireTextChangedEvent(self: ScreenView, a0: bool, result: TextCharEventResult, a2: int16, a3: int32, properties: UIPropertyBag) {.impl: "screenview_fireTextChangedEvent".} =
  var event: ScreenEvent
  construct(event)
  event.kind = 0xc
  let data = cast[ptr TextEditScreenEventData](addr event.data[0])
  data.id = a2
  data.unk4 = a3
  data.finished = a0
  data.properties = cast[pointer](properties)
  data.unk10 = int32(result)
  data.unk14 = bool(self.unk144)
  var context: ScreenInputContext
  construct(context)
  context.enqueueEvent(event)
  self.processEvents(context)

proc fireTextChangedEventTextEditControl(self: ScreenView, component: TextEditComponent, a1: bool, result: TextCharEventResult) {.impl: "screenview_fireTextChangedEventTextEditControl".} =
  self.fireTextChangedEvent(a1, result, component.getTextEditComponentId(), component.getCollectionIndex(), component.getLabelPropertyBag())

proc handleCaretLocation(self: ScreenView, location: int32, focusImpact: FocusImpact) {.impl: "screenview_handleCaretLocation".} =
  if int32(focusImpact) != 0:
    self.defaultFocusImpact = focusImpact
  if self.unk144:
    let control = self.selectedControl.lock()
    let edit = control.getComponent(TextEditComponent)
    if edit != nil:
      edit.setCaretPosition(location)

proc setTextboxText(self: ScreenView, text: string) {.impl: "screenview_setTextboxText".} =
  if self.unk144:
    let control = self.selectedControl.lock()
    let edit = control.getComponent(TextEditComponent)
    if edit != nil:
      edit.setText(text)
      self.fireTextChangedEvent(false, TextCharEventResult(0), edit.getTextEditComponentId(), edit.getCollectionIndex(), edit.getLabelPropertyBag())
  if self.keyboardManager.isFullScreenKeyboard():
    self.deselectControl()

proc handleControlEvent(self: ScreenView, event: ScreenEvent) {.impl: "screenview_handleControlEvent".} =
  if self.unk144:
    return
  if event.kind == 3:
    self.handlePointerLocation(self.pointerLocation, FocusImpact(0), true)
  elif event.kind == 1 and event.data[5] == 0:
    let id = int32(cast[ptr int16](unsafeAddr event.data[0])[])
    if id == self.unk6c:
      self.selectNextFocusObject(UiCardinalDirection(1))
    elif id == self.unk70:
      self.selectNextFocusObject(UiCardinalDirection(2))
    elif id == self.unk74:
      self.selectNextFocusObject(UiCardinalDirection(3))
    elif id == self.unk78:
      self.selectNextFocusObject(UiCardinalDirection(4))
    elif id == self.unk7c:
      self.advanceToNextToggleInNavigationTabGroup(false)
    elif id == self.unk80:
      self.advanceToNextToggleInNavigationTabGroup(true)

proc selectNextFocusObject(self: ScreenView, direction: UiCardinalDirection) {.impl: "screenview_selectNextFocusObject".} =
  if self.unk144:
    return
  let before = self.focusedControl.lock()
  if self.focusManager.hasFocusedControl():
    self.focusManager.moveFocus(direction)
  else:
    self.focusManager.moveFocus(UiCardinalDirection(0))
  self.updateFocusControl(false)
  if before != self.focusedControl.lock():
    self.unk1bc = true

proc advanceToNextTab(self: ScreenView, forward: bool) {.impl: "screenview_advanceToNextTab".} =
  if not self.unk144:
    self.advanceToNextToggleInNavigationTabGroup(forward)

proc handleLicenseChanged(self: ScreenView) {.impl: "screenview_handleLicenseChanged".} =
  self.controller.handleLicenseChanged()

proc setAssociatedBlockPos(self: ScreenView, pos: BlockPos) {.impl: "screenview_setAssociatedBlockPos".} =
  self.controller.setAssociatedBlockPos(pos)

proc renderGameBehind(self: ScreenView): bool {.impl: "screenview_renderGameBehind".} =
  self.getScreenComponent().getRenderGameBehind()

proc getScreenComponent(self: ScreenView): ScreenComponent {.impl: "screenview_getScreenComponent".} =
  self.visualTree.getRootControl().getComponent(ScreenComponent)

proc absorbsInput(self: ScreenView): bool {.impl: "screenview_absorbsInput".} =
  self.getScreenComponent().getAbsorbsInput()

proc screenIsNotFlushable(self: ScreenView): bool {.impl: "screenview_screenIsNotFlushable".} =
  self.getScreenComponent().getScreenIsNotFlushable()

proc isShowingMenu(self: ScreenView): bool {.impl: "screenview_isShowingMenu".} =
  self.getScreenComponent().getIsShowingMenu()

proc isModal(self: ScreenView): bool {.impl: "screenview_isModal".} =
  self.getScreenComponent().getIsModal()

proc shouldStealMouse(self: ScreenView): bool {.impl: "screenview_shouldStealMouse".} =
  self.getScreenComponent().getShouldStealMouse()

proc screenDrawsLast(self: ScreenView): bool {.impl: "screenview_screenDrawsLast".} =
  self.getScreenComponent().getScreenDrawsLast()

proc closeOnPlayerHurt(self: ScreenView): bool {.impl: "screenview_closeOnPlayerHurt".} =
  self.getScreenComponent().getCloseOnPlayerHurt()

proc getHeight(self: ScreenView): int32 {.impl: "screenview_getHeight".} =
  ftoi(self.size.y)

proc getController(self: ScreenView): ScreenController {.impl: "screenview_getController".} =
  self.controller

proc setDebugRendering(T: typedesc[ScreenView], enabled: bool) {.impl: "screenview_setDebugRendering".} =
  ScreenView.sRenderDebugControls = enabled

proc toGUICoordinate(self: ScreenView, x: int32, y: int32, guiX: var int32, guiY: var int32) {.impl: "screenview_toGUICoordinate".} =
  guiX = (ftoi(self.size.x) *% guiX) div x
  guiY = (ftoi(self.size.y) *% guiY) div y +% -1

proc getWidth(self: ScreenView): int32 {.impl: "screenview_getWidth".} =
  ftoi(self.size.x)

proc renderOnlyWhenTopMost(self: ScreenView): bool {.impl: "screenview_renderOnlyWhenTopMost".} =
  let root = self.visualTree.getRootControl()
  result = true
  if root != nil:
    result = root.getRenderOnlyWhenTopmost()

proc lowFreqRendering(self: ScreenView): bool {.impl: "screenview_lowFreqRendering".} =
  self.getScreenComponent().getLowFreqRendering()

proc ignoreAsTop(self: ScreenView): bool {.impl: "screenview_ignoreAsTop".} =
  self.getScreenComponent().getForceRenderBelow()

proc isDebugRendering(T: typedesc[ScreenView]): bool {.impl: "screenview_isDebugRendering".} =
  ScreenView.sRenderDebugControls

proc directionChanged(self: ScreenView, stick: DirectionId, direction: UiCardinalDirection) {.impl: "screenview_directionChanged".} =
  let value = int32(direction)
  if (int32(stick) == 0 and value != 0) or value == 4 or value == 2:
    self.selectNextFocusObject(direction)

proc directionHeld(self: ScreenView, stick: DirectionId, direction: UiCardinalDirection) {.impl: "screenview_directionHeld".} =
  let value = int32(direction)
  if (int32(stick) == 0 and value != 0) or value == 4 or value == 2:
    self.selectNextFocusObject(direction)

proc sendHoverLost(self: ScreenView, control: UIControl) =
  var event: ScreenEvent
  construct(event)
  event.kind = 2

  var payload = HoverScreenEventData(hover: false, propertyBag: cast[pointer](control.getPropertyBag()))
  copyMem(addr event.data[0], addr payload, sizeof(payload))
  var context: ScreenInputContext
  construct(context)
  discard control.broadcastEvent(self.visualTree, context, self.animationController[], nil, event)

proc updateTreeState(self: ScreenView, control: UIControl) =
  let parent = control.getParent()
  var zOrder = 0'i32
  var parentVisible = true
  if parent != nil:
    zOrder = parent.getZOrder()
    parentVisible = parent.isVisibleInTree()
  control.setZOrder(control.getLayer() +% zOrder)
  control.setVisibleInTree(parentVisible and control.getVisible())
  if not control.isVisibleInTree() and control.getHover():
    control.setHover(false)
    self.sendHoverLost(control)
  control.getPropertyBag().clearPropertyChangedNotificationRegistrations()

proc collectControl(self: ScreenView, control: UIControl, modalRoot: UIControl, inlineModal: bool) =
  let parent = control.getParent()
  let input = control.getComponent(InputComponent)
  if input != nil and input.getModal():
    control.setModalAncestor(weak(control.weakRef()))
  elif parent != nil:
    control.setModalAncestor(parent.getModalAncestorWeak())
  let binding = control.getComponent(DataBindingComponent)
  let visible = control.isVisibleInTree()
  if binding != nil:
    if binding.hasAlwaysBinds():
      self.addToControlCollection(control, ControlCollectionFlag(1))
    binding.updateCollectionBindingIndicies()
    binding.registerViewBindings()
  let animation = control.getComponent(AnimationComponent)
  if animation != nil and animation.isEventListener():
    if visible:
      self.addToControlCollection(control, ControlCollectionFlag(8))
    else:
      self.deferRemoveFromCollection(control, 8)
  if control.getComponent(FactoryComponent) != nil:
    if visible:
      self.addToControlCollection(control, ControlCollectionFlag(0x10))
    else:
      self.deferRemoveFromCollection(control, 0x10)
  if control.hasRenderableComponent():
    if visible:
      self.addToControlCollection(control, ControlCollectionFlag(0x40))
    else:
      self.deferRemoveFromCollection(control, 0x40)
  if control.getComponent(CustomRenderComponent) != nil:
    if bagGetBool(control.getPropertyBag().bag.json, "#flying_item_renderer", false):
      if visible:
        self.addToControlCollection(control, ControlCollectionFlag(0x80))
      else:
        self.deferRemoveFromCollection(control, 0x80)
  let hasScrollView = control.getComponent(ScrollViewComponent) != nil
  if hasScrollView:
    self.addSortedToCollection(control, 0x20)
  let edit = control.getComponent(TextEditComponent)
  if edit != nil:
    edit.registerPropertyChangedNotifications()
  if control.getModalAncestor() != modalRoot and not (inlineModal and hasScrollView):
    self.deferRemoveFromCollection(control, 4)
    self.deferRemoveFromCollection(control, 0x100)
    self.deferRemoveFromCollection(control, 2)
    self.focusManager.removeControl(control, self.pendingRemovals)
    if hasScrollView and control.getHover():
      control.setHover(false)
      self.sendHoverLost(control)
    return
  if edit != nil:
    if visible:
      self.addToControlCollection(control, ControlCollectionFlag(4))
    else:
      self.deferRemoveFromCollection(control, 4)
  if input != nil:
    let flag = if input.getAlwaysListensToInput(): 0x100'i32 else: 2'i32
    if not visible:
      self.deferRemoveFromCollection(control, flag)
      self.focusManager.removeControl(control, self.pendingRemovals)
      return
    self.addSortedToCollection(control, flag)
  elif not visible:
    self.focusManager.removeControl(control, self.pendingRemovals)
    return
  self.focusManager.addControl(control)

proc dropControl(self: ScreenView, control: UIControl) =
  let binding = control.getComponent(DataBindingComponent)
  if binding != nil and binding.hasAlwaysBinds():
    self.deferRemoveFromCollection(control, 1)
  let animation = control.getComponent(AnimationComponent)
  if animation != nil and animation.isEventListener():
    self.deferRemoveFromCollection(control, 8)
  if control.getComponent(FactoryComponent) != nil:
    self.deferRemoveFromCollection(control, 0x10)
  if control.hasRenderableComponent():
    self.deferRemoveFromCollection(control, 0x40)
  if control.getComponent(CustomRenderComponent) != nil:
    if bagGetBool(control.getPropertyBag().bag.json, "#flying_item_renderer", false):
      self.deferRemoveFromCollection(control, 0x80)
  let edit = control.getComponent(TextEditComponent)
  if edit != nil:
    edit.registerPropertyChangedNotifications()
    self.deferRemoveFromCollection(control, 4)
  let input = control.getComponent(InputComponent)
  if input != nil:
    self.deferRemoveFromCollection(control, if input.getAlwaysListensToInput(): 0x100'i32 else: 2'i32)
    if input.getModal():
      self.visualTree.updateControlCollectionFromRoot()
  if control.getComponent(ScrollViewComponent) != nil:
    self.deferRemoveFromCollection(control, 0x20)
  self.focusManager.removeControl(control, self.pendingRemovals)

proc updateControlCollections(self: ScreenView, a0: bool): bool {.impl: "screenview_updateControlCollections".} =
  let self {.cursor.} = self

  var fromRoot = false
  if self.visualTree.needsControlCollectionUpdateFromRoot():
    self.visualTree.clearControlsUpdate(true)
    let root = self.visualTree.getRootControl()
    root.setModalAncestor(weak(root))
    self.visualTree.updateControlCollection(root)
    self.visualTree.clearControlCollectionUpdateFromRoot()
    fromRoot = true

  let toUpdate = addr self.visualTree.getControlsToUpdate()
  let updateCount = toUpdate[].len
  for i in 0 ..< updateCount:
    let control = toUpdate[][i]
    self.updateTreeState(control)
    control.applyToChildren2(proc (child: UIControl) {.closure, raises: [].} =
      self.updateTreeState(child))
  if fromRoot:
    var modal = self.findModalRootControl()
    self.focusManager.setModalRoot(modal)
  let modalRoot = self.focusManager.getCurrentModalRoot()
  let modalInput = modalRoot.getComponent(InputComponent)
  let inlineModal = modalInput != nil and modalInput.getInlineModal()
  let collectCount = toUpdate[].len
  for i in 0 ..< collectCount:
    let control = toUpdate[][i]
    self.collectControl(control, modalRoot, inlineModal)
    control.applyToChildren2(proc (child: UIControl) {.closure, raises: [].} =
      self.collectControl(child, modalRoot, inlineModal))
  self.visualTree.clearControlsUpdate(false)
  let removeCount = self.visualTree.getControlsToRemoveFromCollections().len
  for i in 0 ..< removeCount:
    let control = self.visualTree.getControlsToRemoveFromCollections()[i]
    self.dropControl(control)
    control.applyToChildren2(proc (child: UIControl) {.closure, raises: [].} =
      self.dropControl(child))
  self.visualTree.clearControlsToRemoveFromCollections()
  for collection, removals in self.pendingRemovals.mpairs:
    var kept: seq[UIControl]
    for item in collection[]:
      var found = -1
      for j in 0 ..< removals.len:
        if removals[j] == item:
          found = j
          break
      if found < 0:
        kept.add item
      else:
        swap(removals[found], removals[removals.len - 1])
        removals.setLen(removals.len - 1)
    collection[] = kept
  self.pendingRemovals.clear()
  self.focusManager.updateDefaultFocusIfNeeded()
  not self.focusManager.focusPositionCaptured()

proc findModalRootControl(self: ScreenView): UIControl {.impl: "screenview_findModalRootControl".} =
  var best: UIControl
  self.visualTree.visitTree(nil, proc (control: UIControl, depth: int32, visible: bool): bool {.closure, raises: [].} =
    if not visible:
      return false
    let input = control.getComponent(InputComponent)
    if input != nil and input.getModal():
      if best != nil and control.getZOrder() <= best.getZOrder():
        return true
      best = control.weakRef()
    true)
  result = best
  if result == nil:
    result = self.visualTree.getRootControl()

proc changeControlCollection(self: ScreenView, control: UIControl, flag: ControlCollectionFlag, change: ControlCollectionChange) {.impl: "screenview_changeControlCollection".} =
  if int32(change) == 1:
    self.removeFromControlCollection(control, flag)
  elif int32(change) == 0:
    self.addToControlCollection(control, flag)

proc addToControlCollection(self: ScreenView, control: UIControl, flag: ControlCollectionFlag) {.impl: "screenview_addToControlCollection".} =
  let flagValue = int32(flag)
  case flagValue
  of 1, 4, 8, 0x10, 0x40, 0x80:
    if not control.hasControlCollectionFlag(flagValue):
      self.controlCollections[collectionIndex(flagValue)].add control.weakRef()
      control.addControlCollectionFlag(flagValue)
  of 2, 0x20, 0x100:
    self.addSortedToCollection(control, flagValue)
  of 0x200:
    self.focusManager.addControl(control)
  else:
    discard

proc removeFromControlCollection(self: ScreenView, control: UIControl, flag: ControlCollectionFlag) {.impl: "screenview_removeFromControlCollection".} =
  let flagValue = int32(flag)
  case flagValue
  of 1, 2, 4, 8, 0x10, 0x20, 0x40, 0x80, 0x100:
    self.deferRemoveFromCollection(control, flagValue)
  of 0x200:
    self.focusManager.removeControl(control, self.pendingRemovals)
  else:
    discard

proc growRenderAABB(self: ScreenView, control: UIControl, area: var RectangleArea) {.impl: "screenview_growRenderAABB".} =
  let position = control.getPosition()
  let size = control.getSize()
  var bounds: RectangleArea
  construct(bounds, position.x, position.y, size.x + position.x, size.y + position.y, false)
  if not bounds.isEmpty():
    area = area.unionRects(bounds)

proc debugRenderControl(self: ScreenView, context: var UIRenderContext, control: UIControl) {.impl: "screenview_debugRenderControl".} =
  if not control.getVisible():
    return
  for child in control.getChildrenConst():
    self.debugRenderControl(context, child)
  var bounds: RectangleArea
  construct(bounds)
  bounds.x0 = control.getPosition().x
  bounds.y0 = control.getPosition().y
  bounds.x1 = control.getPosition().x + control.getSize().x
  bounds.y1 = control.getPosition().y + control.getSize().y
  var inner: RectangleArea
  construct(inner)
  inner.x0 = bounds.x0 + 1.0'f32
  inner.y0 = bounds.y0 + 1.0'f32
  let right = bounds.x1 + -1.0'f32
  let minRight = bounds.x0 + 2.0'f32
  inner.x1 = if not (right >= minRight): minRight else: right
  let bottom = bounds.y1 + -1.0'f32
  let minBottom = bounds.y0 + 2.0'f32
  inner.y1 = if not (bottom >= minBottom): minBottom else: bottom
  if control.getHover() or self.focusManager.getFocusedControl() == control:
    let parent = control.getParentConst()
    var text = ""
    if parent == nil:
      text.add "Screen name: " & ScreenView_getScreenName(self) & "\n"
    text.add "Control name: " & control.getName() & "\n"
    text.add "Parent: " & (if parent == nil: "None" else: parent.getName()) & "\n"
    text.add "Size: " & Util.toString(control.getSize().x) & ", " & Util.toString(control.getSize().y) & "\n"
    text.add "Position: " & Util.toString(control.getPosition().x) & ", " & Util.toString(control.getPosition().y) & "\n"
    text.add "Z Layer: " & $control.getZOrder() & "\n"
    text.add "Hover: " & (if control.getHover(): "true" else: "false") & "\n"
    text.add "Visible: " & (if control.getVisible(): "true" else: "false") & "\n"
    let tint = if self.focusManager.getFocusedControl() == control: 0.0'f32 else: 1.0'f32
    context.drawDebugText(inner, text, Color(r: tint, g: 1.0'f32, b: tint, a: 1.0'f32), 1.0'f32, false, false, -1, UiTextAlignment.Left, 0.5'f32)
    context.drawRectangle(bounds, Color.WHITE, 0.75'f32, 1)
    context.fillRectangle(bounds, Color(r: 1.0'f32, g: 0.0'f32, b: 0.0'f32, a: 1.0'f32), 0.10000000149011612'f32)
  elif control.getComponent(TextComponent) != nil:
    context.fillRectangle(bounds, Color(r: 1.0'f32, g: 1.0'f32, b: 0.0'f32, a: 1.0'f32), 1.0'f32)
  else:
    context.fillRectangle(bounds, Color(r: 0.0'f32, g: 0.0'f32, b: 1.0'f32, a: 1.0'f32), 0.05000000074505806'f32)

proc currentlySelectedToggleGroupIndex(tabs: seq[UIControl]): int32 =
  for control in tabs:
    let toggle = control.getComponent(ToggleComponent)
    if toggle.isChecked():
      result = toggle.getGroupIndex()

proc findNextIndex(tabs: seq[UIControl], current: int32, forward: bool): int32 =
  var highest = low(int32)
  var lowest = high(int32)
  var best = if forward: high(int32) else: low(int32)
  var found = false
  for control in tabs:
    let group = control.getComponent(ToggleComponent).getGroupIndex()
    if forward:
      if group < best and current < group:
        best = group
        found = true
    elif best < group and group < current:
      best = group
      found = true
    if highest <= group:
      highest = group
    if group < lowest:
      lowest = group
  if found:
    return best
  if forward:
    if highest == current:
      return lowest
  elif lowest == current:
    return highest
  -1

proc advanceToNextToggleInNavigationTabGroup(self: ScreenView, forward: bool) {.impl: "screenview_advanceToNextToggleInNavigationTabGroup".} =
  let registry = self.nameRegistry
  var tabs = self.visualTree.getVisibleControls(proc (control: UIControl): bool {.closure, raises: [].} =
    let toggle = control.getComponent(ToggleComponent)
    toggle != nil and toggle.getToggleGroup() == registry[].getNameId("navigation_tab"))
  let current = currentlySelectedToggleGroupIndex(tabs)
  let next = findNextIndex(tabs, current, forward)
  if next != -1:
    self.switchTabToTargetIndex(tabs, next)
    self.visualTree.addDirtyFlag(UiDirtyFlag(1))
    ScreenView_handleDirtyVisualTree(self, true)

proc switchTabToTargetIndex(self: ScreenView, tabs: var seq[UIControl], index: int32) {.impl: "screenview_switchTabToTargetIndex".} =
  var checked: ToggleComponent
  for control in tabs:
    let toggle = control.getComponent(ToggleComponent)
    if toggle.getGroupIndex() == index:
      toggle.setChecked(true)
      checked = toggle
    else:
      toggle.setChecked(false)
  if checked != nil:
    let owner = UIComponent(checked).getOwner()
    if self.focusManager.setFocusControl(owner):
      self.updateFocusControl(true)
    else:
      self.adjustScrollToFocusedControl(owner)
    var event: ScreenEvent
    construct(event)
    event.kind = 0xd
    cast[ptr int16](addr event.data[0])[] = checked.getToggleGroup()
    cast[ptr int32](addr event.data[4])[] = index
    cast[ptr int16](addr event.data[8])[] = 1
    let bag = owner.getPropertyBag()
    cast[ptr pointer](addr event.data[0xc])[] = cast[pointer](bag)
    discard owner.broadcastEvent(UIComponent(checked), event)
    discard self.controller.handleEvent(event)

proc adjustScrollToFocusedControl(self: ScreenView, control: UIControl) {.impl: "screenview_adjustScrollToFocusedControl".} =
  var parent = control.getParent()
  while parent != nil:
    if parent.getClipsChildren():
      let top = control.getPosition().y - parent.getPosition().y
      let bottom = control.getSize().y + top
      var event: ScreenEvent
      construct(event)
      let above = if top < 0.0'f32: top else: 0.0'f32
      let overflow = bottom - parent.getSize().y
      let below = if overflow > 0.0'f32: overflow else: 0.0'f32
      let chosen = if abs(below) < abs(above): above else: below
      var delta = 0.0'f32
      if pixelDeltaPrecision < abs(above) or pixelDeltaPrecision < abs(below):
        delta = chosen
      event.kind = 0xb
      cast[ptr float32](addr event.data[0])[] = 0.0'f32
      cast[ptr float32](addr event.data[4])[] = delta
      let scrollOwner = parent.getAncestorWhere(proc (ancestor: UIControl): bool {.closure, raises: [].} =
        ancestor.getComponent(ScrollViewComponent) != nil)
      if scrollOwner != nil:
        var context: ScreenInputContext
        construct(context)
        discard scrollOwner.broadcastEvent(self.visualTree, context, self.animationController[], nil, event)
      break
    parent = parent.getParent()

proc getControllerDirection(self: ScreenView, stick: DirectionId): UiCardinalDirection {.impl: "screenview_getControllerDirection".} =
  if (int32(stick) or 1) != 1:
    return UiCardinalDirection(0)
  let value = self.stickDirections[int32(stick)]
  if abs(value.x) >= abs(value.y):
    if value.x >= self.unk18c:
      return UiCardinalDirection(4)
    if value.x > -self.unk18c:
      return UiCardinalDirection(0)
    return UiCardinalDirection(3)
  if value.y >= self.unk190:
    return UiCardinalDirection(1)
  if value.y > -self.unk190:
    return UiCardinalDirection(0)
  result = UiCardinalDirection(2)

proc forwardEventToAnimationControls(self: ScreenView, event: ScreenEvent) {.impl: "screenview_forwardEventToAnimationControls".} =
  var i = 0
  while i < self.controlCollections[4].len:
    let animation = self.controlCollections[4][i].getComponent(AnimationComponent)
    if animation != nil:
      animation.handleScreenEvent(self.animationController[], event)
    inc i

proc handleScreenViewRefresh(self: ScreenView): bool {.impl: "screenview_handleScreenViewRefresh".} =
  var pending = @[self.visualTree.getRootControl()]
  var event: ScreenEvent
  construct(event)
  event.kind = 9
  while pending.len > 0:
    let control = pending[^1]
    pending.setLen(pending.len - 1)
    var context: ScreenInputContext
    construct(context)
    discard control.broadcastEvent(self.visualTree, context, self.animationController[], nil, event)
    for child in control.getChildren():
      pending.add child
  result = true

proc getScreenName(self: ScreenView): string {.impl: "screenview_getScreenName".} =
  self.visualTree.getRootControl().getName() & self.controller.getAdditionalScreenInfo()

proc getSendEvents(self: ScreenView): bool {.impl: "screenview_getSendEvents".} =
  self.getScreenComponent().getSendEvents()

proc getEventProperties(self: ScreenView): HashMap[string, string] {.impl: "screenview_getEventProperties".} =
  let properties = cast[ptr HashMap[string, string]](self.controller.getEventProperties())
  for key, value in properties[].pairs:
    result[key] = value

proc getRenderingAABB(self: ScreenView): RectangleArea {.impl: "screenview_getRenderingAABB".} =
  self.renderingAABB

proc findAndSetFocusOnFocusableControlNotClippedVertical(self: ScreenView, control: UIControl, a1: bool) {.impl: "screenview_findAndSetFocusOnFocusableControlNotClippedVertical".} =
  let region = control
  let tree = newVisualTree()
  tree.initRootControl(control)
  let candidates = tree.getVisibleControls(proc (candidate: UIControl): bool {.closure, raises: [].} =
    if not candidate.getEnabled() or not candidate.areAllAncestorsEnabled():
      return false
    let focus = candidate.getComponent(FocusComponent)
    focus != nil and focus.getFocusEnabled())
  var best: UIControl
  for candidate in candidates:
    let position = candidate.getPosition()
    let size = candidate.getSize()
    if region.getPosition().y <= position.y and not (position.y + size.y > region.getPosition().y + region.getSize().y):
      if best == nil:
        best = candidate
      else:
        let bestTop = best.getPosition().y
        if not a1:
          if not (bestTop + best.getSize().y >= size.y + position.y):
            best = candidate
        elif position.y < bestTop:
          best = candidate
  if best != nil:
    let position = best.getPosition()
    let size = best.getSize()
    self.handlePointerLocation(Vec2(x: size.x * 0.5'f32 + position.x, y: 0.5'f32 * size.y + position.y), FocusImpact(0), true)

proc handleIdentityGained(self: ScreenView) {.impl: "screenview_handleIdentityGained".} =
  discard

proc handleIdentityLost(self: ScreenView) {.impl: "screenview_handleIdentityLost".} =
  discard

proc processBufferedTextCharEvents(self: ScreenView, events: seq[TextCharEventData]) {.impl: "screenview_processBufferedTextCharEvents".} =
  for event in events:
    var text = ""
    for c in event.text:
      if c == '\0':
        break
      text.add c
    ScreenView_handleTextChar(self, text, event.keyboardClosed, FocusImpact(0))
  if self.unk144:
    let control = self.selectedControl.lock()
    if control != nil:
      let edit = control.getComponent(TextEditComponent)
      if edit != nil:
        AppPlatform.singleton().updateTextBoxText(edit.getText())

proc leaveScreen(self: ScreenView) {.impl: "screenview_leaveScreen".} =
  self.controller.leaveScreen()
