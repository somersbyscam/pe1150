import api

proc construct(self: LocalWorldUploadScreenController, model: PlayScreenModel, a1: string) {.impl: "localworlduploadscreencontroller_construct".} =
  construct(PlayScreenController(self), model, PlayScreenDefaultTab(0))
  self.unk1cc = a1
  self.registerEventHandlers()

proc registerEventHandlers(self: LocalWorldUploadScreenController) {.impl: "localworlduploadscreencontroller_registerEventHandlers".} =
  discard

proc destruct(self: LocalWorldUploadScreenController) {.impl: "localworlduploadscreencontroller_destruct".} =
  PlayScreenController_destruct(self)

proc addStaticScreenVars(self: LocalWorldUploadScreenController, vars: var JsonValue) {.impl: "localworlduploadscreencontroller_addStaticScreenVars".} =
  discard
