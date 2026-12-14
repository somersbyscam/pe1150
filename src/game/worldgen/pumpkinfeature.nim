import api
import game/worldgen/worldgentypes

proc place(self: PumpkinFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "pumpkinfeature_place".} =
  for i in 0 ..< 0x40:
    let r1 = random.genrand_int32()
    let r2 = random.genrand_int32()
    let r3 = random.genrand_int32()
    let r4 = random.genrand_int32()
    let r5 = random.genrand_int32()
    let r6 = random.genrand_int32()
    let p = BlockPos(x: cast[int32]((r1 and 7) - (r2 and 7)) + pos.x,
      y: cast[int32]((r5 and 3) - (r6 and 3)) + pos.y,
      z: cast[int32]((r3 and 7) - (r4 and 7)) + pos.z)
    if region.isEmptyBlock(p) and
        region.getBlockID(BlockPos(x: p.x, y: p.y - 1, z: p.z)).value == Block.mGrass.blockId.value and
        Block.mPumpkin.mayPlace(region, p):
      let data = cast[uint8](random.genrand_int32() and 3)
      discard self.setBlockAndData(region, p, FullBlock(id: Block.mPumpkin.blockId, data: data))
  true

proc destruct(self: PumpkinFeature) {.impl: "pumpkinfeature_destruct".} =
  discard
