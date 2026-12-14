import api
import ui/controllers/containerevents
import game/components/componentstypes

proc construct(self: HorseScreenController, model: MinecraftScreenModel, entityId: EntityUniqueID, interactionModel: InteractionModel) {.impl: "horsescreencontroller_construct".} =
  let self {.cursor.} = self
  construct(BlockScreenController(self), model, entityId, interactionModel)
  self.unk298 = false
  self.unk299 = false
  let player = self.model.getPlayer()
  let managerModel = newHorseContainerManagerModel(ContainerID(-1), player, entityId)
  player.setContainerManager(managerModel)
  let controller = newHorseContainerManagerController(managerModel)
  self.containerManagerController = controller
  controller.registerContainerCallbacks()
  self.levelContainerManagerController = controller
  let saddle = self.getHorseContainerManagerController().canWearSaddle()
  let armor = self.getHorseContainerManagerController().canWearArmor()
  let carpet = self.getHorseContainerManagerController().canWearCarpet()
  self.bindBool(initStringHash("#is_chested"), proc (): bool {.closure, raises: [].} =
    let size = self.getInventoryGridSize()
    size[0] > 0 and size[1] > 0, always)
  self.bindGridSize(initStringHash("#inv_grid_dimensions"), proc (): (int32, int32) {.closure, raises: [].} = self.getInventoryGridSize(), always)
  self.bindGridSize(initStringHash("#equip_grid_dimensions"), proc (): (int32, int32) {.closure, raises: [].} = self.getEquipGridSize(), always)
  self.bindBool(initStringHash("#has_saddle_slot"), proc (): bool {.closure, raises: [].} = saddle, always)
  self.bindBool(initStringHash("#has_armor_slot"), proc (): bool {.closure, raises: [].} = armor and not carpet, always)
  self.bindBool(initStringHash("#has_only_armor_slot"), proc (): bool {.closure, raises: [].} = armor and not carpet and not saddle, always)
  self.bindBool(initStringHash("#has_armor_and_saddle_slot"), proc (): bool {.closure, raises: [].} = armor and not carpet and saddle, always)
  self.bindBool(initStringHash("#has_carpet_slot"), proc (): bool {.closure, raises: [].} = carpet, always)
  self.bindBool(initStringHash("#has_only_carpet_slot"), proc (): bool {.closure, raises: [].} = carpet and not saddle, always)
  self.bindBool(initStringHash("#has_carpet_and_saddle_slot"), proc (): bool {.closure, raises: [].} = carpet and saddle, always)
  self.bindBool(initStringHash("#sadle_slot_centered"), proc (): bool {.closure, raises: [].} =
    if self.getHorseContainerManagerController().canWearSaddle(): self.getEquipGridSize()[1] < 2 else: false, always)
  self.bindString(initStringHash("#entity_id"), proc (): string {.closure, raises: [].} = $entityId.id, always)
  self.bindBool(initStringHash("#renderer_tab_toggle"), proc (): bool {.closure, raises: [].} = not self.unk299, always)
  self.bindBool(initStringHash("#chest_tab_toggle"), proc (): bool {.closure, raises: [].} = self.unk299, always)
  self.registerToggleChangeEventHandler(int16(self.getNameId("horse_interactive_tabs")), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
    let index = data.index
    if index == 2:
      self.unk299 = true
    elif index == 1:
      self.unk299 = false
    else:
      return UiViewRequest(1)
    self.registerAutoPlaceOrder()
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("button.controller_select")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    if not self.unk299:
      let size = self.getInventoryGridSize()
      if size[0] < 1 or size[1] < 1:
        return UiViewRequest(0)
      self.unk299 = true
    else:
      self.unk299 = false
    self.registerAutoPlaceOrder()
    UiViewRequest(1))
  self.unk298 = AppPlatform.singleton().getPlatformType() != 0
  self.setAcceptedItems()
  self.registerCoalesceOrder()
  self.registerAutoPlaceOrder()

proc getHorseContainerManagerController(self: HorseScreenController): HorseContainerManagerController {.impl: "horsescreencontroller_getHorseContainerManagerController".} =
  HorseContainerManagerController(self.levelContainerManagerController)

proc setAcceptedItems(self: HorseScreenController) {.impl: "horsescreencontroller_setAcceptedItems".} =
  self.getHorseContainerManagerController().setAcceptedItems()

proc destruct(self: HorseScreenController) {.impl: "horsescreencontroller_destruct".} =
  BlockScreenController_destruct(self)

proc addStaticScreenVars(self: HorseScreenController, vars: var JsonValue) {.impl: "horsescreencontroller_addStaticScreenVars".} =
  vars.mget("$chest_size") = toJson(self.getChestInventorySize())
  ContainerScreenController_addStaticScreenVars(self, vars)

proc getChestInventorySize(self: HorseScreenController): int32 {.impl: "horsescreencontroller_getChestInventorySize".} =
  if self.getHorseContainerManagerController() == nil:
    return 0
  self.getHorseContainerManagerController().getChestInventorySize()

proc isStillValid(self: HorseScreenController): bool {.impl: "horsescreencontroller_isStillValid".} =
  if not self.model.isPlayerValid():
    return false
  let entity = self.getHorseContainerManagerController().getEntity()
  if entity == nil:
    return false
  if not entity.isAlive():
    return false
  let range = self.model.getPickRange()
  let pos = entity.pos
  if not (self.model.distanceSqrFromPlayerToBlockCenter(pos) > range * range):
    return MinecraftScreenController_isStillValid(self)
  false

proc registerCoalesceOrder(self: HorseScreenController) {.impl: "horsescreencontroller_registerCoalesceOrder".} =
  self.coalesceOrderMap[lookupContainerName(cenHotbar)] = @[lookupContainerName(cenHotbar), lookupContainerName(cenInventory), lookupContainerName(cenLevelEntity), lookupContainerName(cenHorseEquip)]
  self.coalesceOrderMap[lookupContainerName(cenInventory)] = @[lookupContainerName(cenInventory), lookupContainerName(cenLevelEntity), lookupContainerName(cenHorseEquip), lookupContainerName(cenHotbar)]
  self.coalesceOrderMap[lookupContainerName(cenHorseEquip)] = @[lookupContainerName(cenHorseEquip), lookupContainerName(cenInventory), lookupContainerName(cenHotbar), lookupContainerName(cenLevelEntity)]
  self.coalesceOrderMap[lookupContainerName(cenLevelEntity)] = @[lookupContainerName(cenLevelEntity), lookupContainerName(cenHorseEquip), lookupContainerName(cenHotbar), lookupContainerName(cenInventory)]

proc registerAutoPlaceOrder(self: HorseScreenController) {.impl: "horsescreencontroller_registerAutoPlaceOrder".} =
  if int32(self.getInteractionModel()) == 0:
    var forCombined = @[makeAutoPlaceItem(lookupContainerName(cenHorseEquip))]
    if self.unk299:
      forCombined.add makeAutoPlaceItem(lookupContainerName(cenLevelEntity))
    self.autoPlaceOrderMap[lookupContainerName(cenCombinedHotbarAndInventory)] = forCombined
    var forEquip: seq[AutoPlaceItem]
    if self.unk299:
      forEquip.add makeAutoPlaceItem(lookupContainerName(cenLevelEntity))
    forEquip.add makeAutoPlaceItem(lookupContainerName(cenCombinedHotbarAndInventory))
    self.autoPlaceOrderMap[lookupContainerName(cenHorseEquip)] = forEquip
    self.autoPlaceOrderMap[lookupContainerName(cenLevelEntity)] = @[makeAutoPlaceItem(lookupContainerName(cenCombinedHotbarAndInventory)), makeAutoPlaceItem(lookupContainerName(cenHorseEquip))]
  else:
    self.autoPlaceOrderMap[lookupContainerName(cenHotbar)] = @[makeAutoPlaceItem(lookupContainerName(cenHorseEquip)), makeAutoPlaceItem(lookupContainerName(cenLevelEntity)), makeAutoPlaceItem(lookupContainerName(cenInventory))]
    self.autoPlaceOrderMap[lookupContainerName(cenInventory)] = @[makeAutoPlaceItem(lookupContainerName(cenHorseEquip)), makeAutoPlaceItem(lookupContainerName(cenLevelEntity)), makeAutoPlaceItem(lookupContainerName(cenHotbar))]
    self.autoPlaceOrderMap[lookupContainerName(cenHorseEquip)] = @[makeAutoPlaceItem(lookupContainerName(cenHotbar)), makeAutoPlaceItem(lookupContainerName(cenInventory)), makeAutoPlaceItem(lookupContainerName(cenLevelEntity))]
    self.autoPlaceOrderMap[lookupContainerName(cenLevelEntity)] = @[makeAutoPlaceItem(lookupContainerName(cenHotbar)), makeAutoPlaceItem(lookupContainerName(cenInventory)), makeAutoPlaceItem(lookupContainerName(cenHorseEquip))]

proc getInventoryGridSize(self: HorseScreenController): (int32, int32) {.impl: "horsescreencontroller_getInventoryGridSize".} =
  var width = 0'i32
  var height = 0'i32
  if self.getHorseContainerManagerController() != nil:
    self.getHorseContainerManagerController().getInventoryGridSize(width, height)
  (width, height)

proc getEquipGridSize(self: HorseScreenController): (int32, int32) {.impl: "horsescreencontroller_getEquipGridSize".} =
  var width = 0'i32
  var height = 0'i32
  if self.getHorseContainerManagerController() != nil:
    self.getHorseContainerManagerController().getEquipGridSize(width, height)
  (width, height)

proc getFriendlyName(self: HorseScreenController): string {.impl: "horsescreencontroller_getFriendlyName".} =
  if self.getHorseContainerManagerController() == nil:
    return ""
  self.getHorseContainerManagerController().getFriendlyName()

proc isChested(self: HorseScreenController): bool {.impl: "horsescreencontroller_isChested".} =
  let size = self.getInventoryGridSize()
  0 < size[1] and 0 < size[0]
