import api
import ui/components/controlhelpers
import ui/core/uicoretypes

proc construct(self: ToggleComponent, owner: UIControl) {.impl: "togglecomponent_construct".} =
  construct(UIComponent(self), owner)
  self.gridCollectionName = ""
  self.toggleNameId = -1
  self.forcedGroupIndex = -1
  self.defaultGroupSelectedIndex = 0
  self.setChecked(false)

proc setChecked(self: ToggleComponent, checked: bool) {.impl: "togglecomponent_setChecked".} =
  self.checked = checked
  setBagBool(self.getOwner().getPropertyBag(), "#toggle_state", self.checked)
  self.updateControlVisibility()

proc destruct(self: ToggleComponent) {.impl: "togglecomponent_destruct".} = discard

proc clone(self: ToggleComponent, owner: UIControl): UIComponent {.impl: "togglecomponent_clone".} =
  let copy = newToggleComponent(owner)
  copy.checkedStateControl = self.checkedStateControl
  copy.uncheckedStateControl = self.uncheckedStateControl
  copy.checkedHoverStateControl = self.checkedHoverStateControl
  copy.uncheckedHoverStateControl = self.uncheckedHoverStateControl
  copy.checkedLockedStateControl = self.checkedLockedStateControl
  copy.uncheckedLockedStateControl = self.uncheckedLockedStateControl
  copy.checked = self.checked
  copy.radioToggleGroup = self.radioToggleGroup
  copy.defaultState = self.defaultState
  copy.gridCollectionName = self.gridCollectionName
  copy.toggleNameId = self.toggleNameId
  copy.forcedGroupIndex = self.forcedGroupIndex
  copy.defaultGroupSelectedIndex = self.defaultGroupSelectedIndex
  copy

proc getCheckedStateControl(self: ToggleComponent): WeakRef[UIControl] {.impl: "togglecomponent_getCheckedStateControl".} = self.checkedStateControl

proc setCheckedStateControl(self: ToggleComponent, control: WeakRef[UIControl]) {.impl: "togglecomponent_setCheckedStateControl".} = self.checkedStateControl = control

proc getUncheckedStateControl(self: ToggleComponent): WeakRef[UIControl] {.impl: "togglecomponent_getUncheckedStateControl".} = self.uncheckedStateControl

proc setUncheckedStateControl(self: ToggleComponent, control: WeakRef[UIControl]) {.impl: "togglecomponent_setUncheckedStateControl".} = self.uncheckedStateControl = control

proc getCheckedHoverStateControl(self: ToggleComponent): WeakRef[UIControl] {.impl: "togglecomponent_getCheckedHoverStateControl".} = self.checkedHoverStateControl

proc setCheckedHoverStateControl(self: ToggleComponent, control: WeakRef[UIControl]) {.impl: "togglecomponent_setCheckedHoverStateControl".} = self.checkedHoverStateControl = control

proc getUncheckedHoverStateControl(self: ToggleComponent): WeakRef[UIControl] {.impl: "togglecomponent_getUncheckedHoverStateControl".} = self.uncheckedHoverStateControl

proc setUncheckedHoverStateControl(self: ToggleComponent, control: WeakRef[UIControl]) {.impl: "togglecomponent_setUncheckedHoverStateControl".} = self.uncheckedHoverStateControl = control

proc getCheckedLockedStateControl(self: ToggleComponent): WeakRef[UIControl] {.impl: "togglecomponent_getCheckedLockedStateControl".} = self.checkedLockedStateControl

proc setCheckedLockedStateControl(self: ToggleComponent, control: WeakRef[UIControl]) {.impl: "togglecomponent_setCheckedLockedStateControl".} = self.checkedLockedStateControl = control

proc getCheckedLockedHoverStateControl(self: ToggleComponent): WeakRef[UIControl] {.impl: "togglecomponent_getCheckedLockedHoverStateControl".} = self.checkedLockedHoverStateControl

proc setCheckedLockedHoverStateControl(self: ToggleComponent, control: WeakRef[UIControl]) {.impl: "togglecomponent_setCheckedLockedHoverStateControl".} = self.checkedLockedHoverStateControl = control

proc getUncheckedLockedStateControl(self: ToggleComponent): WeakRef[UIControl] {.impl: "togglecomponent_getUncheckedLockedStateControl".} = self.uncheckedLockedStateControl

proc setUncheckedLockedStateControl(self: ToggleComponent, control: WeakRef[UIControl]) {.impl: "togglecomponent_setUncheckedLockedStateControl".} = self.uncheckedLockedStateControl = control

proc getUncheckedLockedHoverStateControl(self: ToggleComponent): WeakRef[UIControl] {.impl: "togglecomponent_getUncheckedLockedHoverStateControl".} = self.uncheckedLockedHoverStateControl

proc setUncheckedLockedHoverStateControl(self: ToggleComponent, control: WeakRef[UIControl]) {.impl: "togglecomponent_setUncheckedLockedHoverStateControl".} = self.uncheckedLockedHoverStateControl = control

proc isRadioToggleGroup(self: ToggleComponent): bool {.impl: "togglecomponent_isRadioToggleGroup".} = self.radioToggleGroup

proc setRadioToggleGroup(self: ToggleComponent, value: bool) {.impl: "togglecomponent_setRadioToggleGroup".} = self.radioToggleGroup = value

proc getToggleGroup(self: ToggleComponent): int16 {.impl: "togglecomponent_getToggleGroup".} = self.toggleNameId

proc setToggleNameId(self: ToggleComponent, nameId: int16) {.impl: "togglecomponent_setToggleNameId".} = self.toggleNameId = nameId

proc getGridCollectionName(self: ToggleComponent): string {.impl: "togglecomponent_getGridCollectionName".} = self.gridCollectionName

proc setGridCollectionName(self: ToggleComponent, name: string) {.impl: "togglecomponent_setGridCollectionName".} = self.gridCollectionName = name

proc getGroupIndex(self: ToggleComponent): int32 {.impl: "togglecomponent_getGroupIndex".} =
  if self.forcedGroupIndex < 0:
    return self.getOwnerConst().findCollectionIndex(self.gridCollectionName)
  self.forcedGroupIndex

proc setForcedGroupIndex(self: ToggleComponent, index: int32) {.impl: "togglecomponent_setForcedGroupIndex".} =
  self.forcedGroupIndex = index
  setBagInt(self.getOwner().getPropertyBag(), "#toggle_group_forced_index", self.forcedGroupIndex)

proc setDefaultState(self: ToggleComponent, state: bool) {.impl: "togglecomponent_setDefaultState".} = self.defaultState = state

proc setDefaultGroupSelectedIndex(self: ToggleComponent, index: int32) {.impl: "togglecomponent_setDefaultGroupSelectedIndex".} = self.defaultGroupSelectedIndex = index

proc updateControlVisibility(self: ToggleComponent) {.impl: "togglecomponent_updateControlVisibility".} =
  let locked = self.isLocked()
  self.setVisible(self.checkedStateControl, false)
  self.setVisible(self.checkedHoverStateControl, false)
  self.setVisible(self.uncheckedStateControl, false)
  self.setVisible(self.uncheckedHoverStateControl, false)
  self.setVisible(self.checkedLockedStateControl, false)
  self.setVisible(self.checkedLockedHoverStateControl, false)
  self.setVisible(self.uncheckedLockedStateControl, false)
  self.setVisible(self.uncheckedLockedHoverStateControl, false)
  let state = int32(self.checked) + int32(locked) * 8 + int32(self.unk48Bit1) * 4
  case state
  of 0: self.setVisible(self.uncheckedStateControl, true)
  of 1: self.setVisible(self.checkedStateControl, true)
  of 4: self.setVisible(self.uncheckedHoverStateControl, true)
  of 5: self.setVisible(self.checkedHoverStateControl, true)
  of 8: self.setVisible(self.uncheckedLockedStateControl, true)
  of 9: self.setVisible(self.checkedLockedStateControl, true)
  of 0xc: self.setVisible(self.uncheckedLockedHoverStateControl, true)
  of 0xd: self.setVisible(self.checkedLockedHoverStateControl, true)
  else: discard

proc isChecked(self: ToggleComponent): bool {.impl: "togglecomponent_isChecked".} = self.checked

proc resetDefaultState(self: ToggleComponent) {.impl: "togglecomponent_resetDefaultState".} =
  var state: bool
  if not self.radioToggleGroup:
    state = self.defaultState
  else:
    var index = self.forcedGroupIndex
    if index < 0:
      index = self.getOwnerConst().findCollectionIndex(self.gridCollectionName)
    state = index == self.defaultGroupSelectedIndex
  self.setChecked(state)

proc getToggleOnHover(self: ToggleComponent): bool {.impl: "togglecomponent_getToggleOnHover".} =
  getBagBool(self.getOwnerConst().getPropertyBagConst(), "#toggle_on_hover")

proc setToggleOnHover(self: ToggleComponent, value: bool) {.impl: "togglecomponent_setToggleOnHover".} =
  setBagBool(self.getOwner().getPropertyBag(), "#toggle_on_hover", value)

proc receive(self: ToggleComponent, event: ScreenEvent): ComponentReceiveActionType {.impl: "togglecomponent_receive".} =
  if event.kind == 0x12:
    self.updateControlVisibility()
  ComponentReceiveActionType(0)

proc receive(self: ToggleComponent, tree: VisualTree, inputContext: var ScreenInputContext, animationController: var AnimationController, event: ScreenEvent): ComponentReceiveActionType {.impl: "togglecomponent_receiveV2".} =
  if event.kind == 2:
    self.handleHoverEvent(tree, inputContext, eventPayload[HoverScreenEventData](event))
  elif event.kind == 1:
    if not self.isLocked() and event.data[5] == 0 and event.data[4] == 1:
      self.toggleCheckedInternal(tree, inputContext, true)
  ComponentReceiveActionType(0)

proc handleButtonEvent(self: ToggleComponent, tree: VisualTree, inputContext: var ScreenInputContext, data: ButtonScreenEventData) {.impl: "togglecomponent_handleButtonEvent".} =
  if data.state == 0 and data.previousState == 1:
    self.toggleCheckedInternal(tree, inputContext, true)

proc handleHoverEvent(self: ToggleComponent, tree: VisualTree, inputContext: var ScreenInputContext, data: HoverScreenEventData) {.impl: "togglecomponent_handleHoverEvent".} =
  if self.unk48Bit1 != data.hover:
    self.unk48Bit1 = data.hover
    self.updateControlVisibility()
    tree.addDirtyFlag(UiDirtyFlag(1))
    if self.getToggleOnHover() and self.unk48Bit1:
      if not self.radioToggleGroup:
        self.setChecked(inputContext, not self.checked, false)
      else:
        self.setChecked(inputContext, true, false)
        self.updateToggleGroupState(tree, false)
      tree.addDirtyFlag(UiDirtyFlag(1))

proc setChecked(self: ToggleComponent, inputContext: var ScreenInputContext, checked: bool, a2: bool) {.impl: "togglecomponent_setCheckedV2".} =
  self.setChecked(checked)
  var ev = newEvent(0xd)
  ev.putI16(0, self.toggleNameId)
  var index = self.forcedGroupIndex
  if index < 0:
    index = self.getOwnerConst().findCollectionIndex(self.gridCollectionName)
  ev.putI32(4, index)
  ev.putBool(8, self.checked)
  ev.putBool(9, a2)
  ev.putPtr(0xc, cast[pointer](self.getOwner().getPropertyBag()))
  discard self.getOwner().broadcastEvent(self, ev)
  inputContext.enqueueEvent(ev)

proc setVisible(self: ToggleComponent, control: WeakRef[UIControl], visible: bool) {.impl: "togglecomponent_setVisible".} =
  let target = control.lock()
  if target != nil:
    target.setVisible(visible, false, true)

proc updateToggleGroupState(self: ToggleComponent, tree: VisualTree, a1: bool) {.impl: "togglecomponent_updateToggleGroupState".} =
  let self {.cursor.} = self
  let nameId = self.toggleNameId
  let member = proc (control: UIControl): bool {.closure, raises: [].} =

    let other = control.getComponent(ToggleComponent)
    if other == nil or other.toggleNameId != nameId:
      return false
    other.getGroupIndex() != self.getGroupIndex()
  let controls = tree.getControls(member)
  for control in controls:
    control.getComponent(ToggleComponent).setChecked(a1)

proc toggleCheckedInternal(self: ToggleComponent, tree: VisualTree, inputContext: var ScreenInputContext, a2: bool) {.impl: "togglecomponent_toggleCheckedInternal".} =
  if not self.radioToggleGroup:
    self.setChecked(inputContext, not self.checked, a2)
  else:
    self.setChecked(inputContext, true, a2)
    self.updateToggleGroupState(tree, false)
  tree.addDirtyFlag(UiDirtyFlag(1))
