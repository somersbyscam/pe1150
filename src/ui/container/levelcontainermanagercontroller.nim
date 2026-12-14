import api

proc construct(self: LevelContainerManagerController, model: LevelContainerManagerModel) {.impl: "levelcontainermanagercontroller_construct".} =
  construct(ContainerManagerController(self), model)
  self.levelContainerManagerModel = weak(model)

proc destruct(self: LevelContainerManagerController) {.impl: "levelcontainermanagercontroller_destruct".} =
  self.levelContainerManagerModel.reset()
  ContainerManagerController_destruct(self)

proc isContainerValid(self: LevelContainerManagerController, distance: float32): bool {.impl: "levelcontainermanagercontroller_isContainerValid".} =
  if self.levelContainerManagerModel.lock() == nil:
    return false
  self.levelContainerManagerModel.lock().isValid(distance)
