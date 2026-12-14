import api
import ui/controllers/screenproperties

proc construct(self: AnvilScreenController, model: MinecraftScreenModel, pos: BlockPos, interactionModel: InteractionModel) {.impl: "anvilscreencontroller_construct".} =
  construct(ContainerScreenController(self), model, interactionModel)
  self.unk298 = 0
  ContainerScreenController_setAssociatedBlockPos(self, pos)
  let player = self.model.getPlayer()
  let managerModel = newAnvilContainerManagerModel(ContainerID(-1), player, self.associatedBlockPos)
  Player(player).setContainerManager(managerModel)
  self.anvilContainerManagerController = newAnvilContainerManagerController(managerModel)
  self.containerManagerController = self.anvilContainerManagerController
  self.containerManagerController.registerContainerCallbacks()
  self.registerEventHandlers()
  self.registerBindings()
  self.registerCoalesceOrder()
  self.registerAutoPlaceOrder()

proc registerEventHandlers(self: AnvilScreenController) {.impl: "anvilscreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  self.registerTextEditChangedEventHandler(int16(self.getNameId("#text_box_name")), proc (data: var TextEditScreenEventData, a1: int32): UiViewRequest {.closure, raises: [].} =
    let bag = data.propertyBag()
    let field = bag.getString("#property_field", "")
    self.anvilContainerManagerController.setResultName(bag.getString(field, ""))
    UiViewRequest(1))

proc registerBindings(self: AnvilScreenController) {.impl: "anvilscreencontroller_registerBindings".} =
  self.bindStringTo("#cost_text"): self.anvilContainerManagerController.getCostText()
  self.bindBoolTo("#cost_text_green"): self.anvilContainerManagerController.shouldDrawGreen()
  self.bindBoolTo("#cost_text_red"): self.anvilContainerManagerController.shouldDrawRed()
  self.bindBoolTo("#cross_out_icon"): self.anvilContainerManagerController.shouldCrossOutIconBeVisible()
  self.bindStringTo("#text_box_item_name"): self.anvilContainerManagerController.getResultName()
  self.bindBoolTo("#text_box_enabled"): self.anvilContainerManagerController.getHasInputItem() and not self.selectionActive()
  self.bindBoolTo("#x_helper_visible"): self.getGamepadHelperVisible() and int32(self.getInteractionModel()) == 0 and self.isSlotsPanelFocused()
  self.bindBoolTo("#y_helper_visible"): self.getGamepadHelperVisible() and int32(self.getInteractionModel()) == 0 and not self.isSlotsPanelFocused()

proc destruct(self: AnvilScreenController) {.impl: "anvilscreencontroller_destruct".} =
  self.anvilContainerManagerController.closeContainers()
  ContainerScreenController_destruct(self)

proc isStillValid(self: AnvilScreenController): bool {.impl: "anvilscreencontroller_isStillValid".} =
  if not self.model.isPlayerValid():
    return false
  self.anvilContainerManagerController.isAnvilValid(self.model.getPickRange())

proc registerCoalesceOrder(self: AnvilScreenController) {.impl: "anvilscreencontroller_registerCoalesceOrder".} =
  self.coalesceOrderMap[containerName(cenHotbar)] = @[containerName(cenHotbar), containerName(cenInventory), containerName(cenAnvilResult), containerName(cenAnvilInput), containerName(cenAnvilMaterial)]
  self.coalesceOrderMap[containerName(cenInventory)] = @[containerName(cenInventory), containerName(cenHotbar), containerName(cenAnvilResult), containerName(cenAnvilInput), containerName(cenAnvilMaterial)]
  self.coalesceOrderMap[containerName(cenAnvilInput)] = @[containerName(cenAnvilInput), containerName(cenInventory), containerName(cenHotbar), containerName(cenAnvilResult), containerName(cenAnvilMaterial)]
  self.coalesceOrderMap[containerName(cenAnvilMaterial)] = @[containerName(cenAnvilMaterial), containerName(cenInventory), containerName(cenHotbar), containerName(cenAnvilResult), containerName(cenAnvilInput)]
  self.coalesceOrderMap[containerName(cenAnvilResult)] = @[containerName(cenAnvilResult), containerName(cenInventory), containerName(cenHotbar), containerName(cenAnvilInput), containerName(cenAnvilMaterial)]

proc registerAutoPlaceOrder(self: AnvilScreenController) {.impl: "anvilscreencontroller_registerAutoPlaceOrder".} =
  if int32(self.getInteractionModel()) == 0:
    self.autoPlaceOrderMap[containerName(cenCombinedHotbarAndInventory)] = @[autoPlaceItem(cenAnvilInput, true), autoPlaceItem(cenAnvilMaterial, true)]
    self.autoPlaceOrderMap[containerName(cenAnvilInput)] = @[autoPlaceItem(cenCombinedHotbarAndInventory, false)]
    self.autoPlaceOrderMap[containerName(cenAnvilMaterial)] = @[autoPlaceItem(cenCombinedHotbarAndInventory, false)]
    self.autoPlaceOrderMap[containerName(cenAnvilResult)] = @[autoPlaceItem(cenCombinedHotbarAndInventory, false)]
  else:
    self.autoPlaceOrderMap[containerName(cenHotbar)] = @[autoPlaceItem(cenAnvilInput, true), autoPlaceItem(cenAnvilMaterial, true), autoPlaceItem(cenInventory, false)]
    self.autoPlaceOrderMap[containerName(cenInventory)] = @[autoPlaceItem(cenAnvilInput, true), autoPlaceItem(cenAnvilMaterial, true), autoPlaceItem(cenHotbar, false)]
    self.autoPlaceOrderMap[containerName(cenAnvilInput)] = @[autoPlaceItem(cenInventory, false), autoPlaceItem(cenHotbar, false)]
    self.autoPlaceOrderMap[containerName(cenAnvilMaterial)] = @[autoPlaceItem(cenInventory, false), autoPlaceItem(cenHotbar, false)]
    self.autoPlaceOrderMap[containerName(cenAnvilResult)] = @[autoPlaceItem(cenHotbar, false), autoPlaceItem(cenInventory, false)]

proc getButtonADescription(self: AnvilScreenController): string {.impl: "anvilscreencontroller_getButtonADescription".} =
  if int32(self.getInteractionModel()) != 0:
    if self.unk298 == 2:
      return "controller.buttonTip.take"
  elif self.isSlotsPanelFocused():
    if cast[uint32](self.unk298) < 2'u32:
      return "controller.buttonTip.select.slot"
    if self.unk298 == 2:
      return "controller.buttonTip.takeItem"
  elif self.isInventoryPanelFocused():
    return "controller.buttonTip.addItem"
  ContainerScreenController_getButtonADescription(self)

proc getButtonBDescription(self: AnvilScreenController): string {.impl: "anvilscreencontroller_getButtonBDescription".} =
  if int32(self.getInteractionModel()) == 0 and self.isInventoryPanelFocused():
    return "controller.buttonTip.backToAnvil"
  MinecraftScreenController_getButtonBDescription(self)

proc getButtonXDescription(self: AnvilScreenController): string {.impl: "anvilscreencontroller_getButtonXDescription".} =
  if int32(self.getInteractionModel()) != 0:
    if self.unk298 == 2:
      return "controller.buttonTip.take"
    return ContainerScreenController_getButtonXDescription(self)
  if not self.isSlotsPanelFocused():
    return "controller.buttonTip.take"
  case self.unk298
  of 2: "controller.buttonTip.takeItem"
  of 1: "controller.buttonTip.removeMaterial"
  of 0: "controller.buttonTip.removeInput"
  else: ContainerScreenController_getButtonXDescription(self)

proc getButtonYDescription(self: AnvilScreenController): string {.impl: "anvilscreencontroller_getButtonYDescription".} =
  if int32(self.getInteractionModel()) == 0 and not self.isSlotsPanelFocused():
    return "controller.buttonTip.addItemStack"
  MinecraftScreenController_getButtonYDescription(self)

proc onContainerSlotHovered(self: AnvilScreenController, collectionName: string, collectionIndex: int32) {.impl: "anvilscreencontroller_onContainerSlotHovered".} =
  if collectionName == ContainerModel.ContainerEnumNameMap[ContainerEnumName.cenAnvilResult]:
    self.unk298 = 2
  elif collectionName == ContainerModel.ContainerEnumNameMap[ContainerEnumName.cenAnvilMaterial]:
    self.unk298 = 1
  else:
    self.unk298 = 0
  ContainerScreenController_onContainerSlotHovered(self, collectionName, collectionIndex)
