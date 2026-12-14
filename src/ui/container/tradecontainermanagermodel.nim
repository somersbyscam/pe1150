import api
import ui/container/uicontainertypes

proc disposeTradeModel(owner: pointer) {.nimcall, raises: [], gcsafe.} =
  {.cast(gcsafe).}:
    TradeContainerManagerModel_destruct(cast[TradeContainerManagerModel](owner))

proc construct(self: TradeContainerManagerModel, containerId: ContainerID, player: Player, entityId: EntityUniqueID) {.impl: "tradecontainermanagermodel_construct".} =
  construct(LevelContainerManagerModel(self), containerId, player, entityId)
  self.tradeLink = ReleaseLink(owner: cast[pointer](self), release: disposeTradeModel)
  self.currentRecipeIndex = 0
  TradeContainerManagerModel_init(self)

proc destruct(self: TradeContainerManagerModel) {.impl: "tradecontainermanagermodel_destruct".} =
  self.tradeLink.owner = nil
  let entity = self.player.getRegion().getLevel2().fetchEntity(self.getEntityUniqueID(), false)
  if entity != nil:
    entity.setTradingPlayer(nil)
  LevelContainerManagerModel_destruct(self)

proc getEntity(self: TradeContainerManagerModel): Entity {.impl: "tradecontainermanagermodel_getEntity".} =
  self.player.getRegion().getLevel2().fetchEntity(self.getEntityUniqueID(), false)

proc init(self: TradeContainerManagerModel) {.impl: "tradecontainermanagermodel_init".} =
  let self {.cursor.} = self
  self.setContainerType(ContainerType(0xf))
  self.addContainer(createModel(newInventoryContainerModel(cenHotbar, 9, self.player, 9)))
  self.addContainer(createModel(newInventoryContainerModel(cenInventory, 27, self.player, 18)))
  let filter = proc (item: ItemInstance): bool {.closure, raises: [].} =
    let recipe = self.getCurrentRecipe(self.currentRecipeIndex)
    if recipe == nil:
      return true
    recipe[].getBuyAItem()[].item == item.item or recipe[].getBuyBItem()[].item == item.item
  self.addContainer(createModel(newFilteredInventoryContainerModel(cenCombinedHotbarAndInventory, 0x24, self.player, 9, filter)))
  self.addContainer(createModel(newContainerModel(cenTradeIngredient1, 1, 0)))
  self.addContainer(createModel(newContainerModel(cenTradeIngredient2, 1, 0)))
  self.addContainer(createModel(newContainerModel(cenTradeResult, 1, 0)))

proc getItems(self: TradeContainerManagerModel): seq[ItemInstance] {.impl: "tradecontainermanagermodel_getItems".} =
  for item in self.modelOf(cenTradeIngredient1).getItems():
    result.add initItemInstance(item)
  for item in self.modelOf(cenTradeIngredient2).getItems():
    result.add initItemInstance(item)
  for item in self.modelOf(cenTradeResult).getItems():
    result.add initItemInstance(item)

proc setSlot(self: TradeContainerManagerModel, slot: int32, item: ItemInstance) {.impl: "tradecontainermanagermodel_setSlot".} =
  var name: ContainerEnumName
  case slot
  of 0: name = cenTradeIngredient1
  of 1: name = cenTradeIngredient2
  of 2: name = cenTradeResult
  else: return
  let model = self.modelOf(name)
  let old = initItemInstance(model.getItem(0))
  model.networkUpdateItem(0, old, item)

proc getSlot(self: TradeContainerManagerModel, slot: int32): var ItemInstance {.impl: "tradecontainermanagermodel_getSlot".} =
  case slot
  of 0: return self.modelOf(cenTradeIngredient1).getItem(0)
  of 1: return self.modelOf(cenTradeIngredient2).getItem(0)
  of 2: return self.modelOf(cenTradeResult).getItem(0)
  else: return ItemInstance.EMPTY_ITEM

proc getDisplayName(self: TradeContainerManagerModel): string {.impl: "tradecontainermanagermodel_getDisplayName".} =
  let entity = self.player.getRegion().getLevel2().fetchEntity(self.getEntityUniqueID(), false)
  if entity == nil:
    return ""
  let tradeable = entity.getTradeableComponent()
  if tradeable == nil:
    return ""
  tradeable.getDisplayName()

proc getCurrentRecipe(self: TradeContainerManagerModel, index: int32): ptr MerchantRecipe {.impl: "tradecontainermanagermodel_getCurrentRecipe".} =
  let entity = self.player.getRegion().getLevel2().fetchEntity(self.getEntityUniqueID(), false)
  if entity != nil:
    let offers = entity.getTradeOffers()
    if offers != nil and index >= 0 and index < offers.recipes.len:
      return addr offers.recipes[index]

proc getRecipeListSize(self: TradeContainerManagerModel): int32 {.impl: "tradecontainermanagermodel_getRecipeListSize".} =
  let entity = self.player.getRegion().getLevel2().fetchEntity(self.getEntityUniqueID(), false)
  if entity != nil:
    let offers = entity.getTradeOffers()
    if offers != nil:
      return int32(offers.recipes.len)

proc isTradeValid(self: TradeContainerManagerModel, distance: float32): bool {.impl: "tradecontainermanagermodel_isTradeValid".} =
  if not ContainerManagerModel_isValid(self, distance):
    return false
  let entity = self.player.getRegion().getLevel2().fetchEntity(self.getEntityUniqueID(), false)
  if entity == nil or not entity.isAlive():
    return false
  if entity.hasCategory(EntityCategory(2)) and Mob(entity).getLastHurtByMob() != nil:
    return false
  let trader = entity.getTradingPlayer()
  if trader == nil:
    return true
  trader.getUniqueID().id == self.player.getUniqueID().id

proc setCurrentRecipeIndex(self: TradeContainerManagerModel, index: int32) {.impl: "tradecontainermanagermodel_setCurrentRecipeIndex".} =
  self.currentRecipeIndex = index

proc recipeChanged(self: TradeContainerManagerModel) {.impl: "tradecontainermanagermodel_recipeChanged".} =
  let model = self.modelOf(cenCombinedHotbarAndInventory)
  if model != nil:
    model.containerContentChanged(0)
