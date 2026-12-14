import api
import ui/container/uicontainertypes

proc construct(self: AnvilContainerManagerController, model: AnvilContainerManagerModel) {.impl: "anvilcontainermanagercontroller_construct".} =
  construct(ContainerManagerController(self), model)
  self.anvilContainerManagerModel = weak(model)
  self.cost = 0
  self.unk4c = 0
  self.setupCallbacks()

proc setupCallbacks(self: AnvilContainerManagerController) {.impl: "anvilcontainermanagercontroller_setupCallbacks".} =
  let self {.cursor.} = self
  self.containers.getOrDefault(ContainerModel.ContainerEnumNameMap[cenAnvilInput]).getContainerModel().registerOnContainerChangedCallback(
    proc (slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.closure, raises: [].} =
      let model = self.anvilContainerManagerModel.lock()
      self.resultName = model.getSlot(AnvilContainerManagerModel.INPUT_SLOT).getName()
      self.createResult())
  self.containers.getOrDefault(ContainerModel.ContainerEnumNameMap[cenAnvilMaterial]).getContainerModel().registerOnContainerChangedCallback(
    proc (slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.closure, raises: [].} =
      self.createResult())
  self.containers.getOrDefault(ContainerModel.ContainerEnumNameMap[cenAnvilResult]).getContainerModel().registerPlayerNotificationCallback(
    proc (slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.closure, raises: [].} =
      self.onAnvilResultChanged(slot, oldItem, newItem))

proc destruct(self: AnvilContainerManagerController) {.impl: "anvilcontainermanagercontroller_destruct".} =
  self.anvilContainerManagerModel.reset()
  ContainerManagerController_destruct(self)

proc isAnvilValid(self: AnvilContainerManagerController, distance: float32): bool {.impl: "anvilcontainermanagercontroller_isAnvilValid".} =
  if self.anvilContainerManagerModel.lock() == nil:
    return false
  self.anvilContainerManagerModel.lock().isAnvilValid(distance)

proc setResultName(self: AnvilContainerManagerController, name: string) {.impl: "anvilcontainermanagercontroller_setResultName".} =
  self.resultName = name
  self.createResult()

proc createResult(self: AnvilContainerManagerController) {.impl: "anvilcontainermanagercontroller_createResult".} =
  let model = self.anvilContainerManagerModel.lock()
  let items = model.getItems()
  var input = initItemInstance(items[0])
  var material = initItemInstance(items[1])
  var output = initItemInstance(items[2])
  self.unk4c = 0
  if not present(input):
    self.cost = 0
    output.setNull()
    self.resultName = ""

  discard output.assign(input)
  let isBook = material.isEnchantingBook()
  self.resultCrafted = input.item == Item.mFilledMap
  self.cost = 1
  var baseCost = input.getBaseRepairCost()
  if not material.isNull():
    baseCost = material.getBaseRepairCost() + baseCost
  self.unk4c = 0
  var crafted = false
  var extra = 0'i32
  if self.resultCrafted:
    let container = newCraftingContainer(3, 3)
    container.setItem(4, input)
    if not material.isNull():
      if material.item == Item.mPaper:
        var i = 0'i32
        while i < int32(material.count):
          var paper = initItemInstance(Item.mPaper, 1)
          discard container.addItemToFirstEmptySlot(paper)
          inc i
      else:
        discard container.addItemToFirstEmptySlot(material)
    for recipe in Recipes.getInstance().getRecipes()[]:
      if recipe.isMultiRecipe() and (recipe.getId() == MapExtendingRecipe.ID or
          recipe.getId() == MapCloningRecipe.ID or recipe.getId() == MapUpgradingRecipe.ID):
        if recipe.matches(container, model.getPlayer().getLevel()):
          let assembled = recipe.assemble(container)
          discard output.assign(assembled[][0])
          self.recipe = recipe
          let player = model.getPlayer()
          output.onCraftedBy(player.getRegion().getLevel2(), player)
          if recipe.getId() == MapExtendingRecipe.ID:
            self.unk4c = 8

            let packet = CraftingEventPacket(unk4: 2, unk8: 1)
            packet.output.add assembled[][0].clone()
            model.sendCraftedPacket(packet)
            model.fireItemCraftedEvent(output)
          elif recipe.getId() == MapCloningRecipe.ID or recipe.getId() == MapUpgradingRecipe.ID:
            self.unk4c = 1
          crafted = true
          baseCost = 0
          break
        if material.isNull() and recipe.getId() == MapCloningRecipe.ID:
          self.recipe = recipe
    container.destruct()
  elif present(material):
    if present(output) and output.isDamageableItem() and output.item.isValidRepairItem(input, material):
      var step = min(output.getDamageValue(), output.getMaxDamage() div 4)
      if step < 1:
        output.setNull()
        self.cost = 0
        model.setSlot(AnvilContainerManagerModel.RESULT_SLOT, output)
        return
      var used = 0'i32
      while used < int32(material.count):
        output.setAuxValue(cast[int16](uint16((output.getDamageValue() - step) and 0xffff)))
        let damage = output.getDamageValue()
        let quarter = output.getMaxDamage() div 4
        inc used
        step = min(damage, quarter)
        if step <= 0:
          break
      self.unk4c = used
      extra = used
    else:
      if not isBook and (output.item != material.item or not output.isDamageableItem()):
        output.setNull()
        self.cost = 0
        model.setSlot(AnvilContainerManagerModel.RESULT_SLOT, output)
        return
      var bonus = 0'i32
      if output.isDamageableItem() and not isBook:
        let inputMax = input.getMaxDamage()
        let inputDamage = input.getDamageValue()
        let materialMax = material.getMaxDamage()
        let materialDamage = material.getDamageValue()
        let outputMax = output.getMaxDamage()
        var damage = inputDamage - inputMax - materialMax + materialDamage + (outputMax * 12) div -100 + output.getMaxDamage()
        if damage < 0:
          damage = 0
        if damage < output.getAuxValue():
          bonus = 2
          output.setAuxValue(cast[int16](uint16(damage and 0xffff)))
      self.unk4c = int32(material.count)
      extra = EnchantUtils.combineEnchantedItems(input, material, output, isBook) + bonus
  var renamed = 0'i32
  if self.resultName.len == 0:
    renamed = int32(input.hasCustomHoverName())
    output.resetHoverName()
    extra += renamed
  elif not input.isNull():
    if self.resultName != input.getName():
      discard output.setCustomName(self.resultName)
      inc extra
      renamed = 1
  self.cost = baseCost + extra
  if not crafted and extra <= 0:
    output.setNull()
  if renamed != 0 and renamed == extra and self.cost >= 0x28:
    self.cost = 0x27
  if self.isTooExpensive():
    output.setNull()
  if not output.isNull():
    var repairCost = output.getBaseRepairCost()
    if not material.isNull() and repairCost < material.getBaseRepairCost():
      repairCost = material.getBaseRepairCost()
    output.setRepairCost(repairCost * 2 + 1)
  model.setSlot(AnvilContainerManagerModel.RESULT_SLOT, output)

proc getResultName(self: AnvilContainerManagerController): string {.impl: "anvilcontainermanagercontroller_getResultName".} =
  self.resultName

proc getHasInputItem(self: AnvilContainerManagerController): bool {.impl: "anvilcontainermanagercontroller_getHasInputItem".} =
  let item = self.anvilContainerManagerModel.lock().getSlot(AnvilContainerManagerModel.INPUT_SLOT)
  item.valid and item.item != nil and not item.isNull()

proc getCostText(self: AnvilContainerManagerController): string {.impl: "anvilcontainermanagercontroller_getCostText".} =
  if self.cost < 1:
    return ""
  if not self.isTooExpensive():
    I18n.get("container.repair.cost", @[$self.cost])
  else:
    I18n.get("container.repair.expensive")

proc isTooExpensive(self: AnvilContainerManagerController): bool {.impl: "anvilcontainermanagercontroller_isTooExpensive".} =
  if 0x27 < self.cost:
    return not self.anvilContainerManagerModel.lock().isCreativeMode()
  false

proc shouldDrawGreen(self: AnvilContainerManagerController): bool {.impl: "anvilcontainermanagercontroller_shouldDrawGreen".} =
  if not self.mayPickup():
    return false
  not self.isTooExpensive()

proc mayPickup(self: AnvilContainerManagerController): bool {.impl: "anvilcontainermanagercontroller_mayPickup".} =
  let item = self.anvilContainerManagerModel.lock().getSlot(AnvilContainerManagerModel.RESULT_SLOT)
  if not self.playerHasEnoughXP():
    return false
  if item.valid and item.item != nil and not item.isNull():
    if item.item == Item.mFilledMap:
      return true
    return 0 < self.cost
  false

proc shouldDrawRed(self: AnvilContainerManagerController): bool {.impl: "anvilcontainermanagercontroller_shouldDrawRed".} =
  if self.isTooExpensive():
    return true
  if self.mayPickup():
    return false
  let item = self.anvilContainerManagerModel.lock().getSlot(AnvilContainerManagerModel.RESULT_SLOT)
  item.valid and item.item != nil and not item.isNull()

proc shouldCrossOutIconBeVisible(self: AnvilContainerManagerController): bool {.impl: "anvilcontainermanagercontroller_shouldCrossOutIconBeVisible".} =
  let items = self.anvilContainerManagerModel.lock().getItems()
  if items.len != 3:
    return false
  if not items[2].isNull():
    return false
  if items[0].isNull():
    return not items[1].isNull()
  true

proc handleTakeAll(self: AnvilContainerManagerController, stack: var ContainerItemStack, name: string, slot: int32) {.impl: "anvilcontainermanagercontroller_handleTakeAll".} =
  if name == ContainerModel.ContainerEnumNameMap[cenAnvilResult]:
    if not self.mayPickup():
      return
    self.onItemGrabbed()
  ContainerManagerController_handleTakeAll(self, stack, name, slot)

proc onItemGrabbed(self: AnvilContainerManagerController) {.impl: "anvilcontainermanagercontroller_onItemGrabbed".} =
  let model = self.anvilContainerManagerModel.lock()
  let item = model.getSlot(AnvilContainerManagerModel.RESULT_SLOT)
  if self.resultCrafted:
    let packet = CraftingEventPacket(unk4: 2, unk8: 1)
    packet.containerId = 0xff
    packet.containerType = 1
    packet.recipeId = self.recipe.getId()
    packet.output.add initItemInstance(item)
    model.sendCraftedPacket(packet)
    model.fireItemCraftedEvent(item)
    self.resultCrafted = false
  model.fireItemAcquiredEvent(item, int32(item.count))

proc handleTakeAmount(self: AnvilContainerManagerController, stack: var ContainerItemStack, takeType: ItemTakeType, name: string, slot: int32) {.impl: "anvilcontainermanagercontroller_handleTakeAmount".} =
  if name == ContainerModel.ContainerEnumNameMap[cenAnvilResult]:
    if self.mayPickup():
      self.onItemGrabbed()
      ContainerManagerController_handleTakeAll(self, stack, name, slot)
  else:
    ContainerManagerController_handleTakeAmount(self, stack, takeType, name, slot)

proc handleTakeAmount(self: AnvilContainerManagerController, stack: var ContainerItemStack, amount: int32, name: string, slot: int32) {.impl: "anvilcontainermanagercontroller_handleTakeAmountV2".} =
  if name == ContainerModel.ContainerEnumNameMap[cenAnvilResult]:
    if self.mayPickup():
      self.onItemGrabbed()
      ContainerManagerController_handleTakeAll(self, stack, name, slot)
  else:
    ContainerManagerController_handleTakeAmount(self, stack, amount, name, slot)

proc handleTakeHalf(self: AnvilContainerManagerController, stack: var ContainerItemStack, name: string, slot: int32) {.impl: "anvilcontainermanagercontroller_handleTakeHalf".} =
  if name == ContainerModel.ContainerEnumNameMap[cenAnvilResult]:
    if self.mayPickup():
      self.onItemGrabbed()
      ContainerManagerController_handleTakeAll(self, stack, name, slot)
  else:
    ContainerManagerController_handleTakeHalf(self, stack, name, slot)

proc handleAutoPlace(self: AnvilContainerManagerController, amount: int32, name: string, slot: int32, items: seq[AutoPlaceItem], results: var seq[AutoPlaceResult]) {.impl: "anvilcontainermanagercontroller_handleAutoPlace".} =
  if name != ContainerModel.ContainerEnumNameMap[cenAnvilResult] or self.mayPickup():
    ContainerManagerController_handleAutoPlace(self, amount, name, slot, items, results)

proc handlePlaceAll(self: AnvilContainerManagerController, stack: var ContainerItemStack, name: string, slot: int32) {.impl: "anvilcontainermanagercontroller_handlePlaceAll".} =
  if name == ContainerModel.ContainerEnumNameMap[cenAnvilResult]:
    discard self.containers.getOrDefault(name).addToStack(slot, stack, takeType0)
  else:
    ContainerManagerController_handlePlaceAll(self, stack, name, slot)

proc handlePlaceOne(self: AnvilContainerManagerController, stack: var ContainerItemStack, name: string, slot: int32) {.impl: "anvilcontainermanagercontroller_handlePlaceOne".} =
  if name == ContainerModel.ContainerEnumNameMap[cenAnvilResult]:
    discard self.containers.getOrDefault(name).addToStack(slot, stack, takeType0)
  else:
    ContainerManagerController_handlePlaceOne(self, stack, name, slot)

proc playerHasEnoughXP(self: AnvilContainerManagerController): bool {.impl: "anvilcontainermanagercontroller_playerHasEnoughXP".} =
  let model = self.anvilContainerManagerModel.lock()
  let xp = model.getPlayerXP()
  if model.isCreativeMode():
    return true
  self.cost <= xp

proc onAnvilResultChanged(self: AnvilContainerManagerController, slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.impl: "anvilcontainermanagercontroller_onAnvilResultChanged".} =
  let model = self.anvilContainerManagerModel.lock()
  let item = model.getSlot(AnvilContainerManagerModel.RESULT_SLOT)
  if not (item.valid and item.item != nil and not item.isNull()):
    if not model.isCreativeMode():
      model.debitPlayerXP(self.cost)
    self.consumeMaterials()
    model.applyDamageToAnvilBlock()
    discard self.containers.getOrDefault(ContainerModel.ContainerEnumNameMap[cenAnvilInput]).removeItem(0, takeType0)
    self.resultName = ""

proc consumeMaterials(self: AnvilContainerManagerController) {.impl: "anvilcontainermanagercontroller_consumeMaterials".} =
  let model = self.anvilContainerManagerModel.lock()
  let items = model.getItems()
  var material = initItemInstance(items[AnvilContainerManagerModel.MATERIAL_SLOT])
  if not material.isNull():
    if not material.isEnchantingBook() and self.unk4c < int32(material.count):
      material.remove(self.unk4c)
      model.setSlot(AnvilContainerManagerModel.MATERIAL_SLOT, material)
    else:
      discard self.containers.getOrDefault(ContainerModel.ContainerEnumNameMap[cenAnvilMaterial]).removeItem(0, takeType0)

proc clearSlot(self: AnvilContainerManagerController, name: string) {.impl: "anvilcontainermanagercontroller_clearSlot".} =
  discard self.containers.getOrDefault(name).removeItem(0, takeType0)
