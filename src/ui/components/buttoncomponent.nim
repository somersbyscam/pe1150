import api

proc construct(self: ButtonComponent, owner: UIControl) {.impl: "buttoncomponent_construct".} =
  construct(UIComponent(self), owner)
  self.pressed = false
  self.hover = false

proc destruct(self: ButtonComponent) {.impl: "buttoncomponent_destruct".} = discard

proc clone(self: ButtonComponent, owner: UIControl): UIComponent {.impl: "buttoncomponent_clone".} =
  let copy = newButtonComponent(owner)
  copy.defaultStateControl = self.defaultStateControl
  copy.hoverStateControl = self.hoverStateControl
  copy.pressedStateControl = self.pressedStateControl
  copy.lockedStateControl = self.lockedStateControl
  copy.pressed = self.pressed
  copy.hover = self.hover
  copy

proc getDefaultStateControl(self: ButtonComponent): WeakRef[UIControl] {.impl: "buttoncomponent_getDefaultStateControl".} = self.defaultStateControl

proc setDefaultStateControl(self: ButtonComponent, control: WeakRef[UIControl]) {.impl: "buttoncomponent_setDefaultStateControl".} =
  self.defaultStateControl = control
  self.updateControlVisibility()

proc updateControlVisibility(self: ButtonComponent) {.impl: "buttoncomponent_updateControlVisibility".} =
  if self.isLocked():
    let locked = self.lockedStateControl.lock()
    if locked != nil:
      locked.setVisible(true, true, true)
    self.setVisible(self.defaultStateControl, locked == nil)
    self.setVisible(self.pressedStateControl, false)
    self.setVisible(self.hoverStateControl, false)
    return
  if not self.pressed:
    self.setVisible(self.lockedStateControl, false)
    self.setVisible(self.pressedStateControl, false)
    if not self.hover:
      self.setVisible(self.hoverStateControl, false)
      self.setVisible(self.defaultStateControl, true)
      return
    self.setVisible(self.hoverStateControl, true)
  else:
    self.setVisible(self.lockedStateControl, false)
    self.setVisible(self.pressedStateControl, true)
    self.setVisible(self.hoverStateControl, false)
  self.setVisible(self.defaultStateControl, false)

proc getHoverStateControl(self: ButtonComponent): WeakRef[UIControl] {.impl: "buttoncomponent_getHoverStateControl".} = self.hoverStateControl

proc setHoverStateControl(self: ButtonComponent, control: WeakRef[UIControl]) {.impl: "buttoncomponent_setHoverStateControl".} =
  self.hoverStateControl = control
  self.updateControlVisibility()

proc getPressedStateControl(self: ButtonComponent): WeakRef[UIControl] {.impl: "buttoncomponent_getPressedStateControl".} = self.pressedStateControl

proc setPressedStateControl(self: ButtonComponent, control: WeakRef[UIControl]) {.impl: "buttoncomponent_setPressedStateControl".} =
  self.pressedStateControl = control
  self.updateControlVisibility()

proc getLockedStateControl(self: ButtonComponent): WeakRef[UIControl] {.impl: "buttoncomponent_getLockedStateControl".} = self.lockedStateControl

proc setLockedStateControl(self: ButtonComponent, control: WeakRef[UIControl]) {.impl: "buttoncomponent_setLockedStateControl".} =
  self.lockedStateControl = control
  self.updateControlVisibility()

proc receive(self: ButtonComponent, event: ScreenEvent): ComponentReceiveActionType {.impl: "buttoncomponent_receive".} =
  if event.kind == 0x12:
    self.updateControlVisibility()
  ComponentReceiveActionType(0)

proc receive(self: ButtonComponent, tree: VisualTree, inputContext: var ScreenInputContext, animationController: var AnimationController, event: ScreenEvent): ComponentReceiveActionType {.impl: "buttoncomponent_receiveV2".} =
  if self.isLocked():
    return ComponentReceiveActionType(0)
  if event.kind == 2:
    self.hover = event.data[4] != 0
    if event.data[4] == 0 and self.pressed:
      self.pressed = false
  else:
    if event.kind != 1:
      return ComponentReceiveActionType(0)
    let before = self.pressed
    var after = before
    if event.data[5] == 0:
      self.pressed = false
      after = false
    elif event.data[5] == 1:
      self.pressed = true
      after = true
    if before == after:
      return ComponentReceiveActionType(0)
    let flag = if after: event.data[7] else: event.data[6]
    if flag == 0:
      return ComponentReceiveActionType(0)
  self.updateControlVisibility()
  ComponentReceiveActionType(0)

proc onVisibilityChanged(self: ButtonComponent, visible: bool) {.impl: "buttoncomponent_onVisibilityChanged".} =
  if not visible:
    self.pressed = false
    self.hover = false
    self.updateControlVisibility()

proc onEnabledChanged(self: ButtonComponent, enabled: bool) {.impl: "buttoncomponent_onEnabledChanged".} =
  if not enabled:
    self.pressed = false
    self.hover = false

proc setVisible(self: ButtonComponent, control: WeakRef[UIControl], visible: bool) {.impl: "buttoncomponent_setVisible".} =
  let target = control.lock()
  if target != nil:
    target.setVisible(visible, false, true)
