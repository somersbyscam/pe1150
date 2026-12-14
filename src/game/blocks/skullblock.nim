import api

template stateGet(st: BlockState, data: untyped): uint32 =
  (uint32(uint8(data)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

template circuitCreate(system: ptr CircuitSystem, pos: BlockPos, region: BlockSource, dir: int8, T: typedesc, make: untyped, typeId: uint64): untyped =
  block:
    var r: BaseCircuitComponent
    if not system.lockGraph:
      r = system[].createComponent(pos, dir, make)
      if r != nil and region != nil:
        r.chunkPos = region.placeChunkPos
    else:
      r = system.sceneGraph.getComponent(pos, typeId)
      if r.isNil:
        r = system.sceneGraph.getFromPendingAdd(pos, typeId)
    T(r)

proc installSkullCircuit(region: BlockSource, pos: BlockPos) =
  if not region.getLevel2().isClientSide():
    let system = region.getDimension2().getCircuitSystem()
    let c = circuitCreate(system, pos, region, 0, ConsumerComponent, newConsumerComponent(), 0x43534343'u64)
    if not c.isNil:
      c.acceptHalfPulse = true

proc skullDrop(be: BlockEntity): ItemInstance =
  if be == nil or not be.isType(betSkull):
    return initItemInstance()
  let kind = SkullBlockEntity(be).getSkullType()
  if kind < 0 or kind >= 6:
    return initItemInstance()
  initItemInstance(int32(Item.mSkull.id), 1, kind)

proc construct(self: SkullBlock, name: string, id: int32) {.impl: "skullblock_construct".} =
  construct(EntityBlock(self), name, id, Material.getMaterial(MaterialType(0xf)))
  Block_setVisualShape(self, Vec3(x: 0.25'f32, y: 0'f32, z: 0.25'f32), Vec3(x: 0.75'f32, y: 0.5'f32, z: 0.75'f32))
  self.setSolid(false)
  self.blockEntityType = BlockEntityType(6)
  self.properties = BlockProperty(0x2000000)
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc mayPlace(self: SkullBlock, a0: BlockSource, a1: BlockPos): bool {.impl: "skullblock_mayPlace".} =
  Block_mayPlace(self, a0, a1)

proc getTypeDescriptionId(T: typedesc[SkullBlock], a0: int32): string {.impl: "skullblock_getTypeDescriptionId".} =
  let names = ["skeleton", "wither", "zombie", "char", "creeper", "dragon"]
  let v = stateGet(Block.mSkull.getBlockState(BlockStateBlockStates(0x18)), a0 and 0xff)
  names[if v < 6: int(v) else: 0]

proc asItemInstance(self: SkullBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "skullblock_asItemInstance".} =
  skullDrop(region.getBlockEntity(pos))

proc getVisualShape(self: SkullBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "skullblock_getVisualShape".} =
  case stateGet(self.getBlockState(BlockStateBlockStates(0xf)), region.getData(pos))
  of 2: bufferAABB.set(0.25'f32, 0.25'f32, 0.5'f32, 0.75'f32, 0.75'f32, 1'f32)
  of 3: bufferAABB.set(0.25'f32, 0.25'f32, 0'f32, 0.75'f32, 0.75'f32, 0.5'f32)
  of 4: bufferAABB.set(0.5'f32, 0.25'f32, 0.25'f32, 1'f32, 0.75'f32, 0.75'f32)
  of 5: bufferAABB.set(0'f32, 0.25'f32, 0.25'f32, 0.5'f32, 0.75'f32, 0.75'f32)
  else: bufferAABB.set(0.25'f32, 0'f32, 0.25'f32, 0.75'f32, 0.5'f32, 0.75'f32)
  bufferAABB

proc canBeSilkTouched(self: SkullBlock): bool {.impl: "skullblock_canBeSilkTouched".} =
  false

proc getSpawnResourcesAuxValue(self: SkullBlock, aux: uint8): uint8 {.impl: "skullblock_getSpawnResourcesAuxValue".} =
  typeof(result)(aux)

proc witherSkullTester(self: SkullBlock, region: BlockSource, pos: BlockPos, blockId: BlockID): bool {.impl: "skullblock_witherSkullTester".} =
  if blockId.value != Block.mSkull.blockId.value:
    return false
  let be = region.getBlockEntity(pos)
  if be.isNil:
    return false
  SkullBlockEntity(be).getSkullType() == 1

proc spawnResources(self: SkullBlock, a0: BlockSource, a1: BlockPos, a2: int32, a3: float32, a4: int32) {.impl: "skullblock_spawnResources".} =
  discard

proc getResource(self: SkullBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "skullblock_getResource".} =
  int32(Item.mSkull.id)

proc onLoaded(self: SkullBlock, a0: BlockSource, a1: BlockPos) {.impl: "skullblock_onLoaded".} =
  installSkullCircuit(a0, a1)

proc updatedDragonCircuit(self: SkullBlock, region: BlockSource, pos: BlockPos) {.impl: "skullblock_updatedDragonCircuit".} =
  installSkullCircuit(region, pos)

proc onPlace(self: SkullBlock, a0: BlockSource, a1: BlockPos) {.impl: "skullblock_onPlace".} =
  Block_onPlace(self, a0, a1)
  installSkullCircuit(a0, a1)

proc playerWillDestroy(self: SkullBlock, player: Player, pos: BlockPos, aux: int32): bool {.impl: "skullblock_playerWillDestroy".} =
  if player.abilities.getBool(Abilities.INSTABUILD):
    let region = player.getRegion()
    let fb = region.getBlockAndData(pos)
    let st = self.getBlockState(BlockStateBlockStates(0x17))
    let data = uint8(not st.getMask() and 0xff) and fb.data or uint8((1'u32 shl ((st.endBit + 1 - st.numBits) and 0x1f)) and 0xff)
    discard region.setBlockAndData(pos, FullBlock(id: fb.id, data: data), 2, nil)
  Block_playerWillDestroy(self, player, pos, aux)

proc onRemove(self: SkullBlock, a0: BlockSource, a1: BlockPos) {.impl: "skullblock_onRemove".} =
  if not a0.getLevel2().isClientSide():
    let fb = a0.getBlockAndData(a1)
    if not self.getBlockState(BlockStateBlockStates(0x17)).getBool(fb.data):
      let be = a0.getBlockEntity(a1)
      let drop = skullDrop(be)
      if not drop.isNull():
        discard self.popResource(a0, a1, drop)
    a0.getDimension2().getCircuitSystem()[].removeComponents(a1)
    Block_onRemove(self, a0, a1)

proc checkMobSpawn(self: SkullBlock, level: Level, region: BlockSource, pos: BlockPos, a3: SkullBlockEntity) {.impl: "skullblock_checkMobSpawn".} =
  let self {.cursor.} = self
  if a3.getSkullType() != 1 or pos.y <= 1:
    return
  if int32(level.getDifficulty()) == 0 or level.isClientSide():
    return
  let tester = proc (a0: BlockSource, a1: BlockPos, a2: BlockID): bool {.closure, raises: [].} =
    self.witherSkullTester(a0, a1, a2)
  let builder = BlockPatternBuilder.start(region)
  discard builder.aisle(3, @["^^^", "###", "~#~"]).define('^', Block.mSkull.blockId, tester).define('#', Block.mSoulSand.blockId, nil).define('~', Block.mAir.blockId, nil).build()
  if not builder.isReadyForMatch():
    return
  let m = builder.match(pos)
  if not m.matched:
    return
  let at = Vec3(x: m.center.x + 0.5'f32, y: m.center.y + 0.05'f32, z: 0.5'f32 + m.center.z)
  let spawner = region.getLevel2().getSpawner()
  let mob = spawner[].spawnMob(region, initEntityDefinitionIdentifier(EntityType(0x10b34)), nil, at, false, true, false)
  if mob == nil:
    return
  if (cast[uint8](m.forward) and 0xfe'u8) == 2'u8:
    mob.yBodyRot = mob.yBodyRot + 90'f32
  mob.resetAttributes()
  builder.replaceBlocks(' ', m, BlockID.AIR, true)
  WitherBoss(mob).awardSpawnWitherAchievement()
  let random = addr level.getRandom()
  for i in 0 ..< 0x78:
    let fx = float32(float64(random[].genrand_int32()) * 2.3283064365386963e-10)
    let fy = float32(float64(random[].genrand_int32()) * 2.3283064365386963e-10)
    let fz = float32(float64(random[].genrand_int32()) * 2.3283064365386963e-10)
    let spread = fy * cast[float32](0x4079999a'u32)
    discard level.addParticle(ParticleType(0xd), Vec3(x: fx + at.x, y: (at.y + -2'f32) + spread, z: fz + at.z), Vec3.ZERO, 0)

proc buildDescriptionName(self: SkullBlock, aux: uint8): string {.impl: "skullblock_buildDescriptionName".} =
  var s = self.descriptionId
  s = "item" & s.substr(4)
  s.add "."
  s.add SkullBlock.getTypeDescriptionId(int32(aux))
  s.add ".name"
  I18n.get(s)

proc getPlacementDataValue(self: SkullBlock, a0: Entity, a1: BlockPos, a2: int8, a3: Vec3, a4: int32): int32 {.impl: "skullblock_getPlacementDataValue".} =
  let f = a0.getRotation().y * 0.011111111'f32 + 2.5'f32
  var t = ftoi(f)
  if f < float32(t):
    t = t -% 1
  let quadrant = t and 3
  let noDrop = self.getBlockState(BlockStateBlockStates(0x17)).getBool(uint8(a4 and 0xff))
  let ds = self.getBlockState(BlockStateBlockStates(0x17))
  var r = uint32(noDrop) shl ((ds.endBit + 1 - ds.numBits) and 0x1f)
  let face = self.getBlockState(BlockStateBlockStates(0xf))
  let shift = (face.endBit + 1 - face.numBits) and 0x1f
  var bits: uint32
  if quadrant == 3:
    bits = 4'u32 shl shift
    r = (face.getMask() xor 0xff'u32) and r
  else:
    let v = if quadrant == 1: 5'u32 elif quadrant == 2: 3'u32 else: 2'u32
    bits = v shl shift
    r = r and not face.getMask() and 0xff'u32
  int32((r or bits) and 0xff)

proc destruct(self: SkullBlock) {.impl: "skullblock_destruct".} =
  Block_destruct(self)
