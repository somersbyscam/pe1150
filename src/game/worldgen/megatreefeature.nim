import api
import game/worldgen/worldgentypes

proc construct(self: MegaTreeFeature, placer: Entity, baseHeight: int32, heightInterval: int32, trunkType: int32, leafType: int32) {.impl: "megatreefeature_construct".} =
  construct(TreeFeature(self), placer, 2, 2, false)
  self.baseHeight = baseHeight
  self.heightInterval = heightInterval
  self.megaTrunkType = trunkType
  self.megaLeafType = leafType

proc place(self: MegaTreeFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "megatreefeature_place".} =
  let r = random.genrand_int32()
  TreeFeature(self).place(region, pos, random, cast[int32](r mod 3 + 5))

proc calcTreeHeigth(self: MegaTreeFeature, random: var Random): int32 {.impl: "megatreefeature_calcTreeHeigth".} =
  result = cast[int32](random.genrand_int32() mod 3) + self.baseHeight
  if 1 < self.heightInterval:
    result = result + cast[int32](random.genrand_int32() mod cast[uint32](self.heightInterval))

proc checkIsFree(self: MegaTreeFeature, region: BlockSource, pos: BlockPos, a2: int32): bool {.impl: "megatreefeature_checkIsFree".} =
  if pos.y < 1:
    return false
  if not (pos.y + a2 < int32(region.maxHeight)):
    return false
  if a2 == -2:
    return true
  result = true
  for i in 0'i32 ..< a2 + 2:
    let r = if i != 0: 2'i32 else: 1'i32
    if result:
      block layer:
        for dx in -r .. r:
          for dz in -r .. r:
            let yy = pos.y + i
            if not (-1 < yy and yy < int32(region.maxHeight)):
              result = false
              break layer
            if not self.isFree(region.getBlockID(BlockPos(x: pos.x + dx, y: yy, z: pos.z + dz))):
              result = false
              break layer

proc makeDirtFloor(self: MegaTreeFeature, region: BlockSource, pos: BlockPos): bool {.impl: "megatreefeature_makeDirtFloor".} =
  let below = BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)
  let id = region.getBlockID(below).value
  if id == Block.mGrass.blockId.value or id == Block.mDirt.blockId.value or id == Block.mPodzol.blockId.value:
    if pos.y < 2:
      return false
  else:
    return false
  let dirt = FullBlock(id: Block.mDirt.blockId, data: 0)
  discard self.setBlockAndData(region, below, dirt)
  discard self.setBlockAndData(region, BlockPos(x: below.x + 1, y: below.y, z: below.z), dirt)
  discard self.setBlockAndData(region, BlockPos(x: below.x, y: below.y, z: below.z + 1), dirt)
  discard self.setBlockAndData(region, BlockPos(x: below.x + 1, y: below.y, z: below.z + 1), dirt)
  true

proc prepareTree(self: MegaTreeFeature, region: BlockSource, pos: BlockPos, a2: int32): bool {.impl: "megatreefeature_prepareTree".} =
  if not self.checkIsFree(region, pos, a2):
    return false
  self.makeDirtFloor(region, pos)

proc placeDoubleTrunkLeaves(self: MegaTreeFeature, region: BlockSource, pos: BlockPos, a2: int32) {.impl: "megatreefeature_placeDoubleTrunkLeaves".} =
  let lim = cast[uint32](a2 * a2)
  for dx in -a2 .. a2 + 1:
    for dz in -a2 .. a2 + 1:
      let x0 = cast[uint32](dx * dx)
      let x1 = cast[uint32]((dx - 1) * (dx - 1))
      let z0 = cast[uint32](dz * dz)
      let z1 = cast[uint32]((dz - 1) * (dz - 1))
      if z0 + x0 <= lim or z0 + x1 <= lim or z1 + x1 <= lim or z1 + x0 <= lim:
        let p = BlockPos(x: pos.x + dx, y: pos.y, z: pos.z + dz)
        let cur = region.getBlockAndData(p)
        if cur.id.value == Block.mLeaves.blockId.value and uint32(cur.data) == cast[uint32](self.megaLeafType):
          discard self.setBlockAndData(region, p, cur)
        elif self.isFree(Block.mBlocks[cur.id.value].getMaterial()):
          discard self.setBlockAndData(region, p, FullBlock(id: Block.mLeaves.blockId, data: cast[uint8](self.megaLeafType and 0xff)))

proc placeSingleTrunkLeaves(self: MegaTreeFeature, region: BlockSource, pos: BlockPos, a2: int32) {.impl: "megatreefeature_placeSingleTrunkLeaves".} =
  for dx in -a2 .. a2:
    for dz in -a2 .. a2:
      if cast[uint32](dz * dz + dx * dx) <= cast[uint32](a2 * a2):
        let p = BlockPos(x: pos.x + dx, y: pos.y, z: pos.z + dz)
        if self.isFree(region.getMaterial(p)):
          discard self.setBlockAndData(region, p, FullBlock(id: Block.mLeaves.blockId, data: cast[uint8](self.megaLeafType and 0xff)))

proc getBaseHeight(self: MegaTreeFeature): int32 {.impl: "megatreefeature_getBaseHeight".} =
  self.baseHeight

proc getHeightInterval(self: MegaTreeFeature): int32 {.impl: "megatreefeature_getHeightInterval".} =
  self.heightInterval

proc getTrunkType(self: MegaTreeFeature): int32 {.impl: "megatreefeature_getTrunkType".} =
  self.megaTrunkType

proc getLeafType(self: MegaTreeFeature): int32 {.impl: "megatreefeature_getLeafType".} =
  self.megaLeafType

proc destruct(self: MegaTreeFeature) {.impl: "megatreefeature_destruct".} =
  discard
