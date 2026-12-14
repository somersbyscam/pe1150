import api
import ui/controllers/containerevents

proc construct(self: BlockScreenController, model: MinecraftScreenModel, pos: BlockPos, interactionModel: InteractionModel) {.impl: "blockscreencontroller_construct".} =
  construct(ContainerScreenController(self), model, interactionModel)
  ContainerScreenController_setAssociatedBlockPos(self, pos)
  BlockScreenController_registerCoalesceOrder(self)
  BlockScreenController_registerAutoPlaceOrder(self)

proc construct(self: BlockScreenController, model: MinecraftScreenModel, entityId: EntityUniqueID, interactionModel: InteractionModel) {.impl: "blockscreencontroller_constructV2".} =
  construct(ContainerScreenController(self), model, interactionModel)
  ContainerScreenController_setAssociatedEntityUniqueID(self, entityId)
  BlockScreenController_registerCoalesceOrder(self)
  BlockScreenController_registerAutoPlaceOrder(self)

proc destruct(self: BlockScreenController) {.impl: "blockscreencontroller_destruct".} =
  self.levelContainerManagerController.closeContainers()
  ContainerScreenController_destruct(self)

proc isStillValid(self: BlockScreenController): bool {.impl: "blockscreencontroller_isStillValid".} =
  if not self.model.isPlayerValid():
    return false
  self.levelContainerManagerController.isContainerValid(self.model.getPickRange())

proc registerCoalesceOrder(self: BlockScreenController) {.impl: "blockscreencontroller_registerCoalesceOrder".} =
  self.coalesceOrderMap[lookupContainerName(cenHotbar)] = @[lookupContainerName(cenHotbar), lookupContainerName(cenLevelEntity), lookupContainerName(cenInventory)]
  self.coalesceOrderMap[lookupContainerName(cenInventory)] = @[lookupContainerName(cenInventory), lookupContainerName(cenLevelEntity), lookupContainerName(cenHotbar)]
  self.coalesceOrderMap[lookupContainerName(cenLevelEntity)] = @[lookupContainerName(cenLevelEntity), lookupContainerName(cenInventory), lookupContainerName(cenHotbar)]

proc registerAutoPlaceOrder(self: BlockScreenController) {.impl: "blockscreencontroller_registerAutoPlaceOrder".} =
  if int32(self.getInteractionModel()) == 0:
    self.autoPlaceOrderMap[lookupContainerName(cenCombinedHotbarAndInventory)] = @[makeAutoPlaceItem(lookupContainerName(cenLevelEntity))]
    self.autoPlaceOrderMap[lookupContainerName(cenLevelEntity)] = @[makeAutoPlaceItem(lookupContainerName(cenCombinedHotbarAndInventory))]
  else:
    self.autoPlaceOrderMap[lookupContainerName(cenHotbar)] = @[makeAutoPlaceItem(lookupContainerName(cenLevelEntity)), makeAutoPlaceItem(lookupContainerName(cenInventory))]
    self.autoPlaceOrderMap[lookupContainerName(cenInventory)] = @[makeAutoPlaceItem(lookupContainerName(cenLevelEntity)), makeAutoPlaceItem(lookupContainerName(cenHotbar))]
    self.autoPlaceOrderMap[lookupContainerName(cenLevelEntity)] = @[makeAutoPlaceItem(lookupContainerName(cenHotbar)), makeAutoPlaceItem(lookupContainerName(cenInventory))]
