import api
import game/blocks/blockstypes

proc construct(self: IceBlock, name: string, id: int32, packed: bool) {.impl: "iceblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(int32(packed) + 0x12)))
  self.friction = 0.98
  Block_setTicking(self, not packed)
  self.setSolid(packed)
  self.setPushesOutItems(true)

proc playerWillDestroy(self: IceBlock, player: Player, pos: BlockPos, aux: int32): bool {.impl: "iceblock_playerWillDestroy".} =
  let item = player.getSelectedItem()
  if (item[].valid and item[].item != nil and not item[].isNull() and EnchantUtils.hasEnchant(0x10, item[])) or player.isCreative():
    return Block_playerWillDestroy(self, player, pos, aux)
  let region = player.getRegion()
  if not self.isSolid():
    if not region.getDimensionConst().isUltraWarm():
      let mat = region.getMaterial(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z))
      if mat.getBlocksMotion() or mat.isLiquid():
        discard player.getRegion().setBlockAndData(pos, FullBlock(id: Block.mFlowingWater.blockId, data: 0), 3, nil)
        return true
      return Block_playerWillDestroy(self, player, pos, aux)
  discard region.removeBlock(pos)
  true

proc getResourceCount(self: IceBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "iceblock_getResourceCount".} =
  0

proc tick(self: IceBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "iceblock_tick".} =
  let light = region.getBrightnessPair(pos)
  if int32(11) - int32(Block.mLightBlock[self.blockId.value].value) < int32(light.blk.value):
    if not region.getDimensionConst().isUltraWarm():
      self.spawnResources(region, pos, int32(region.getData(pos)), 1'f32, 0)
      discard region.setBlock(pos, Block.mFlowingWater.blockId, 3)
    else:
      discard region.removeBlock(pos)

proc destruct(self: IceBlock) {.impl: "iceblock_destruct".} =
  Block_destruct(self)
