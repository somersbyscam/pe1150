import api
import game/worldgen/worldgentypes

proc place(self: HellFireFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "hellfirefeature_place".} =
  for i in 0 ..< 0x40:
    let p = scatter8(random, pos)
    if region.isEmptyBlock(p) and
        region.getBlockID(BlockPos(x: p.x, y: p.y - 1, z: p.z)).value == Block.mNetherrack.blockId.value:
      discard self.setBlockAndData(region, p, FullBlock(id: Block.mFire.blockId, data: 0))
  true

proc destruct(self: HellFireFeature) {.impl: "hellfirefeature_destruct".} =
  discard
