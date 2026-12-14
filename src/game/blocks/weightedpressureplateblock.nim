import gamemath
import api

proc construct(self: WeightedPressurePlateBlock, name: string, id: int32, a2: Material, a3: int32) {.impl: "weightedpressureplateblock_construct".} =
  construct(BasePressurePlateBlock(self), name, id, a2)
  self.maxWeight = a3

proc getSignalStrength(self: WeightedPressurePlateBlock, a0: BlockSource, a1: BlockPos): int32 {.impl: "weightedpressureplateblock_getSignalStrength".} =
  let box = self.getSensitiveAABB(a1)
  var count = 0'i32
  for e in a0.getEntities(nil, box)[]:
    if e.getEntityTypeId() != 0x45:
      inc count
  let most = self.maxWeight
  if most <= count:
    count = most
  if count <= 0:
    return 0
  ftoi(ceil(float32(Redstone.SIGNAL_MAX) * (float32(count) / float32(most))))

proc getSignalForData(self: WeightedPressurePlateBlock, a0: int32): int32 {.impl: "weightedpressureplateblock_getSignalForData".} =
  a0

proc getDataForSignal(self: WeightedPressurePlateBlock, a0: int32): int32 {.impl: "weightedpressureplateblock_getDataForSignal".} =
  a0

proc getTickDelay(self: WeightedPressurePlateBlock): int32 {.impl: "weightedpressureplateblock_getTickDelay".} =
  0xa

proc asItemInstance(self: WeightedPressurePlateBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "weightedpressureplateblock_asItemInstance".} =
  let blk = if self.maxWeight == 0xf: Block.mLightWeightedPressurePlate else: Block.mHeavyWeightedPressurePlate
  initItemInstance(blk)

proc destruct(self: WeightedPressurePlateBlock) {.impl: "weightedpressureplateblock_destruct".} =
  self.unk27c = ""
  Block_destruct(self)
