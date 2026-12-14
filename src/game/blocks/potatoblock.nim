import api
import game/blocks/blockstypes

proc construct(self: PotatoBlock, name: string, id: int32) {.impl: "potatoblock_construct".} =
  construct(CropBlock(self), name, id)
  self.properties = BlockProperty(0x2000000)

proc getBaseSeed(self: PotatoBlock): Item {.impl: "potatoblock_getBaseSeed".} =
  Item.mPotato

proc getBasePlantId(self: PotatoBlock): int32 {.impl: "potatoblock_getBasePlantId".} =
  int32(Item.mPotato.id)

proc getVariant(self: PotatoBlock, a0: int32): int32 {.impl: "potatoblock_getVariant".} =
  let v = int32(stateValue(self, 0x11, uint8(a0 and 0xff)))
  if v < int32(BushBlock.MAX_GROWTH):
    if a0 != 6:
      return a0 shr 1
    return 2
  3

proc spawnResources(self: PotatoBlock, a0: BlockSource, a1: BlockPos, a2: int32, a3: float32, a4: int32) {.impl: "potatoblock_spawnResources".} =
  CropBlock_spawnResources(self, a0, a1, a2, a3, a4)
  let level = a0.getLevel2()
  if not level.isClientSide():
    if int32(BushBlock.MAX_GROWTH) <= int32(stateValue(self, 0x11, uint8(a2 and 0xff))):
      if level.getRandom().genrand_int32() mod 50'u32 == 0:
        discard self.popResource(a0, a1, initItemInstance(Item.mPoisonous_potato))

proc getResourceCount(self: PotatoBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "potatoblock_getResourceCount".} =
  let m = cast[uint32](a2) + 1'u32
  if m != 0:
    return cast[int32](a0.genrand_int32() mod m + 1)
  1

proc destruct(self: PotatoBlock) {.impl: "potatoblock_destruct".} =
  Block_destruct(self)
