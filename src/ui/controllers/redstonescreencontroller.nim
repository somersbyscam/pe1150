import api

proc attachLevelController(self: RedstoneScreenController, player: Player, managerModel: LevelContainerManagerModel) {.raises: [].} =
  player.setContainerManager(managerModel)
  let controller = newLevelContainerManagerController(managerModel)
  self.containerManagerController = controller
  controller.registerContainerCallbacks()
  self.levelContainerManagerController = controller

proc construct(self: RedstoneScreenController, model: MinecraftScreenModel, pos: BlockPos, screenType: RedstoneScreenType, interactionModel: InteractionModel) {.impl: "redstonescreencontroller_construct".} =
  construct(BlockScreenController(self), model, pos, interactionModel)
  let player = self.model.getPlayer()
  case int32(screenType)
  of 0:
    self.attachLevelController(player, newHopperContainerManagerModel(ContainerID(-1), player, self.associatedBlockPos))
  of 1:
    self.attachLevelController(player, newDropperContainerManagerModel(ContainerID(-1), player, self.associatedBlockPos))
  of 2:
    self.attachLevelController(player, newDispenserContainerManagerModel(ContainerID(-1), player, self.associatedBlockPos))
  else:
    discard

proc construct(self: RedstoneScreenController, model: MinecraftScreenModel, entityId: EntityUniqueID, interactionModel: InteractionModel) {.impl: "redstonescreencontroller_constructV2".} =
  construct(BlockScreenController(self), model, entityId, interactionModel)
  let player = self.model.getPlayer()
  self.attachLevelController(player, newHopperContainerManagerModel(ContainerID(-1), player, entityId))

proc destruct(self: RedstoneScreenController) {.impl: "redstonescreencontroller_destruct".} =
  BlockScreenController_destruct(self)
