import api
import ui/controllers/screenproperties

proc construct(self: BrewingStandScreenController, model: MinecraftScreenModel, pos: BlockPos, interactionModel: InteractionModel) {.impl: "brewingstandscreencontroller_construct".} =
  construct(ContainerScreenController(self), model, interactionModel)
  self.unk290 = 6
  ContainerScreenController_setAssociatedBlockPos(self, pos)
  let player = self.model.getPlayer()
  let managerModel = newBrewingStandContainerManagerModel(ContainerID(-1), player, self.associatedBlockPos)
  Player(player).setContainerManager(managerModel)
  self.brewingStandContainerManagerController = newBrewingStandContainerManagerController(managerModel)
  self.containerManagerController = self.brewingStandContainerManagerController
  self.containerManagerController.registerContainerCallbacks()
  self.registerBindings()
  self.registerCoalesceOrder()
  self.registerAutoPlaceOrder()

proc registerBindings(self: BrewingStandScreenController) {.impl: "brewingstandscreencontroller_registerBindings".} =
  self.bindFloatTo("#brewing_bubbles_ratio"): float32(0x1d'i32 - self.brewingStandContainerManagerController.getBubbleProgress(0x1d)) * cast[float32](0x3d0d3dcb'u32)
  self.bindFloatTo("#brewing_arrow_ratio"): float32(0x1c'i32 - self.brewingStandContainerManagerController.getBrewProgress(0x1c)) * cast[float32](0x3d124925'u32)
  self.bindBoolForCollectionTo("brewing_result_items", "#empty_bottle_image_visible"): self.shouldEmptyBottleImageBeVisible(index)
  self.bindBoolTo("#x_helper_visible"): self.getGamepadHelperVisible() and int32(self.getInteractionModel()) == 0 and self.isSlotsPanelFocused()
  self.bindBoolTo("#y_helper_visible"): self.getGamepadHelperVisible() and int32(self.getInteractionModel()) == 0 and not self.isSlotsPanelFocused()

proc destruct(self: BrewingStandScreenController) {.impl: "brewingstandscreencontroller_destruct".} =
  self.brewingStandContainerManagerController.closeContainers()
  ContainerScreenController_destruct(self)

proc isStillValid(self: BrewingStandScreenController): bool {.impl: "brewingstandscreencontroller_isStillValid".} =
  if not self.model.isPlayerValid():
    return false
  self.brewingStandContainerManagerController.isStandValid(self.model.getPickRange())

proc registerCoalesceOrder(self: BrewingStandScreenController) {.impl: "brewingstandscreencontroller_registerCoalesceOrder".} =
  self.coalesceOrderMap[containerName(cenHotbar)] = @[containerName(cenHotbar), containerName(cenBrewingResult), containerName(cenBrewingInput), containerName(cenInventory)]
  self.coalesceOrderMap[containerName(cenInventory)] = @[containerName(cenInventory), containerName(cenBrewingResult), containerName(cenBrewingInput), containerName(cenHotbar)]
  self.coalesceOrderMap[containerName(cenBrewingResult)] = @[containerName(cenBrewingResult), containerName(cenBrewingInput), containerName(cenInventory), containerName(cenHotbar)]
  self.coalesceOrderMap[containerName(cenBrewingInput)] = @[containerName(cenBrewingInput), containerName(cenBrewingResult), containerName(cenInventory), containerName(cenHotbar)]

proc registerAutoPlaceOrder(self: BrewingStandScreenController) {.impl: "brewingstandscreencontroller_registerAutoPlaceOrder".} =
  if int32(self.getInteractionModel()) == 0:
    self.autoPlaceOrderMap[containerName(cenCombinedHotbarAndInventory)] = @[autoPlaceItem(cenBrewingResult, true), autoPlaceItem(cenBrewingInput, true)]
    self.autoPlaceOrderMap[containerName(cenBrewingResult)] = @[autoPlaceItem(cenCombinedHotbarAndInventory, false)]
    self.autoPlaceOrderMap[containerName(cenBrewingInput)] = @[autoPlaceItem(cenCombinedHotbarAndInventory, false)]
  else:
    self.autoPlaceOrderMap[containerName(cenHotbar)] = @[autoPlaceItem(cenBrewingResult, true), autoPlaceItem(cenBrewingInput, true), autoPlaceItem(cenInventory, false)]
    self.autoPlaceOrderMap[containerName(cenInventory)] = @[autoPlaceItem(cenBrewingResult, true), autoPlaceItem(cenBrewingInput, true), autoPlaceItem(cenHotbar, false)]
    self.autoPlaceOrderMap[containerName(cenBrewingResult)] = @[autoPlaceItem(cenHotbar, false), autoPlaceItem(cenInventory, false)]
    self.autoPlaceOrderMap[containerName(cenBrewingInput)] = @[autoPlaceItem(cenInventory, false), autoPlaceItem(cenHotbar, false)]

proc getButtonADescription(self: BrewingStandScreenController): string {.impl: "brewingstandscreencontroller_getButtonADescription".} =
  if int32(self.getInteractionModel()) != 0:
    return ContainerScreenController_getButtonADescription(self)
  if self.isSlotsPanelFocused():
    return "controller.buttonTip.select.slot"
  "controller.buttonTip.takeItem"

proc getButtonBDescription(self: BrewingStandScreenController): string {.impl: "brewingstandscreencontroller_getButtonBDescription".} =
  if int32(self.getInteractionModel()) == 0 and self.isInventoryPanelFocused():
    return "controller.buttonTip.backToBrewing"
  MinecraftScreenController_getButtonBDescription(self)

proc getButtonXDescription(self: BrewingStandScreenController): string {.impl: "brewingstandscreencontroller_getButtonXDescription".} =
  if int32(self.getInteractionModel()) != 0:
    return ContainerScreenController_getButtonXDescription(self)
  if self.unk290 == 6:
    return "controller.buttonTip.removeInput"
  "controller.buttonTip.takeItem"

proc getButtonYDescription(self: BrewingStandScreenController): string {.impl: "brewingstandscreencontroller_getButtonYDescription".} =
  if int32(self.getInteractionModel()) == 0 and not self.isSlotsPanelFocused():
    return "controller.buttonTip.addItemStack"
  MinecraftScreenController_getButtonYDescription(self)

proc onContainerSlotHovered(self: BrewingStandScreenController, collectionName: string, collectionIndex: int32) {.impl: "brewingstandscreencontroller_onContainerSlotHovered".} =
  var hovered = 6'i32
  if collectionName == ContainerModel.ContainerEnumNameMap[ContainerEnumName.cenBrewingResult]:
    hovered = 7
  self.unk290 = hovered
  ContainerScreenController_onContainerSlotHovered(self, collectionName, collectionIndex)

proc addToOrder(self: BrewingStandScreenController, order: var seq[string], a1: string, a2: string) {.impl: "brewingstandscreencontroller_addToOrder".} =
  if a1 == a2:
    return
  order.add(a2)

proc shouldEmptyBottleImageBeVisible(self: BrewingStandScreenController, slot: int32): bool {.impl: "brewingstandscreencontroller_shouldEmptyBottleImageBeVisible".} =
  let item = addr self.brewingStandContainerManagerController.getItemInstance(ContainerModel.ContainerEnumNameMap[ContainerEnumName.cenBrewingResult], slot)
  if item[].valid and item[].item != nil:
    return item[].isNull()
  true
