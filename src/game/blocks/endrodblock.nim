import api

proc construct(self: EndRodBlock, name: string, id: int32) {.impl: "endrodblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(0xf)))
  Block_setVisualShape(self, Vec3(x: 0.30000001192092896'f32, y: 0, z: 0.30000001192092896'f32), Vec3(x: 0.699999988079071'f32, y: 0.6000000238418579'f32, z: 0.699999988079071'f32))
  self.setSolid(false)
  self.properties = BlockProperty(0x4000000)
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc mayPlace(self: EndRodBlock, region: BlockSource, pos: BlockPos): bool {.impl: "endrodblock_mayPlace".} =
  true

proc mayPlace(self: EndRodBlock, region: BlockSource, pos: BlockPos, face: int8): bool {.impl: "endrodblock_mayPlaceV2".} =
  true

proc getPlacementDataValue(self: EndRodBlock, entity: Entity, pos: BlockPos, face: int8, clickPos: Vec3, itemValue: int32): int32 {.impl: "endrodblock_getPlacementDataValue".} =
  let region = entity.getRegion()
  let f = int(face)
  const table = [1'u8, 0, 3, 2, 5, 4, 0, 0]
  var neighbor: FullBlock
  case f
  of 0: neighbor = region.getBlockAndData(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z))
  of 1: neighbor = region.getBlockAndData(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z))
  of 2: neighbor = region.getBlockAndData(BlockPos(x: pos.x, y: pos.y, z: pos.z + 1))
  of 3: neighbor = region.getBlockAndData(BlockPos(x: pos.x, y: pos.y, z: pos.z - 1))
  of 4: neighbor = region.getBlockAndData(BlockPos(x: pos.x + 1, y: pos.y, z: pos.z))
  of 5: neighbor = region.getBlockAndData(BlockPos(x: pos.x - 1, y: pos.y, z: pos.z))
  else: return 1
  let d = neighbor.data
  let isRod = Block.mBlocks[neighbor.id.value].blockId.value == Block.mEndRod.blockId.value
  case f
  of 0: (if d > 1 or not isRod: return 0)
  of 1: (if d > 1 or not isRod: return 1)
  of 2: (if (d and 0xfe) != 2 or not isRod: return 3)
  of 3: (if (d and 0xfe) != 2 or not isRod: return 2)
  of 4: (if (d and 0xfe) != 4 or not isRod: return 5)
  else: (if (d and 0xfe) != 4 or not isRod: return 4)
  int32(table[d])

proc shouldMirror(self: EndRodBlock, other: Block, otherAux: uint8, aux: uint8): bool {.impl: "endrodblock_shouldMirror".} =
  if other.blockId.value == Block.mEndRod.blockId.value and aux < 6:
    if ((3'u32 shr aux) and 1) == 0:
      if ((0xc'u32 shr aux) and 1) == 0:
        if (otherAux and 0xfe) == 4:
          return true
      elif (otherAux and 0xfe) == 2:
        return true
    elif otherAux < 2:
      return true
  false

proc mirror(self: EndRodBlock, aux: uint8): uint8 {.impl: "endrodblock_mirror".} =
  const opposite = [1'u8, 0, 3, 2, 5, 4, 0, 0]
  opposite[aux and 7]

proc neighborChanged(self: EndRodBlock, region: BlockSource, pos: BlockPos, neighborPos: BlockPos) {.impl: "endrodblock_neighborChanged".} =
  discard

proc animateTick(self: EndRodBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "endrodblock_animateTick".} =
  let level = region.getLevel2()
  let data = region.getData(pos)
  let dir = data and 7
  let one = 1'f32
  let fy = if dir != 0: (if dir == 1: one else: 0'f32) else: -1'f32
  let fxp = if dir == 5: one else: 0'f32
  let fz3 = if dir == 3: one else: 0'f32
  let c = 2.3283064365386963e-10
  let rx = float32(float64(random.genrand_int32()) * c)
  let ry = float32(float64(random.genrand_int32()) * c)
  let rz = float32(float64(random.genrand_int32()) * c)
  let ra = float32(float64(random.genrand_int32()) * c)
  let rb = float32(float64(random.genrand_int32()) * c)
  let s = (rb + -ra) * 0.4'f32 + 0.4'f32
  let fx = if dir == 4: -1'f32 else: fxp
  let fz = if dir == 2: -1'f32 else: fz3
  let at = Vec3(x: float32(pos.x) + 0.55'f32 + rx * -0.1'f32 + fx * s,
    y: float32(pos.y) + 0.55'f32 + ry * -0.1'f32 + fy * s,
    z: float32(pos.z) + 0.55'f32 + rz * -0.1'f32 + s * fz)
  let g = random.nextGaussianVec3()
  if random.genrand_int32() mod 5'u32 == 0:
    discard level.addParticle(ParticleType(0x28), at, Vec3(x: g.x * 0.005'f32, y: g.y * 0.005'f32, z: g.z * 0.005'f32), 0)

proc breaksFallingBlocks(self: EndRodBlock, aux: int32): bool {.impl: "endrodblock_breaksFallingBlocks".} =
  (aux and 6) != 0

proc canSurvive(self: EndRodBlock, region: BlockSource, pos: BlockPos): bool {.impl: "endrodblock_canSurvive".} =
  self.mayPlaceOn(region.getBlock(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)))

proc getVisualShape(self: EndRodBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "endrodblock_getVisualShape".} =
  var lo = Vec3(x: 0, y: 0, z: 0)
  var hi = Vec3(x: 0, y: 0, z: 0)
  self.shapeFromDirection(lo, hi, int32(region.getData(pos) and 7))
  bufferAABB.set(lo, hi)
  bufferAABB

proc shapeFromDirection(self: EndRodBlock, min: var Vec3, max: var Vec3, direction: int32) {.impl: "endrodblock_shapeFromDirection".} =
  if uint32(direction) < 6:
    if ((3'u32 shr uint32(direction)) and 1) == 0:
      if ((0xc'u32 shr uint32(direction)) and 1) != 0:
        min = Vec3(x: 0.375'f32, y: 0.375'f32, z: 0'f32)
        max = Vec3(x: 0.625'f32, y: 0.625'f32, z: 1'f32)
      else:
        min = Vec3(x: 0'f32, y: 0.375'f32, z: 0.375'f32)
        max = Vec3(x: 1'f32, y: 0.625'f32, z: 0.625'f32)
    else:
      min = Vec3(x: 0.375'f32, y: 0'f32, z: 0.375'f32)
      max = Vec3(x: 0.625'f32, y: 1'f32, z: 0.625'f32)

proc canStandOn(self: EndRodBlock, region: BlockSource, pos: BlockPos): bool {.impl: "endrodblock_canStandOn".} =
  true

proc addAABBs(self: EndRodBlock, region: BlockSource, pos: BlockPos, intersectTestBox: ptr AABB, shapes: var seq[AABB]) {.impl: "endrodblock_addAABBs".} =
  var lo = Vec3(x: 0, y: 0, z: 0)
  var hi = Vec3(x: 0, y: 0, z: 0)
  self.shapeFromDirection(lo, hi, int32(region.getData(pos) and 7))
  var box = initAABB()
  box.set(lo, hi)
  box.move(float32(pos.x), float32(pos.y), float32(pos.z))
  discard self.addAABB(box, intersectTestBox, shapes)

proc destruct(self: EndRodBlock) {.impl: "endrodblock_destruct".} =
  Block_destruct(self)
