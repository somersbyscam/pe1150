import gamemath
import api

func stateValue(st: BlockState, data: uint8): int32 =
  int32((uint32(data) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f)))

proc normalizedFlow(v: Vec3): Vec3 =
  let len = sqrt(v.z * v.z + v.x * v.x + v.y * v.y)
  if 9.999999747378752e-05'f32 <= len:
    let inv = 1'f32 / len
    Vec3(x: v.x * inv, y: v.y * inv, z: v.z * inv)
  else:
    Vec3(x: 0, y: 0, z: 0)

proc construct(self: LiquidBlock, name: string, id: int32, material: Material) {.impl: "liquidblock_construct".} =
  construct(Block(self), name, id, material)
  self.canBuildOver = true
  self.setSolid(false)
  self.renderLayer = BlockRenderLayer(int32(not material.isType(MaterialType(5))) or 2)
  self.properties = BlockProperty(0x2000000)
  self.canInstatick = true
  self.unk20 = true
  let t = self.material.getTranslucency()
  Block.mTranslucency[id and 0xff] = if 0.8'f32 < t: t else: 0.8'f32

proc trySpreadFire(self: LiquidBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "liquidblock_trySpreadFire".} =
  template rules: untyped = region.getLevel2().getGameRules()
  if not rules.getBool("dofiretick"):
    return
  if rules.hasRule("allowdestructiveobjects") and not rules.getBool("allowdestructiveobjects"):
    return
  if region.getTickQueue(pos)[].isInstaticking():
    return
  const offsets = [(1'i32, 0'i32, 0'i32), (-1'i32, 0'i32, 0'i32), (0'i32, 1'i32, 0'i32),
    (0'i32, -1'i32, 0'i32), (0'i32, 0'i32, 1'i32), (0'i32, 0'i32, -1'i32)]
  for i in 0 ..< 10:
    let x = pos.x - 1 + int32(random.genrand_int32() mod 3)
    let y = pos.y - 1 + int32(random.genrand_int32() mod 3)
    let z = pos.z - 1 + int32(random.genrand_int32() mod 3)
    let blk = Block.mBlocks[region.getBlockID(x, y, z).value]
    if blk != nil and blk.getMaterial().isFlammable():
      for o in offsets:
        if region.getBlockID(o[0] + x, o[1] + y, o[2] + z).value == 0:
          discard region.setBlock(x + o[0], y + o[1], z + o[2], Block.mFire.blockId, 3)
          return

proc getHeightFromData(T: typedesc[LiquidBlock], aux: int32): float32 {.impl: "liquidblock_getHeightFromData".} =
  let d = stateValue(Block.mStillWater.getBlockState(BlockStateBlockStates(0x15)), uint8(aux and 0xff))
  if d < 8:
    0.1111111119389534'f32 * float32(d + 1)
  else:
    0.1111111119389534'f32

proc mayPick(self: LiquidBlock, region: BlockSource, aux: int32, liquid: bool): bool {.impl: "liquidblock_mayPick".} =
  stateValue(self.getBlockState(BlockStateBlockStates(0x15)), uint8(aux and 0xff)) == 0 and liquid

proc shouldRenderFace(self: LiquidBlock, region: BlockSource, pos: BlockPos, face: int8, shape: AABB): bool {.impl: "liquidblock_shouldRenderFace".} =
  let mat = region.getMaterial(pos)
  if mat == self.material:
    return false
  if mat.isType(MaterialType(0x12)):
    return false
  if face == 1:
    return true
  Block_shouldRenderFace(self, region, pos, face, shape)

proc handleEntityInside(self: LiquidBlock, region: BlockSource, pos: BlockPos, entity: Entity, current: var Vec3) {.impl: "liquidblock_handleEntityInside".} =
  let flow = self.getFlow(region, pos)
  current.x = flow.x * 0.5'f32 + current.x
  current.y = flow.y * 0.5'f32 + current.y
  current.z = 0.5'f32 * flow.z + current.z

proc getFlow(self: LiquidBlock, region: BlockSource, pos: BlockPos): Vec3 {.impl: "liquidblock_getFlow".} =
  var mid = -1'i32
  let st = self.getBlockState(BlockStateBlockStates(0x15))
  if not (region.getMaterial(pos) != self.material):
    let d = stateValue(st, region.getData(pos))
    mid = if d < 8: d else: 0
  var f = Vec3(x: 0, y: 0, z: 0)
  for i in countdown(2'i32, -1'i32):
    let n = BlockPos(x: (if i == 2: -1'i32 else: 0'i32) + int32(i == 0) + pos.x, y: pos.y,
                     z: int32(i == -1) + (if i == 1: -1'i32 else: 0'i32) + pos.z)
    var diff = 0'i32
    var found = false
    if not (region.getMaterial(n) != self.material):
      let d = stateValue(st, region.getData(n))
      diff = (if d < 8: d else: 0) - mid
      found = true
    elif not region.getMaterial(n.x, n.y, n.z).getBlocksMotion():
      let under = BlockPos(x: n.x, y: n.y - 1, z: n.z)
      if not (region.getMaterial(under) != self.material):
        let d = stateValue(st, region.getData(under))
        diff = (if d > 7: 0'i32 else: d) + (8 - mid)
        found = true
    if found:
      f.x = f.x + float32((n.x - pos.x) * diff)
      f.y = f.y + float32((n.y - pos.y) * diff)
      f.z = f.z + float32((n.z - pos.z) * diff)
  if stateValue(st, region.getData(pos)) > 7:
    var buf = initAABB()
    let shape = self.getVisualShape(region, pos, buf, false)
    if self.shouldRenderFace(region, BlockPos(x: pos.x, y: pos.y, z: pos.z - 1), 2, shape) or
        self.shouldRenderFace(region, BlockPos(x: pos.x, y: pos.y, z: pos.z + 1), 3, shape) or
        self.shouldRenderFace(region, BlockPos(x: pos.x - 1, y: pos.y, z: pos.z), 4, shape) or
        self.shouldRenderFace(region, BlockPos(x: pos.x + 1, y: pos.y, z: pos.z), 5, shape) or
        self.shouldRenderFace(region, BlockPos(x: pos.x, y: pos.y + 1, z: pos.z - 1), 2, shape) or
        self.shouldRenderFace(region, BlockPos(x: pos.x, y: pos.y + 1, z: pos.z + 1), 3, shape) or
        self.shouldRenderFace(region, BlockPos(x: pos.x - 1, y: pos.y + 1, z: pos.z), 4, shape) or
        self.shouldRenderFace(region, BlockPos(x: pos.x + 1, y: pos.y + 1, z: pos.z), 5, shape):
      f = normalizedFlow(f)
      f.y = f.y + -6'f32
  normalizedFlow(f)

proc getTickDelay(self: LiquidBlock, region: BlockSource): int32 {.impl: "liquidblock_getTickDelay".} =
  if self.material.isType(MaterialType(5)):
    return 5
  if self.material.isType(MaterialType(6)):
    return if region.getDimensionConst().isUltraWarm(): 10 else: 30
  0

proc getBrightness(T: typedesc[LiquidBlock], region: BlockSource, pos: BlockPos): float32 {.impl: "liquidblock_getBrightness".} =
  let a = region.getBrightness(pos)
  let b = region.getBrightness(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z))
  maxss(a, b)

proc rndUnit(random: var Random): float32 =
  float32(float64(random.genrand_int32()) * 2.3283064365386963e-10)

proc animateTick(self: LiquidBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "liquidblock_animateTick".} =
  if self.material.isType(MaterialType(5)) and (random.genrand_int32() and 0xf) == 0:
    let d = uint32(stateValue(self.getBlockState(BlockStateBlockStates(0x15)), region.getData(pos)))
    if d - 1 < 7:
      region.getLevel2().playSound(LevelSoundEvent(0x4d), initVec3(pos), -1, EntityType(1), false, false)
  if self.material.isType(MaterialType(6)):
    if region.getBlockID(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z)).value == Block.mAir.blockId.value:
      var r = random.genrand_int32()
      if r == (r div 100) * 100:
        let px = rndUnit(random)
        let pz = rndUnit(random)
        discard region.getLevel2().addParticle(ParticleType.ptLava,
          Vec3(x: px + float32(pos.x), y: float32(pos.y) + 0.5'f32, z: pz + float32(pos.z)), Vec3(x: 0, y: 0, z: 0), 0)
        region.getLevel2().playSound(LevelSoundEvent(0x4e), initVec3(pos), -1, EntityType(1), false, false)
      r = random.genrand_int32()
      if r == (r div 0x32) * 0x32:
        region.getLevel2().playSound(LevelSoundEvent(0x4f), initVec3(pos), -1, EntityType(1), false, false)
  var buf = initAABB()
  let shape = self.getVisualShape(region, pos, buf, false)
  if self.material.isType(MaterialType(6)):
    let above = BlockPos(x: pos.x, y: pos.y + 1, z: pos.z)
    if region.getMaterial(above).isType(MaterialType(0)):
      if not region.isConsideredSolidBlock(above):
        let r = random.genrand_int32()
        if r == (r div 100) * 100:
          let px = rndUnit(random)
          let pz = rndUnit(random)
          discard region.getLevel2().addParticle(ParticleType.ptLava,
            Vec3(x: px + float32(pos.x), y: float32(pos.y) + shape.max.y, z: pz + float32(pos.z)), Vec3(x: 0, y: 0, z: 0), 0)
  let r = random.genrand_int32()
  if r == ((r div 5) and 0x3ffffffe'u32) * 5:
    let below = BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)
    let mat = region.getMaterial(BlockPos(x: pos.x, y: pos.y - 2, z: pos.z))
    if region.canProvideSupport(below, 1, BlockSupportType(2)) and not mat.getBlocksMotion() and not mat.isLiquid() and not mat.isLiquid():
      let px = rndUnit(random) + float32(pos.x)
      let pz = rndUnit(random) + float32(pos.z)
      let water = self.material.isType(MaterialType(5))
      discard region.getLevel2().addParticle(if water: ParticleType.ptDripWater else: ParticleType.ptDripLava,
        Vec3(x: px, y: float32(pos.y) + -1.0499999523162842'f32, z: pz), Vec3(x: 0, y: 0, z: 0), 0)

proc getSlopeAngle(T: typedesc[LiquidBlock], region: BlockSource, pos: BlockPos, material: Material): float32 {.impl: "liquidblock_getSlopeAngle".} =
  var flow: Vec3
  if material.isType(MaterialType(5)):
    flow = LiquidBlock(Block.mFlowingWater).getFlow(region, pos)
  elif material.isType(MaterialType(6)):
    flow = LiquidBlock(Block.mFlowingLava).getFlow(region, pos)
  if zfEq(flow.z, 0'f32) and zfEq(flow.x, 0'f32):
    return -1000'f32
  float32(float64(3.1415927'f32 * -0.5'f32) + arctan2(float64(flow.z), float64(flow.x)))

proc emitFizzParticle(self: LiquidBlock, region: BlockSource, pos: BlockPos) {.impl: "liquidblock_emitFizzParticle".} =
  if region.getPublicSource():
    let level = region.getLevel2()
    let a = rndUnit(level.getRandom())
    let b = rndUnit(level.getRandom())
    level.broadcastDimensionEvent(region, LevelEvent(0x3ec),
      Vec3(x: float32(pos.x) + 0.5'f32, y: float32(pos.y) + 0.5'f32, z: float32(pos.z) + 0.5'f32),
      ftoi((-b + a) * 800'f32 + 2600'f32), nil)
    for i in 0 ..< 8:
      let px = rndUnit(level.getRandom())
      let pz = rndUnit(level.getRandom())
      discard level.addParticle(ParticleType.ptSmoke,
        Vec3(x: float32(pos.x) + px, y: float32(pos.y) + 1.2000000476837158'f32, z: float32(pos.z) + pz), Vec3(x: 0, y: 0, z: 0), 0xfa)

proc getDepth(self: LiquidBlock, region: BlockSource, pos: BlockPos): int32 {.impl: "liquidblock_getDepth".} =
  if region.getMaterial(pos) != self.material:
    return -1
  stateValue(self.getBlockState(BlockStateBlockStates(0x15)), region.getData(pos))

proc getRenderedDepth(self: LiquidBlock, region: BlockSource, pos: BlockPos): int32 {.impl: "liquidblock_getRenderedDepth".} =
  if region.getMaterial(pos) != self.material:
    return -1
  let d = stateValue(self.getBlockState(BlockStateBlockStates(0x15)), region.getData(pos))
  if d < 8: d else: 0

proc solidify(self: LiquidBlock, region: BlockSource, pos: BlockPos, neighborPos: BlockPos): bool {.impl: "liquidblock_solidify".} =
  if neighborPos.y < pos.y:
    return false
  if not self.material.isType(MaterialType(6)):
    return false
  if not region.getMaterial(neighborPos).isType(MaterialType(5)):
    return false
  let depth = stateValue(self.getBlockState(BlockStateBlockStates(0x15)), region.getData(pos))
  if depth == 0:
    discard region.setBlockAndData(pos, FullBlock(id: Block.mObsidian.blockId, data: 0), 3, nil)
  else:
    if depth > 4:
      return false
    discard region.setBlockAndData(pos, FullBlock(id: Block.mCobblestone.blockId, data: 0), 3, nil)
  if not region.getTickQueue(pos)[].isInstaticking():
    self.emitFizzParticle(region, pos)
  true

proc checkIsPathable(self: LiquidBlock, entity: Entity, lastPathPos: BlockPos, pathPos: BlockPos): bool {.impl: "liquidblock_checkIsPathable".} =
  self.material != Material.getMaterial(MaterialType(6))

proc getMapColor(self: LiquidBlock, region: BlockSource, pos: BlockPos): Color {.impl: "liquidblock_getMapColor".} =
  if not self.material.isType(MaterialType(5)):
    return self.mapColor
  var sum = Color(r: 0, g: 0, b: 0, a: 0)
  var count = 0'f32
  for row in -1'i32 .. 1'i32:
    for col in -1'i32 .. 1'i32:
      let biome = region.tryGetBiome(BlockPos(x: pos.x + col, y: pos.y, z: pos.z + row))
      if biome != nil:
        sum.r = sum.r + biome.waterColor.r
        sum.g = sum.g + biome.waterColor.g
        sum.b = sum.b + biome.waterColor.b
        sum.a = sum.a + biome.waterColor.a
        count = count + 1'f32
  if zfEq(count, 0'f32):
    return sum
  let inv = 1'f32 / count
  Color(r: sum.r * inv * 0.44313729'f32, g: sum.g * inv * 0.51764709'f32, b: sum.b * inv, a: 0)

proc getMobToSpawn(self: LiquidBlock, region: BlockSource, pos: BlockPos): ptr MobSpawnerData {.impl: "liquidblock_getMobToSpawn".} =
  self.getTypeToSpawn(region, EntityType(0x2300), pos)

proc neighborChanged(self: LiquidBlock, region: BlockSource, pos: BlockPos, neighborPos: BlockPos) {.impl: "liquidblock_neighborChanged".} =
  discard self.solidify(region, pos, neighborPos)

proc onPlace(self: LiquidBlock, region: BlockSource, pos: BlockPos) {.impl: "liquidblock_onPlace".} =
  if self.solidify(region, pos, BlockPos(x: pos.x, y: pos.y, z: pos.z + 1)): return
  if self.solidify(region, pos, BlockPos(x: pos.x, y: pos.y, z: pos.z - 1)): return
  if self.solidify(region, pos, BlockPos(x: pos.x + 1, y: pos.y, z: pos.z)): return
  if self.solidify(region, pos, BlockPos(x: pos.x - 1, y: pos.y, z: pos.z)): return
  discard self.solidify(region, pos, BlockPos(x: pos.x, y: pos.y + 1, z: pos.z))

proc getColor(self: LiquidBlock, region: BlockSource, pos: BlockPos): int32 {.impl: "liquidblock_getColor".} =
  if not self.material.isType(MaterialType(5)):
    return -1
  proc wc(region: BlockSource, x, y, z: int32): Color =
    region.getBiome(BlockPos(x: x, y: y, z: z)).waterColor
  let c00 = wc(region, pos.x - 1, pos.y, pos.z - 1)
  let c10 = wc(region, pos.x, pos.y, pos.z - 1)
  let c20 = wc(region, pos.x + 1, pos.y, pos.z - 1)
  let c01 = wc(region, pos.x - 1, pos.y, pos.z)
  let c11 = wc(region, pos.x, pos.y, pos.z)
  let c21 = wc(region, pos.x + 1, pos.y, pos.z)
  let c02 = wc(region, pos.x - 1, pos.y, pos.z + 1)
  let c12 = wc(region, pos.x, pos.y, pos.z + 1)
  let c22 = wc(region, pos.x + 1, pos.y, pos.z + 1)
  const k = 0.1111111119389534'f32

  Color(r: ((c22.r + (c12.r + (c02.r + (c21.r + (c11.r + (c01.r + (c20.r + c00.r))))))) + c10.r) * k,
        g: ((c22.g + (c12.g + (c02.g + (c21.g + (c11.g + (c01.g + (c20.g + c00.g))))))) + c10.g) * k,
        b: ((c22.b + (c12.b + (c02.b + (c21.b + (c11.b + (c01.b + (c20.b + c00.b))))))) + c10.b) * k,
        a: ((c22.a + (c12.a + (c02.a + (c21.a + (c11.a + (c01.a + (c20.a + c00.a))))))) + c10.a) * k).toARGB()

proc getResourceCount(self: LiquidBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "liquidblock_getResourceCount".} =
  0

proc getResource(self: LiquidBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "liquidblock_getResource".} =
  0

proc getAABB(self: LiquidBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, aux: int32, isClipping: bool, clipData: int32): AABB {.impl: "liquidblock_getAABB".} =
  if not isClipping:
    return AABB(empty: true)
  bufferAABB.set(Vec3(x: 0, y: 0, z: 0), Vec3(x: 1, y: 1, z: 1))
  bufferAABB.move(initVec3(pos))
  bufferAABB

proc destruct(self: LiquidBlock) {.impl: "liquidblock_destruct".} =
  Block_destruct(self)
