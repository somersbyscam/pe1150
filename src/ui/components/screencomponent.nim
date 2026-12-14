import api

proc construct(self: ScreenComponent, owner: UIControl) {.impl: "screencomponent_construct".} =
  construct(UIComponent(self), owner)
  self.renderGameBehind = true
  self.isShowingMenu = true
  self.sendEvents = true

proc destruct(self: ScreenComponent) {.impl: "screencomponent_destruct".} = discard

proc clone(self: ScreenComponent, owner: UIControl): UIComponent {.impl: "screencomponent_clone".} =
  let copy = newScreenComponent(owner)
  copy.screenIsNotFlushable = self.screenIsNotFlushable
  copy.renderGameBehind = self.renderGameBehind
  copy.absorbsInput = self.absorbsInput
  copy.isShowingMenu = self.isShowingMenu
  copy.isModal = self.isModal
  copy.shouldStealMouse = self.shouldStealMouse
  copy.screenDrawsLast = self.screenDrawsLast
  copy.isVRMode = self.isVRMode
  copy.forceRenderBelow = self.forceRenderBelow
  copy.sendEvents = self.sendEvents
  copy.lowFreqRendering = self.lowFreqRendering
  copy.closeOnPlayerHurt = self.closeOnPlayerHurt
  copy

proc setScreenIsNotFlushable(self: ScreenComponent, value: bool) {.impl: "screencomponent_setScreenIsNotFlushable".} = self.screenIsNotFlushable = value

proc getScreenIsNotFlushable(self: ScreenComponent): bool {.impl: "screencomponent_getScreenIsNotFlushable".} = self.screenIsNotFlushable

proc setRenderGameBehind(self: ScreenComponent, value: bool) {.impl: "screencomponent_setRenderGameBehind".} = self.renderGameBehind = value

proc getRenderGameBehind(self: ScreenComponent): bool {.impl: "screencomponent_getRenderGameBehind".} = self.renderGameBehind

proc setAbsorbsInput(self: ScreenComponent, value: bool) {.impl: "screencomponent_setAbsorbsInput".} = self.absorbsInput = value

proc getAbsorbsInput(self: ScreenComponent): bool {.impl: "screencomponent_getAbsorbsInput".} = self.absorbsInput

proc setIsShowingMenu(self: ScreenComponent, value: bool) {.impl: "screencomponent_setIsShowingMenu".} = self.isShowingMenu = value

proc getIsShowingMenu(self: ScreenComponent): bool {.impl: "screencomponent_getIsShowingMenu".} = self.isShowingMenu

proc setIsModal(self: ScreenComponent, value: bool) {.impl: "screencomponent_setIsModal".} = self.isModal = value

proc getIsModal(self: ScreenComponent): bool {.impl: "screencomponent_getIsModal".} = self.isModal

proc setShouldStealMouse(self: ScreenComponent, value: bool) {.impl: "screencomponent_setShouldStealMouse".} = self.shouldStealMouse = value

proc getShouldStealMouse(self: ScreenComponent): bool {.impl: "screencomponent_getShouldStealMouse".} = self.shouldStealMouse

proc setLowFreqRendering(self: ScreenComponent, value: bool) {.impl: "screencomponent_setLowFreqRendering".} = self.lowFreqRendering = value

proc getLowFreqRendering(self: ScreenComponent): bool {.impl: "screencomponent_getLowFreqRendering".} = self.lowFreqRendering

proc setScreenDrawsLast(self: ScreenComponent, value: bool) {.impl: "screencomponent_setScreenDrawsLast".} = self.screenDrawsLast = value

proc getScreenDrawsLast(self: ScreenComponent): bool {.impl: "screencomponent_getScreenDrawsLast".} = self.screenDrawsLast

proc setIsVRMode(self: ScreenComponent, value: bool) {.impl: "screencomponent_setIsVRMode".} = self.isVRMode = value

proc getIsVRMode(self: ScreenComponent): bool {.impl: "screencomponent_getIsVRMode".} = self.isVRMode

proc getForceRenderBelow(self: ScreenComponent): bool {.impl: "screencomponent_getForceRenderBelow".} = self.forceRenderBelow

proc setForceRenderBelow(self: ScreenComponent, value: bool) {.impl: "screencomponent_setForceRenderBelow".} = self.forceRenderBelow = value

proc getSendEvents(self: ScreenComponent): bool {.impl: "screencomponent_getSendEvents".} = self.sendEvents

proc setSendEvents(self: ScreenComponent, value: bool) {.impl: "screencomponent_setSendEvents".} = self.sendEvents = value

proc getCloseOnPlayerHurt(self: ScreenComponent): bool {.impl: "screencomponent_getCloseOnPlayerHurt".} = self.closeOnPlayerHurt

proc setCloseOnPlayerHurt(self: ScreenComponent, value: bool) {.impl: "screencomponent_setCloseOnPlayerHurt".} = self.closeOnPlayerHurt = value
