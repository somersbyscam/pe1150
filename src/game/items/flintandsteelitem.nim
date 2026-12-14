import api

proc construct(self: FlintAndSteelItem, name: string, id: int32) {.impl: "flintandsteelitem_construct".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))
  discard Item_setMaxStackSize(self, 1)
  discard self.setMaxDamage(0x40)

proc useOn(self: FlintAndSteelItem, inst: var ItemInstance, entity: Entity, pos: BlockPos, face: int8, clickX: float32, clickY: float32, clickZ: float32): bool {.impl: "flintandsteelitem_useOn".} =
  let region = entity.getRegion()
  let level = region.getLevel2()
  if region.getBlockID(pos).value == 0:
    let at = Vec3(x: float32(pos.x) + 0.5'f32, y: float32(pos.y) + 0.5'f32, z: float32(pos.z) + 0.5'f32)
    level.broadcastSoundEvent(region, LevelSoundEvent(0x2f), at, -1, EntityType(1), false, false)
    if not entity.getLevel().isClientSide():
      var portal = false
      if region.getBlockID(pos.x, pos.y - 1, pos.z).value == Block.mObsidian.blockId.value:
        let dim = region.getDimension2()
        if int32(dim.getId()) == 0 or int32(dim.getId()) == 1:
          if PortalBlock(Block.mPortal).trySpawnPortal(region, pos):
            portal = true
            if entity.hasCategory(EntityCategory(1)):
              Player(entity).sendEventPacket(newEventPacket(Player(entity), entity.getDimensionId()))
      if not portal:
        discard region.setBlockAndData(pos, FullBlock(id: Block.mFire.blockId, data: 0), 3, entity)
  inst.hurtAndBreak(1, entity)
  true

proc calculatePlacePos(self: FlintAndSteelItem, inst: var ItemInstance, entity: Entity, face: var int8, pos: var BlockPos): bool {.impl: "flintandsteelitem_calculatePlacePos".} =
  case face
  of 0: pos.y = pos.y - 1
  of 1: pos.y = pos.y + 1
  of 2: pos.z = pos.z - 1
  of 3: pos.z = pos.z + 1
  of 4: pos.x = pos.x - 1
  else: pos.x = pos.x + 1
  true

proc getEnchantSlot(self: FlintAndSteelItem): int32 {.impl: "flintandsteelitem_getEnchantSlot".} = 0x100

proc dispense(self: FlintAndSteelItem, region: BlockSource, container: Container, slot: int32, pos: Vec3, face: int8): bool {.impl: "flintandsteelitem_dispense".} =
  let target = initBlockPos(pos)
  let blk = region.getBlock(initBlockPos(pos))
  var id: BlockID
  if blk.isType(Block.mAir):
    id = Block.mFire.blockId
  elif blk.isType(Block.mTNT):
    let st = Block.mTNT.getBlockState(BlockStateBlockStates(0xe))
    blk.destroy(region, target, int32((1'u32 shl ((st.endBit + 1'u32 - st.numBits) and 0x1f)) and 0xff), nil)
    id = BlockID.AIR
  else:
    region.getLevel2().broadcastLevelEvent(LevelEvent(0x3e9), pos, 0x4b0, nil)
    return true
  discard region.setBlock(target, id, 3)
  var item = initItemInstance(container.getItem(slot))
  item.hurtAndBreak(1, nil)
  container.setItem(slot, item)
  region.getLevel2().broadcastLevelEvent(LevelEvent(1000), pos, 1000, nil)
  true

proc isDestructive(self: FlintAndSteelItem, aux: int32): bool {.impl: "flintandsteelitem_isDestructive".} = true

proc destruct(self: FlintAndSteelItem) {.impl: "flintandsteelitem_destruct".} = Item_destruct(self)
