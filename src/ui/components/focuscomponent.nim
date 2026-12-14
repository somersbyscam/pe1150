import api

proc construct(self: FocusComponent, owner: UIControl) {.impl: "focuscomponent_construct".} =
  construct(UIComponent(self), owner)
  self.focusEnabled = true
  self.unk2cBit1 = false

proc destruct(self: FocusComponent) {.impl: "focuscomponent_destruct".} = discard

proc clone(self: FocusComponent, owner: UIControl): UIComponent {.impl: "focuscomponent_clone".} =
  let copy = newFocusComponent(owner)
  copy.defaultFocusPrecedence = self.defaultFocusPrecedence
  copy.focusEnabled = self.focusEnabled
  copy

proc getDefaultFocusPrecedence(self: FocusComponent): int32 {.impl: "focuscomponent_getDefaultFocusPrecedence".} = self.defaultFocusPrecedence

proc setDefaultFocusPrecedence(self: FocusComponent, precedence: int32) {.impl: "focuscomponent_setDefaultFocusPrecedence".} = self.defaultFocusPrecedence = precedence

proc getFocusEnabled(self: FocusComponent): bool {.impl: "focuscomponent_getFocusEnabled".} = self.focusEnabled

proc setFocusEnabled(self: FocusComponent, enabled: bool) {.impl: "focuscomponent_setFocusEnabled".} = self.focusEnabled = enabled

proc setFocusChangeOverride(self: FocusComponent, direction: UiCardinalDirection, name: string) {.impl: "focuscomponent_setFocusChangeOverride".} =
  let index = int32(direction)
  if index >= 1 and index <= 4:
    self.focusChangeOverrides[index - 1] = name

proc hasFocusChangeOverride(self: FocusComponent, direction: UiCardinalDirection): bool {.impl: "focuscomponent_hasFocusChangeOverride".} =
  let index = int32(direction)
  if index < 1 or index > 4:
    return false
  self.focusChangeOverrides[index - 1].len != 0

proc checkFocusChangeOverride(self: FocusComponent, direction: UiCardinalDirection, name: string): bool {.impl: "focuscomponent_checkFocusChangeOverride".} =
  let index = int32(direction)
  if index < 1 or index > 4:
    return false
  self.focusChangeOverrides[index - 1] == name

proc setFocusIdentifier(self: FocusComponent, identifier: string) {.impl: "focuscomponent_setFocusIdentifier".} = self.focusIdentifier = identifier

proc getFocusIdentifier(self: FocusComponent): string {.impl: "focuscomponent_getFocusIdentifier".} = self.focusIdentifier

proc initialize(self: FocusComponent, focusManager: FocusManager) {.impl: "focuscomponent_initialize".} = self.focusManager = focusManager

proc receive(self: FocusComponent, event: ScreenEvent): ComponentReceiveActionType {.impl: "focuscomponent_receive".} =
  if event.kind == 6:
    self.captureFocusPoint()
  ComponentReceiveActionType(0)

proc captureFocusPoint(self: FocusComponent) {.impl: "focuscomponent_captureFocusPoint".} =
  self.unk2cBit1 = false
  if self.focusManager == nil:
    return
  let focused = self.focusManager.getFocusedControl()
  if focused == nil:
    return
  let owner = self.getOwner()
  let isOwner = proc (control: UIControl): bool {.closure, raises: [].} = control == owner
  if focused.getAncestorWhere(isOwner) != nil:
    let size = focused.getSize()
    let position = focused.getPosition()
    self.unk10.x = size.x * 0.5'f32 + position.x
    self.unk10.y = 0.5'f32 * size.y + position.y
    self.unk2cBit1 = true
    self.focusManager.setFocusPositionCaptured(true)

proc receive(self: FocusComponent, tree: VisualTree, inputContext: var ScreenInputContext, animationController: var AnimationController, event: ScreenEvent): ComponentReceiveActionType {.impl: "focuscomponent_receiveV2".} =
  if event.kind == 9:
    self.applyCapturedFocusPoint(tree)
  ComponentReceiveActionType(0)

proc applyCapturedFocusPoint(self: FocusComponent, tree: VisualTree) {.impl: "focuscomponent_applyCapturedFocusPoint".} =
  if self.unk2cBit1 and self.focusManager != nil:
    if self.focusManager.focusPositionCaptured():
      self.focusManager.setFocusPosition(Vec2(x: self.unk10.x, y: self.unk10.y))
      self.focusManager.requestFocusReset(true)
      self.focusManager.setFocusPositionCaptured(false)
      self.unk2cBit1 = false
