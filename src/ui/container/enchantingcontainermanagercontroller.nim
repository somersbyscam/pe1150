import api
import ui/container/uicontainertypes

proc construct(self: EnchantingContainerManagerController, model: EnchantingContainerManagerModel) {.impl: "enchantingcontainermanagercontroller_construct".} =
  construct(ContainerManagerController(self), model)
  self.enchantingContainerManagerModel = weak(model)
  self.setupCallbacks()

proc setupCallbacks(self: EnchantingContainerManagerController) {.impl: "enchantingcontainermanagercontroller_setupCallbacks".} =
  let self {.cursor.} = self
  let input = self.containers.getOrDefault(ContainerModel.ContainerEnumNameMap[cenEnchantingInput]).getContainerModel()
  if input != nil:
    input.registerOnContainerChangedCallback(
      proc (slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.closure, raises: [].} =
        let model = self.enchantingContainerManagerModel.lock()
        if model != nil:
          let item = model.getSlot(0)
          model.setShouldBookBeOpen(present(item) and not item.isEnchanted() and item.getEnchantValue() > 0)
          model.recalculateOptions())

proc destruct(self: EnchantingContainerManagerController) {.impl: "enchantingcontainermanagercontroller_destruct".} =
  self.enchantingContainerManagerModel.reset()
  ContainerManagerController_destruct(self)

proc isTableValid(self: EnchantingContainerManagerController, distance: float32): bool {.impl: "enchantingcontainermanagercontroller_isTableValid".} =
  if self.enchantingContainerManagerModel.lock() == nil:
    return false
  self.enchantingContainerManagerModel.lock().isTableValid(distance)

proc shouldBookBeOpen(self: EnchantingContainerManagerController): bool {.impl: "enchantingcontainermanagercontroller_shouldBookBeOpen".} =
  if self.enchantingContainerManagerModel.lock() == nil:
    return false
  self.enchantingContainerManagerModel.lock().getShouldBookBeOpen()

proc getCostForOption(self: EnchantingContainerManagerController, option: int32): int32 {.impl: "enchantingcontainermanagercontroller_getCostForOption".} =
  if self.enchantingContainerManagerModel.lock() == nil:
    return 0
  let costs = self.enchantingContainerManagerModel.lock().getEnchantmentCosts()
  if option >= 0 and option < int32(costs.len):
    return costs[option]
  0

proc getRunesForOption(self: EnchantingContainerManagerController, option: int32): string {.impl: "enchantingcontainermanagercontroller_getRunesForOption".} =
  if self.enchantingContainerManagerModel.lock() == nil:
    return ""
  let names = self.enchantingContainerManagerModel.lock().getEnchantNames()
  if option >= 0 and option < int32(names.len):
    return names[option]
  ""

proc getStatusForOption(self: EnchantingContainerManagerController, option: int32): int32 {.impl: "enchantingcontainermanagercontroller_getStatusForOption".} =
  let model = self.enchantingContainerManagerModel.lock()
  if model == nil:
    return 3
  let enchants = model.getEnchants()
  if option < 0:
    return 3
  var limit = EnchantingContainerManagerModel.NUM_OPTIONS
  if int32(enchants.len) <= limit:
    limit = int32(enchants.len)
  if option >= limit:
    return 3
  if model.isCreativeMode():
    return 0
  let entry = enchants[option]
  if entry.enchants.count() == 0:
    return 3
  if entry.cost < 0:
    return 3
  if int32(model.getLapisCount()) <= option:
    return 1
  if entry.cost > model.getPlayerXP():
    return 2
  0

proc enchantResult(self: EnchantingContainerManagerController, option: int32) {.impl: "enchantingcontainermanagercontroller_enchantResult".} =
  if option < 0 or option > EnchantingContainerManagerModel.NUM_OPTIONS:
    return
  let model = self.enchantingContainerManagerModel.lock()
  if model == nil:
    return
  let enchants = model.getEnchants()
  if option >= int32(enchants.len):
    return
  var item = initItemInstance(model.getSlot(0))
  discard EnchantUtils.applyEnchant(item, enchants[option].enchants)
  model.setSlot(0, item)
  model.getNewEnchantmentSeed()
  model.setShouldBookBeOpen(false)
  model.recalculateOptions()
  if not model.isCreativeMode():
    model.debitPlayerXP(option + 1)
    var lapis = initItemInstance(model.getSlot(1))
    lapis.remove(option + 1)
    model.setSlot(1, lapis)

proc getEnchantHint(self: EnchantingContainerManagerController, option: int32): string {.impl: "enchantingcontainermanagercontroller_getEnchantHint".} =
  if self.enchantingContainerManagerModel.lock() == nil:
    return ""
  let enchants = self.enchantingContainerManagerModel.lock().getEnchants()

  if option < int32(enchants.len):
    if enchants[option].enchants.count() > 0 and enchants[option].cost >= 0:
      result = self.getEnchantHintInternal(option)

proc getEnchantHintInternal(self: EnchantingContainerManagerController, option: int32): string {.impl: "enchantingcontainermanagercontroller_getEnchantHintInternal".} =
  result = ColorFormat.WHITE
  if self.enchantingContainerManagerModel.lock() == nil:
    return
  let enchants = self.enchantingContainerManagerModel.lock().getEnchants()
  result.add ColorFormat.ITALIC
  let names = enchants[option].enchants.getEnchantNames()
  result.add Util.format(I18n.get("container.enchant.clue"), [fmtArg(names[0])])
  result.add ColorFormat.RESET

proc getHoverText(self: EnchantingContainerManagerController, option: int32): string {.impl: "enchantingcontainermanagercontroller_getHoverText".} =
  let model = self.enchantingContainerManagerModel.lock()
  if model == nil:
    return ""
  let enchants = model.getEnchants()

  if option >= int32(enchants.len):
    return ""
  let entry = enchants[option]
  if entry.enchants.count() <= 0 or entry.cost < 0:
    return ""
  var text = self.getEnchantHintInternal(option)
  if not model.isCreativeMode():
    text.add "\n\n"
    if self.getStatusForOption(option) == 2:
      text.add ColorFormat.RED
      text.add Util.format(I18n.get("container.enchant.levelrequirement"), [fmtArg(entry.cost)])
    else:
      let color = if int32(model.getLapisCount()) > option: ColorFormat.GRAY else: ColorFormat.RED
      text.add color
      let amount = [fmtArg(option + 1)]
      if option == 0:
        text.add Util.format(I18n.get("container.enchant.lapis.one"), amount)
        text.add Util.NEW_LINE & color
        text.add Util.format(I18n.get("container.enchant.level.one"), amount)
      else:
        text.add Util.format(I18n.get("container.enchant.lapis.many"), amount)
        text.add Util.NEW_LINE & color
        text.add Util.format(I18n.get("container.enchant.level.many"), amount)
  text.add ColorFormat.RESET
  text

proc handlePlaceAll(self: EnchantingContainerManagerController, stack: var ContainerItemStack, name: string, slot: int32) {.impl: "enchantingcontainermanagercontroller_handlePlaceAll".} =
  if name == ContainerModel.ContainerEnumNameMap[cenEnchantingInput]:
    ContainerManagerController_handlePlaceOne(self, stack, name, slot)
  else:
    ContainerManagerController_handlePlaceAll(self, stack, name, slot)

proc getInputItemId(self: EnchantingContainerManagerController): int32 {.impl: "enchantingcontainermanagercontroller_getInputItemId".} =
  let model = self.containers.getOrDefault(ContainerModel.ContainerEnumNameMap[cenEnchantingInput]).getContainerModel()
  if model != nil:
    let item = model.getItem(0)
    if present(item):
      return item.getIdAuxEnchanted()
  0

proc getOutputItemId(self: EnchantingContainerManagerController): int32 {.impl: "enchantingcontainermanagercontroller_getOutputItemId".} =
  self.getInputItemId() or 0x8000

proc getPlayerLevels(self: EnchantingContainerManagerController): int32 {.impl: "enchantingcontainermanagercontroller_getPlayerLevels".} =
  if self.enchantingContainerManagerModel.lock() == nil:
    return 0
  self.enchantingContainerManagerModel.lock().getPlayerXP()
