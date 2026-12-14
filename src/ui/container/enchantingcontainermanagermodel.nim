import api
import ui/container/uicontainertypes

proc construct(self: EnchantingContainerManagerModel, containerId: ContainerID, player: Player, pos: BlockPos) {.impl: "enchantingcontainermanagermodel_construct".} =
  construct(ContainerManagerModel(self), containerId, player)
  self.blockPos = pos
  self.shouldBookBeOpen = false
  ContainerManagerModel_setContainerType(self, ContainerType(3))
  EnchantingContainerManagerModel_init(self)

proc destruct(self: EnchantingContainerManagerModel) {.impl: "enchantingcontainermanagermodel_destruct".} =
  self.enchantmentCosts.setLen(0)
  self.enchantNames.setLen(0)
  self.enchants.setLen(0)
  ContainerManagerModel_destruct(self)

proc init(self: EnchantingContainerManagerModel) {.impl: "enchantingcontainermanagermodel_init".} =
  self.addContainer(createModel(newInventoryContainerModel(cenHotbar, 9, self.player, 9)))
  self.addContainer(createModel(newInventoryContainerModel(cenInventory, 27, self.player, 18)))
  let filter = proc (item: ItemInstance): bool {.closure, raises: [].} =
    EnchantingInputContainerController.isEnchantingInputItem(item) or
      EnchantingMaterialContainerController.isEnchantMaterialItem(item)
  self.addContainer(createModel(newFilteredInventoryContainerModel(cenCombinedHotbarAndInventory, 36, self.player, 9, filter)))
  self.addContainer(createModel(newContainerModel(cenEnchantingInput, 1, 0)))
  self.addContainer(createModel(newContainerModel(cenEnchantingLapis, 1, 0)))

proc getItems(self: EnchantingContainerManagerModel): seq[ItemInstance] {.impl: "enchantingcontainermanagermodel_getItems".} =
  for item in self.modelOf(cenEnchantingInput).getItems():
    result.add initItemInstance(item)
  for item in self.modelOf(cenEnchantingLapis).getItems():
    result.add initItemInstance(item)

proc setSlot(self: EnchantingContainerManagerModel, slot: int32, item: ItemInstance) {.impl: "enchantingcontainermanagermodel_setSlot".} =
  var name: ContainerEnumName
  case slot
  of 0: name = cenEnchantingInput
  of 1: name = cenEnchantingLapis
  else: return
  self.modelOf(name).setItem(0, item)

proc getSlot(self: EnchantingContainerManagerModel, slot: int32): var ItemInstance {.impl: "enchantingcontainermanagermodel_getSlot".} =
  case slot
  of 0: return self.modelOf(cenEnchantingInput).getItem(0)
  of 1: return self.modelOf(cenEnchantingLapis).getItem(0)
  else: return ItemInstance.EMPTY_ITEM

proc setData(self: EnchantingContainerManagerModel, id: int32, value: int32) {.impl: "enchantingcontainermanagermodel_setData".} =
  discard

proc broadcastChanges(self: EnchantingContainerManagerModel) {.impl: "enchantingcontainermanagermodel_broadcastChanges".} =
  discard

proc isTableValid(self: EnchantingContainerManagerModel, distance: float32): bool {.impl: "enchantingcontainermanagermodel_isTableValid".} =
  if not ContainerManagerModel_isValid(self, distance):
    return false
  let half = initBlockPos(Vec3(x: 0.5'f32, y: 0.5'f32, z: 0.5'f32))
  let center = initVec3(BlockPos(x: half.x +% self.blockPos.x, y: half.y +% self.blockPos.y, z: half.z +% self.blockPos.z))
  let sqr = self.player.distanceToSqr(center)
  let blockId = self.player.getRegion().getBlockID(self.blockPos)
  not (sqr > distance * distance) and blockId.value == Block.mEnchantingTable.blockId.value

proc getLapisCount(self: EnchantingContainerManagerModel): uint8 {.impl: "enchantingcontainermanagermodel_getLapisCount".} =
  self.getSlot(1).count

proc getNewEnchantmentSeed(self: EnchantingContainerManagerModel) {.impl: "enchantingcontainermanagermodel_getNewEnchantmentSeed".} =
  self.player.getNewEnchantmentSeed()

proc clearOptions(self: EnchantingContainerManagerModel) {.impl: "enchantingcontainermanagermodel_clearOptions".} =
  self.enchants.setLen(0)
  self.enchantmentCosts.setLen(0)
  self.enchantNames.setLen(0)

proc recalculateOptions(self: EnchantingContainerManagerModel) {.impl: "enchantingcontainermanagermodel_recalculateOptions".} =
  let item = self.getSlot(0)
  if not present(item) or item.isEnchanted() or item.getEnchantValue() < 1:
    self.clearOptions()
    return
  self.enchantmentCosts = self.getEnchantmentCost(item)
  self.enchants.setLen(0)
  self.enchantNames.setLen(0)
  for i in 0 .. 2:
    let cost = self.enchantmentCosts[i]
    let selected = EnchantUtils.selectEnchantments(item.item, cost, 0, false)
    self.enchants.add EnchantingOption(cost: cost, enchants: selected)
    self.enchantNames.add EnchantUtils.getRandomName()

proc getEnchantmentCost(self: EnchantingContainerManagerModel, item: ItemInstance): seq[int32] {.impl: "enchantingcontainermanagermodel_getEnchantmentCost".} =
  let positions = EnchantUtils.getBookCasePositions(self.player.getRegion(), initVec3(self.blockPos))
  let seed = uint32(self.player.getEnchantmentSeed())

  var rnd = addr EnchantUtils.mSharedRandom
  rnd.seed = seed
  rnd.mti = 0x271
  rnd.haveNextNextGaussian = false
  rnd.nextNextGaussian = 0'f32
  rnd.mt[0] = seed
  var prev = seed
  for i in 1 .. 397:
    prev = (prev shr 30 xor prev) * 0x6c078965'u32 + uint32(i)
    rnd.mt[i] = prev
  rnd.mti = 0x270
  rnd.initedIdx = 0x18e
  EnchantUtils.getEnchantCosts(item, int32(positions.len))

proc getShouldBookBeOpen(self: EnchantingContainerManagerModel): bool {.impl: "enchantingcontainermanagermodel_getShouldBookBeOpen".} =
  self.shouldBookBeOpen

proc setShouldBookBeOpen(self: EnchantingContainerManagerModel, open: bool) {.impl: "enchantingcontainermanagermodel_setShouldBookBeOpen".} =
  self.shouldBookBeOpen = open

proc getEnchantmentCosts(self: EnchantingContainerManagerModel): seq[int32] {.impl: "enchantingcontainermanagermodel_getEnchantmentCosts".} =
  self.enchantmentCosts

proc getEnchants(self: EnchantingContainerManagerModel): seq[EnchantingOption] {.impl: "enchantingcontainermanagermodel_getEnchants".} =
  self.enchants

proc getEnchantNames(self: EnchantingContainerManagerModel): seq[string] {.impl: "enchantingcontainermanagermodel_getEnchantNames".} =
  self.enchantNames
