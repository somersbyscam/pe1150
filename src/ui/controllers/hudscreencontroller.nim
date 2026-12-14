import api
import ui/controllers/screenproperties
import game/components/componentstypes

proc construct(self: HudScreenController, model: MinecraftScreenModel) {.impl: "hudscreencontroller_construct".} =
  let self {.cursor.} = self
  construct(MinecraftScreenController(self), model)
  self.inputDelayTimer = 0
  self.unk1b0 = ""
  self.unk1b4 = ""
  self.unk1b8 = 0
  self.unk1bc = BlockPos.MAX
  self.dirtyFlags = 1
  self.hudContainerManagerController = nil
  self.unk1d4 = false
  self.unk1d5 = false
  self.unk1d6 = false
  self.unk1d7 = false
  self.hudContainerManagerController = self.model.createHudContainerManagerController()
  self.hudContainerManagerController.registerContainerCallbacks()
  let riding = self.model.isRiding()
  var lower = false
  if self.model.isVRMode():
    let notVlr = self.model.isNotVLRMode()
    if riding and notVlr:
      lower = not self.model.handControlsHud()
  self.unk1d4 = lower
  var hands = false
  if self.model.isVRMode():
    if self.model.isNotVLRMode():
      hands = not self.model.handControlsHud()
  self.unk1d6 = hands
  self.unk1d5 = self.model.isCreative()
  self.registerEventHandlers()

  self.bossEventListener.onBossEvent = proc (updateType: BossEventUpdateType, mob: Mob) {.closure, raises: [].} =
    self.onBossEvent(updateType, mob)
  self.model.addBossEventListener(addr self.bossEventListener)

proc isChatInLowerPosition(self: HudScreenController, a0: bool): bool {.impl: "hudscreencontroller_isChatInLowerPosition".} =
  var blocked = false
  if a0:
    blocked = not self.model.isRiding()
  if not self.model.isVRMode():
    return false
  let notVlr = self.model.isNotVLRMode()
  if not blocked and notVlr:
    return not self.model.handControlsHud()
  false

proc registerSlotButton(self: HudScreenController, number: int32) =
  self.onButtonClick("button.slot_" & $number):
    self.handleSlotSelection(number - 1, ContainerID(0))
    UiViewRequest(1)

proc registerEventHandlers(self: HudScreenController) {.impl: "hudscreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  self.onButtonClick("button.hide_gui_hud"):
    self.model.handleHideGuiButtonPress()
    UiViewRequest(1)
  self.onButtonClick("button.hotbar_inventory_right"):
    if self.inputDelayTimer <= 0:
      return UiViewRequest(0)
    self.handleScrollSelection(1)
    UiViewRequest(1)
  self.onButtonClick("button.hotbar_inventory_left"):
    if self.inputDelayTimer <= 0:
      return UiViewRequest(0)
    self.handleScrollSelection(-1)
    UiViewRequest(1)
  for number in 1'i32 .. 9'i32:
    self.registerSlotButton(number)
  self.onButtonClick("button.hotbar_select"):
    self.handleSlotSelection(bag.getInt("#collection_index", -1), ContainerID(0))
    UiViewRequest(1)
  self.onButtonClick("button.fixed_inventory_hotbar_select"):
    self.handleSlotSelection(bag.getInt("#collection_index", -1), ContainerID(0x7b))
    UiViewRequest(1)
  self.onButtonClick("button.hotbar_inventory_button"):
    self.model.navigateToInventoryScreen()
    UiViewRequest(0)
  self.registerButtonEventHandler(int16(self.getNameId("button.hotbar_select")), ButtonState(1), ScreenControllerPreviousButtonStateRequirement(3), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    let index = bag.getInt("#collection_index", -1)
    if not self.model.isInputModeMotionController():
      MenuPointer.setPressed(true)
    self.model.setLastSelectedSlot(index, ContainerID(0))
    UiViewRequest(0))
  self.registerButtonEventHandler(int16(self.getNameId("button.slot_pressed")), ButtonState(1), ScreenControllerPreviousButtonStateRequirement(0), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.model.setLastSelectedSlot(bag.getInt("#collection_index", -1), ContainerID(0))
    UiViewRequest(0))
  self.registerButtonEventHandler(int16(self.getNameId("button.hotbar_select")), ButtonState(0), ScreenControllerPreviousButtonStateRequirement(0), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    MenuPointer.setPressed(false)
    UiViewRequest(0))
  self.onButtonClick("button.slot_0"):
    let selected = self.model.getSelectedSlot()
    let fixed = int32(selected.containerId) == 0x7b
    var slot = if fixed: selected.slot else: 0'i32
    let count = self.model.getFixedInventorySlotCount()
    if slot > -1 and count > 0 and fixed:
      slot = (slot + 1) mod count
    self.handleSlotSelection(slot, ContainerID(0x7b))
    UiViewRequest(1)

proc destruct(self: HudScreenController) {.impl: "hudscreencontroller_destruct".} =
  self.model.removeBossEventListener(addr self.bossEventListener)
  MinecraftScreenController_destruct(self)

proc onBossEvent(self: HudScreenController, updateType: BossEventUpdateType, mob: Mob) {.impl: "hudscreencontroller_onBossEvent".} =
  if cast[uint32](int32(updateType)) < 8:
    self.dirtyFlags = self.dirtyFlags or 1

proc tick(self: HudScreenController): uint32 {.impl: "hudscreencontroller_tick".} =
  let base = MinecraftScreenController_tick(self)
  if self.inputDelayTimer < 1:
    inc self.inputDelayTimer
  self.hudContainerManagerController.broadcastContainerChanges()
  self.handleNewPopupItemText()
  self.handleNewTipText()
  self.getDirtyFlag(UiDirtyFlag(base))

proc updateInputDelayTimer(self: HudScreenController) {.impl: "hudscreencontroller_updateInputDelayTimer".} =
  if self.inputDelayTimer < 1:
    inc self.inputDelayTimer

proc broadcastContainerChanges(self: HudScreenController) {.impl: "hudscreencontroller_broadcastContainerChanges".} =
  self.hudContainerManagerController.broadcastContainerChanges()

proc handleNewPopupItemText(self: HudScreenController) {.impl: "hudscreencontroller_handleNewPopupItemText".} =
  var interact = false
  if not self.model.getNewPopupItemText(self.unk1b0, self.unk1d5, interact):
    return
  let bag = newUIPropertyBag()
  bag.setProp("name", "popup_item_text")
  bag.setProp("exclusive", true)
  if not interact:
    bag.setProp("control_id", if not self.unk1d5: "survival_item_text" else: "creative_item_text")
  else:
    bag.setProp("control_id", if not self.unk1d5: "survival_item_text_above_interact_button" else: "create_item_text_above_interact_button")
  self.controlFactoryCreateCallback("item_text_factory", bag)

proc handleNewTipText(self: HudScreenController) {.impl: "hudscreencontroller_handleNewTipText".} =
  if self.model.getTipText(self.unk1b4):
    let bag = newUIPropertyBag()
    bag.setProp("name", "popup_tip_text")
    bag.setProp("exclusive", true)
    self.controlFactoryCreateCallback("hud_tip_text_factory", bag)

proc getDirtyFlag(self: HudScreenController, flag: UiDirtyFlag): uint32 {.impl: "hudscreencontroller_getDirtyFlag".} =
  var flags = uint32(flag)
  let riding = self.model.isRiding()
  var lower = false
  if self.model.isVRMode():
    let notVlr = self.model.isNotVLRMode()
    if riding and notVlr:
      lower = not self.model.handControlsHud()
  if self.unk1d4 != lower:
    self.unk1d4 = lower
    flags = flags or 1
  var hands = false
  if self.model.isVRMode():
    if self.model.isNotVLRMode():
      hands = not self.model.handControlsHud()
  if self.unk1d6 != hands:
    self.unk1d6 = hands
    flags = flags or 1
  if self.model.isPlayerValid():
    if self.hudContainerManagerController.isValid(self.model.getPickRange()):
      let dirty = self.hudContainerManagerController.getAndResetContainerDirty()
      let previous = self.unk1b8
      if previous == self.model.getFixedInventorySlotCount():
        flags = flags or uint32(dirty)
      else:
        self.unk1b8 = self.model.getFixedInventorySlotCount()
        flags = flags or 1
      if self.unk1d5 != self.model.isCreative():
        self.unk1d5 = self.model.isCreative()
        flags = flags or 1
      flags = flags or self.dirtyFlags
      self.dirtyFlags = 0
  flags

proc canRebind(self: HudScreenController): bool {.impl: "hudscreencontroller_canRebind".} =
  if not self.model.isPlayerValid():
    return false
  self.hudContainerManagerController.isValid(self.model.getPickRange())

proc getFixedInventorySlotCountChanged(self: HudScreenController): bool {.impl: "hudscreencontroller_getFixedInventorySlotCountChanged".} =
  let previous = self.unk1b8
  result = previous != self.model.getFixedInventorySlotCount()
  if result:
    self.unk1b8 = self.model.getFixedInventorySlotCount()

proc present(item: ItemInstance): bool =
  item.valid and item.item != nil and not item.isNull()

proc `bind`(self: HudScreenController, collectionName: string, collectionNameHash: uint32, collectionIndex: int32, bindingName: string, bindingNameHash: uint32, propertyName: string, bag: UIPropertyBag): bool {.impl: "hudscreencontroller_bind".} =
  if bindingNameHash == sh"#item_durability_current_amount":
    let item = addr self.hudContainerManagerController.getItemInstance(collectionName, collectionIndex)
    var value = 0.0'f32
    if item[].present():
      value = float32(int32(cast[int16](item[].getMaxDamage())) - int32(cast[int16](item[].getDamageValue())))
    bag.setProp(propertyName, value)
    return true
  if bindingNameHash == sh"#item_id_aux":
    let item = addr self.hudContainerManagerController.getItemInstance(collectionName, collectionIndex)
    var value = -1'i32
    if item[].present():
      value = item[].getIdAuxEnchanted()
    bag.setProp(propertyName, value)
    return true
  if bindingNameHash == sh"#item_durability_total_amount":
    let item = addr self.hudContainerManagerController.getItemInstance(collectionName, collectionIndex)
    var value = 0.0'f32
    if item[].present():
      value = float32(int32(cast[int16](item[].getMaxDamage())))
    bag.setProp(propertyName, value)
    return true
  if bindingNameHash == sh"#inventory_stack_count":
    let item = addr self.hudContainerManagerController.getItemInstance(collectionName, collectionIndex)
    bag.setProp(propertyName, MinecraftScreenController.getItemStackSizeAsString(item[]))
    return true
  if bindingNameHash == sh"#item_custom_color":
    let item = addr self.hudContainerManagerController.getItemInstance(collectionName, collectionIndex)
    var value = 0xffffffff'u32
    if item[].present():
      value = cast[uint32](item[].getColor().toARGB())
    bag.setProp(propertyName, value)
    return true
  if bindingName == "#collection_index":
    bag.setProp(propertyName, collectionIndex)
    return true
  if bindingNameHash == sh"#item_durability_visible":
    let item = addr self.hudContainerManagerController.getItemInstance(collectionName, collectionIndex)
    var value = false
    if not self.unk1d5 and item[].present():
      value = item[].isDamaged()
    bag.setProp(propertyName, value)
    return true
  var value: bool
  if collectionNameHash == sh"boss_bars":
    if bindingNameHash == sh"#progress_percentage":
      bag.setProp(propertyName, self.model.getBossHealthPercentage(collectionIndex))
      return true
    if bindingNameHash == sh"#bossName":
      bag.setProp(propertyName, I18n.get(self.model.getBossName(collectionIndex)))
      return true
    if bindingNameHash != sh"#bar_visible":
      return true
    value = collectionIndex < self.model.getBossCount()
  elif collectionNameHash == sh"hotbar_items":
    if bindingNameHash == sh"#stack_count_visible":
      bag.setProp(propertyName, not self.unk1d5)
      return true
    if bindingNameHash != sh"#slot_selected":
      return false
    let selected = self.model.getSelectedSlot()
    value = int32(selected.containerId) == 0 and selected.slot == collectionIndex
  elif collectionNameHash == sh"fixed_inventory_items":
    if bindingName != "#slot_selected":
      if bindingNameHash == sh"#stack_count_visible":
        bag.setProp(propertyName, false)
        return true
      return false
    let selected = self.model.getSelectedSlot()
    value = int32(selected.containerId) == 0x7b and selected.slot == collectionIndex
  else:
    return false
  bag.setProp(propertyName, value)
  true

proc hudVisibleCentered(self: HudScreenController): bool =
  if self.model.getOptions().getUIProfile() != 0 and not self.model.isRealityFullVRMode():
    return false
  not self.model.getOptions().getHideGui()

proc `bind`(self: HudScreenController, bindingName: string, bindingNameHash: uint32, propertyName: string, bag: UIPropertyBag): bool {.impl: "hudscreencontroller_bindV2".} =
  var value: bool
  case bindingNameHash
  of sh"#hud_visible_not_centered":
    if self.model.getOptions().getUIProfile() == 0:
      value = false
    elif self.model.isRealityFullVRMode():
      value = false
    else:
      value = not self.model.getOptions().getHideGui()
  of sh"#is_not_riding":
    value = not self.model.isRiding()
  of sh"#hotbar_elipses_right_visible":
    value = self.model.isEnabledTouchOrHolographic() and not self.model.isLeftHanded()
  of 0x242d2dc1'u32:
    bag.set(propertyName, GlmIVec2(x: 1, y: 10))
    return true
  of sh"#level_number":
    bag.setProp(propertyName, $self.model.getPlayerLevel())
    return true
  of 0x4538cf3a'u32:
    value = self.unk1d6
  of sh"#item_text":
    bag.setProp(propertyName, self.unk1b0)
    return true
  of sh"#edu_hotbar_fixed_inventory_visible":
    value = self.model.hasFixedInventory()
  of sh"#hotbar_grid_dimensions":
    bag.set(propertyName, GlmIVec2(x: self.model.getHotbarSlotCount(), y: 1))
    return true
  of sh"#debug_menu_visible":
    value = Options.mOptions[OptionID.debugMenu].getBool() and not self.model.getOptions().getHideGui()
  of sh"#player_position_visible":
    value = self.model.shouldDisplayPlayerPosition()
  of sh"#hud_visible":
    value = not self.model.getOptions().getHideGui()
  of sh"#is_riding":
    value = self.model.isRiding()
  of sh"#hotbar_grid_dimensions_fixed_inventory":
    var count = 0'i32
    if self.model.hasFixedInventory():
      count = self.model.getFixedInventorySlotCount()
    bag.set(propertyName, GlmIVec2(x: count, y: 1))
    return true
  of sh"#vr_riding":
    value = self.unk1d4
  of sh"#boss_hud_padding":
    value = self.model.isVRMode() and self.model.isNotVLRMode()
  of sh"#is_creative_mode":
    value = self.unk1d5
  of sh"#exp_progress":
    bag.setProp(propertyName, 1.0'f32 - self.model.getPlayerExp())
    return true
  of sh"#hud_visible_centered_ridingvr":
    value = self.hudVisibleCentered() and self.unk1d4
  of sh"#vr_non_riding":
    value = self.unk1d6 and not self.unk1d4
  of sh"#level_number_visible":
    value = 0 < self.model.getPlayerLevel()
  of sh"#is_not_creative_mode":
    value = not self.unk1d5
  of sh"#inventory_touch_button":
    value = self.model.isEnabledTouchOrHolographic()
  of sh"#tip_text":
    bag.setProp(propertyName, self.unk1b4)
    return true
  of sh"#player_position_text":
    let pos = initBlockPos(self.model.getPlayerPosition())
    let locale = I18n.getCurrentLanguage()
    let language = if locale == nil: "" else: locale.getFullLanguageCode()
    if pos.x == self.unk1bc.x and pos.y == self.unk1bc.y and pos.z == self.unk1bc.z and
        self.coordinateLanguage == language:
      return true
    self.coordinateLanguage = language
    self.unk1bc = pos
    bag.setProp(propertyName, I18n.get("map.position", @[$pos.x, $pos.y, $pos.z]))
    return true
  of sh"#hud_visible_centered":
    value = self.hudVisibleCentered() and not self.unk1d4
  of sh"#hotbar_elipses_left_visible":
    value = self.model.isEnabledTouchOrHolographic() and self.model.isLeftHanded()
  else:
    return false
  bag.setProp(propertyName, value)
  true

proc isGuiHidden(self: HudScreenController): bool {.impl: "hudscreencontroller_isGuiHidden".} =
  self.model.getOptions().getHideGui()

proc handleGameEventNotification(self: HudScreenController, notification: UiGameEventNotification) {.impl: "hudscreencontroller_handleGameEventNotification".} =
  case int32(notification)
  of 4:
    let message = self.model.getLastChatMessage()
    if message.len != 0:
      self.pushNewChatMessage(message)
  of 8:
    self.dirtyFlags = self.dirtyFlags or 1
  of 9:
    self.handleNewTitleText()
  of 10:
    self.handleNewActionBarMessage()
  else:
    discard
  ScreenController_handleGameEventNotification(self, notification)

proc handleNewGuiChatMessage(self: HudScreenController) {.impl: "hudscreencontroller_handleNewGuiChatMessage".} =
  let message = self.model.getLastChatMessage()
  if message.len != 0:
    self.pushNewChatMessage(message)

proc handleNewTitleText(self: HudScreenController) {.impl: "hudscreencontroller_handleNewTitleText".} =
  let message = addr self.model.getTitleMessage()
  let bag = newUIPropertyBag()
  bag.setProp("name", "hud_title_text")
  bag.setProp("control_id", "hud_title_text")
  bag.setProp("exclusive", true)
  bag.setProp("$title_text", message[].getTitle())
  bag.setProp("$subtitle_text", message[].getSubtitle())
  bag.setProp("$title_fade_in_time", float32(message[].getFadeInTime()) * 0.05'f32)
  bag.setProp("$title_stay_time", float32(message[].getStayTime()) * 0.05'f32)
  bag.setProp("$title_fade_out_time", float32(message[].getFadeOutTime()) * 0.05'f32)
  self.controlFactoryCreateCallback("hud_title_text_factory", bag)
  self.model.clearTitleMessages()

proc handleNewActionBarMessage(self: HudScreenController) {.impl: "hudscreencontroller_handleNewActionBarMessage".} =
  let message = addr self.model.getTitleMessage()
  let bag = newUIPropertyBag()
  bag.setProp("name", "hud_actionbar_text")
  bag.setProp("control_id", "hud_actionbar_text")
  bag.setProp("exclusive", true)
  bag.setProp("$actionbar_text", message[].getActionBarMessage())
  self.controlFactoryCreateCallback("hud_actionbar_text_factory", bag)

proc refreshHotbar(self: HudScreenController) {.impl: "hudscreencontroller_refreshHotbar".} =
  self.hudContainerManagerController.refreshHotbar()

proc onOpen(self: HudScreenController) {.impl: "hudscreencontroller_onOpen".} =
  ScreenController_onOpen(self)
  self.hudContainerManagerController.refreshHotbar()
  self.pushExistingChatMessages()

proc pushExistingChatMessages(self: HudScreenController) {.impl: "hudscreencontroller_pushExistingChatMessages".} =
  if not self.unk1d7:
    self.unk1d7 = true
    for message in self.model.getPreexistingChatMessages():
      self.pushNewChatMessage(message.getString())

proc handleSlotSelection(self: HudScreenController, slot: int32, containerId: ContainerID) {.impl: "hudscreencontroller_handleSlotSelection".} =
  if self.model.isEnabledTouchOrHolographic():
    let hotbar = self.model.getHotbarSlotCount()
    if int32(containerId) != 123 and hotbar == slot:
      return
  var count = self.model.getHotbarSlotCount()
  if slot < 0 or count <= slot:
    count = self.model.getHotbarSlotCount()
    let fixedCount = self.model.getFixedInventorySlotCount()
    if slot mod count < 0:
      return
    if fixedCount <= slot mod count:
      return
  self.inputDelayTimer = 0
  self.model.selectSlot(slot, containerId)

proc checkValidSlot(self: HudScreenController, slot: int32): bool {.impl: "hudscreencontroller_checkValidSlot".} =
  var count = self.model.getHotbarSlotCount()
  if slot < 0 or count <= slot:
    count = self.model.getHotbarSlotCount()
    let fixedCount = self.model.getFixedInventorySlotCount()
    return -1 < slot mod count and slot mod count < fixedCount
  true

proc selectSlot(self: HudScreenController, slot: int32, containerId: ContainerID) {.impl: "hudscreencontroller_selectSlot".} =
  self.inputDelayTimer = 0
  self.model.selectSlot(slot, containerId)

proc isStillValid(self: HudScreenController): bool {.impl: "hudscreencontroller_isStillValid".} =
  self.model.hasLocalPlayer()

proc getCurrentSlotCount(self: HudScreenController): int32 {.impl: "hudscreencontroller_getCurrentSlotCount".} =
  if int32(self.model.getSelectedSlot().containerId) == 123:
    self.model.getFixedInventorySlotCount()
  else:
    self.model.getHotbarSlotCount()

proc handleScrollSelection(self: HudScreenController, direction: int32) {.impl: "hudscreencontroller_handleScrollSelection".} =
  var selected = self.model.getSelectedSlot()
  let count = if int32(selected.containerId) == 123: self.model.getFixedInventorySlotCount() else: self.model.getHotbarSlotCount()
  selected = self.model.getSelectedSlot()
  var slot = 0'i32
  var containerId = selected.containerId
  if direction < 0:
    var base = selected.slot
    if base < 1:
      base = count
    slot = base - 1
    if (count == 1 or selected.slot < slot) and self.model.hasFixedInventory():
      containerId = ContainerID(if int32(selected.containerId) == 123: 0'i32 else: 123'i32)
      slot = (if int32(selected.containerId) == 123: self.model.getHotbarSlotCount() else: self.model.getFixedInventorySlotCount()) - 1
  else:
    slot = (selected.slot + 1) mod count
    if (count == 1 or slot < selected.slot) and self.model.hasFixedInventory():
      slot = 0
      containerId = ContainerID(if int32(selected.containerId) != 123: 123'i32 else: 0'i32)
  self.handleSlotSelection(slot, containerId)

proc cubeSmoothStep(T: typedesc[HudScreenController], a0: float32, a1: float32, a2: float32): float32 {.impl: "hudscreencontroller_cubeSmoothStep".} =
  (-2.0'f32 * a1 + 3.0'f32) * a1 * a1

proc canReceiveInput(self: HudScreenController): bool {.impl: "hudscreencontroller_canReceiveInput".} =
  self.inputDelayTimer > 0

proc pushNewChatMessage(self: HudScreenController, message: string) {.impl: "hudscreencontroller_pushNewChatMessage".} =
  let bag = newUIPropertyBag()
  bag.setProp("name", "chat_grid_item")
  bag.setProp("#text", message)
  self.controlFactoryCreateCallback("chat_item_factory", bag)

proc resetHeldButton(self: HudScreenController) {.impl: "hudscreencontroller_resetHeldButton".} =
  MenuPointer.setPressed(false)

proc setHeldButton(self: HudScreenController, slot: int32) {.impl: "hudscreencontroller_setHeldButton".} =
  MenuPointer.setPressed(true)
  self.model.setLastSelectedSlot(slot, ContainerID(0))

proc getCollectionIndex(self: HudScreenController, bag: UIPropertyBag): int32 {.impl: "hudscreencontroller_getCollectionIndex".} =
  result = -1
  if not bag.bag.json.isNull():
    if bag.bag.json.isObject():
      let member = unsafeAddr bag.bag.json.cget("#collection_index")
      if member[].isInt() or member[].isUInt():
        result = member[].asInt()
