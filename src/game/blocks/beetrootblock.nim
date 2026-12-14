import api
import game/blocks/blockstypes

proc construct(self: BeetrootBlock, name: string, id: int32) {.impl: "beetrootblock_construct".} =
  construct(CropBlock(self), name, id)
  self.properties = BlockProperty(0x2000000)

proc getBaseSeed(self: BeetrootBlock): Item {.impl: "beetrootblock_getBaseSeed".} =
  Item.mSeeds_beetroot

proc getBasePlantId(self: BeetrootBlock): int32 {.impl: "beetrootblock_getBasePlantId".} =
  int32(Item.mBeetroot.id)

proc getVariant(self: BeetrootBlock, aux: int32): int32 {.impl: "beetrootblock_getVariant".} =
  let age = blockStateValue(self.getBlockState(BlockStateBlockStates(0x11)), uint8(aux and 0xff))
  if age < uint32(BushBlock.MAX_GROWTH):
    return if age != 6: int32(age) shr 1 else: 2
  3

proc spawnResources(self: BeetrootBlock, region: BlockSource, pos: BlockPos, aux: int32, chance: float32, bonusLevel: int32) {.impl: "beetrootblock_spawnResources".} =
  let level = region.getLevel2()
  if not level.isClientSide():
    let age = int32(blockStateValue(self.getBlockState(BlockStateBlockStates(0x11)), uint8(aux and 0xff)))
    if age < 7:
      discard self.popResource(region, pos, initItemInstance(self.getBaseSeed()))
    else:
      let extra = level.getRandom().genrand_int32()
      for i in 0 ..< 3:
        if int32(level.getRandom().genrand_int32() mod 0xf) <= age:
          discard self.popResource(region, pos, initItemInstance(self.getBaseSeed()))
      var i = -1'i32
      while true:
        discard self.popResource(region, pos, initItemInstance(Item.mBeetroot))
        inc i
        if not (i < int32(extra and 1)):
          break

proc destruct(self: BeetrootBlock) {.impl: "beetrootblock_destruct".} =
  Block_destruct(self)
