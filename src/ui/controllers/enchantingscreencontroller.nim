import api
import ui/controllers/screenproperties

proc construct(self: EnchantingScreenController, model: MinecraftScreenModel, pos: BlockPos, interactionModel: InteractionModel) {.impl: "enchantingscreencontroller_construct".} =
  construct(ContainerScreenController(self), model, interactionModel)
  self.selectedOption = -1
  let player = self.model.getPlayer()
  let managerModel = newEnchantingContainerManagerModel(ContainerID(-1), player, pos)
  Player(player).setContainerManager(managerModel)
  self.enchantingContainerManagerController = newEnchantingContainerManagerController(managerModel)
  self.containerManagerController = self.enchantingContainerManagerController
  self.containerManagerController.registerContainerCallbacks()
  self.setAssociatedBlockPos(pos)
  self.registerEventHandlers()
  self.registerBindings()
  self.registerCoalesceOrder()
  self.registerAutoPlaceOrder()

proc registerEventHandlers(self: EnchantingScreenController) {.impl: "enchantingscreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  self.onButtonClick("button.menu_ok"):
    discard self.onOptionButtonClicked(bag)
    UiViewRequest(1)
  self.onButtonClick("button.menu_select"):
    discard self.onOptionButtonSelected(bag)
    UiViewRequest(1)
  self.onButtonClick("button.enchant"):
    discard self.enchantmentClicked(self.selectedOption)
    UiViewRequest(1)
  self.registerButtonEventHandler(int16(self.getNameId("button.button_hovered")), ButtonState(1), ScreenControllerPreviousButtonStateRequirement(0), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    if self.getInputMode() == 3:
      discard self.onOptionButtonSelected(bag)
    UiViewRequest(1))

proc registerBindings(self: EnchantingScreenController) {.impl: "enchantingscreencontroller_registerBindings".} =
  self.bindStringForCollectionTo("#enchant_buttons", "#hover_text"): self.enchantingContainerManagerController.getHoverText(index)
  self.bindStringForCollectionTo("#enchant_buttons", "#runes"): self.enchantingContainerManagerController.getRunesForOption(index)
  self.bindStringForCollectionTo("#enchant_buttons", "#cost"): $self.enchantingContainerManagerController.getCostForOption(index)
  self.bindBoolForCollectionTo("#enchant_buttons", "#selectable_button_visibility"): self.isOptionSelectable(index)
  self.bindBoolForCollectionTo("#enchant_buttons", "#unselectable_button_visibility"): self.isOptionUnselectable(index)
  self.bindBoolForCollectionTo("#enchant_buttons", "#selectable_dust_is_visible"): self.isOptionSelectable(index)
  self.bindBoolForCollectionTo("#enchant_buttons", "#unselectable_dust_is_visible"): self.isOptionUnselectable(index)
  self.bindBoolTo("#open"): self.enchantingContainerManagerController.shouldBookBeOpen()
  self.bindBoolTo("#active_enchant"): self.enchantingContainerManagerController.getStatusForOption(self.selectedOption) == 0
  self.bindBoolTo("#inactive_enchant"): self.enchantingContainerManagerController.getStatusForOption(self.selectedOption) != 0
  self.bindStringTo("#enchant_hint"): self.getSelectedEnchantHint()
  self.bindIntTo("#input_item_id"): self.getInputItemId()
  self.bindIntTo("#output_item_id"): self.getOutputItemId()
  self.bindStringTo("#player_level_info"): self.getPlayerLevelInfo()
  self.bindColorTo("#player_level_color"): self.getPlayerLevelColor()
  self.bindBoolForCollectionTo("#enchant_buttons", "#show_selected_button_highlight"): self.showSelectedButton(index)

proc destruct(self: EnchantingScreenController) {.impl: "enchantingscreencontroller_destruct".} =
  self.enchantingContainerManagerController.closeContainers()
  ContainerScreenController_destruct(self)

proc onOpen(self: EnchantingScreenController) {.impl: "enchantingscreencontroller_onOpen".} =
  self.model.linkPlayerToScreen()
  self.model.linkScreenToPlayer()
  ScreenController_onOpen(self)

proc isStillValid(self: EnchantingScreenController): bool {.impl: "enchantingscreencontroller_isStillValid".} =
  if not self.model.isPlayerValid():
    return false
  self.enchantingContainerManagerController.isTableValid(self.model.getPickRange())

proc getButtonADescription(self: EnchantingScreenController): string {.impl: "enchantingscreencontroller_getButtonADescription".} =
  if int32(self.getInteractionModel()) != 0:
    return ContainerScreenController_getButtonADescription(self)
  if self.isSlotsPanelFocused():
    if self.selectedOption != -1:
      return "controller.buttonTip.select.enchant"
    return "controller.buttonTip.select.slot"
  "controller.buttonTip.select.item"

proc getButtonBDescription(self: EnchantingScreenController): string {.impl: "enchantingscreencontroller_getButtonBDescription".} =
  if int32(self.getInteractionModel()) != 0:
    return MinecraftScreenController_getButtonBDescription(self)
  if self.isSlotsPanelFocused():
    return "controller.buttonTip.exit"
  "controller.buttonTip.backToEnchanting"

proc getButtonXDescription(self: EnchantingScreenController): string {.impl: "enchantingscreencontroller_getButtonXDescription".} =
  if int32(self.getInteractionModel()) != 0:
    return ContainerScreenController_getButtonXDescription(self)
  "controller.buttonTip.takeItem"

proc isOptionSelectable(self: EnchantingScreenController, option: int32): bool {.impl: "enchantingscreencontroller_isOptionSelectable".} =
  self.enchantingContainerManagerController.getStatusForOption(option) == 0

proc isOptionUnselectable(self: EnchantingScreenController, option: int32): bool {.impl: "enchantingscreencontroller_isOptionUnselectable".} =
  let status = self.enchantingContainerManagerController.getStatusForOption(option)
  status != 3 and status != 0

proc hasOptionSelected(self: EnchantingScreenController): bool {.impl: "enchantingscreencontroller_hasOptionSelected".} =
  self.selectedOption != -1

proc onOptionButtonClicked(self: EnchantingScreenController, bag: UIPropertyBag): uint32 {.impl: "enchantingscreencontroller_onOptionButtonClicked".} =
  self.enchantmentClicked(self.getCollectionIndex(bag))

proc enchantmentClicked(self: EnchantingScreenController, option: int32): uint32 {.impl: "enchantingscreencontroller_enchantmentClicked".} =
  let status = self.enchantingContainerManagerController.getStatusForOption(option)
  if status == 0:
    self.enchantingContainerManagerController.enchantResult(option)
  else:
    let bag = newUIPropertyBag()
    bag.setProp("name", "popup_tip_text")
    if status == 1:
      bag.setProp("#enchant_error", "crafting.cannotCreate")
    elif status == 2:
      bag.setProp("#enchant_error", "crafting.insufficientLevel")
    else:
      bag.setProp("#enchant_error", "crafting.badCombination")
    bag.setProp("exclusive", true)
    self.controlFactoryCreateCallback("enchant_error_factory", bag)
  1

proc onOptionButtonSelected(self: EnchantingScreenController, bag: UIPropertyBag): uint32 {.impl: "enchantingscreencontroller_onOptionButtonSelected".} =
  let option = self.getCollectionIndex(bag)
  if option != -1:
    self.clearSelectedSlot()
  self.selectedOption = option
  1

proc registerCoalesceOrder(self: EnchantingScreenController) {.impl: "enchantingscreencontroller_registerCoalesceOrder".} =
  self.coalesceOrderMap[containerName(cenHotbar)] = @[containerName(cenHotbar), containerName(cenInventory), containerName(cenEnchantingInput), containerName(cenEnchantingLapis)]
  self.coalesceOrderMap[containerName(cenInventory)] = @[containerName(cenInventory), containerName(cenHotbar), containerName(cenEnchantingInput), containerName(cenEnchantingLapis)]
  self.coalesceOrderMap[containerName(cenEnchantingInput)] = @[containerName(cenEnchantingInput), containerName(cenInventory), containerName(cenHotbar), containerName(cenEnchantingLapis)]
  self.coalesceOrderMap[containerName(cenEnchantingLapis)] = @[containerName(cenEnchantingLapis), containerName(cenInventory), containerName(cenHotbar), containerName(cenEnchantingInput)]

proc registerAutoPlaceOrder(self: EnchantingScreenController) {.impl: "enchantingscreencontroller_registerAutoPlaceOrder".} =
  if int32(self.getInteractionModel()) == 0:
    self.autoPlaceOrderMap[containerName(cenCombinedHotbarAndInventory)] = @[autoPlaceItem(cenEnchantingLapis, true), autoPlaceItem(cenEnchantingInput, true)]
    self.autoPlaceOrderMap[containerName(cenEnchantingInput)] = @[autoPlaceItem(cenCombinedHotbarAndInventory, false)]
    self.autoPlaceOrderMap[containerName(cenEnchantingLapis)] = @[autoPlaceItem(cenCombinedHotbarAndInventory, false)]
  else:
    self.autoPlaceOrderMap[containerName(cenHotbar)] = @[autoPlaceItem(cenEnchantingLapis, true), autoPlaceItem(cenEnchantingInput, true), autoPlaceItem(cenInventory, false)]
    self.autoPlaceOrderMap[containerName(cenInventory)] = @[autoPlaceItem(cenEnchantingLapis, true), autoPlaceItem(cenEnchantingInput, true), autoPlaceItem(cenHotbar, false)]
    self.autoPlaceOrderMap[containerName(cenEnchantingInput)] = @[autoPlaceItem(cenHotbar, false), autoPlaceItem(cenInventory, false)]
    self.autoPlaceOrderMap[containerName(cenEnchantingLapis)] = @[autoPlaceItem(cenHotbar, false), autoPlaceItem(cenInventory, false)]

proc getSelectedEnchantHint(self: EnchantingScreenController): string {.impl: "enchantingscreencontroller_getSelectedEnchantHint".} =
  if self.selectedOption == -1:
    return ""
  self.enchantingContainerManagerController.getEnchantHint(self.selectedOption)

proc getInputItemId(self: EnchantingScreenController): int32 {.impl: "enchantingscreencontroller_getInputItemId".} =
  self.enchantingContainerManagerController.getInputItemId()

proc getOutputItemId(self: EnchantingScreenController): int32 {.impl: "enchantingscreencontroller_getOutputItemId".} =
  if self.enchantingContainerManagerController.getStatusForOption(self.selectedOption) != 0:
    return 0
  self.enchantingContainerManagerController.getOutputItemId()

proc getPlayerLevelInfo(self: EnchantingScreenController): string {.impl: "enchantingscreencontroller_getPlayerLevelInfo".} =
  $self.enchantingContainerManagerController.getPlayerLevels()

proc getPlayerLevelColor(self: EnchantingScreenController): Color {.impl: "enchantingscreencontroller_getPlayerLevelColor".} =
  if self.enchantingContainerManagerController.getPlayerLevels() < 1:
    EnchantingScreenController.noLevelColor
  else:
    EnchantingScreenController.levelColor

proc showSelectedButton(self: EnchantingScreenController, option: int32): bool {.impl: "enchantingscreencontroller_showSelectedButton".} =
  self.selectedOption == option

proc onContainerSlotSelected(self: EnchantingScreenController, collectionName: string, collectionIndex: int32) {.impl: "enchantingscreencontroller_onContainerSlotSelected".} =
  self.selectedOption = -1
  ContainerScreenController_onContainerSlotSelected(self, collectionName, collectionIndex)

proc onContainerSlotHovered(self: EnchantingScreenController, collectionName: string, collectionIndex: int32) {.impl: "enchantingscreencontroller_onContainerSlotHovered".} =
  if self.getInputMode() == 3:
    self.selectedOption = -1
  ContainerScreenController_onContainerSlotHovered(self, collectionName, collectionIndex)
