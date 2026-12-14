import api

proc construct(self: TradeIngredientContainerController, model: ContainerModel) {.impl: "tradeingredientcontainercontroller_construct".} =
  construct(ContainerController(self), model, true)
  self.tradeItem = initItemInstance()

proc isItemAllowed(self: TradeIngredientContainerController, item: ItemInstance): bool {.impl: "tradeingredientcontainercontroller_isItemAllowed".} =
  item.valid and item.item != nil and not item.isNull() and item.item == self.tradeItem.item

proc setTradeItem(self: TradeIngredientContainerController, item: ItemInstance) {.impl: "tradeingredientcontainercontroller_setTradeItem".} =
  discard self.tradeItem.assign(item)

proc destruct(self: TradeIngredientContainerController) {.impl: "tradeingredientcontainercontroller_destruct".} =
  self.tradeItem = default(ItemInstance)
  ContainerController_destruct(self)
