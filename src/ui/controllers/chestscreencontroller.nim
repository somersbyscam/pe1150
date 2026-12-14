import api
import ui/controllers/containerevents

proc construct(self: ChestScreenController, model: MinecraftScreenModel, pos: BlockPos, interactionModel: InteractionModel, blockEntityType: BlockEntityType) {.impl: "chestscreencontroller_construct".} =
  construct(BlockScreenController(self), model, pos, interactionModel)
  let player = self.model.getPlayer()
  let managerModel = newChestContainerManagerModel(ContainerID(-1), player, self.associatedBlockPos, blockEntityType)
  player.setContainerManager(managerModel)
  let controller = newChestContainerManagerController(managerModel)
  self.containerManagerController = controller
  controller.registerContainerCallbacks()
  self.levelContainerManagerController = controller
  ChestScreenController_registerCoalesceOrder(self)
  ChestScreenController_registerAutoPlaceOrder(self)

proc registerBindings(self: ChestScreenController) {.impl: "chestscreencontroller_registerBindings".} =
  discard

proc construct(self: ChestScreenController, model: MinecraftScreenModel, entityId: EntityUniqueID, interactionModel: InteractionModel) {.impl: "chestscreencontroller_constructV2".} =
  construct(BlockScreenController(self), model, entityId, interactionModel)
  let player = self.model.getPlayer()
  let managerModel = newChestContainerManagerModel(ContainerID(-1), player, entityId)
  player.setContainerManager(managerModel)
  let controller = newChestContainerManagerController(managerModel)
  self.containerManagerController = controller
  controller.registerContainerCallbacks()
  self.levelContainerManagerController = controller
  ChestScreenController_registerCoalesceOrder(self)
  ChestScreenController_registerAutoPlaceOrder(self)

proc destruct(self: ChestScreenController) {.impl: "chestscreencontroller_destruct".} =
  BlockScreenController_destruct(self)

proc registerCoalesceOrder(self: ChestScreenController) {.impl: "chestscreencontroller_registerCoalesceOrder".} =
  self.coalesceOrderMap[lookupContainerName(cenHotbar)] = @[lookupContainerName(cenHotbar), lookupContainerName(cenLevelEntity), lookupContainerName(cenInventory)]
  self.coalesceOrderMap[lookupContainerName(cenInventory)] = @[lookupContainerName(cenInventory), lookupContainerName(cenLevelEntity), lookupContainerName(cenHotbar)]
  self.coalesceOrderMap[lookupContainerName(cenLevelEntity)] = @[lookupContainerName(cenLevelEntity), lookupContainerName(cenInventory), lookupContainerName(cenHotbar)]

proc registerAutoPlaceOrder(self: ChestScreenController) {.impl: "chestscreencontroller_registerAutoPlaceOrder".} =
  if int32(self.getInteractionModel()) == 0:
    self.autoPlaceOrderMap[lookupContainerName(cenCombinedHotbarAndInventory)] = @[makeAutoPlaceItem(lookupContainerName(cenLevelEntity))]
    self.autoPlaceOrderMap[lookupContainerName(cenLevelEntity)] = @[makeAutoPlaceItem(lookupContainerName(cenCombinedHotbarAndInventory))]
  else:
    self.autoPlaceOrderMap[lookupContainerName(cenHotbar)] = @[makeAutoPlaceItem(lookupContainerName(cenLevelEntity)), makeAutoPlaceItem(lookupContainerName(cenInventory))]
    self.autoPlaceOrderMap[lookupContainerName(cenInventory)] = @[makeAutoPlaceItem(lookupContainerName(cenLevelEntity)), makeAutoPlaceItem(lookupContainerName(cenHotbar))]
    self.autoPlaceOrderMap[lookupContainerName(cenLevelEntity)] = @[makeAutoPlaceItem(lookupContainerName(cenHotbar)), makeAutoPlaceItem(lookupContainerName(cenInventory))]

proc getLevelContainerManagerModel(self: ChestScreenController): LevelContainerManagerModel {.impl: "chestscreencontroller_getLevelContainerManagerModel".} =
  LevelContainerManagerModel(self.levelContainerManagerController.getContainerManagerModel())
