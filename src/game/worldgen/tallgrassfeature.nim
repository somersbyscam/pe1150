import api
import game/worldgen/worldgentypes

proc construct(self: TallGrassFeature, blockId: BlockID, blockData: uint8) {.impl: "tallgrassfeature_construct".} =
  construct(Feature(self), nil)
  self.blockId = blockId
  self.blockData = blockData

proc place(self: TallGrassFeature, region: BlockSource, pos: BlockPos, random: var Random, tries: int32, spread: int32): bool {.impl: "tallgrassfeature_place".} =
  var probe = pos
  while true:
    let id = region.getBlockID(probe)
    if (id.value != 0 and not id.hasProperty(BlockProperty(0x20))) or probe.y < 1:
      break
    probe.y = probe.y - 1
  if tries > 0:
    let blk = FullBlock(id: self.blockId, data: self.blockData)
    var n = tries
    while true:
      var p: BlockPos
      if spread == 0:
        let r1 = random.genrand_int32()
        let r2 = random.genrand_int32()
        p = BlockPos(x: pos.x, y: cast[int32]((r1 and 3) - (r2 and 3)) + pos.y, z: pos.z)
      else:
        let s = cast[uint32](spread)
        let r1 = random.genrand_int32()
        let r2 = random.genrand_int32()
        let r3 = random.genrand_int32()
        let r4 = random.genrand_int32()
        let r5 = random.genrand_int32()
        let r6 = random.genrand_int32()
        p = BlockPos(x: cast[int32](r5 mod s - r6 mod s) + pos.x,
          y: cast[int32]((r3 and 3) - (r4 and 3)) + pos.y,
          z: cast[int32](r1 mod s - r2 mod s) + pos.z)
      if region.getBlockID(p).value == 0 and Block.mBlocks[self.blockId.value].canSurvive(region, p):
        discard self.setBlockAndData(region, p, blk)
      n = n - 1
      if n == 0: break
  true

proc place(self: TallGrassFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "tallgrassfeature_placeV2".} =
  self.place(region, pos, random, 90, 8)

proc destruct(self: TallGrassFeature) {.impl: "tallgrassfeature_destruct".} =
  discard
