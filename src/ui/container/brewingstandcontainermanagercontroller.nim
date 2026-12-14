import api

proc construct(self: BrewingStandContainerManagerController, model: BrewingStandContainerManagerModel) {.impl: "brewingstandcontainermanagercontroller_construct".} =
  construct(ContainerManagerController(self), model)
  self.brewingStandContainerManagerModel = weak(model)

proc destruct(self: BrewingStandContainerManagerController) {.impl: "brewingstandcontainermanagercontroller_destruct".} =
  self.brewingStandContainerManagerModel.reset()
  ContainerManagerController_destruct(self)

proc isStandValid(self: BrewingStandContainerManagerController, distance: float32): bool {.impl: "brewingstandcontainermanagercontroller_isStandValid".} =
  if self.brewingStandContainerManagerModel.lock() == nil:
    return false
  self.brewingStandContainerManagerModel.lock().isValid(distance)

proc getBrewProgress(self: BrewingStandContainerManagerController, scale: int32): int32 {.impl: "brewingstandcontainermanagercontroller_getBrewProgress".} =
  self.brewingStandContainerManagerModel.lock().getBrewProgress(scale)

proc getBubbleProgress(self: BrewingStandContainerManagerController, scale: int32): int32 {.impl: "brewingstandcontainermanagercontroller_getBubbleProgress".} =
  self.brewingStandContainerManagerModel.lock().getBubbleProgress(scale)

proc handleTakeAll(self: BrewingStandContainerManagerController, stack: var ContainerItemStack, name: string, slot: int32) {.impl: "brewingstandcontainermanagercontroller_handleTakeAll".} =
  ContainerManagerController_handleTakeAll(self, stack, name, slot)
  if stack.item.valid and stack.item.item != nil and not stack.item.isNull():
    stack.item.setJustBrewed(false)

proc removeCraftedFlag(self: BrewingStandContainerManagerController, item: var ItemInstance) {.impl: "brewingstandcontainermanagercontroller_removeCraftedFlag".} =
  if item.valid and item.item != nil and not item.isNull():
    item.setJustBrewed(false)

proc handleTakeHalf(self: BrewingStandContainerManagerController, stack: var ContainerItemStack, name: string, slot: int32) {.impl: "brewingstandcontainermanagercontroller_handleTakeHalf".} =
  ContainerManagerController_handleTakeHalf(self, stack, name, slot)
  if stack.item.valid and stack.item.item != nil and not stack.item.isNull():
    stack.item.setJustBrewed(false)

proc handleTakeAmount(self: BrewingStandContainerManagerController, stack: var ContainerItemStack, amount: int32, name: string, slot: int32) {.impl: "brewingstandcontainermanagercontroller_handleTakeAmount".} =
  ContainerManagerController_handleTakeAmount(self, stack, amount, name, slot)
  if stack.item.valid and stack.item.item != nil and not stack.item.isNull():
    stack.item.setJustBrewed(false)

proc handleTakeAmount(self: BrewingStandContainerManagerController, stack: var ContainerItemStack, takeType: ItemTakeType, name: string, slot: int32) {.impl: "brewingstandcontainermanagercontroller_handleTakeAmountV2".} =
  ContainerManagerController_handleTakeAmount(self, stack, takeType, name, slot)
  if stack.item.valid and stack.item.item != nil and not stack.item.isNull():
    stack.item.setJustBrewed(false)

proc calculateValidPotionBrewed(self: BrewingStandContainerManagerController, stack: ContainerItemStack) {.impl: "brewingstandcontainermanagercontroller_calculateValidPotionBrewed".} =
  let model = self.brewingStandContainerManagerModel.lock()
  if stack.item.isPotionItem() and stack.item.wasJustBrewed():
    model.firePotionBrewedEvent(stack.item, int32(stack.item.count))

proc onItemAcquired(self: BrewingStandContainerManagerController, stack: ContainerItemStack, name: string) {.impl: "brewingstandcontainermanagercontroller_onItemAcquired".} =
  let model = self.brewingStandContainerManagerModel.lock()
  let known = name == ContainerModel.ContainerEnumNameMap[cenBrewingResult] or
    name == ContainerModel.ContainerEnumNameMap[cenBrewingInput]
  if known and not stack.isEmpty():
    model.fireItemAcquiredEvent(stack.item, int32(stack.item.count))
    self.calculateValidPotionBrewed(stack)
