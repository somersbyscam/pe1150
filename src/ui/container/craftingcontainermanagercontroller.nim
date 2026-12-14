import gamemath
import api
import ui/container/uicontainertypes

proc construct(self: CraftingContainerManagerController, model: CraftingContainerManagerModel) {.impl: "craftingcontainermanagercontroller_construct".} =
  construct(ContainerManagerController(self), model)
  self.craftingContainerManagerModel = weak(model)
  self.unk48 = false
  self.resultItem = initItemInstance()
  self.unk48 = self.craftingContainerManagerModel.lock().getIsWorkBench()
  self.filterRecipes()
  self.setupCallbacks()

proc filterRecipes(self: CraftingContainerManagerController) {.impl: "craftingcontainermanagercontroller_filterRecipes".} =
  let recipes = Recipes.getInstance().getRecipes()
  self.filteredRecipes.setLen(0)
  var i = 0
  while i < recipes[].len:
    let recipe = recipes[][i]
    if recipe != nil:
      if recipe.isMultiRecipe():
        self.filteredRecipes.add unowned(recipe)
      elif recipe.getCraftingSize() <= int32(self.unk48):
        self.filteredRecipes.add unowned(recipe)
    inc i

proc setupCallbacks(self: CraftingContainerManagerController) {.impl: "craftingcontainermanagercontroller_setupCallbacks".} =
  let self {.cursor.} = self
  let input = self.containers.getOrDefault(ContainerModel.ContainerEnumNameMap[cenCraftingInput]).getContainerModel()
  input.registerOnContainerChangedCallback(
    proc (slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.closure, raises: [].} =
      let output = self.getContainerModel(ContainerModel.ContainerEnumNameMap[cenCraftingOutput])
      let previous = initItemInstance(self.resultItem)
      self.updateCraftingResultItem()
      output.networkUpdateItem(0, previous, self.resultItem))

proc destruct(self: CraftingContainerManagerController) {.impl: "craftingcontainermanagercontroller_destruct".} =
  self.unk88.setLen(0)
  self.filteredRecipes.setLen(0)
  self.craftingContainerManagerModel.reset()
  ContainerManagerController_destruct(self)

proc handleTakeAmount(self: CraftingContainerManagerController, stack: var ContainerItemStack, amount: int32, name: string, slot: int32) {.impl: "craftingcontainermanagercontroller_handleTakeAmount".} =
  if name == ContainerModel.ContainerEnumNameMap[cenCraftingOutput]:
    self.craftItem(stack)
  elif self.isCreativeContainer(name):
    let taken = self.handleCreativeItem(stack, name, slot, takeType0)
    discard stack.item.assign(taken.item)
  else:
    ContainerManagerController_handleTakeAmount(self, stack, amount, name, slot)

proc craftItem(self: CraftingContainerManagerController, stack: var ContainerItemStack) {.impl: "craftingcontainermanagercontroller_craftItem".} =
  let model = self.craftingContainerManagerModel.lock()
  self.updateCraftingResultItem()
  let input = self.containers.getOrDefault(ContainerModel.ContainerEnumNameMap[cenCraftingInput])
  if not self.resultItem.isNull():
    let crafted = initItemInstance(self.resultItem)
    var fits = false
    if stack.isEmpty():
      let fresh = initContainerItemStack(self.resultItem)
      discard stack.item.assign(fresh.item)
      fits = true
    elif self.resultItem.isStackable(stack.item):
      let maxStack = stack.item.getMaxStackSize()
      if int32(self.resultItem.count) <= int32(maxStack) - int32(stack.item.count):
        stack.item.add(int32(self.resultItem.count))
        fits = true
    if fits:
      let assembled = self.unk88
      var results: seq[AutoPlaceResult]
      let size = input.getContainerSize()
      for i in 0'i32 ..< size:
        discard input.removeItem(i, takeType2)

      for i in 1 ..< assembled.len:
        var leftover = initContainerItemStack(assembled[i])
        discard input.autoPlaceItems(leftover, results, false)
      let player = model.getPlayer()
      stack.item.onCraftedBy(player.getRegion().getLevel2(), player)
      let packet = CraftingEventPacket(unk4: 2, unk8: 1)
      packet.containerId = 0
      packet.containerType = int32(self.unk48)
      packet.recipeId = self.currentRecipe.getId()
      packet.output.add initItemInstance(crafted)
      model.sendCraftedPacket(packet)
      model.fireItemCraftedEvent(crafted)
      model.fireItemAcquiredEvent(crafted, int32(crafted.count))
  self.updateCraftingResultItem()

proc isCreativeContainer(self: CraftingContainerManagerController, name: string): bool {.impl: "craftingcontainermanagercontroller_isCreativeContainer".} =
  name == ContainerModel.ContainerEnumNameMap[cenCreativeBuildingBlocks] or
    name == ContainerModel.ContainerEnumNameMap[cenCreativeDecorations] or
    name == ContainerModel.ContainerEnumNameMap[cenCreativeTools] or
    name == ContainerModel.ContainerEnumNameMap[cenCreativeMiscellaneous] or
    name == ContainerModel.ContainerEnumNameMap[cenCreativeSearch]

proc handleCreativeItem(self: CraftingContainerManagerController, stack: var ContainerItemStack, name: string, slot: int32, takeType: ItemTakeType): ContainerItemStack {.impl: "craftingcontainermanagercontroller_handleCreativeItem".} =
  let item = self.containers.getOrDefault(name).getItem(slot)
  if not stack.isEmpty():
    return initContainerItemStack()
  var copy = item
  case takeType
  of takeType2:
    copy.count = if copy.getMaxStackSize() != 0: 1'u8 else: 0'u8
  of takeType1:
    let half = copy.getMaxStackSize() shr 1
    copy.count = min(copy.getMaxStackSize(), half)
  of takeType0:
    copy.count = copy.getMaxStackSize()
  initContainerItemStack(copy)

proc handleTakeAmount(self: CraftingContainerManagerController, stack: var ContainerItemStack, takeType: ItemTakeType, name: string, slot: int32) {.impl: "craftingcontainermanagercontroller_handleTakeAmountV2".} =
  if name == ContainerModel.ContainerEnumNameMap[cenCraftingOutput]:
    self.craftItem(stack)
  elif self.isCreativeContainer(name):
    let taken = self.handleCreativeItem(stack, name, slot, takeType0)
    discard stack.item.assign(taken.item)
  else:
    ContainerManagerController_handleTakeAmount(self, stack, takeType, name, slot)

proc handleTakeAll(self: CraftingContainerManagerController, stack: var ContainerItemStack, name: string, slot: int32) {.impl: "craftingcontainermanagercontroller_handleTakeAll".} =
  if name == ContainerModel.ContainerEnumNameMap[cenCraftingOutput]:
    self.craftItem(stack)
  elif self.isCreativeContainer(name):
    let taken = self.handleCreativeItem(stack, name, slot, takeType0)
    discard stack.item.assign(taken.item)
  else:
    ContainerManagerController_handleTakeAll(self, stack, name, slot)

proc handlePlaceAll(self: CraftingContainerManagerController, stack: var ContainerItemStack, name: string, slot: int32) {.impl: "craftingcontainermanagercontroller_handlePlaceAll".} =
  if name == ContainerModel.ContainerEnumNameMap[cenCraftingOutput]:
    self.craftItem(stack)
  elif name == ContainerModel.ContainerEnumNameMap[cenArmor]:
    ContainerManagerController_handlePlaceOne(self, stack, name, slot)
  elif self.isCreativeContainer(name):
    let taken = self.handleCreativeItem(stack, name, slot, takeType0)
    discard stack.item.assign(taken.item)
  else:
    ContainerManagerController_handlePlaceAll(self, stack, name, slot)

proc handleTakeHalf(self: CraftingContainerManagerController, stack: var ContainerItemStack, name: string, slot: int32) {.impl: "craftingcontainermanagercontroller_handleTakeHalf".} =
  if name == ContainerModel.ContainerEnumNameMap[cenCraftingOutput]:
    self.craftItem(stack)
  elif self.isCreativeContainer(name):
    let taken = self.handleCreativeItem(stack, name, slot, takeType1)
    discard stack.item.assign(taken.item)
  else:
    ContainerManagerController_handleTakeHalf(self, stack, name, slot)

proc handlePlaceOne(self: CraftingContainerManagerController, stack: var ContainerItemStack, name: string, slot: int32) {.impl: "craftingcontainermanagercontroller_handlePlaceOne".} =
  if name == ContainerModel.ContainerEnumNameMap[cenCraftingOutput]:
    self.craftItem(stack)
  elif self.isCreativeContainer(name):
    let taken = self.handleCreativeItem(stack, name, slot, takeType2)
    discard stack.item.assign(taken.item)
  else:
    ContainerManagerController_handlePlaceOne(self, stack, name, slot)

proc targetNames(items: seq[AutoPlaceItem]): seq[string] =
  for target in items:
    result.add target.name

proc handleAutoPlace(self: CraftingContainerManagerController, amount: int32, name: string, slot: int32, items: seq[AutoPlaceItem], results: var seq[AutoPlaceResult]) {.impl: "craftingcontainermanagercontroller_handleAutoPlace".} =
  if name == ContainerModel.ContainerEnumNameMap[cenCraftingOutput]:
    if self.resultItem.isNull():
      return
    let wanted = self.resultItem
    for target in items:
      if not self.containers.getOrDefault(target.name).canSet(wanted, false):
        continue
      var stack = initContainerItemStack()
      self.craftItem(stack)
      for into in items:
        discard self.containers.getOrDefault(into.name).autoPlaceItems(stack, results, true)
      for into in items:
        discard self.containers.getOrDefault(into.name).autoPlaceItems(stack, results, false)
      if not stack.isEmpty():
        discard self.containers.getOrDefault(name).autoPlaceItems(stack, results, false)
      if not self.resultItem.isNull() and self.resultItem.sameItemAndAux(wanted):
        self.handleAutoPlace(amount, name, slot, items, results)
      break
  elif self.isCreativeContainer(name):
    self.handleCreativeAutoPlace(amount, name, slot, targetNames(items), results)
  else:
    ContainerManagerController_handleAutoPlace(self, amount, name, slot, items, results)

proc handleCreativeAutoPlace(self: CraftingContainerManagerController, amount: int32, name: string, slot: int32, names: seq[string], results: var seq[AutoPlaceResult]) {.impl: "craftingcontainermanagercontroller_handleCreativeAutoPlace".} =
  let item = self.containers.getOrDefault(name).getItem(slot)
  if not present(item):
    return
  var probe = item
  probe.count = if probe.getMaxStackSize() != 0: 1'u8 else: 0'u8
  for target in names:
    if not self.containers.getOrDefault(target).canSet(probe, false):
      continue
    var stack = initContainerItemStack(item)
    let maxStack = stack.item.getMaxStackSize()
    var count = int32(maxStack)
    if amount <= count:
      count = amount
    if (count and 0xff) <= int32(maxStack):
      stack.item.count = uint8(count and 0xff)
    else:
      stack.item.count = maxStack
    for into in names:
      if self.containers.getOrDefault(into).autoPlaceItems(stack, results, false):
        break
    break

proc handleSplit(self: CraftingContainerManagerController, stack: var ContainerItemStack, name: string, slot: int32, a3: bool) {.impl: "craftingcontainermanagercontroller_handleSplit".} =
  if not self.isCreativeContainer(name):
    ContainerManagerController_handleSplit(self, stack, name, slot, a3)

proc isValid(self: CraftingContainerManagerController, distance: float32): bool {.impl: "craftingcontainermanagercontroller_isValid".} =
  if self.craftingContainerManagerModel.lock() == nil:
    return false
  self.craftingContainerManagerModel.lock().isValid(distance)

proc closeCraftingScreen(self: CraftingContainerManagerController) {.impl: "craftingcontainermanagercontroller_closeCraftingScreen".} =
  self.craftingContainerManagerModel.lock().closeCraftingScreen()

proc setSearchString(self: CraftingContainerManagerController, search: string) {.impl: "craftingcontainermanagercontroller_setSearchString".} =
  if self.craftingContainerManagerModel.lock() != nil:
    self.craftingContainerManagerModel.lock().setSearchString(search)

proc getSearchString(self: CraftingContainerManagerController): string {.impl: "craftingcontainermanagercontroller_getSearchString".} =
  if self.craftingContainerManagerModel.lock() == nil:
    return ""
  self.craftingContainerManagerModel.lock().getSearchString()

proc clearCreativeHotbar(self: CraftingContainerManagerController) {.impl: "craftingcontainermanagercontroller_clearCreativeHotbar".} =
  let name = ContainerModel.ContainerEnumNameMap[cenHotbar]
  let model = self.getContainerModel(name)
  if model == nil:
    return
  let size = model.getFilteredContainerSize()
  for i in 0'i32 ..< size:
    var stack = initContainerItemStack()
    self.handleTakeAll(stack, name, i)
    stack.decreaseCount(stack.getCount())

proc updateCraftingResultItem(self: CraftingContainerManagerController) {.impl: "craftingcontainermanagercontroller_updateCraftingResultItem".} =
  let model = self.craftingContainerManagerModel.lock()
  let input = self.containers.getOrDefault(ContainerModel.ContainerEnumNameMap[cenCraftingInput])
  discard self.resultItem.assign(initItemInstance())
  if input == nil or self.filteredRecipes.len == 0:
    return
  let side = ftoi(sqrt(float32(input.getContainerSize())))
  let grid = newCraftingContainer(side, side)
  for i in 0'i32 ..< side * side:
    CraftingContainer_setItem(grid, i, input.getItem(i))
  for recipe in self.filteredRecipes:
    if recipe.matches(grid, model.getPlayer().getLevel()):
      self.currentRecipe = recipe
      self.unk88 = copyItems(recipe.assemble(grid)[])
      discard self.resultItem.assign(self.unk88[0])
      break
