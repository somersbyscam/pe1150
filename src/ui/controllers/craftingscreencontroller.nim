import api
import ui/controllers/screenproperties
import game/components/componentstypes

proc construct(self: CraftingScreenController, model: MinecraftScreenModel, unk298: bool, pos: BlockPos) {.impl: "craftingscreencontroller_construct".} =
  construct(ContainerScreenController(self), model, InteractionModel(1))
  self.unk298 = unk298
  self.blockPos = pos
  self.unk304 = -1
  self.focusRestorationIndex = -1
  let player = self.model.getPlayer()
  let managerModel = newCraftingContainerManagerModel(ContainerID(-1), player, self.unk298, self.blockPos)
  Player(player).setContainerManager(managerModel)
  self.craftingContainerManagerController = newCraftingContainerManagerController(managerModel)
  self.containerManagerController = self.craftingContainerManagerController
  self.containerManagerController.registerContainerCallbacks()
  self.registerEventHandlers()
  self.registerBindings()
  self.registerCoalesceOrder()
  self.registerAutoPlaceOrder()
  if self.model.isCreative() and not self.unk298:
    self.unk2bc = true

proc registerEventHandlers(self: CraftingScreenController) {.impl: "craftingscreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  self.registerTextEditChangedEventHandler(int16(self.getNameId("#text_box_name")), proc (data: var TextEditScreenEventData, a1: int32): UiViewRequest {.closure, raises: [].} =
    let bag = data.propertyBag()
    let field = bag.getString("#property_field", "")
    self.craftingContainerManagerController.setSearchString(bag.getString(field, ""))
    UiViewRequest(1))
  self.registerTextEditFinishedEventHandler(int16(self.getNameId("#text_box_name")), proc (data: var TextEditScreenEventData, a1: int32): UiViewRequest {.closure, raises: [].} =
    self.model.savePlayerInventoryOptions(self.craftingContainerManagerController.getSearchString(), 6)
    UiViewRequest(1))
  self.registerToggleChangeEventHandler(int16(self.getNameId("navigation_tab")), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
    if data.state:
      self.model.savePlayerInventoryOptions(self.craftingContainerManagerController.getSearchString(), data.index)
    if data.index == 6:
      self.unk2c4("text_edit_control")
    self.unk2c0 = data.index
    self.updateHelperDescriptionOverride()
    if self.unk304 != -1 and self.unk304 != self.unk2c0:
      self.clearFocusRestorationContext()
    UiViewRequest(1))
  self.onButtonClick("button.chat"):
    if not self.model.isCreative() or self.unk298:
      return UiViewRequest(0)
    var request = ScreenViewTabSwitch(index: 6)
    self.unk2c0 = 6
    self.unk2ac(request)
    self.unk2c4("text_edit_control")
    UiViewRequest(1)
  self.registerTextEventHandler(proc (data: var TextEditScreenEventData, a1: int32): UiViewRequest {.closure, raises: [].} =
    if not data.unk14 and self.unk2c0 == 6:
      self.unk2c4("text_edit_control")
      self.craftingContainerManagerController.setSearchString("")
      self.unk2d4("")
    UiViewRequest(1))
  self.onButtonClick("button.clear_hotbar"):
    if not self.usingCreativeInventoryGamepadScheme():
      return UiViewRequest(0)
    self.craftingContainerManagerController.clearCreativeHotbar()
    UiViewRequest(4)
  self.onButtonClick("button.try_auto_place"):
    if not self.usingCreativeInventoryGamepadScheme():
      return UiViewRequest(0)
    let name = self.getCollectionName(bag)
    let index = self.getCollectionIndex(bag)
    if self.selectionActive():
      self.handleTakeAllPlaceAll(name, index)
    elif not self.tryAutoPlaceIntoCreativeHotbar(name, index):
      self.handleTakeAllPlaceAll(name, index)
      if self.unk2f4 != nil:
        self.unk2f4(containerName(cenHotbar), 0)
        self.storeFocusRestorationContext(name, index)
    UiViewRequest(4)
  self.onButtonClick("button.hotbar_place_and_move_focus"):
    if not self.usingCreativeInventoryGamepadScheme():
      return UiViewRequest(0)
    let name = self.getCollectionName(bag)
    let index = self.getCollectionIndex(bag)
    if not self.selectionActive() or self.unk304 == -1:
      self.handleTakeAllPlaceAll(name, index)
    else:
      self.handleTakeAllPlaceAll(name, index)
      self.handleDestroySelectedItem(DropItemAmount(1))
      self.restoreFocusFromRestorationContext()
    UiViewRequest(4)
  self.registerFocusMovedEventHandler(proc (data: var FocusMoveScreenEventData): UiViewRequest {.closure, raises: [].} =
    if self.unk304 != -1 and self.unk2e4 != nil:
      if not self.unk2e4("hotbar_grid"):
        self.restoreFocusFromRestorationContext()
    UiViewRequest(0))
  self.registerInputModechangedEventHandler(proc (data: var InputModeChangeScreenEventData): UiViewRequest {.closure, raises: [].} =
    self.updateHelperDescriptionOverride()
    if data.mode != 3 and self.unk304 != -1:
      self.clearFocusRestorationContext()
    UiViewRequest(0))

proc registerBindings(self: CraftingScreenController) {.impl: "craftingscreencontroller_registerBindings".} =
  self.bindBoolForCollectionTo("armor_items", "#empty_armor_image_visible"): self.shouldEmptyArmorImageBeVisible(index)
  self.bindBoolForCollectionTo("offhand_items", "#empty_offhand_image_visible"): self.shouldEmptyOffhandImageBeVisible(index)
  self.bindStringTo("#text_box_item_name"): self.craftingContainerManagerController.getSearchString()

proc destruct(self: CraftingScreenController) {.impl: "craftingscreencontroller_destruct".} =
  self.craftingContainerManagerController.closeContainers()
  self.craftingContainerManagerController.closeCraftingScreen()
  ContainerScreenController_destruct(self)

proc tick(self: CraftingScreenController): uint32 {.impl: "craftingscreencontroller_tick".} =
  if self.unk2bc and self.unk2ac != nil:
    let options = addr self.model.getPlayerInventoryOptions()
    self.craftingContainerManagerController.setSearchString(options[].searchString)
    var request = ScreenViewTabSwitch(index: options[].tab)
    self.unk2c0 = request.index
    self.unk2ac(request)
    self.unk2bc = false
  ContainerScreenController_tick(self)

proc setViewCommand(self: CraftingScreenController, command: var ScreenViewCommand) {.impl: "craftingscreencontroller_setViewCommand".} =
  ContainerScreenController_setViewCommand(self, command)
  self.unk2ac = command.switchTab
  self.unk2c4 = command.selectControl
  self.unk2d4 = command.setSelectedText
  self.unk2e4 = command.focusHasAncestor
  self.unk2f4 = command.focusGridItem

proc addStaticScreenVars(self: CraftingScreenController, vars: var JsonValue) {.impl: "craftingscreencontroller_addStaticScreenVars".} =
  vars.mget("$survival_index") = toJson(5'i32)
  vars.mget("$tools_index") = toJson(3'i32)
  vars.mget("$building_blocks_index") = toJson(1'i32)
  vars.mget("$decorations_index") = toJson(2'i32)
  vars.mget("$misc_index") = toJson(4'i32)
  vars.mget("$search_index") = toJson(6'i32)
  ScreenController_addStaticScreenVars(self, vars)

proc isStillValid(self: CraftingScreenController): bool {.impl: "craftingscreencontroller_isStillValid".} =
  if not self.model.isPlayerValid():
    return false
  self.craftingContainerManagerController.isValid(self.model.getPickRange())

proc shouldEmptyArmorImageBeVisible(self: CraftingScreenController, slot: int32): bool {.impl: "craftingscreencontroller_shouldEmptyArmorImageBeVisible".} =
  let item = addr self.craftingContainerManagerController.getItemInstance(ContainerModel.ContainerEnumNameMap[ContainerEnumName.cenArmor], slot)
  if item[].valid and item[].item != nil:
    return item[].isNull()
  true

proc shouldEmptyOffhandImageBeVisible(self: CraftingScreenController, slot: int32): bool {.impl: "craftingscreencontroller_shouldEmptyOffhandImageBeVisible".} =
  let item = addr self.craftingContainerManagerController.getItemInstance(ContainerModel.ContainerEnumNameMap[ContainerEnumName.cenOffhand], slot)
  if item[].valid and item[].item != nil:
    return item[].isNull()
  true

proc registerCoalesceOrder(self: CraftingScreenController) {.impl: "craftingscreencontroller_registerCoalesceOrder".} =
  let armor = not self.unk298
  var list = @[containerName(cenHotbar), containerName(cenInventory)]
  if armor:
    list.add containerName(cenArmor)
  list.add containerName(cenCraftingInput)
  self.coalesceOrderMap[containerName(cenHotbar)] = list
  list = @[containerName(cenInventory), containerName(cenHotbar)]
  if armor:
    list.add containerName(cenArmor)
  list.add containerName(cenCraftingInput)
  self.coalesceOrderMap[containerName(cenInventory)] = list
  if armor:
    self.coalesceOrderMap[containerName(cenArmor)] = @[containerName(cenArmor), containerName(cenInventory), containerName(cenHotbar), containerName(cenCraftingInput)]
  list = @[containerName(cenCraftingInput), containerName(cenInventory), containerName(cenHotbar)]
  if armor:
    list.add containerName(cenArmor)
  self.coalesceOrderMap[containerName(cenCraftingInput)] = list
  list = @[containerName(cenCraftingOutput), containerName(cenInventory), containerName(cenHotbar)]
  if armor:
    list.add containerName(cenArmor)
  self.coalesceOrderMap[containerName(cenCraftingOutput)] = list
  self.coalesceOrderMap[containerName(cenOffhand)] = @[containerName(cenOffhand)]

proc registerAutoPlaceOrder(self: CraftingScreenController) {.impl: "craftingscreencontroller_registerAutoPlaceOrder".} =
  if not self.unk298:
    self.autoPlaceOrderMap[containerName(cenHotbar)] = @[autoPlaceItem(cenArmor, false), autoPlaceItem(cenOffhand, false), autoPlaceItem(cenInventory, false)]
    self.autoPlaceOrderMap[containerName(cenInventory)] = @[autoPlaceItem(cenArmor, false), autoPlaceItem(cenOffhand, false), autoPlaceItem(cenHotbar, false)]
    self.autoPlaceOrderMap[containerName(cenArmor)] = @[autoPlaceItem(cenInventory, false), autoPlaceItem(cenHotbar, false)]
    self.autoPlaceOrderMap[containerName(cenCraftingInput)] = @[autoPlaceItem(cenArmor, false), autoPlaceItem(cenInventory, false), autoPlaceItem(cenHotbar, false)]
    self.autoPlaceOrderMap[containerName(cenCraftingOutput)] = @[autoPlaceItem(cenArmor, false), autoPlaceItem(cenHotbar, false), autoPlaceItem(cenInventory, false)]
    self.autoPlaceOrderMap[containerName(cenCreativeBuildingBlocks)] = @[autoPlaceItem(cenHotbar, false), autoPlaceItem(cenInventory, false)]
    self.autoPlaceOrderMap[containerName(cenCreativeDecorations)] = @[autoPlaceItem(cenHotbar, false), autoPlaceItem(cenInventory, false)]
    self.autoPlaceOrderMap[containerName(cenCreativeTools)] = @[autoPlaceItem(cenHotbar, false), autoPlaceItem(cenInventory, false)]
    self.autoPlaceOrderMap[containerName(cenCreativeMiscellaneous)] = @[autoPlaceItem(cenHotbar, false), autoPlaceItem(cenInventory, false)]
    self.autoPlaceOrderMap[containerName(cenCreativeSearch)] = @[autoPlaceItem(cenHotbar, false), autoPlaceItem(cenInventory, false)]
    self.autoPlaceOrderMap[containerName(cenOffhand)] = @[autoPlaceItem(cenHotbar, false), autoPlaceItem(cenInventory, false)]
  else:
    self.autoPlaceOrderMap[containerName(cenHotbar)] = @[autoPlaceItem(cenInventory, false)]
    self.autoPlaceOrderMap[containerName(cenInventory)] = @[autoPlaceItem(cenHotbar, false)]
    self.autoPlaceOrderMap[containerName(cenCraftingInput)] = @[autoPlaceItem(cenInventory, false), autoPlaceItem(cenHotbar, false)]
    self.autoPlaceOrderMap[containerName(cenCraftingOutput)] = @[autoPlaceItem(cenHotbar, false), autoPlaceItem(cenInventory, false)]
    self.autoPlaceOrderMap[containerName(cenCreativeBuildingBlocks)] = @[autoPlaceItem(cenHotbar, false), autoPlaceItem(cenInventory, false)]
    self.autoPlaceOrderMap[containerName(cenCreativeDecorations)] = @[autoPlaceItem(cenHotbar, false), autoPlaceItem(cenInventory, false)]
    self.autoPlaceOrderMap[containerName(cenCreativeTools)] = @[autoPlaceItem(cenHotbar, false), autoPlaceItem(cenInventory, false)]
    self.autoPlaceOrderMap[containerName(cenCreativeMiscellaneous)] = @[autoPlaceItem(cenHotbar, false), autoPlaceItem(cenInventory, false)]
    self.autoPlaceOrderMap[containerName(cenCreativeSearch)] = @[autoPlaceItem(cenHotbar, false), autoPlaceItem(cenInventory, false)]

proc getButtonXDescription(self: CraftingScreenController): string {.impl: "craftingscreencontroller_getButtonXDescription".} =
  if not self.unk2a8:
    return ContainerScreenController_getButtonXDescription(self)
  if not self.unk2a9:
    return "controller.buttonTip.clearQuickSelect"
  "controller.buttonTip.take"

proc onContainerSlotHovered(self: CraftingScreenController, collectionName: string, collectionIndex: int32) {.impl: "craftingscreencontroller_onContainerSlotHovered".} =
  if collectionName == ContainerModel.ContainerEnumNameMap[ContainerEnumName.cenCraftingOutput]:
    self.unk2a9 = true
    self.unk2a8 = true
    return
  self.unk2a9 = false
  self.unk2a8 = self.usingCreativeInventoryGamepadScheme()

proc updateHelperDescriptionOverride(self: CraftingScreenController) {.impl: "craftingscreencontroller_updateHelperDescriptionOverride".} =
  var value = true
  if not self.unk2a9:
    value = self.usingCreativeInventoryGamepadScheme()
  self.unk2a8 = value

proc usingCreativeInventoryGamepadScheme(self: CraftingScreenController): bool {.impl: "craftingscreencontroller_usingCreativeInventoryGamepadScheme".} =
  if not self.model.isCreative():
    return false
  if self.unk298:
    return false
  if self.unk2c0 == 5:
    return false
  self.getInputMode() == 3

proc tryAutoPlaceIntoCreativeHotbar(self: CraftingScreenController, collectionName: string, collectionIndex: int32): bool {.impl: "craftingscreencontroller_tryAutoPlaceIntoCreativeHotbar".} =
  let items = @[autoPlaceItem(cenHotbar, true)]
  var results: seq[AutoPlaceResult]
  self.craftingContainerManagerController.handleAutoPlace(0x7fffffff'i32, collectionName, collectionIndex, items, results)
  results.len != 0

proc hasFocusRestorationContext(self: CraftingScreenController): bool {.impl: "craftingscreencontroller_hasFocusRestorationContext".} =
  self.unk304 != -1

proc storeFocusRestorationContext(self: CraftingScreenController, collectionName: string, collectionIndex: int32) {.impl: "craftingscreencontroller_storeFocusRestorationContext".} =
  self.unk304 = self.unk2c0
  self.focusRestorationCollection = collectionName
  self.focusRestorationIndex = collectionIndex

proc restoreFocusFromRestorationContext(self: CraftingScreenController) {.impl: "craftingscreencontroller_restoreFocusFromRestorationContext".} =
  let tab = self.unk304
  let name = self.focusRestorationCollection
  let index = self.focusRestorationIndex
  self.unk304 = -1
  self.focusRestorationCollection = ""
  self.focusRestorationIndex = -1
  if self.unk2f4 != nil and self.unk2c0 == tab:
    self.unk2f4(name, index)

proc clearFocusRestorationContext(self: CraftingScreenController) {.impl: "craftingscreencontroller_clearFocusRestorationContext".} =
  self.unk304 = -1
  self.focusRestorationCollection.setLen(0)
  self.focusRestorationIndex = -1
