import api

proc construct(self: BeaconPaymentContainerController, model: ContainerModel) {.impl: "beaconpaymentcontainercontroller_construct".} =
  construct(ContainerController(self), model, true)

proc destruct(self: BeaconPaymentContainerController) {.impl: "beaconpaymentcontainercontroller_destruct".} =
  ContainerController_destruct(self)

proc isItemAllowed(self: BeaconPaymentContainerController, item: ItemInstance): bool {.impl: "beaconpaymentcontainercontroller_isItemAllowed".} =
  BeaconBlockEntity.isPaymentItem(item)

proc isItemFiltered(self: BeaconPaymentContainerController, item: ItemInstance): bool {.impl: "beaconpaymentcontainercontroller_isItemFiltered".} =
  not BeaconBlockEntity.isPaymentItem(item)

proc canSet(self: BeaconPaymentContainerController, slot: int32, item: ItemInstance, placeType: ItemPlaceType): int32 {.impl: "beaconpaymentcontainercontroller_canSet".} =
  if item.valid and item.item != nil and not item.isNull() and placeType == placeType0 and item.count != 1:
    return 3
  let current = self.containerModel.lock().getItem(slot)
  if current.valid and current.item != nil and not current.isNull(): 1 else: 0

proc canAdd(self: BeaconPaymentContainerController, slot: int32, count: int32): int32 {.impl: "beaconpaymentcontainercontroller_canAdd".} =
  2

proc getSetCount(self: BeaconPaymentContainerController, slot: int32, item: ItemInstance): int32 {.impl: "beaconpaymentcontainercontroller_getSetCount".} =
  1
