import api

proc construct(self: MashupScreenController, model: MinecraftScreenModel, data: var MashupData, origin: StoreNavigationOrigin) {.impl: "mashupscreencontroller_construct".} =
  discard

proc registerTabNames(self: MashupScreenController) {.impl: "mashupscreencontroller_registerTabNames".} =
  discard

proc createTabs(self: MashupScreenController) {.impl: "mashupscreencontroller_createTabs".} =
  discard

proc registerEventHandlers(self: MashupScreenController) {.impl: "mashupscreencontroller_registerEventHandlers".} =
  discard

proc registerBindings(self: MashupScreenController) {.impl: "mashupscreencontroller_registerBindings".} =
  discard

proc addStaticScreenVars(self: MashupScreenController, json: var JsonValue) {.impl: "mashupscreencontroller_addStaticScreenVars".} =
  discard

proc getAdditionalScreenInfo(self: MashupScreenController): string {.impl: "mashupscreencontroller_getAdditionalScreenInfo".} =
  ""

proc handleNavigationClick(self: MashupScreenController, data: var ToggleChangeEventData): uint32 {.impl: "mashupscreencontroller_handleNavigationClick".} =
  0'u32

proc getButtonText(self: MashupScreenController): string {.impl: "mashupscreencontroller_getButtonText".} =
  ""

proc getButtonTextAction(self: MashupScreenController): string {.impl: "mashupscreencontroller_getButtonTextAction".} =
  ""

proc handleButtonPress(self: MashupScreenController) {.impl: "mashupscreencontroller_handleButtonPress".} =
  discard

proc handleTabSelectionExitBehavior(self: MashupScreenController) {.impl: "mashupscreencontroller_handleTabSelectionExitBehavior".} =
  discard

proc openMissingContentDialog(self: MashupScreenController) {.impl: "mashupscreencontroller_openMissingContentDialog".} =
  discard

proc destruct(self: MashupScreenController) {.impl: "mashupscreencontroller_destruct".} =
  discard
