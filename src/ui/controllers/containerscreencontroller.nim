import api
import ui/controllers/screenproperties
import ui/controllers/controlbindings
import game/components/componentstypes

proc cursorHasItem(self: ContainerScreenController): bool =
  let item = addr self.cursorStack.getItemInstance()
  item[].valid and item[].item != nil and not item[].isNull()

proc construct(self: ContainerScreenController, model: MinecraftScreenModel, interactionModel: InteractionModel) {.impl: "containerscreencontroller_construct".} =
  construct(MinecraftScreenController(self), model)
  self.interactionModel = interactionModel
  self.unk1ac = nil
  construct(self.cursorStack)
  self.containerManagerController = nil
  self.heldButton.releaseBehavior = ProgressiveTakeReleaseBehavior(0)
  self.heldButton.collectionName = ""
  self.heldButton.totalStackCount = 0
  self.heldButton.collectionIndex = -1
  self.heldButton.heldTime = 0
  self.heldButton.unk10 = 0
  self.heldButton.startHeldTime = 0
  self.heldButton.startTimeSet = false
  self.unk21c = false
  self.unk21d = false
  self.unk220 = 1.5'f32
  self.unk224 = -1
  self.unk228 = 0
  self.flags22c = self.flags22c and 0xf8'u8
  self.selectedSlot.collectionName = ""
  self.selectedSlot.index = -1
  self.selectedSlot.unk8 = false
  self.unk239 = false
  self.unk23c = false
  self.associatedBlockPos = BlockPos.ZERO
  self.associatedEntityId = cast[EntityUniqueID](-1'i64)
  self.associationType = 0
  self.buttonIds[0] = int16(self.getNameId("button.container_take_all_place_all"))
  self.buttonIds[1] = int16(self.getNameId("button.container_take_half_place_one"))
  self.buttonIds[2] = int16(self.getNameId("button.container_auto_place"))
  self.buttonIds[3] = int16(self.getNameId("button.container_auto_place_one"))
  self.buttonIds[4] = int16(self.getNameId("button.container_select_slot"))
  self.buttonIds[5] = int16(self.getNameId("button.container_unselect_slot"))
  self.registerEventHandlers()
  self.registerBindings()

proc clearHeldButton(self: ContainerScreenController) =
  self.heldButton.releaseBehavior = ProgressiveTakeReleaseBehavior(0)
  self.heldButton.collectionName = ""
  self.heldButton.totalStackCount = 0
  self.heldButton.collectionIndex = -1
  self.heldButton.heldTime = 0
  self.heldButton.unk10 = 0
  self.heldButton.startHeldTime = 0
  self.heldButton.startTimeSet = false
  self.unk21c = false
  self.unk21d = false

proc heldAmount(total: int32, heldTime: int32): int32 =
  result = ftoi(float32(total) * (float32(heldTime) / float32(total * 10 + 700)))
  if total <= result:
    result = total

proc itemPresent(item: ItemInstance): bool =
  item.valid and item.item != nil and not item.isNull()

proc onPointerHeld(self: ContainerScreenController, data: var PointerHeldScreenEventData): UiViewRequest {.raises: [].} =
  if pointerHeldReleased(data):
    self.clearHeldButton()
    return UiViewRequest(4)
  if self.unk21d or self.unk21c:
    self.unk21c = true
    self.updateHeldButtonStackTaken()
  UiViewRequest(0)

proc registerEventHandlers(self: ContainerScreenController) {.impl: "containerscreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  let shapeDrawing = int16(self.getNameId("button.shape_drawing"))
  let coalesceStack = int16(self.getNameId("button.coalesce_stack"))
  let dropAll = int16(self.getNameId("button.drop_all"))
  let dropOne = int16(self.getNameId("button.drop_one"))
  let cursorDropAll = int16(self.getNameId("button.cursor_drop_all"))
  let cursorDropOne = int16(self.getNameId("button.cursor_drop_one"))
  let cursorDestroyOne = int16(self.getNameId("button.cursor_destroy_one"))
  let cursorDestroyAll = int16(self.getNameId("button.cursor_destroy_all"))
  let resetHeld = int16(self.getNameId("button.container_reset_held"))
  let slotHovered = int16(self.getNameId("button.container_slot_hovered"))
  self.registerButtonEventHandler(shapeDrawing, ButtonState(1), ScreenControllerPreviousButtonStateRequirement(0), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    let name = self.getCollectionName(bag)
    let index = self.getCollectionIndex(bag)
    if self.cursorHasItem() and (self.flags22c and 2'u8) != 0 and index != -1 and self.unk224 != -1 and name != "":
      let flags = self.flags22c
      self.flags22c = flags or 1'u8
      self.containerManagerController.handleSplit(self.cursorStack, name, index, (flags and 4'u8) shr 2 != 0)
    UiViewRequest(1))
  self.registerButtonEventHandler(self.buttonIds[0], ButtonState(1), ScreenControllerPreviousButtonStateRequirement(0), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    let name = self.getCollectionName(bag)
    let index = self.getCollectionIndex(bag)
    discard self.handleButtonIsHeld(name, index, DragBehavior(1), ProgressiveTakeReleaseBehavior(1))
    UiViewRequest(2))
  self.registerButtonEventHandler(self.buttonIds[1], ButtonState(1), ScreenControllerPreviousButtonStateRequirement(0), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    let name = self.getCollectionName(bag)
    let index = self.getCollectionIndex(bag)
    discard self.handleButtonIsHeld(name, index, DragBehavior(2), ProgressiveTakeReleaseBehavior(0))
    UiViewRequest(2))
  self.registerButtonEventHandler(@[self.buttonIds[2], self.buttonIds[3]], ButtonState(1), ScreenControllerPreviousButtonStateRequirement(0), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    let name = self.getCollectionName(bag)
    let index = self.getCollectionIndex(bag)
    discard self.handleButtonIsHeld(name, index, DragBehavior(0), ProgressiveTakeReleaseBehavior(2))
    UiViewRequest(2))
  self.registerButtonClickHandler(cursorDropOne, proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    if self.cursorHasItem():
      self.model.dropItemsFromPlayer(self.cursorStack.getItemInstance(), 1)
      self.cursorStack.decreaseCount(1)
    UiViewRequest(4))
  self.registerButtonClickHandler(cursorDropAll, proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    if self.cursorHasItem():
      let count = int32(self.cursorStack.getItemInstance().count)
      self.model.dropItemsFromPlayer(self.cursorStack.getItemInstance(), count)
      self.cursorStack.decreaseCount(count)
    UiViewRequest(4))
  self.registerButtonClickHandler(cursorDestroyOne, proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    if self.cursorHasItem():
      self.cursorStack.decreaseCount(1)
    UiViewRequest(4))
  self.registerButtonClickHandler(cursorDestroyAll, proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    if self.cursorHasItem():
      self.cursorStack.decreaseCount(int32(self.cursorStack.getItemInstance().count))
    UiViewRequest(4))
  self.registerButtonClickHandler(dropOne, proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    let index = self.getCollectionIndex(bag)
    let name = self.getCollectionName(bag)
    self.handleDropItem(name, index, DropItemAmount(0))
    UiViewRequest(4))
  self.registerButtonClickHandler(dropAll, proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    let index = self.getCollectionIndex(bag)
    let name = self.getCollectionName(bag)
    self.handleDropItem(name, index, DropItemAmount(1))
    UiViewRequest(4))
  self.registerButtonClickHandler(coalesceStack, proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    let name = self.getCollectionName(bag)
    self.handleCoalesceStack(name)
    if self.cursorHasItem():
      self.unk228 = int32(self.cursorStack.getItemInstance().count)
    UiViewRequest(4))
  self.registerButtonClickHandler(self.buttonIds[0], proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    let name = self.getCollectionName(bag)
    let index = self.getCollectionIndex(bag)
    UiViewRequest(self.releaseHeldButton(name, index, self.buttonIds[0])))
  self.registerButtonClickHandler(self.buttonIds[1], proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    let name = self.getCollectionName(bag)
    let index = self.getCollectionIndex(bag)
    UiViewRequest(self.releaseHeldButton(name, index, self.buttonIds[1])))
  self.registerButtonClickHandler(self.buttonIds[2], proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    let name = self.getCollectionName(bag)
    let index = self.getCollectionIndex(bag)
    UiViewRequest(self.releaseHeldButton(name, index, self.buttonIds[2])))
  self.registerButtonClickHandler(self.buttonIds[3], proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    let name = self.getCollectionName(bag)
    let index = self.getCollectionIndex(bag)
    UiViewRequest(self.releaseHeldButton(name, index, self.buttonIds[3])))
  self.registerButtonClickHandler(self.buttonIds[4], proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    let name = self.getCollectionName(bag)
    let index = self.getCollectionIndex(bag)
    self.unk23c = true
    self.onContainerSlotSelected(name, index)
    UiViewRequest(self.releaseHeldButton(name, index, self.buttonIds[4])))
  self.registerButtonClickHandler(self.buttonIds[5], proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    let name = self.getCollectionName(bag)
    let index = self.getCollectionIndex(bag)
    self.unk23c = true
    UiViewRequest(self.releaseHeldButton(name, index, self.buttonIds[5])))
  let heldIds = @[cursorDropAll, cursorDropOne, resetHeld, self.buttonIds[0], self.buttonIds[1], self.buttonIds[2], self.buttonIds[3]]
  self.registerButtonEventHandler(heldIds, ButtonState(1), ScreenControllerPreviousButtonStateRequirement(0), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    let name = self.getCollectionName(bag)
    let index = self.getCollectionIndex(bag)
    if index != -1 and name.len != 0:
      self.onContainerSlotPressed(name, index)
    UiViewRequest(0))
  self.registerButtonEventHandler(heldIds, ButtonState(0), ScreenControllerPreviousButtonStateRequirement(3), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.containerManagerController.resetSplitStack()
    self.flags22c = self.flags22c and 0xfc'u8
    self.unk228 = 0
    if self.cursorHasItem():
      if self.cursorStack.getItemInstance().count == 0'u8:
        var empty: ContainerItemStack
        construct(empty)
        self.cursorStack.item = empty.item
      else:
        self.unk228 = int32(self.cursorStack.getItemInstance().count)
    self.clearHeldButton()
    UiViewRequest(1))
  self.registerFocusMovedEventHandler(proc (data: var FocusMoveScreenEventData): UiViewRequest {.closure, raises: [].} =
    if self.heldButton.collectionIndex != -1:
      self.clearHeldButton()
    UiViewRequest(4))
  self.registerPointerHeldEventHandler(proc (data: var PointerHeldScreenEventData): UiViewRequest {.closure, raises: [].} =
    self.onPointerHeld(data))
  self.registerButtonEventHandler(slotHovered, ButtonState(1), ScreenControllerPreviousButtonStateRequirement(0), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    let name = self.getCollectionName(bag)
    let index = self.getCollectionIndex(bag)
    self.onContainerSlotHovered(name, index)
    UiViewRequest(0))

proc registerBindings(self: ContainerScreenController) {.impl: "containerscreencontroller_registerBindings".} =
  let self {.cursor.} = self
  self.bindBool(bindingHash("#progress_bar_visible"), proc (): bool {.closure, raises: [].} =
    if self.cursorHasItem():
      return false
    let total = self.heldButton.totalStackCount
    if total < 2:
      return false
    heldAmount(total, self.heldButton.heldTime) > 0, bindAlways)
  self.bindFloat(bindingHash("#progress_bar_current_amount"), proc (): float32 {.closure, raises: [].} =
    float32(heldAmount(self.heldButton.totalStackCount, self.heldButton.heldTime)), bindAlways)
  self.bindFloat(bindingHash("#progress_bar_total_amount"), proc (): float32 {.closure, raises: [].} =
    float32(self.heldButton.totalStackCount), bindAlways)
  self.bindInt(bindingHash("#inventory_selected_item"), proc (): int32 {.closure, raises: [].} =
    if not self.cursorHasItem():
      return -1
    self.cursorStack.getItemInstance().getIdAuxEnchanted(), bindAlways)
  self.bindString(bindingHash("#inventory_selected_item_stack_count"), proc (): string {.closure, raises: [].} =
    self.getStackItemCount(self.cursorStack.getItemInstance()), bindAlways)
  self.bindInt(bindingHash("#inventory_selected_item_color"), proc (): int32 {.closure, raises: [].} =
    self.getStackItemColor(self.cursorStack.getItemInstance()), bindAlways)
  self.bindBool(bindingHash("#selected_item_durability_visible"), proc (): bool {.closure, raises: [].} =
    let item = addr self.cursorStack.getItemInstance()
    item[].isDamageableItem() and item[].isDamaged(), bindAlways)
  self.bindFloat(bindingHash("#selected_item_durability_total_amount"), proc (): float32 {.closure, raises: [].} =
    float32(int32(cast[int16](self.cursorStack.getItemInstance().getMaxDamage()))), bindAlways)
  self.bindFloat(bindingHash("#selected_item_durability_current_amount"), proc (): float32 {.closure, raises: [].} =
    let item = addr self.cursorStack.getItemInstance()
    float32(int32(cast[int16](item[].getMaxDamage())) - int32(cast[int16](item[].getDamageValue()))), bindAlways)
  self.bindBoolForAnyCollection(StringHash(hash: 0xd5e396c0'u32), proc (name: string, index: int32): bool {.closure, raises: [].} =
    self.selectedSlot.index == index and self.selectedSlot.collectionName == name)
  self.bindBoolForAnyCollection(bindingHash("#show_selected_slot"), proc (name: string, index: int32): bool {.closure, raises: [].} =
    if self.getInputMode() == 3:
      return false
    self.selectedSlot.index == index and self.selectedSlot.collectionName == name)
  self.bindBool(bindingHash("#show_hovered_selected_slot"), proc (): bool {.closure, raises: [].} =
    self.getInputMode() == 3 and not self.selectedSlot.unk8, bindAlways)
  self.bindBool(bindingHash("#show_hovered_selected_inventory_slot"), proc (): bool {.closure, raises: [].} =
    self.getInputMode() == 3 and (not self.unk239 or self.selectedSlot.unk8), bindAlways)
  self.bindBool(bindingHash("#slots_focused"), proc (): bool {.closure, raises: [].} =
    self.getInputMode() == 3 and not self.selectedSlot.unk8, bindAlways)
  self.bindBool(bindingHash("#inventory_focused"), proc (): bool {.closure, raises: [].} =
    self.getInputMode() == 3 and self.selectedSlot.unk8, bindAlways)
  self.bindForGlobal(bindingHash("#start_selected"), proc (name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    if bag.propBool("#start_selected", false):
      let collection = self.getCollectionName(bag)
      let index = self.getCollectionIndex(bag)
      if index != -1:
        self.selectedSlot.index = index
      if collection.len != 0:
        self.selectedSlot.collectionName = collection
      self.unk239 = true)
  self.bindIntForAnyCollection(bindingHash("#collection_total_items"), proc (name: string, index: int32): int32 {.closure, raises: [].} =
    let model = self.containerManagerController.getContainerModel(name)
    if model == nil:
      return 0
    model.getFilteredContainerSize())
  self.bindStringForAnyCollection(bindingHash("#inventory_stack_count"), proc (name: string, index: int32): string {.closure, raises: [].} =
    MinecraftScreenController.getItemStackSizeAsString(self.containerManagerController.getItemInstance(name, index)))
  self.bindIntForAnyCollection(bindingHash("#item_id_aux"), proc (name: string, index: int32): int32 {.closure, raises: [].} =
    let item = addr self.containerManagerController.getItemInstance(name, index)
    if not itemPresent(item[]):
      return -1
    item[].getIdAuxEnchanted())
  self.bindStringForAnyCollection(bindingHash("#hover_text"), proc (name: string, index: int32): string {.closure, raises: [].} =
    let item = addr self.containerManagerController.getItemInstance(name, index)
    if not itemPresent(item[]):
      return ""
    self.model.getClientModel().getFormattedHoverText(item[]))
  self.bindString(bindingHash("#hover_text"), proc (): string {.closure, raises: [].} =
    if not self.cursorHasItem():
      return ""
    self.model.getClientModel().getFormattedHoverText(self.cursorStack.getItemInstance()), bindAlways)
  self.bindBoolForAnyCollection(bindingHash("#item_durability_visible"), proc (name: string, index: int32): bool {.closure, raises: [].} =
    let item = addr self.containerManagerController.getItemInstance(name, index)
    itemPresent(item[]) and item[].isDamageableItem() and item[].isDamaged())
  self.bindFloatForAnyCollection(bindingHash("#item_durability_total_amount"), proc (name: string, index: int32): float32 {.closure, raises: [].} =
    let item = addr self.containerManagerController.getItemInstance(name, index)
    if not itemPresent(item[]):
      return 0.0'f32
    float32(int32(cast[int16](item[].getMaxDamage()))))
  self.bindFloatForAnyCollection(bindingHash("#item_durability_current_amount"), proc (name: string, index: int32): float32 {.closure, raises: [].} =
    let item = addr self.containerManagerController.getItemInstance(name, index)
    if not itemPresent(item[]):
      return 0.0'f32
    float32(int32(cast[int16](item[].getMaxDamage())) - int32(cast[int16](item[].getDamageValue()))))
  self.bindIntForAnyCollection(bindingHash("#item_custom_color"), proc (name: string, index: int32): int32 {.closure, raises: [].} =
    let item = addr self.containerManagerController.getItemInstance(name, index)
    if not itemPresent(item[]):
      return -1
    item[].getColor().toARGB())
  self.bindBoolForAnyCollection(bindingHash("#disabled_filter_visible"), proc (name: string, index: int32): bool {.closure, raises: [].} =
    let item = addr self.containerManagerController.getItemInstance(name, index)
    if self.selectedSlot.index == -1 or self.selectedSlot.collectionName.len == 0:
      return self.unk239
    self.containerManagerController.isItemFiltered(@[self.selectedSlot.collectionName], item[]))

proc destruct(self: ContainerScreenController) {.impl: "containerscreencontroller_destruct".} =
  if self.cursorHasItem():
    let count = int32(self.cursorStack.getItemInstance().count)
    self.model.dropItemsFromPlayer(self.cursorStack.getItemInstance(), count)
    self.cursorStack.decreaseCount(count)
  self.model.deleteContainerManager()
  MinecraftScreenController_destruct(self)

proc handleDropSelectedItem(self: ContainerScreenController, amount: DropItemAmount) {.impl: "containerscreencontroller_handleDropSelectedItem".} =
  if not self.cursorHasItem():
    return
  var count = 1'i32
  if int32(amount) != 0:
    count = int32(self.cursorStack.getItemInstance().count)
  self.model.dropItemsFromPlayer(self.cursorStack.getItemInstance(), count)
  self.cursorStack.decreaseCount(count)

proc tick(self: ContainerScreenController): uint32 {.impl: "containerscreencontroller_tick".} =
  let base = MinecraftScreenController_tick(self)
  if not self.isStillValid():
    return base
  if (self.containerManagerController == nil or not self.containerManagerController.getAndResetContainerDirty()) and not self.unk23c:
    return base
  self.unk23c = false
  base or 1'u32

proc setViewCommand(self: ContainerScreenController, command: var ScreenViewCommand) {.impl: "containerscreencontroller_setViewCommand".} =
  self.unk1ac = command.flyingItem

proc onOpen(self: ContainerScreenController) {.impl: "containerscreencontroller_onOpen".} =
  self.model.linkPlayerToScreen()
  self.model.linkScreenToPlayer()
  ScreenController_onOpen(self)

proc handleGameEventNotification(self: ContainerScreenController, notification: UiGameEventNotification) {.impl: "containerscreencontroller_handleGameEventNotification".} =
  if int32(notification) == 1:
    if self.cursorHasItem():
      let count = int32(self.cursorStack.getItemInstance().count)
      self.model.dropItemsFromPlayer(self.cursorStack.getItemInstance(), count)
      self.cursorStack.decreaseCount(count)
    self.unk190 = true
  ScreenController_handleGameEventNotification(self, notification)

proc setAssociatedBlockPos(self: ContainerScreenController, pos: BlockPos) {.impl: "containerscreencontroller_setAssociatedBlockPos".} =
  self.associatedBlockPos = pos
  self.associationType = 1

proc setAssociatedEntityUniqueID(self: ContainerScreenController, id: EntityUniqueID) {.impl: "containerscreencontroller_setAssociatedEntityUniqueID".} =
  self.associatedEntityId = id
  self.associationType = 2

proc getCallbackInterval(self: ContainerScreenController): float32 {.impl: "containerscreencontroller_getCallbackInterval".} =
  self.unk220 / float32(self.heldButton.totalStackCount)

proc getInteractionModel(self: ContainerScreenController): InteractionModel {.impl: "containerscreencontroller_getInteractionModel".} =
  self.interactionModel

proc getSelectedSlotData(self: ContainerScreenController): SelectedSlotData {.impl: "containerscreencontroller_getSelectedSlotData".} =
  self.selectedSlot

proc addStaticScreenVars(self: ContainerScreenController, vars: var JsonValue) {.impl: "containerscreencontroller_addStaticScreenVars".} =
  let slot = addr vars.mget("$container_title")
  var title = ""
  if self.associationType == 2:
    title = self.containerManagerController.getEntityName(self.associatedEntityId)
  elif self.associationType == 1:
    title = self.containerManagerController.getBlockName(self.associatedBlockPos)
  assign(slot[], toJson(title))
  ScreenController_addStaticScreenVars(self, vars)

proc getDisplayName(self: ContainerScreenController): string {.impl: "containerscreencontroller_getDisplayName".} =
  if self.associationType == 2:
    self.containerManagerController.getEntityName(self.associatedEntityId)
  elif self.associationType == 1:
    self.containerManagerController.getBlockName(self.associatedBlockPos)
  else:
    ""

proc handleTakePlace(self: ContainerScreenController, buttonId: int16, collectionName: string, collectionIndex: int32): int32 {.impl: "containerscreencontroller_handleTakePlace".} =
  if self.buttonIds[0] == buttonId:
    if self.cursorHasItem():
      self.containerManagerController.handlePlaceAll(self.cursorStack, collectionName, collectionIndex)
      return 1
    self.containerManagerController.handleTakeAll(self.cursorStack, collectionName, collectionIndex)
  elif self.buttonIds[1] == buttonId:
    if self.cursorHasItem():
      self.containerManagerController.handlePlaceOne(self.cursorStack, collectionName, collectionIndex)
      return 1
    self.containerManagerController.handleTakeHalf(self.cursorStack, collectionName, collectionIndex)
  else:
    var amount = 1'i32
    if self.buttonIds[2] == buttonId:
      amount = 0x7fffffff'i32
    elif self.buttonIds[3] != buttonId:
      return 0
    self.handleAutoPlace(amount, collectionName, collectionIndex)
  1

proc handleTakeAllPlaceAll(self: ContainerScreenController, collectionName: string, collectionIndex: int32) {.impl: "containerscreencontroller_handleTakeAllPlaceAll".} =
  if self.cursorHasItem():
    self.containerManagerController.handlePlaceAll(self.cursorStack, collectionName, collectionIndex)
    return
  self.containerManagerController.handleTakeAll(self.cursorStack, collectionName, collectionIndex)

proc handleTakeHalfPlaceOne(self: ContainerScreenController, collectionName: string, collectionIndex: int32) {.impl: "containerscreencontroller_handleTakeHalfPlaceOne".} =
  if self.cursorHasItem():
    self.containerManagerController.handlePlaceOne(self.cursorStack, collectionName, collectionIndex)
    return
  self.containerManagerController.handleTakeHalf(self.cursorStack, collectionName, collectionIndex)

proc handleAutoPlace(self: ContainerScreenController, amount: int32, collectionName: string, collectionIndex: int32) {.impl: "containerscreencontroller_handleAutoPlace".} =
  var restricted = false
  if self.unk239:
    restricted = not (self.selectedSlot.index == collectionIndex and self.selectedSlot.collectionName == collectionName)
  doAssert collectionName in self.autoPlaceOrderMap
  let order = self.autoPlaceOrderMap.getOrDefault(collectionName)
  let item = addr self.containerManagerController.getItemInstance(collectionName, collectionIndex)
  if not item[].valid or item[].item == nil or item[].isNull():
    return
  let id = item[].getIdAuxEnchanted()
  let color = item[].getColor()
  var results: seq[AutoPlaceResult]
  if not restricted:
    self.containerManagerController.handleAutoPlace(amount, collectionName, collectionIndex, order, results)
  else:
    var found = false
    for entry in order:
      if entry.name == self.selectedSlot.collectionName:
        found = true
        break
    if found:
      var only: AutoPlaceItem
      construct(only, self.selectedSlot.collectionName, true)
      self.containerManagerController.handleAutoPlace(amount, collectionName, collectionIndex, @[only], results)
  for r in results:
    if r.unk4 == collectionIndex and collectionName == r.name:
      continue
    var transfer: ContainerScreenControllerItemTransfer
    transfer.itemId = id
    transfer.fromCollection = collectionName
    transfer.toCollection = r.name
    transfer.fromIndex = collectionIndex
    transfer.toIndices = @[r.unk4]
    transfer.color = color.toARGB()
    self.unk1ac(transfer)

proc handleTakeAmount(self: ContainerScreenController, amount: int32, collectionName: string, collectionIndex: int32) {.impl: "containerscreencontroller_handleTakeAmount".} =
  self.containerManagerController.handleTakeAmount(self.cursorStack, amount, collectionName, collectionIndex)

proc selectionActive(self: ContainerScreenController): bool {.impl: "containerscreencontroller_selectionActive".} =
  self.cursorHasItem()

proc isSelectedSlot(self: ContainerScreenController, collectionName: string, collectionIndex: int32): bool {.impl: "containerscreencontroller_isSelectedSlot".} =
  self.selectedSlot.index == collectionIndex and self.selectedSlot.collectionName == collectionName

proc getAutoPlaceOrder(self: ContainerScreenController, collectionName: string): seq[AutoPlaceItem] {.impl: "containerscreencontroller_getAutoPlaceOrder".} =
  doAssert collectionName in self.autoPlaceOrderMap
  self.autoPlaceOrderMap.getOrDefault(collectionName)

proc getItemInstance(self: ContainerScreenController, collectionName: string, collectionIndex: int32): var ItemInstance {.impl: "containerscreencontroller_getItemInstance".} =
  self.containerManagerController.getItemInstance(collectionName, collectionIndex)

proc handleSelectSlot(self: ContainerScreenController, collectionName: string, collectionIndex: int32) {.impl: "containerscreencontroller_handleSelectSlot".} =
  let mode = self.getInputMode()
  if collectionIndex != -1:
    self.selectedSlot.index = collectionIndex
  if collectionName.len != 0:
    self.selectedSlot.collectionName = collectionName
  if mode == 3:
    self.selectedSlot.unk8 = true

proc setSelectedSlot(self: ContainerScreenController, collectionName: string, collectionIndex: int32, a2: bool) {.impl: "containerscreencontroller_setSelectedSlot".} =
  if collectionIndex != -1:
    self.selectedSlot.index = collectionIndex
  if collectionName.len != 0:
    self.selectedSlot.collectionName = collectionName
  if a2:
    self.selectedSlot.unk8 = true

proc handleUnselectSlot(self: ContainerScreenController) {.impl: "containerscreencontroller_handleUnselectSlot".} =
  self.selectedSlot.unk8 = false

proc handleDropItem(self: ContainerScreenController, collectionName: string, collectionIndex: int32, amount: DropItemAmount) {.impl: "containerscreencontroller_handleDropItem".} =
  if self.cursorHasItem():
    return
  var stack: ContainerItemStack
  construct(stack)
  self.containerManagerController.handleTakeAmount(stack, ItemTakeType(if int32(amount) == 0: 2 else: 0), collectionName, collectionIndex)
  self.model.dropItemsFromPlayer(stack.getItemInstance(), -1)

proc handleDestroySelectedItem(self: ContainerScreenController, amount: DropItemAmount) {.impl: "containerscreencontroller_handleDestroySelectedItem".} =
  if not self.cursorHasItem():
    return
  var count = 1'i32
  if int32(amount) != 0:
    count = int32(self.cursorStack.getItemInstance().count)
  self.cursorStack.decreaseCount(count)

proc handleSplit(self: ContainerScreenController, collectionName: string, collectionIndex: int32) {.impl: "containerscreencontroller_handleSplit".} =
  self.containerManagerController.handleSplit(self.cursorStack, collectionName, collectionIndex, (self.flags22c and 4'u8) shr 2 != 0)

proc handleCoalesceStack(self: ContainerScreenController, collectionName: string) {.impl: "containerscreencontroller_handleCoalesceStack".} =
  doAssert collectionName in self.coalesceOrderMap
  var order = self.coalesceOrderMap.getOrDefault(collectionName)
  self.containerManagerController.handleCoalesceStack(self.cursorStack, collectionName, order)

proc getCoalesceOrder(self: ContainerScreenController, collectionName: string): seq[string] {.impl: "containerscreencontroller_getCoalesceOrder".} =
  doAssert collectionName in self.coalesceOrderMap
  self.coalesceOrderMap.getOrDefault(collectionName)

proc handleHeldButton(self: ContainerScreenController, a0: int32): int32 {.impl: "containerscreencontroller_handleHeldButton".} =
  if a0 != -1 and self.heldButton.collectionIndex == a0:
    let total = self.heldButton.totalStackCount
    if int32(self.heldButton.releaseBehavior) == 2:
      var taken = ftoi(float32(total) * (float32(self.heldButton.heldTime) / float32(total * 10 + 700)))
      if total <= taken:
        taken = total
      self.handleAutoPlace(taken, self.heldButton.collectionName, a0)
    elif int32(self.heldButton.releaseBehavior) == 1:
      var taken = ftoi(float32(total) * (float32(self.heldButton.heldTime) / float32(total * 10 + 700)))
      if total <= taken:
        taken = total
      self.containerManagerController.handleTakeAmount(self.cursorStack, taken, self.heldButton.collectionName, a0)
  1

proc clearSelectedSlot(self: ContainerScreenController) {.impl: "containerscreencontroller_clearSelectedSlot".} =
  self.selectedSlot.collectionName.setLen(0)
  self.selectedSlot.index = -1
  self.selectedSlot.unk8 = false

proc getButtonADescription(self: ContainerScreenController): string {.impl: "containerscreencontroller_getButtonADescription".} =
  if self.cursorStack.isEmpty(): "controller.buttonTip.take" else: "controller.buttonTip.place"

proc getButtonXDescription(self: ContainerScreenController): string {.impl: "containerscreencontroller_getButtonXDescription".} =
  if self.cursorStack.isEmpty(): "controller.buttonTip.take.half" else: "controller.buttonTip.place.one"

proc updateHeldButtonStackTaken(self: ContainerScreenController) {.impl: "containerscreencontroller_updateHeldButtonStackTaken".} =
  if not self.heldButton.startTimeSet:
    self.heldButton.startHeldTime = getTimeMs()
    self.heldButton.startTimeSet = true
  let now = getTimeMs()
  self.heldButton.heldTime = now -% self.heldButton.startHeldTime
  let total = self.heldButton.totalStackCount
  if heldAmount(total, now -% self.heldButton.startHeldTime) == total:
    let index = self.heldButton.collectionIndex
    if index != -1:
      if int32(self.heldButton.releaseBehavior) == 2:
        self.handleAutoPlace(total, self.heldButton.collectionName, index)
      elif int32(self.heldButton.releaseBehavior) == 1:
        self.containerManagerController.handleTakeAmount(self.cursorStack, total, self.heldButton.collectionName, index)
    self.containerManagerController.resetSplitStack()
    self.flags22c = self.flags22c and 0xfc'u8
    self.clearHeldButton()

proc resetSplitStack(self: ContainerScreenController) {.impl: "containerscreencontroller_resetSplitStack".} =
  self.containerManagerController.resetSplitStack()
  self.flags22c = self.flags22c and 0xfc'u8

proc resetHeldButton(self: ContainerScreenController) {.impl: "containerscreencontroller_resetHeldButton".} =
  self.heldButton.releaseBehavior = ProgressiveTakeReleaseBehavior(0)
  self.heldButton.collectionName = ""
  self.heldButton.totalStackCount = 0
  self.heldButton.collectionIndex = -1
  self.heldButton.heldTime = 0
  self.heldButton.unk10 = 0
  self.heldButton.startHeldTime = 0
  self.heldButton.startTimeSet = false
  self.unk21c = false
  self.unk21d = false

proc getCollectionIndex(self: ContainerScreenController, bag: UIPropertyBag): int32 {.impl: "containerscreencontroller_getCollectionIndex".} =
  result = -1
  if not bag.bag.json.isNull():
    if bag.bag.json.isObject():
      let member = unsafeAddr bag.bag.json.cget("#collection_index")
      if member[].isInt() or member[].isUInt():
        result = member[].asInt()

proc getCollectionName(self: ContainerScreenController, bag: UIPropertyBag): string {.impl: "containerscreencontroller_getCollectionName".} =
  result = ""
  if not bag.bag.json.isNull():
    if bag.bag.json.isObject():
      let member = unsafeAddr bag.bag.json.cget("#collection_name")
      if member[].isString():
        result = member[].asString()

proc handleButtonIsHeld(self: ContainerScreenController, collectionName: string, collectionIndex: int32, dragBehavior: DragBehavior, releaseBehavior: ProgressiveTakeReleaseBehavior): int32 {.impl: "containerscreencontroller_handleButtonIsHeld".} =
  if int32(dragBehavior) != 0 and (self.flags22c and 2'u8) == 0:
    self.flags22c = (self.flags22c and 0xf9'u8) or (uint8(int32(dragBehavior) == 2) shl 2) or 2'u8
    if self.cursorHasItem() and (self.flags22c and 2'u8) != 0 and collectionIndex != -1 and self.unk224 != -1:
      if collectionName != "":
        self.containerManagerController.handleSplit(self.cursorStack, collectionName, collectionIndex, (self.flags22c and 4'u8) shr 2 != 0)
  let item = addr self.containerManagerController.getItemInstance(collectionName, collectionIndex)
  if item[].valid and item[].item != nil and not item[].isNull():
    self.heldButton.releaseBehavior = releaseBehavior
    self.heldButton.collectionName = collectionName
    self.heldButton.totalStackCount = int32(self.containerManagerController.getStackCount(self.heldButton.collectionName, collectionIndex))
    self.heldButton.collectionIndex = collectionIndex
    self.unk21c = false
    self.unk21d = int32(releaseBehavior) != 0
  else:
    self.clearHeldButton()
  2

proc canStartSplit(self: ContainerScreenController, collectionName: string, collectionIndex: int32): bool {.impl: "containerscreencontroller_canStartSplit".} =
  if not self.cursorHasItem():
    return false
  if (self.flags22c and 2'u8) == 0:
    return false
  collectionIndex != -1 and self.unk224 != -1 and collectionName != ""

proc getStackCount(self: ContainerScreenController, collectionIndex: int32): int32 {.impl: "containerscreencontroller_getStackCount".} =
  int32(self.containerManagerController.getStackCount(self.heldButton.collectionName, collectionIndex))

proc releaseHeldButton(self: ContainerScreenController, collectionName: string, collectionIndex: int32, buttonId: int16): int32 {.impl: "containerscreencontroller_releaseHeldButton".} =
  var buttonId = buttonId
  if self.buttonIds[5] == buttonId:
    self.selectedSlot.unk8 = false
    return 0
  if self.buttonIds[4] == buttonId:
    var confirm = false
    if self.selectedSlot.index == collectionIndex and self.selectedSlot.collectionName == collectionName:
      confirm = not (self.getInputMode() == 3 and
        (self.selectedSlot.index == -1 or self.selectedSlot.collectionName.len == 0 or not self.selectedSlot.unk8))
    if not confirm:
      let mode = self.getInputMode()
      if collectionIndex != -1:
        self.selectedSlot.index = collectionIndex
      if collectionName.len != 0:
        self.selectedSlot.collectionName = collectionName
      if mode == 3:
        self.selectedSlot.unk8 = true
      return 0
    buttonId = self.buttonIds[2]
  var res = 0'u32
  if (self.flags22c and 1'u8) == 0:
    if self.unk21c and not self.cursorHasItem():
      let index = self.heldButton.collectionIndex
      res = 1
      if index != -1:
        if int32(self.heldButton.releaseBehavior) == 2:
          let taken = heldAmount(self.heldButton.totalStackCount, self.heldButton.heldTime)
          self.handleAutoPlace(taken, self.heldButton.collectionName, index)
        elif int32(self.heldButton.releaseBehavior) == 1:
          let taken = heldAmount(self.heldButton.totalStackCount, self.heldButton.heldTime)
          self.containerManagerController.handleTakeAmount(self.cursorStack, taken, self.heldButton.collectionName, index)
    else:
      res = cast[uint32](self.handleTakePlace(buttonId, collectionName, collectionIndex))
  if not self.cursorHasItem():
    self.unk224 = -1
    self.unk228 = 0
  else:
    self.unk224 = collectionIndex
    self.unk228 = int32(self.cursorStack.getItemInstance().count)
    if self.cursorStack.isEmpty():
      var empty: ContainerItemStack
      construct(empty)
      self.cursorStack.item = empty.item
      self.unk224 = -1
      res = 1
  self.containerManagerController.resetSplitStack()
  self.flags22c = self.flags22c and 0xfc'u8
  self.clearHeldButton()
  int32((res and 0xff'u32) shl 2)

proc hasSelectedSlotByController(self: ContainerScreenController): bool {.impl: "containerscreencontroller_hasSelectedSlotByController".} =
  if self.selectedSlot.index == -1:
    return false
  if self.selectedSlot.collectionName.len == 0:
    return false
  self.selectedSlot.unk8

proc onContainerSlotHovered(self: ContainerScreenController, collectionName: string, collectionIndex: int32) {.impl: "containerscreencontroller_onContainerSlotHovered".} =
  if self.getInputMode() == 3:
    if self.getInputMode() == 3 and not self.selectedSlot.unk8:
      if collectionIndex != -1:
        self.selectedSlot.index = collectionIndex
      if collectionName.len != 0:
        self.selectedSlot.collectionName = collectionName

proc isSlotsPanelFocused(self: ContainerScreenController): bool {.impl: "containerscreencontroller_isSlotsPanelFocused".} =
  if self.getInputMode() == 3:
    not self.selectedSlot.unk8
  else:
    false

proc onContainerSlotPressed(self: ContainerScreenController, collectionName: string, collectionIndex: int32) {.impl: "containerscreencontroller_onContainerSlotPressed".} =
  let item = addr self.containerManagerController.getItemInstance(collectionName, collectionIndex)
  if item[].valid and item[].item != nil and not item[].isNull():
    let bag = newUIPropertyBag()
    bag.setProp("name", "popup_tip_text")
    bag.setProp("#selected_item_name", item[].getHoverName())
    bag.setProp("#selected_item_effect_name", item[].getEffectName())
    bag.setProp("exclusive", true)
    self.controlFactoryCreateCallback("selected_item_details_factory", bag)

proc onContainerSlotSelected(self: ContainerScreenController, collectionName: string, collectionIndex: int32) {.impl: "containerscreencontroller_onContainerSlotSelected".} =
  discard

proc getShouldSelectedItemStackProgressBarBeVisible(self: ContainerScreenController): bool {.impl: "containerscreencontroller_getShouldSelectedItemStackProgressBarBeVisible".} =
  if self.cursorHasItem():
    return false
  let total = self.heldButton.totalStackCount
  if total < 2:
    return false
  var taken = ftoi(float32(total) * (float32(self.heldButton.heldTime) / float32(total * 10 + 700)))
  if total <= taken:
    taken = total
  0 < taken

proc getInventorySelectedItemId(self: ContainerScreenController): int32 {.impl: "containerscreencontroller_getInventorySelectedItemId".} =
  if not self.cursorHasItem():
    return -1
  self.cursorStack.getItemInstance().getIdAuxEnchanted()

proc getStackItemCount(self: ContainerScreenController, item: ItemInstance): string {.impl: "containerscreencontroller_getStackItemCount".} =
  if not (item.valid and item.item != nil and not item.isNull()) or not item.isStackable() or item.count == 1'u8:
    return ""
  var buffer: array[8, char]
  discard GuiData.itemCountItoa(addr buffer[0], int32(item.count))
  $cast[cstring](addr buffer[0])

proc getStackItemColor(self: ContainerScreenController, item: ItemInstance): int32 {.impl: "containerscreencontroller_getStackItemColor".} =
  result = -1
  if item.valid and item.item != nil and not item.isNull():
    result = item.item.getColor(item).toARGB()

proc hasSelectedSlot(self: ContainerScreenController): bool {.impl: "containerscreencontroller_hasSelectedSlot".} =
  self.selectedSlot.index != -1 and self.selectedSlot.collectionName.len != 0

proc canShowSelectedSlot(self: ContainerScreenController, collectionName: string, collectionIndex: int32): bool {.impl: "containerscreencontroller_canShowSelectedSlot".} =
  if self.getInputMode() == 3:
    return false
  self.selectedSlot.index == collectionIndex and self.selectedSlot.collectionName == collectionName

proc canShowSelectedHoveredSlot(self: ContainerScreenController): bool {.impl: "containerscreencontroller_canShowSelectedHoveredSlot".} =
  self.getInputMode() == 3 and not self.selectedSlot.unk8

proc canShowHoveredInventorySlot(self: ContainerScreenController): bool {.impl: "containerscreencontroller_canShowHoveredInventorySlot".} =
  if self.getInputMode() != 3:
    return false
  not (self.unk239 and not self.selectedSlot.unk8)

proc needsModal(self: ContainerScreenController): bool {.impl: "containerscreencontroller_needsModal".} =
  self.getInputMode() == 3

proc isInventoryPanelFocused(self: ContainerScreenController): bool {.impl: "containerscreencontroller_isInventoryPanelFocused".} =
  if self.getInputMode() == 3:
    self.selectedSlot.unk8
  else:
    false
