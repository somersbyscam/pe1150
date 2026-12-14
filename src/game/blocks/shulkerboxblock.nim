import api

proc construct(self: ShulkerBoxBlock, name: string, id: int32) {.impl: "shulkerboxblock_construct".} =
  construct(ChestBlock(self), name, id, ChestBlockChestType(2), MaterialType(3))
  self.properties = BlockProperty(0x2000000)
  self.blockEntityType = BlockEntityType(0x19)
  Block_setVisualShape(self, Vec3.ZERO, Vec3.ONE)

proc spawnResources(self: ShulkerBoxBlock, a0: BlockSource, a1: BlockPos, a2: int32, a3: float32, a4: int32) {.impl: "shulkerboxblock_spawnResources".} =
  let level = a0.getLevel2()
  if not level.isClientSide():
    let be = a0.getBlockEntity(a1)
    if not be.isNil:
      let tag = newCompoundTag()
      discard ChestBlockEntity(be).saveItems(tag)
      let name = be.getCustomName()
      self.spawnBoxInstance(a0, level, a1, name, tag, a2)

proc spawnBoxInstance(self: ShulkerBoxBlock, region: BlockSource, level: Level, pos: BlockPos, a3: string, a4: CompoundTag, a5: int32) {.impl: "shulkerboxblock_spawnBoxInstance".} =
  let id = self.getResource(level.getRandom(), a5, 0)
  let aux = self.getSpawnResourcesAuxValue(uint8(a5 and 0xff))
  let e = self.popResource(region, pos, initItemInstance(id, 1, int32(aux)))
  if not e.isNil:
    ItemEntity(e).item.setUserData(a4)
    if a3.len != 0:
      discard ItemEntity(e).item.setCustomName(a3)

proc getPlacementDataValue(self: ShulkerBoxBlock, a0: Entity, a1: BlockPos, a2: int8, a3: Vec3, a4: int32): int32 {.impl: "shulkerboxblock_getPlacementDataValue".} =
  a4

proc getSpawnResourcesAuxValue(self: ShulkerBoxBlock, aux: uint8): uint8 {.impl: "shulkerboxblock_getSpawnResourcesAuxValue".} =
  typeof(result)(aux)

proc onLoaded(self: ShulkerBoxBlock, a0: BlockSource, a1: BlockPos) {.impl: "shulkerboxblock_onLoaded".} =
  discard

proc canBeSilkTouched(self: ShulkerBoxBlock): bool {.impl: "shulkerboxblock_canBeSilkTouched".} =
  false

proc dispense(self: ShulkerBoxBlock, region: BlockSource, container: Container, slot: int32, pos: Vec3, face: int8): bool {.impl: "shulkerboxblock_dispense".} =
  let inst = initItemInstance(container.getItem(slot))
  if not region.getBlock(initBlockPos(pos)).isType(Block.mAir):
    return false
  discard region.setBlockAndData(initBlockPos(pos), Block.mShulkerBox.blockId, uint8(inst.getAuxValue() and 0xff), 3, nil)
  let be = region.getBlockEntity(initBlockPos(pos))
  if not be.isNil:
    if be.isType(BlockEntityType(0x19)):
      if inst.hasUserData():
        ChestBlockEntity(be).loadItems(inst.getUserData())
  container.removeItem(slot, 1)
  true

proc playerWillDestroy(self: ShulkerBoxBlock, player: Player, pos: BlockPos, aux: int32): bool {.impl: "shulkerboxblock_playerWillDestroy".} =
  let region = player.getRegion()
  let level = region.getLevel2()
  if level.isClientSide():
    return Block_playerWillDestroy(self, player, pos, aux)

  let be = region.getBlockEntity(pos)
  let tag = newCompoundTag()
  discard ChestBlockEntity(be).saveItems(tag)
  let name = be.getCustomName()
  let r = Block_playerWillDestroy(self, player, pos, aux)
  var spawn = r
  if player.isCreative() and tag.contains("Items"):
    let list = tag.getList("Items")
    if not list.isNil:
      spawn = list.size() != 0 and r
  if spawn:
    self.spawnBoxInstance(region, level, pos, name, tag, aux)
  r

proc getColor(self: ShulkerBoxBlock, a0: int32): int32 {.impl: "shulkerboxblock_getColor".} =
  if 0xf - a0 == 5:
    return cast[int32](0xffaa74aa'u32)
  DyePowderItem.COLOR_RGB[0xf - a0]

proc getColorForParticle(self: ShulkerBoxBlock, region: BlockSource, pos: BlockPos, aux: int32): int32 {.impl: "shulkerboxblock_getColorForParticle".} =
  self.getColor(aux)

proc destruct(self: ShulkerBoxBlock) {.impl: "shulkerboxblock_destruct".} =
  Block_destruct(self)
