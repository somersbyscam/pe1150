import api
import game/worldgen/worldgentypes

proc construct(self: FlowerFeature, blockId: BlockID) {.impl: "flowerfeature_construct".} =
  construct(Feature(self), nil)
  self.blockId = blockId
  self.blockData = 0

proc place(self: FlowerFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "flowerfeature_place".} =
  discard self.placeMushroom(region, pos, FullBlock(id: self.blockId, data: self.blockData), random)
  true

proc placeMushroom(self: FlowerFeature, region: BlockSource, pos: BlockPos, blk: FullBlock, random: var Random): bool {.impl: "flowerfeature_placeMushroom".} =
  for i in 0 ..< 0x40:
    let p = scatter8(random, pos)
    if region.isEmptyBlock(p):
      let below = region.getBlock(BlockPos(x: p.x, y: p.y - 1, z: p.z))
      if below.blockId.value != 0:
        var ok: bool
        if below.isType(Block.mPodzol):
          discard region.getHeightmap(p)
          ok = true
        else:
          let mycelium = below.isType(Block.mMycelium)
          let h = int32(region.getHeightmap(p))
          ok = mycelium or (not (h <= p.y) and Block.mBlocks[blk.id.value].mayPlaceOn(below))
        if ok:
          discard self.setBlockAndData(region, p, blk)
  true

proc placeFlower(self: FlowerFeature, region: BlockSource, pos: BlockPos, blk: FullBlock, random: var Random): bool {.impl: "flowerfeature_placeFlower".} =
  for i in 0 ..< 0x40:
    let p = scatter8(random, pos)
    if region.isEmptyBlock(p) and Block.mBlocks[blk.id.value].canSurvive(region, p):
      discard self.setBlockAndData(region, p, blk)
  true

proc destruct(self: FlowerFeature) {.impl: "flowerfeature_destruct".} =
  discard
