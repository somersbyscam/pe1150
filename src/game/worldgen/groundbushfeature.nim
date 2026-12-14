import api
import game/worldgen/worldgentypes

proc construct(self: GroundBushFeature, trunkType: int32, leafType: int32) {.impl: "groundbushfeature_construct".} =
  construct(TreeFeature(self), nil, trunkType, leafType, false)

proc place(self: GroundBushFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "groundbushfeature_place".} =
  var p = pos
  while true:
    let mat = region.getMaterial(p)
    if not self.isFree(mat) or p.y < 1:
      break
    p.y = p.y - 1
  let id = region.getBlockID(p).value
  if id == Block.mDirt.blockId.value or id == Block.mGrass.blockId.value:

    discard self.setBlockAndData(region, p, FullBlock(id: Block.mLog.blockId, data: cast[uint8](self.getLeafType())))
    for yy in p.y .. p.y + 2:
      let rad = p.y - yy + 2
      for xx in p.x - rad .. p.x + rad:
        let adx = abs(xx - p.x)
        for zz in p.z - rad .. p.z + rad:
          if adx == rad:
            if abs(zz - p.z) == rad and (random.genrand_int32() and 1) == 0:
              continue
          let q = BlockPos(x: xx, y: yy, z: zz)
          let b = Block.mBlocks[region.getBlockID(q).value]
          if b == nil or not b.isSolid():
            discard self.setBlockAndData(region, q, FullBlock(id: Block.mLeaves.blockId, data: cast[uint8](self.getLeafType())))
  true

proc destruct(self: GroundBushFeature) {.impl: "groundbushfeature_destruct".} =
  discard
