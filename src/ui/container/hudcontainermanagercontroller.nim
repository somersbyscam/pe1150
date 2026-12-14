import api

proc construct(self: HudContainerManagerController, model: HudContainerManagerModel) {.impl: "hudcontainermanagercontroller_construct".} =
  construct(ContainerManagerController(self), model)
  self.hudContainerManagerModel = weak(model)

proc destruct(self: HudContainerManagerController) {.impl: "hudcontainermanagercontroller_destruct".} =
  self.hudContainerManagerModel.reset()
  ContainerManagerController_destruct(self)

proc refreshHotbar(self: HudContainerManagerController) {.impl: "hudcontainermanagercontroller_refreshHotbar".} =
  if self.hudContainerManagerModel.lock() != nil:
    self.hudContainerManagerModel.lock().refreshHotbar()

proc broadcastContainerChanges(self: HudContainerManagerController) {.impl: "hudcontainermanagercontroller_broadcastContainerChanges".} =
  if self.hudContainerManagerModel.lock() != nil:
    self.hudContainerManagerModel.lock().broadcastChanges()
