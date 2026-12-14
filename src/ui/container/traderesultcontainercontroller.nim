import api

proc construct(self: TradeResultContainerController, model: ContainerModel) {.impl: "traderesultcontainercontroller_construct".} =
  construct(ContainerController(self), model, false)

proc destruct(self: TradeResultContainerController) {.impl: "traderesultcontainercontroller_destruct".} =
  ContainerController_destruct(self)

proc canSet(self: TradeResultContainerController, slot: int32, item: ItemInstance, placeType: ItemPlaceType): int32 {.impl: "traderesultcontainercontroller_canSet".} =
  if item.valid and item.item != nil and not item.isNull(): 3 else: 1

proc canAdd(self: TradeResultContainerController, slot: int32, count: int32): int32 {.impl: "traderesultcontainercontroller_canAdd".} =
  2
