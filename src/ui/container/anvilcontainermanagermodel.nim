import api
import ui/container/uicontainertypes

proc construct(self: AnvilContainerManagerModel, containerId: ContainerID, player: Player, pos: BlockPos) {.impl: "anvilcontainermanagermodel_construct".} =
  construct(ContainerManagerModel(self), containerId, player)
  self.blockPos = pos
  ContainerManagerModel_setContainerType(self, ContainerType(5))
  AnvilContainerManagerModel_init(self)

proc destruct(self: AnvilContainerManagerModel) {.impl: "anvilcontainermanagermodel_destruct".} =
  ContainerManagerModel_destruct(self)

proc init(self: AnvilContainerManagerModel) {.impl: "anvilcontainermanagermodel_init".} =
  self.addContainer(createModel(newInventoryContainerModel(cenHotbar, 9, self.player, 9)))
  self.addContainer(createModel(newInventoryContainerModel(cenInventory, 27, self.player, 18)))
  let filter = proc (item: ItemInstance): bool {.closure, raises: [].} =
    item.valid and item.item != nil and not item.isNull()
  self.addContainer(createModel(newFilteredInventoryContainerModel(cenCombinedHotbarAndInventory, 36, self.player, 9, filter)))
  self.addContainer(createModel(newContainerModel(cenAnvilInput, 1, 0)))
  self.addContainer(createModel(newContainerModel(cenAnvilMaterial, 1, 0)))
  self.addContainer(createModel(newContainerModel(cenAnvilResult, 1, 0)))

proc getItems(self: AnvilContainerManagerModel): seq[ItemInstance] {.impl: "anvilcontainermanagermodel_getItems".} =
  for item in self.modelOf(cenAnvilInput).getItems():
    result.add initItemInstance(item)
  for item in self.modelOf(cenAnvilMaterial).getItems():
    result.add initItemInstance(item)
  for item in self.modelOf(cenAnvilResult).getItems():
    result.add initItemInstance(item)

proc setSlot(self: AnvilContainerManagerModel, slot: int32, item: ItemInstance) {.impl: "anvilcontainermanagermodel_setSlot".} =
  var name: ContainerEnumName
  case slot
  of 0: name = cenAnvilInput
  of 1: name = cenAnvilMaterial
  of 2: name = cenAnvilResult
  else: return
  let model = self.modelOf(name)

  model.networkUpdateItem(0, item, item)

proc getSlot(self: AnvilContainerManagerModel, slot: int32): var ItemInstance {.impl: "anvilcontainermanagermodel_getSlot".} =
  case slot
  of 0: return self.modelOf(cenAnvilInput).getItem(0)
  of 1: return self.modelOf(cenAnvilMaterial).getItem(0)
  of 2: return self.modelOf(cenAnvilResult).getItem(0)
  else: return ItemInstance.EMPTY_ITEM

proc setData(self: AnvilContainerManagerModel, id: int32, value: int32) {.impl: "anvilcontainermanagermodel_setData".} =
  discard

proc broadcastChanges(self: AnvilContainerManagerModel) {.impl: "anvilcontainermanagermodel_broadcastChanges".} =
  discard

proc isAnvilValid(self: AnvilContainerManagerModel, distance: float32): bool {.impl: "anvilcontainermanagermodel_isAnvilValid".} =
  if not ContainerManagerModel_isValid(self, distance):
    return false
  let half = initBlockPos(Vec3(x: 0.5'f32, y: 0.5'f32, z: 0.5'f32))
  let center = initVec3(BlockPos(x: half.x +% self.blockPos.x, y: half.y +% self.blockPos.y, z: half.z +% self.blockPos.z))
  let sqr = self.player.distanceToSqr(center)
  let blockId = self.player.getRegion().getBlockID(self.blockPos)
  not (sqr > distance * distance) and blockId.value == Block.mAnvil.blockId.value

proc applyDamageToAnvilBlock(self: AnvilContainerManagerModel) {.impl: "anvilcontainermanagermodel_applyDamageToAnvilBlock".} =
  let region = self.player.getRegion()
  let level = self.player.getLevel()
  var event = 0x3fd'i32
  var pos = initVec3(self.blockPos)
  if not self.player.abilities.getBool(Abilities.INSTABUILD):
    if not level.isClientSide():
      let r = level.getRandom().genrand_int32()
      let f = float32(float64(r) * 2.3283064365386963e-10)
      if not (f >= 0.12'f32):
        let blk = region.getBlock(self.blockPos)
        let data = region.getData(self.blockPos)
        let state = Block.mAnvil.getBlockState(BlockStateBlockStates(8))
        let shift = uint32(1'i32 - int32(state.numBits) + int32(state.endBit)) and 0x1f'u32
        let damage = (uint32(data) shr shift) and (0xf'u32 shr ((4'u32 - state.numBits) and 0x1f'u32))
        if damage > 1:
          discard region.removeBlock(self.blockPos.x, self.blockPos.y, self.blockPos.z)
          event = 0x3fc
        else:
          let mask = Block.mAnvil.getBlockState(BlockStateBlockStates(8)).getMask()
          let newData = cast[uint8](((not mask) and uint32(data)) or ((damage + 1) shl ((state.endBit + 1 - state.numBits) and 0x1f'u32)))
          discard region.setBlockAndData(self.blockPos, FullBlock(id: blk.blockId, data: newData), 3, nil)
  level.broadcastDimensionEvent(region, LevelEvent(event), pos, 0, nil)

proc fireItemCraftedEvent(self: AnvilContainerManagerModel, item: ItemInstance) {.impl: "anvilcontainermanagermodel_fireItemCraftedEvent".} =
  MinecraftEventing.fireEventItemCrafted(self.getPlayer(), item)

proc fireItemAcquiredEvent(self: AnvilContainerManagerModel, item: ItemInstance, count: int32) {.impl: "anvilcontainermanagermodel_fireItemAcquiredEvent".} =
  MinecraftEventing.fireEventItemAcquired(self.getPlayer(), item, uint32(count), MinecraftEventingAcquisitionMethod(6))
  if item.getName().len != 0:
    MinecraftEventing.fireEventItemNamed(self.getPlayer(), item)

proc sendCraftedPacket(self: AnvilContainerManagerModel, packet: CraftingEventPacket) {.impl: "anvilcontainermanagermodel_sendCraftedPacket".} =
  self.player.getLevel().getPacketSender().send(packet)
