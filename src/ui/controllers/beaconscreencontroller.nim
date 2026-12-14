import api
import ui/controllers/screenproperties

proc construct(self: BeaconScreenController, model: MinecraftScreenModel, pos: BlockPos, interactionModel: InteractionModel) {.impl: "beaconscreencontroller_construct".} =
  let self {.cursor.} = self
  construct(ContainerScreenController(self), model, interactionModel)
  self.bindBoolForAnyCollectionTo("#active"): self.isButtonActive(collection) or self.isButtonSelected(collection)
  self.bindBoolForAnyCollectionTo("#inactive"): self.isButtonInactive(collection)
  self.bindBoolForAnyCollectionTo("#selected"): self.isButtonSelected(collection)
  self.bindBoolForAnyCollectionTo("#button_visible"): not self.isButtonHidden(collection)
  self.bindStringForAnyCollectionTo("#button_hover"): self.getButtonHoverText(collection)
  self.bindBoolForAnyCollectionTo("#extra_image_selection"): self.isSecondaryEffect(collection)
  self.onButtonClick("button.menu_ok"): UiViewRequest(self.onButtonClicked(if bag == nil: nil else: addr bag.bag))
  self.setAssociatedBlockPos(pos)
  let player = self.model.getPlayer()
  let managerModel = newBeaconContainerManagerModel(ContainerID(-1), player, pos)
  player.setContainerManager(managerModel)
  self.beaconContainerManagerController = newBeaconContainerManagerController(managerModel)
  self.containerManagerController = self.beaconContainerManagerController
  self.containerManagerController.registerContainerCallbacks()
  self.registerCoalesceOrder()
  self.registerAutoPlaceOrder()

proc destruct(self: BeaconScreenController) {.impl: "beaconscreencontroller_destruct".} =
  self.beaconContainerManagerController.closeContainers()
  ContainerScreenController_destruct(self)

proc isStillValid(self: BeaconScreenController): bool {.impl: "beaconscreencontroller_isStillValid".} =
  if not self.model.isPlayerValid():
    return false
  if not self.beaconContainerManagerController.isBeaconValid(self.model.getPickRange()):
    return false
  MinecraftScreenController_isStillValid(self)

proc registerCoalesceOrder(self: BeaconScreenController) {.impl: "beaconscreencontroller_registerCoalesceOrder".} =
  self.coalesceOrderMap[containerName(cenHotbar)] = @[containerName(cenHotbar), containerName(cenBeaconPayment), containerName(cenInventory)]
  self.coalesceOrderMap[containerName(cenInventory)] = @[containerName(cenInventory), containerName(cenBeaconPayment), containerName(cenHotbar)]
  self.coalesceOrderMap[containerName(cenBeaconPayment)] = @[containerName(cenBeaconPayment), containerName(cenInventory), containerName(cenHotbar)]

proc registerAutoPlaceOrder(self: BeaconScreenController) {.impl: "beaconscreencontroller_registerAutoPlaceOrder".} =
  if int32(self.getInteractionModel()) == 0:
    self.autoPlaceOrderMap[containerName(cenCombinedHotbarAndInventory)] = @[autoPlaceItem(cenBeaconPayment, true)]
    self.autoPlaceOrderMap[containerName(cenBeaconPayment)] = @[autoPlaceItem(cenCombinedHotbarAndInventory, true)]
  else:
    self.autoPlaceOrderMap[containerName(cenHotbar)] = @[autoPlaceItem(cenBeaconPayment, true), autoPlaceItem(cenInventory, true), autoPlaceItem(cenHotbar, false)]
    self.autoPlaceOrderMap[containerName(cenInventory)] = @[autoPlaceItem(cenBeaconPayment, true), autoPlaceItem(cenHotbar, true), autoPlaceItem(cenInventory, false)]
    self.autoPlaceOrderMap[containerName(cenBeaconPayment)] = @[autoPlaceItem(cenHotbar, true), autoPlaceItem(cenInventory, true), autoPlaceItem(cenBeaconPayment, false)]

proc isButtonActive(self: BeaconScreenController, buttonName: string): bool {.impl: "beaconscreencontroller_isButtonActive".} =
  if self.beaconContainerManagerController == nil:
    return false
  int32(self.beaconContainerManagerController.getButtonStatus(buttonName)) == 0

proc isButtonInactive(self: BeaconScreenController, buttonName: string): bool {.impl: "beaconscreencontroller_isButtonInactive".} =
  if self.beaconContainerManagerController == nil:
    return false
  int32(self.beaconContainerManagerController.getButtonStatus(buttonName)) == 1

proc isButtonSelected(self: BeaconScreenController, buttonName: string): bool {.impl: "beaconscreencontroller_isButtonSelected".} =
  if self.beaconContainerManagerController == nil:
    return false
  int32(self.beaconContainerManagerController.getButtonStatus(buttonName)) == 3

proc isButtonHidden(self: BeaconScreenController, buttonName: string): bool {.impl: "beaconscreencontroller_isButtonHidden".} =
  if self.beaconContainerManagerController == nil:
    return false
  int32(self.beaconContainerManagerController.getButtonStatus(buttonName)) == 2

proc isSecondaryEffect(self: BeaconScreenController, buttonName: string): bool {.impl: "beaconscreencontroller_isSecondaryEffect".} =
  if self.beaconContainerManagerController == nil:
    return false
  self.beaconContainerManagerController.isSecondaryEffect(buttonName)

proc onButtonClicked(self: BeaconScreenController, a0: ptr PropertyBag): uint32 {.impl: "beaconscreencontroller_onButtonClicked".} =
  if a0 == nil:
    return 1
  if self.beaconContainerManagerController == nil:
    return 1
  let name = getString(a0.json, "#collection_name", "")
  if name.len == 0:
    return 1
  if self.beaconContainerManagerController != nil and int32(self.beaconContainerManagerController.getButtonStatus(name)) == 0:
    if self.beaconContainerManagerController.buttonClicked(BeaconContainerManagerController.buttonNameToButtonId(name)):
      self.model.leaveScreen()
    return 1
  0

proc getButtonHoverText(self: BeaconScreenController, buttonName: string): string {.impl: "beaconscreencontroller_getButtonHoverText".} =
  self.beaconContainerManagerController.getButtonHoverText(buttonName)
