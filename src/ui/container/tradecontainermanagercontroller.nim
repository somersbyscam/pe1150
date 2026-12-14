import api
import ui/container/uicontainertypes

proc construct(self: TradeContainerManagerController, model: TradeContainerManagerModel) {.impl: "tradecontainermanagercontroller_construct".} =
  construct(LevelContainerManagerController(self), model)
  self.tradeContainerManagerModel = weak(model)
  self.recipeIndex = 0
  self.setupCallbacks()

proc setupCallbacks(self: TradeContainerManagerController) {.impl: "tradecontainermanagercontroller_setupCallbacks".} =
  let self {.cursor.} = self
  let first = self.containers.getOrDefault(ContainerModel.ContainerEnumNameMap[cenTradeIngredient1]).getContainerModel()
  first.registerOnContainerChangedCallback(
    proc (slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.closure, raises: [].} =
      self.createResult())
  let second = self.containers.getOrDefault(ContainerModel.ContainerEnumNameMap[cenTradeIngredient2]).getContainerModel()
  second.registerOnContainerChangedCallback(
    proc (slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.closure, raises: [].} =
      self.createResult())

proc destruct(self: TradeContainerManagerController) {.impl: "tradecontainermanagercontroller_destruct".} =
  self.tradeContainerManagerModel.reset()
  LevelContainerManagerController_destruct(self)

proc closeContainers(self: TradeContainerManagerController) {.impl: "tradecontainermanagercontroller_closeContainers".} =
  self.moveItemsBackToInventory()
  ContainerManagerController_closeContainers(self)

proc moveItemToInventory(self: TradeContainerManagerController, name: string, combined: ContainerController) =
  let source = self.containers.getOrDefault(name)
  if source != nil:
    var results: seq[AutoPlaceResult]
    var stack = source.removeItem(0, takeType0)
    discard combined.autoPlaceItems(stack, results, false)
    if present(stack.item) and not stack.isEmpty():
      self.tradeContainerManagerModel.lock().getPlayer().drop(stack.item, false)

proc moveItemsBackToInventory(self: TradeContainerManagerController) {.impl: "tradecontainermanagercontroller_moveItemsBackToInventory".} =
  let combined = self.containers.getOrDefault(ContainerModel.ContainerEnumNameMap[cenCombinedHotbarAndInventory])
  if combined != nil:
    self.moveItemToInventory(ContainerModel.ContainerEnumNameMap[cenTradeIngredient1], combined)
    self.moveItemToInventory(ContainerModel.ContainerEnumNameMap[cenTradeIngredient2], combined)

proc isContainerValid(self: TradeContainerManagerController, distance: float32): bool {.impl: "tradecontainermanagercontroller_isContainerValid".} =
  if self.tradeContainerManagerModel.lock() == nil:
    return false
  self.tradeContainerManagerModel.lock().isTradeValid(distance)

proc setRecipeIndex(self: TradeContainerManagerController, index: int32) {.impl: "tradecontainermanagercontroller_setRecipeIndex".} =
  let model = self.tradeContainerManagerModel.lock()
  if model == nil:
    return
  let entity = model.getEntity()
  var offers: MerchantRecipeList = nil
  if entity != nil:
    offers = entity.getTradeOffers()
  if entity == nil or index < 0 or offers == nil or offers.recipes.len <= index:
    self.recipeIndex = 0
    return
  self.recipeIndex = index
  model.setCurrentRecipeIndex(index)
  let first = TradeIngredientContainerController(self.containers.getOrDefault(ContainerModel.ContainerEnumNameMap[cenTradeIngredient1]))
  let second = TradeIngredientContainerController(self.containers.getOrDefault(ContainerModel.ContainerEnumNameMap[cenTradeIngredient2]))
  first.setTradeItem(offers.recipes[index].getBuyAItem()[])
  second.setTradeItem(offers.recipes[index].getBuyBItem()[])
  self.recipeChanged()
  self.createResult()

proc recipeChanged(self: TradeContainerManagerController) {.impl: "tradecontainermanagercontroller_recipeChanged".} =
  self.tradeContainerManagerModel.lock().recipeChanged()
  self.moveItemsBackToInventory()

proc createResult(self: TradeContainerManagerController) {.impl: "tradecontainermanagercontroller_createResult".} =
  let model = self.tradeContainerManagerModel.lock()
  let items = model.getItems()
  var first = initItemInstance(items[0])
  var second = initItemInstance(items[1])
  var output = initItemInstance()
  if first.isNull():
    discard first.assign(second)
    second.setNull()
  let entity = model.getEntity()
  let firstNull = first.isNull()
  if entity != nil and not firstNull:
    let offers = entity.getTradeOffers()
    if offers != nil:
      let recipe = offers.getRecipeFor(addr first, addr second, self.recipeIndex)
      if recipe == nil or recipe[].isDeprecated():
        if not second.isNull():
          let swapped = offers.getRecipeFor(addr second, addr first, self.recipeIndex)
          if swapped != nil and not swapped[].isDeprecated():
            discard output.assign(swapped[].getSellItem()[])
      else:
        discard output.assign(recipe[].getSellItem()[])

  entity.getTradeableComponent().notifyTradeUpdated(output)
  model.setSlot(2, output)

proc getDisplayName(self: TradeContainerManagerController): string {.impl: "tradecontainermanagercontroller_getDisplayName".} =
  self.tradeContainerManagerModel.lock().getDisplayName()

proc getRecipe(self: TradeContainerManagerController, index: int32): ptr MerchantRecipe {.impl: "tradecontainermanagercontroller_getRecipe".} =
  let model = self.tradeContainerManagerModel.lock()
  if model != nil:
    return model.getCurrentRecipe(index)

proc getRecipeListSize(self: TradeContainerManagerController): int32 {.impl: "tradecontainermanagercontroller_getRecipeListSize".} =
  let model = self.tradeContainerManagerModel.lock()
  if model != nil:
    return model.getRecipeListSize()

proc handleTakeAll(self: TradeContainerManagerController, stack: var ContainerItemStack, name: string, slot: int32) {.impl: "tradecontainermanagercontroller_handleTakeAll".} =
  if name == ContainerModel.ContainerEnumNameMap[cenTradeResult]:
    self.createTradeItem(stack)
  else:
    ContainerManagerController_handleTakeAll(self, stack, name, slot)

proc createTradeItem(self: TradeContainerManagerController, stack: var ContainerItemStack) {.impl: "tradecontainermanagercontroller_createTradeItem".} =
  let model = self.tradeContainerManagerModel.lock()
  let items = model.getItems()
  let result = initItemInstance(items[2])
  if not result.isNull():
    var fits = true
    if stack.isEmpty():
      stack = initContainerItemStack(result)
    elif not result.isStackable(stack.item) or
        int32(stack.item.getMaxStackSize()) - int32(stack.item.count) < int32(result.count):
      fits = false
    else:
      stack.item.add(int32(result.count))
    if fits:
      self.consumeIngredients()
      MinecraftEventing.fireEventTradeCompleted(model.getPlayer(), items[0], items[1], result)
      MinecraftEventing.fireEventItemAcquired(model.getPlayer(), result, uint32(result.count), MinecraftEventingAcquisitionMethod(10))

      model.getEntity().getTradeableComponent().notifyTrade(self.recipeIndex)
  self.createResult()

proc handleTakeAmount(self: TradeContainerManagerController, stack: var ContainerItemStack, takeType: ItemTakeType, name: string, slot: int32) {.impl: "tradecontainermanagercontroller_handleTakeAmount".} =
  if name == ContainerModel.ContainerEnumNameMap[cenTradeResult]:
    self.createTradeItem(stack)
  else:
    ContainerManagerController_handleTakeAmount(self, stack, takeType, name, slot)

proc handleTakeAmount(self: TradeContainerManagerController, stack: var ContainerItemStack, amount: int32, name: string, slot: int32) {.impl: "tradecontainermanagercontroller_handleTakeAmountV2".} =
  if name == ContainerModel.ContainerEnumNameMap[cenTradeResult]:
    self.createTradeItem(stack)
  else:
    ContainerManagerController_handleTakeAmount(self, stack, amount, name, slot)

proc handleTakeHalf(self: TradeContainerManagerController, stack: var ContainerItemStack, name: string, slot: int32) {.impl: "tradecontainermanagercontroller_handleTakeHalf".} =
  if name == ContainerModel.ContainerEnumNameMap[cenTradeResult]:
    self.createTradeItem(stack)
  else:
    ContainerManagerController_handleTakeHalf(self, stack, name, slot)

proc handleAutoPlace(self: TradeContainerManagerController, amount: int32, name: string, slot: int32, items: seq[AutoPlaceItem], results: var seq[AutoPlaceResult]) {.impl: "tradecontainermanagercontroller_handleAutoPlace".} =
  if name != ContainerModel.ContainerEnumNameMap[cenTradeResult]:
    ContainerManagerController_handleAutoPlace(self, amount, name, slot, items, results)
    return
  let slotItem = self.getItemInstance(name, slot)
  if not present(slotItem):
    return
  let wanted = slotItem
  for target in items:
    if not self.containers.getOrDefault(target.name).canSet(wanted, false):
      continue
    var stack = initContainerItemStack()
    self.createTradeItem(stack)
    let crafted = stack.getCount()
    for into in items:
      discard self.containers.getOrDefault(into.name).autoPlaceItems(stack, results, true)
    for into in items:
      discard self.containers.getOrDefault(into.name).autoPlaceItems(stack, results, false)
    if not stack.isEmpty():
      discard self.containers.getOrDefault(name).autoPlaceItems(stack, results, false)

    let current = self.getItemInstance(name, slot)
    if 0 < amount - crafted and not current.isNull() and current.sameItemAndAux(wanted):
      self.handleAutoPlace(amount - crafted, name, slot, items, results)
    break

proc handlePlaceAll(self: TradeContainerManagerController, stack: var ContainerItemStack, name: string, slot: int32) {.impl: "tradecontainermanagercontroller_handlePlaceAll".} =
  if name == ContainerModel.ContainerEnumNameMap[cenTradeResult]:
    self.createTradeItem(stack)
  else:
    ContainerManagerController_handlePlaceAll(self, stack, name, slot)

proc handlePlaceOne(self: TradeContainerManagerController, stack: var ContainerItemStack, name: string, slot: int32) {.impl: "tradecontainermanagercontroller_handlePlaceOne".} =
  if name == ContainerModel.ContainerEnumNameMap[cenTradeResult]:
    self.createTradeItem(stack)
  else:
    ContainerManagerController_handlePlaceOne(self, stack, name, slot)

proc consumeIngredients(self: TradeContainerManagerController) {.impl: "tradecontainermanagercontroller_consumeIngredients".} =
  let items = self.tradeContainerManagerModel.lock().getItems()
  var first = initItemInstance(items[0])
  var second = initItemInstance(items[1])
  let recipe = self.getActiveRecipe()
  if recipe == nil:
    return
  if not recipe[].hasSecondaryBuyItem():
    if first.isNull():
      self.consumeMaterials(second, recipe[].getBuyAItem()[], 1)
    else:
      self.consumeMaterials(first, recipe[].getBuyAItem()[], 0)
  elif first.item == recipe[].getBuyAItem()[].item and second.item == recipe[].getBuyBItem()[].item:
    self.consumeMaterials(first, recipe[].getBuyAItem()[], 0)
    self.consumeMaterials(second, recipe[].getBuyBItem()[], 1)
  else:
    self.consumeMaterials(first, recipe[].getBuyBItem()[], 0)
    self.consumeMaterials(second, recipe[].getBuyAItem()[], 1)

proc clearSlot(self: TradeContainerManagerController, name: string) {.impl: "tradecontainermanagercontroller_clearSlot".} =
  discard self.containers.getOrDefault(name).removeItem(0, takeType0)

proc getActiveRecipe(self: TradeContainerManagerController): ptr MerchantRecipe {.impl: "tradecontainermanagercontroller_getActiveRecipe".} =
  let entity = self.tradeContainerManagerModel.lock().getEntity()
  if entity != nil:
    let offers = entity.getTradeOffers()
    if offers != nil and -1 < self.recipeIndex and self.recipeIndex < offers.recipes.len:
      return addr offers.recipes[self.recipeIndex]

proc consumeMaterials(self: TradeContainerManagerController, slotItem: var ItemInstance, cost: ItemInstance, count: int32) {.impl: "tradecontainermanagercontroller_consumeMaterials".} =
  if slotItem.count < cost.count:
    discard self.containers.getOrDefault(ContainerModel.ContainerEnumNameMap[cenTradeIngredient1]).removeItem(0, takeType0)
  else:
    slotItem.remove(int32(cost.count))
    self.tradeContainerManagerModel.lock().setSlot(count, slotItem)
