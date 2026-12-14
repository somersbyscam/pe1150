import api
import ui/controllers/controlbindings

proc createFurnaceContainerManagerController(self: FurnaceScreenController, pos: BlockPos): FurnaceContainerManagerController {.raises: [].} =
  let player = self.model.getPlayer()
  let managerModel = newFurnaceContainerManagerModel(ContainerID(-1), player, pos)
  player.setContainerManager(managerModel)
  result = newFurnaceContainerManagerController(managerModel)
  self.containerManagerController = result
  result.registerContainerCallbacks()

proc construct(self: FurnaceScreenController, model: MinecraftScreenModel, pos: BlockPos, interactionModel: InteractionModel) {.impl: "furnacescreencontroller_construct".} =
  construct(ContainerScreenController(self), model, interactionModel)
  self.furnaceContainerManagerController = nil
  self.unk298 = 0x13
  ContainerScreenController_setAssociatedBlockPos(self, pos)
  self.furnaceContainerManagerController = self.createFurnaceContainerManagerController(self.associatedBlockPos)
  self.registerBindings()
  self.registerCoalesceOrder()
  self.registerAutoPlaceOrder()

proc registerBindings(self: FurnaceScreenController) {.impl: "furnacescreencontroller_registerBindings".} =
  let self {.cursor.} = self
  self.bindFloat(bindingHash("#furnace_flame_ratio"), proc (): float32 {.closure, raises: [].} =
    float32(13 - self.furnaceContainerManagerController.getLitProgress(13)) * cast[float32](0x3d9d89d9'u32), bindAlways)
  self.bindFloat(bindingHash("#furnace_arrow_ratio"), proc (): float32 {.closure, raises: [].} =
    float32(22 - self.furnaceContainerManagerController.getBurnProgress(22)) * cast[float32](0x3d3a2e8c'u32), bindAlways)
  self.bindString(bindingHash("#output_name"), proc (): string {.closure, raises: [].} =
    self.furnaceContainerManagerController.getOutputName(), bindAlways)
  self.bindInt(bindingHash("#output_id"), proc (): int32 {.closure, raises: [].} =
    self.furnaceContainerManagerController.getOutputId(), bindAlways)
  self.bindBool(bindingHash("#x_helper_visible"), proc (): bool {.closure, raises: [].} =
    if self.getGamepadHelperVisible() and int32(self.getInteractionModel()) == 0:
      return self.isSlotsPanelFocused()
    false, bindAlways)
  self.bindBool(bindingHash("#y_helper_visible"), proc (): bool {.closure, raises: [].} =
    if self.getGamepadHelperVisible() and int32(self.getInteractionModel()) == 0:
      return not self.isSlotsPanelFocused()
    false, bindAlways)

proc destruct(self: FurnaceScreenController) {.impl: "furnacescreencontroller_destruct".} =
  self.furnaceContainerManagerController.closeContainers()
  ContainerScreenController_destruct(self)

proc isStillValid(self: FurnaceScreenController): bool {.impl: "furnacescreencontroller_isStillValid".} =
  if not self.model.isPlayerValid():
    return false
  self.furnaceContainerManagerController.isFurnaceValid(self.model.getPickRange())

proc registerCoalesceOrder(self: FurnaceScreenController) {.impl: "furnacescreencontroller_registerCoalesceOrder".} =
  self.coalesceOrderMap[lookupContainerName(cenHotbar)] = @[lookupContainerName(cenHotbar), lookupContainerName(cenFurnaceOutput), lookupContainerName(cenFurnaceFuel), lookupContainerName(cenFurnaceIngredient), lookupContainerName(cenInventory)]
  self.coalesceOrderMap[lookupContainerName(cenInventory)] = @[lookupContainerName(cenInventory), lookupContainerName(cenFurnaceOutput), lookupContainerName(cenFurnaceFuel), lookupContainerName(cenFurnaceIngredient), lookupContainerName(cenHotbar)]
  self.coalesceOrderMap[lookupContainerName(cenFurnaceOutput)] = @[lookupContainerName(cenFurnaceOutput), lookupContainerName(cenFurnaceFuel), lookupContainerName(cenFurnaceIngredient), lookupContainerName(cenInventory), lookupContainerName(cenHotbar)]
  self.coalesceOrderMap[lookupContainerName(cenFurnaceFuel)] = @[lookupContainerName(cenFurnaceFuel), lookupContainerName(cenFurnaceOutput), lookupContainerName(cenFurnaceIngredient), lookupContainerName(cenInventory), lookupContainerName(cenHotbar)]
  self.coalesceOrderMap[lookupContainerName(cenFurnaceIngredient)] = @[lookupContainerName(cenFurnaceIngredient), lookupContainerName(cenFurnaceOutput), lookupContainerName(cenFurnaceFuel), lookupContainerName(cenInventory), lookupContainerName(cenHotbar)]

proc registerAutoPlaceOrder(self: FurnaceScreenController) {.impl: "furnacescreencontroller_registerAutoPlaceOrder".} =
  if int32(self.getInteractionModel()) == 0:
    self.autoPlaceOrderMap[lookupContainerName(cenCombinedHotbarAndInventory)] = @[makeAutoPlaceItem(cenFurnaceFuel, true), makeAutoPlaceItem(cenFurnaceIngredient, true)]
    self.autoPlaceOrderMap[lookupContainerName(cenFurnaceOutput)] = @[makeAutoPlaceItem(cenCombinedHotbarAndInventory, false)]
    self.autoPlaceOrderMap[lookupContainerName(cenFurnaceFuel)] = @[makeAutoPlaceItem(cenCombinedHotbarAndInventory, false)]
    self.autoPlaceOrderMap[lookupContainerName(cenFurnaceIngredient)] = @[makeAutoPlaceItem(cenCombinedHotbarAndInventory, false)]
  else:
    self.autoPlaceOrderMap[lookupContainerName(cenHotbar)] = @[makeAutoPlaceItem(cenFurnaceFuel, true), makeAutoPlaceItem(cenFurnaceIngredient, true), makeAutoPlaceItem(cenInventory, false)]
    self.autoPlaceOrderMap[lookupContainerName(cenInventory)] = @[makeAutoPlaceItem(cenFurnaceFuel, true), makeAutoPlaceItem(cenFurnaceIngredient, true), makeAutoPlaceItem(cenHotbar, false)]
    self.autoPlaceOrderMap[lookupContainerName(cenFurnaceOutput)] = @[makeAutoPlaceItem(cenHotbar, false), makeAutoPlaceItem(cenInventory, false)]
    self.autoPlaceOrderMap[lookupContainerName(cenFurnaceFuel)] = @[makeAutoPlaceItem(cenInventory, false), makeAutoPlaceItem(cenHotbar, false)]
    self.autoPlaceOrderMap[lookupContainerName(cenFurnaceIngredient)] = @[makeAutoPlaceItem(cenInventory, false), makeAutoPlaceItem(cenHotbar, false)]

proc getButtonADescription(self: FurnaceScreenController): string {.impl: "furnacescreencontroller_getButtonADescription".} =
  if int32(self.getInteractionModel()) != 0:
    if self.unk298 == 0x14:
      return "controller.buttonTip.take"
  else:
    if self.isSlotsPanelFocused():
      if self.unk298 == 0x14:
        return "controller.buttonTip.takeItem"
      return "controller.buttonTip.select.slot"
    if self.isInventoryPanelFocused():
      return "controller.buttonTip.addItem"
  ContainerScreenController_getButtonADescription(self)

proc getButtonBDescription(self: FurnaceScreenController): string {.impl: "furnacescreencontroller_getButtonBDescription".} =
  if int32(self.getInteractionModel()) == 0 and self.isInventoryPanelFocused():
    return "controller.buttonTip.backToFurnace"
  MinecraftScreenController_getButtonBDescription(self)

proc getButtonXDescription(self: FurnaceScreenController): string {.impl: "furnacescreencontroller_getButtonXDescription".} =
  if int32(self.getInteractionModel()) != 0:
    if self.unk298 == 0x14:
      return "controller.buttonTip.take.half"
    return ContainerScreenController_getButtonXDescription(self)
  if not self.isSlotsPanelFocused():
    return "controller.buttonTip.addItem"
  if self.unk298 == 0x12:
    return "controller.buttonTip.removeFuel"
  if self.unk298 == 0x13:
    return "controller.buttonTip.removeInput"
  "controller.buttonTip.takeItem"

proc getButtonYDescription(self: FurnaceScreenController): string {.impl: "furnacescreencontroller_getButtonYDescription".} =
  if int32(self.getInteractionModel()) == 0 and not self.isSlotsPanelFocused():
    return "controller.buttonTip.addItemStack"
  MinecraftScreenController_getButtonYDescription(self)

proc onContainerSlotHovered(self: FurnaceScreenController, collectionName: string, collectionIndex: int32) {.impl: "furnacescreencontroller_onContainerSlotHovered".} =
  if collectionName == ContainerModel.ContainerEnumNameMap[ContainerEnumName.cenFurnaceOutput]:
    self.unk298 = 0x14
  elif collectionName == ContainerModel.ContainerEnumNameMap[ContainerEnumName.cenFurnaceFuel]:
    self.unk298 = 0x12
  else:
    self.unk298 = 0x13
  ContainerScreenController_onContainerSlotHovered(self, collectionName, collectionIndex)

proc getOutputName(self: FurnaceScreenController): string {.impl: "furnacescreencontroller_getOutputName".} =
  self.furnaceContainerManagerController.getOutputName()

proc getOutputId(self: FurnaceScreenController): int32 {.impl: "furnacescreencontroller_getOutputId".} =
  self.furnaceContainerManagerController.getOutputId()
