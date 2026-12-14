import game/entity/entitytypes
import api

template stateGet(st: BlockState, data: untyped): uint32 =
  (uint32(uint8(data)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

proc fillPortal(shape: PortalShape) =
  var i = 0'i32
  while true:
    let base = shape.bottomLeft.relative(cast[int8](shape.rightDir), i)
    var j = 0'i32
    while j < shape.height:
      discard shape.region.setBlockAndData(BlockPos(x: base.x, y: base.y + j, z: base.z),
        Block.mPortal.blockId, uint8(shape.axis and 0xff), 2, nil)
      inc j
    inc i
    if i >= shape.width:
      break

proc getAxis(T: typedesc[PortalBlock], a0: int32): uint32 {.impl: "portalblock_getAxis".} =
  stateGet(Block.mPortal.getBlockState(BlockStateBlockStates(3)), a0 and 0xff)

proc construct(self: PortalBlock, name: string, id: int32) {.impl: "portalblock_construct".} =
  construct(HalfTransparentBlock(self), name, id, Material.getMaterial(MaterialType(0x19)), false)
  Block_setTicking(self, true)
  self.setSolid(false)
  self.properties = BlockProperty(0x1000800)
  self.unk20 = true

proc mayPick(self: PortalBlock, a0: BlockSource, a1: int32, a2: bool): bool {.impl: "portalblock_mayPick".} =
  cast[int32](a0.getLevel2().getLevelData().getGameType()) == 1

proc onRemove(self: PortalBlock, a0: BlockSource, a1: BlockPos) {.impl: "portalblock_onRemove".} =
  a0.getLevel2().getPortalForcer().removePortalRecord(a0, a1)
  Block_onRemove(self, a0, a1)

proc tick(self: PortalBlock, a0: BlockSource, a1: BlockPos, a2: var Random) {.impl: "portalblock_tick".} =
  Block_tick(self, a0, a1, a2)
  let dimension = a0.getDimensionConst()
  if not dimension.isNaturalDimension():
    return
  if not a0.getLevel2().getGameRules().getBool(GameRules.DO_MOB_SPAWNING):
    return
  let u = a2.genrand_int32()
  let difficulty = int32(dimension.getLevelConst().getDifficulty())
  if difficulty == 3:
    if 2 < u mod 2000:
      return
  else:
    if difficulty != 2:
      return
    if 1 < u mod 2000:
      return
  var y = a1.y
  while true:
    let ok = a0.canProvideSupport(BlockPos(x: a1.x, y: y, z: a1.z), 1, BlockSupportType(2))
    if y < 1 or ok:
      break
    dec y
  if 0 < y and not a0.isSolidBlockingBlock(a1.x, y + 1, a1.z):
    let v = Vec3(x: float32(a1.x) + 0.5'f32, y: float32(y) + 1.1'f32, z: float32(a1.z) + 0.5'f32)
    let spawner = a0.getLevel2().getSpawner()
    var id: EntityDefinitionIdentifier
    id.construct(GlobalScope.entityTypeToString(EntityType(0x10b24), EntityTypeNamespaceRules(1)))
    discard spawner[].spawnMob(a0, id, nil, v, false, true, false)

proc animateTick(self: PortalBlock, a0: BlockSource, a1: BlockPos, a2: var Random) {.impl: "portalblock_animateTick".} =
  let level = a0.getLevel2()
  let r = a2.genrand_int32()
  if r == (r div 5 and 0x3ffffffe'u32) * 5:
    level.playSound(LevelSoundEvent(0x4c), initVec3(a1), -1, EntityType(1), false, false)
  for i in 0 ..< 0x28:
    let x0 = a1.x
    let r1 = a2.genrand_int32()
    let y0 = a1.y
    let r2 = a2.genrand_int32()
    let z0 = a1.z
    let r3 = a2.genrand_int32()
    let r4 = a2.genrand_int32()
    let r5 = a2.genrand_int32()
    let r6 = a2.genrand_int32()
    let r7 = a2.genrand_int32()
    let fs = float32(cast[int32](r7 and 1) * 2 - 1)
    var px, pz, dx, dz: float32
    if a0.getBlockID(BlockPos(x: a1.x - 1, y: a1.y, z: a1.z)).value == self.blockId.value or
        a0.getBlockID(BlockPos(x: a1.x + 1, y: a1.y, z: a1.z)).value == self.blockId.value:
      px = float32(float64(r1) * 2.3283064365386963e-10) + float32(x0)
      pz = fs * 0.25'f32 + 0.5'f32 + float32(a1.z)
      dx = (float32(float64(r4) * 2.3283064365386963e-10) + -0.5'f32) * 0.5'f32
      let t = float32(float64(a2.genrand_int32()) * 2.3283064365386963e-10)
      dz = (t + t) * fs
    else:
      pz = float32(float64(r3) * 2.3283064365386963e-10) + float32(z0)
      px = fs * 0.25'f32 + 0.5'f32 + float32(a1.x)
      dz = (float32(float64(r6) * 2.3283064365386963e-10) + -0.5'f32) * 0.5'f32
      let t = float32(float64(a2.genrand_int32()) * 2.3283064365386963e-10)
      dx = (t + t) * fs
    let dy = (float32(float64(r5) * 2.3283064365386963e-10) + -0.5'f32) * 0.5'f32
    let py = float32(float64(r2) * 2.3283064365386963e-10) + float32(y0)
    discard level.addParticle(ParticleType(0x14), Vec3(x: px, y: py, z: pz), Vec3(x: dx, y: dy, z: dz), 0)

proc getVisualShape(self: PortalBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "portalblock_getVisualShape".} =
  var axis = stateGet(Block.mPortal.getBlockState(BlockStateBlockStates(3)), region.getData(pos))
  if axis == 0:
    axis = 1
    if region.getBlockID(BlockPos(x: pos.x - 1, y: pos.y, z: pos.z)).value != self.blockId.value:
      if region.getBlockID(BlockPos(x: pos.x + 1, y: pos.y, z: pos.z)).value != self.blockId.value:
        axis = 2
  let hx = if axis != 1: 0.125'f32 else: 0.5'f32
  let hz = if axis != 2: 0.125'f32 else: 0.5'f32
  bufferAABB.set(0.5'f32 - hx, 0'f32, 0.5'f32 - hz, hx + 0.5'f32, 1'f32, hz + 0.5'f32)
  bufferAABB

proc getAABB(self: PortalBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, aux: int32, isClipping: bool, clipData: int32): AABB {.impl: "portalblock_getAABB".} =
  if not isClipping:
    return AABB.EMPTY
  bufferAABB.set(Vec3.ZERO, Vec3.ONE)
  bufferAABB.move(initVec3(pos))
  bufferAABB

proc entityInside(self: PortalBlock, a0: BlockSource, a1: BlockPos, a2: Entity) {.impl: "portalblock_entityInside".} =
  if a2.ride.isNil:
    if not a2.isRide():
      if a2.canChangeDimensions():
        a2.handleInsidePortal(a1)

proc neighborChanged(self: PortalBlock, a0: BlockSource, a1: BlockPos, a2: BlockPos) {.impl: "portalblock_neighborChanged".} =
  let axis = stateGet(Block.mPortal.getBlockState(BlockStateBlockStates(3)), a0.getData(a1))
  if axis == 2 or axis == 1:
    var shape: PortalShape
    shape.construct(a0, a1, int32(axis))
    if not shape.isValid() or shape.numPortalBlocks < shape.height * shape.width:
      if axis == 2:
        discard a0.setBlock(a1, BlockID.AIR, 3)
      else:
        discard a0.setBlock(a1.x, a1.y, a1.z, BlockID.AIR, 3)

proc getResourceCount(self: PortalBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "portalblock_getResourceCount".} =
  0

proc trySpawnPortal(self: PortalBlock, region: BlockSource, pos: BlockPos): bool {.impl: "portalblock_trySpawnPortal".} =
  if int32(region.getLevel2().getLevelData().getGenerator()) == 0:
    return false
  var shape: PortalShape
  shape.construct(region, pos, 1)
  if shape.isValid() and shape.numPortalBlocks == 0:
    fillPortal(shape)
    discard region.getLevel2().getPortalForcer().addPortalRecord(region, pos.x, pos.y, pos.z, 1, 0)
    return true
  var other: PortalShape
  other.construct(region, pos, 2)
  if not other.isValid() or other.numPortalBlocks != 0:
    return false
  fillPortal(other)
  discard region.getLevel2().getPortalForcer().addPortalRecord(region, pos.x, pos.y, pos.z, 0, 1)
  true

proc asItemInstance(self: PortalBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "portalblock_asItemInstance".} =
  initItemInstance()

proc isWaterBlocking(self: PortalBlock): bool {.impl: "portalblock_isWaterBlocking".} =
  true

proc destruct(self: PortalBlock) {.impl: "portalblock_destruct".} =
  Block_destruct(self)
