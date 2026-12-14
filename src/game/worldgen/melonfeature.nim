import api
import game/worldgen/worldgentypes

proc place(self: MelonFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "melonfeature_place".} =
  for i in 0 ..< 0x40:
    let p = scatter8(random, pos)
    if Block.mMelon.mayPlace(region, p) and
        region.getBlockID(BlockPos(x: p.x, y: p.y - 1, z: p.z)).value == Block.mGrass.blockId.value:
      discard self.setBlockAndData(region, p, FullBlock(id: Block.mMelon.blockId, data: 0))
  true

proc destruct(self: MelonFeature) {.impl: "melonfeature_destruct".} =
  discard
