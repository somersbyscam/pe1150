import std/strutils
import api
import game/components/componentstypes
import ui/controllers/controlbindings

proc createTradeContainerManagerController(self: TradeScreenController, entityId: EntityUniqueID): TradeContainerManagerController {.raises: [].} =
  let player = self.model.getPlayer()
  let managerModel = newTradeContainerManagerModel(ContainerID(-1), player, entityId)
  player.setContainerManager(managerModel)
  result = newTradeContainerManagerController(managerModel)
  self.containerManagerController = result
  result.registerContainerCallbacks()

proc construct(self: TradeScreenController, model: MinecraftScreenModel, entityId: EntityUniqueID, interactionModel: InteractionModel) {.impl: "tradescreencontroller_construct".} =
  construct(ContainerScreenController(self), model, interactionModel)
  self.unk294 = 0
  self.recipeIndex = 0
  self.tradeContainerManagerController = nil
  self.tradeContainerManagerController = self.createTradeContainerManagerController(entityId)
  self.unk294 = self.tradeContainerManagerController.getRecipeListSize()
  self.tradeContainerManagerController.setRecipeIndex(self.recipeIndex)
  self.registerEventHandlers()
  self.registerBindings()
  self.registerCoalesceOrder()
  self.registerAutoPlaceOrder()
  self.setAssociatedEntityUniqueID(entityId)

proc setOfferDetails(self: TradeScreenController) {.impl: "tradescreencontroller_setOfferDetails".} =
  self.tradeContainerManagerController.setRecipeIndex(self.recipeIndex)

proc cycleRecipe(self: TradeScreenController, step: int32) {.raises: [].} =
  let count = self.tradeContainerManagerController.getRecipeListSize()
  if count <= 0:
    self.recipeIndex = 0
    return
  self.recipeIndex = clamp(self.recipeIndex + step, 0'i32, count - 1)
  self.tradeContainerManagerController.setRecipeIndex(self.recipeIndex)

proc registerEventHandlers(self: TradeScreenController) {.impl: "tradescreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  self.registerButtonClickHandler(int16(self.getNameId("button.cycle_recipe_left")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.cycleRecipe(-1)
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("button.cycle_recipe_right")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.cycleRecipe(1)
    UiViewRequest(1))

proc selectedRecipe(self: TradeScreenController): ptr MerchantRecipe {.raises: [].} =
  self.tradeContainerManagerController.getRecipe(self.recipeIndex)

proc sellItemName(self: TradeScreenController): string {.raises: [].} =
  let recipe = self.selectedRecipe()
  if recipe == nil: return ""
  let item = initItemInstance(recipe[].getSellItem()[])
  result = item.getHoverName()
  var effect = item.getEffectName()
  if effect.len != 0:
    let lineEnd = effect.rfind('\n')
    if lineEnd >= 0:
      effect.setLen(lineEnd)
    let gray = TradeScreenController.colorGray
    let pos = effect.find(gray)
    if pos >= 0:
      effect.delete(pos .. pos + min(gray.len, effect.len - pos) - 1)
    result.add("\n" & TradeScreenController.colorReset & effect)

proc registerBindings(self: TradeScreenController) {.impl: "tradescreencontroller_registerBindings".} =
  let self {.cursor.} = self
  self.bindIntForCollection(bindingHash("trade_item_A"), bindingHash("#item_id_aux"), proc (index: int32): int32 {.closure, raises: [].} =
    let recipe = self.selectedRecipe()
    if recipe == nil: return -1
    recipe[].getBuyAItem()[].getIdAux(), bindAlwaysAt)
  self.bindIntForCollection(bindingHash("trade_item_B"), bindingHash("#item_id_aux"), proc (index: int32): int32 {.closure, raises: [].} =
    let recipe = self.selectedRecipe()
    if recipe == nil: return -1
    if not recipe[].hasSecondaryBuyItem():
      return -1
    recipe[].getBuyBItem()[].getIdAux(), bindAlwaysAt)
  self.bindIntForCollection(bindingHash("sell_item"), bindingHash("#item_id_aux"), proc (index: int32): int32 {.closure, raises: [].} =
    let recipe = self.selectedRecipe()
    if recipe == nil: return -1
    recipe[].getSellItem()[].getIdAuxEnchanted(), bindAlwaysAt)
  self.bindStringForCollection(bindingHash("trade_item_A"), bindingHash("#item_stack_count"), proc (index: int32): string {.closure, raises: [].} =
    let recipe = self.selectedRecipe()
    if recipe == nil: return ""
    if recipe[].getBuyAItem()[].count < 2'u8:
      return ""
    $int(recipe[].getBuyAItem()[].count), bindAlwaysAt)
  self.bindStringForCollection(bindingHash("trade_item_B"), bindingHash("#item_stack_count"), proc (index: int32): string {.closure, raises: [].} =
    let recipe = self.selectedRecipe()
    if recipe == nil: return ""
    if not recipe[].hasSecondaryBuyItem() or recipe[].getBuyBItem()[].count < 2'u8:
      return ""
    $int(recipe[].getBuyBItem()[].count), bindAlwaysAt)
  self.bindStringForCollection(bindingHash("sell_item"), bindingHash("#item_stack_count"), proc (index: int32): string {.closure, raises: [].} =
    let recipe = self.selectedRecipe()
    if recipe == nil: return ""
    if recipe[].getSellItem()[].count < 2'u8:
      return ""
    $int(recipe[].getSellItem()[].count), bindAlwaysAt)
  self.bindStringForCollection(bindingHash("trade_item_A"), bindingHash("#hover_text"), proc (index: int32): string {.closure, raises: [].} =
    let recipe = self.selectedRecipe()
    if recipe == nil: return ""
    recipe[].getBuyAItem()[].getName(), bindAlwaysAt)
  self.bindStringForCollection(bindingHash("trade_item_B"), bindingHash("#hover_text"), proc (index: int32): string {.closure, raises: [].} =
    let recipe = self.selectedRecipe()
    if recipe == nil: return ""
    if not recipe[].hasSecondaryBuyItem():
      return ""
    recipe[].getBuyBItem()[].getName(), bindAlwaysAt)
  self.bindStringForCollection(bindingHash("sell_item"), bindingHash("#hover_text"), proc (index: int32): string {.closure, raises: [].} =
    let recipe = self.selectedRecipe()
    if recipe == nil: return ""
    self.model.getClientModel().getFormattedHoverText(recipe[].getSellItem()[]), bindAlwaysAt)
  self.bindStringForCollection(bindingHash("trade_result_item"), bindingHash("#hover_text"), proc (index: int32): string {.closure, raises: [].} =
    let item = addr self.tradeContainerManagerController.getItemInstance("trade_result_item", index)
    if item[].valid and item[].item != nil and not item[].isNull():
      return self.model.getClientModel().getFormattedHoverText(item[])
    let recipe = self.selectedRecipe()
    if recipe == nil: return ""
    self.model.getClientModel().getFormattedHoverText(recipe[].getSellItem()[]), bindAlwaysAt)
  self.bindString(bindingHash("#sell_item_name"), proc (): string {.closure, raises: [].} =
    self.sellItemName(), bindAlways)
  self.bindStringForCollection(bindingHash("arrow_text"), bindingHash("#hover_text"), proc (index: int32): string {.closure, raises: [].} =
    let recipe = self.selectedRecipe()
    if recipe == nil: return ""
    if not recipe[].isDeprecated():
      return ""
    I18n.get("merchant.deprecated"), bindAlwaysAt)
  self.bindBool(bindingHash("#cross_out_icon"), proc (): bool {.closure, raises: [].} =
    let recipe = self.selectedRecipe()
    if recipe == nil: return false
    recipe[].isDeprecated(), bindAlways)
  self.bindBool(bindingHash("#left_button_enabled"), proc (): bool {.closure, raises: [].} =
    self.recipeIndex > 0, bindAlways)
  self.bindBool(bindingHash("#right_button_enabled"), proc (): bool {.closure, raises: [].} =
    self.tradeContainerManagerController.getRecipeListSize() - 1 > self.recipeIndex, bindAlways)
  self.bindBool(bindingHash("#show_second_trade_slot"), proc (): bool {.closure, raises: [].} =
    let recipe = self.selectedRecipe()
    if recipe == nil: return false
    not recipe[].getBuyBItem()[].isNull(), bindAlways)

proc destruct(self: TradeScreenController) {.impl: "tradescreencontroller_destruct".} =
  self.tradeContainerManagerController.closeContainers()
  ContainerScreenController_destruct(self)

proc addStaticScreenVars(self: TradeScreenController, vars: var JsonValue) {.impl: "tradescreencontroller_addStaticScreenVars".} =
  let slot = addr vars.mget("$villager_name")
  assign(slot[], toJson(self.tradeContainerManagerController.getDisplayName()))
  ContainerScreenController_addStaticScreenVars(self, vars)

proc registerCoalesceOrder(self: TradeScreenController) {.impl: "tradescreencontroller_registerCoalesceOrder".} =
  self.coalesceOrderMap[lookupContainerName(cenHotbar)] = @[lookupContainerName(cenHotbar), lookupContainerName(cenTradeIngredient1), lookupContainerName(cenTradeIngredient2), lookupContainerName(cenInventory)]
  self.coalesceOrderMap[lookupContainerName(cenInventory)] = @[lookupContainerName(cenInventory), lookupContainerName(cenTradeIngredient1), lookupContainerName(cenTradeIngredient2), lookupContainerName(cenHotbar)]
  self.coalesceOrderMap[lookupContainerName(cenTradeIngredient1)] = @[lookupContainerName(cenInventory), lookupContainerName(cenTradeIngredient1), lookupContainerName(cenTradeIngredient2), lookupContainerName(cenHotbar)]
  self.coalesceOrderMap[lookupContainerName(cenTradeIngredient2)] = @[lookupContainerName(cenInventory), lookupContainerName(cenTradeIngredient1), lookupContainerName(cenTradeIngredient2), lookupContainerName(cenHotbar)]
  self.coalesceOrderMap[lookupContainerName(cenTradeResult)] = @[lookupContainerName(cenInventory), lookupContainerName(cenTradeIngredient1), lookupContainerName(cenTradeIngredient2), lookupContainerName(cenHotbar)]

proc registerAutoPlaceOrder(self: TradeScreenController) {.impl: "tradescreencontroller_registerAutoPlaceOrder".} =
  if int32(self.getInteractionModel()) == 0:
    self.autoPlaceOrderMap[lookupContainerName(cenCombinedHotbarAndInventory)] = @[makeAutoPlaceItem(cenTradeIngredient1, true), makeAutoPlaceItem(cenTradeIngredient2, true)]
    self.autoPlaceOrderMap[lookupContainerName(cenTradeIngredient1)] = @[makeAutoPlaceItem(cenCombinedHotbarAndInventory, false)]
    self.autoPlaceOrderMap[lookupContainerName(cenTradeIngredient2)] = @[makeAutoPlaceItem(cenCombinedHotbarAndInventory, false)]
    self.autoPlaceOrderMap[lookupContainerName(cenTradeResult)] = @[makeAutoPlaceItem(cenCombinedHotbarAndInventory, false)]
  else:
    self.autoPlaceOrderMap[lookupContainerName(cenHotbar)] = @[makeAutoPlaceItem(cenTradeIngredient1, true), makeAutoPlaceItem(cenTradeIngredient2, true), makeAutoPlaceItem(cenInventory, false)]
    self.autoPlaceOrderMap[lookupContainerName(cenInventory)] = @[makeAutoPlaceItem(cenTradeIngredient1, true), makeAutoPlaceItem(cenTradeIngredient2, true), makeAutoPlaceItem(cenHotbar, false)]
    self.autoPlaceOrderMap[lookupContainerName(cenTradeIngredient1)] = @[makeAutoPlaceItem(cenHotbar, false), makeAutoPlaceItem(cenInventory, false)]
    self.autoPlaceOrderMap[lookupContainerName(cenTradeIngredient2)] = @[makeAutoPlaceItem(cenHotbar, false), makeAutoPlaceItem(cenInventory, false)]
    self.autoPlaceOrderMap[lookupContainerName(cenTradeResult)] = @[makeAutoPlaceItem(cenHotbar, false), makeAutoPlaceItem(cenInventory, false)]

proc isStillValid(self: TradeScreenController): bool {.impl: "tradescreencontroller_isStillValid".} =
  if not self.model.isPlayerValid():
    return false
  self.tradeContainerManagerController.isContainerValid(self.model.getPickRange())
