import api
import game/entity/entitytypes

template stateGet(st: BlockState, data: untyped): uint32 =
  (uint32(uint8(data)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

proc construct(self: PumpkinBlock, name: string, id: int32, a2: bool) {.impl: "pumpkinblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(0x18)))
  self.lit = a2
  self.properties = BlockProperty(0x2200000)

proc getPlacementDataValue(self: PumpkinBlock, a0: Entity, a1: BlockPos, a2: int8, a3: Vec3, a4: int32): int32 {.impl: "pumpkinblock_getPlacementDataValue".} =
  let rot = a0.getRotation()
  let f = rot.y * 0.011111111380159855'f32 + 2.5'f32
  let i = ftoi(f)
  let st = self.getBlockState(BlockStateBlockStates(0xc))
  discard st.getMask()
  let fl = cast[uint32](i -% int32(f < float32(i)))
  cast[int32](((fl and 3) shl ((st.endBit + 1 - st.numBits) and 0x1f)) and 0xff)

proc asItemInstance(self: PumpkinBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "pumpkinblock_asItemInstance".} =
  initItemInstance(if self.lit: Block.mLitPumpkin else: Block.mPumpkin)

proc dispense(self: PumpkinBlock, region: BlockSource, container: Container, slot: int32, pos: Vec3, face: int8): bool {.impl: "pumpkinblock_dispense".} =
  if region.getBlock(initBlockPos(pos)).isType(Block.mAir):
    if self.canDispense(region, pos, 0):
      if region.setBlockAndData(initBlockPos(pos), Block.mPumpkin.blockId, 0, 3, nil):
        container.removeItem(slot, 1)
        region.getLevel2().broadcastLevelEvent(LevelEvent(1000), pos, 1000, nil)
        return true
  region.getLevel2().broadcastLevelEvent(LevelEvent(0x3e9), pos, 0x4b0, nil)
  true

proc canDispense(self: PumpkinBlock, region: BlockSource, vec: Vec3, a2: int8): bool {.impl: "pumpkinblock_canDispense".} =
  let snow = BlockPatternBuilder.start(region)
  discard snow.aisle(3, @["~", "#", "#"]).define('~', Block.mAir.blockId, nil).define('#', Block.mSnow.blockId, nil).build()
  if snow.isReadyForMatch():
    if snow.match(initBlockPos(vec), 0, 0).matched:
      return true
  let iron = BlockPatternBuilder.start(region)
  discard iron.aisle(3, @["~ ~", "###", "~#~"]).define('~', Block.mAir.blockId, nil).define('#', Block.mIronBlock.blockId, nil).build()
  if not iron.isReadyForMatch():
    return false
  iron.match(initBlockPos(vec)).matched

proc golemPumpkinTester(self: PumpkinBlock, region: BlockSource, pos: BlockPos, blockId: BlockID): bool {.impl: "pumpkinblock_golemPumpkinTester".} =
  blockId.value == Block.mPumpkin.blockId.value or blockId.value == Block.mLitPumpkin.blockId.value

proc canSpawnGolem(self: PumpkinBlock, region: BlockSource, pos: BlockPos): bool {.impl: "pumpkinblock_canSpawnGolem".} =
  let self {.cursor.} = self
  let tester = proc (a0: BlockSource, a1: BlockPos, a2: BlockID): bool {.closure, raises: [].} =
    self.golemPumpkinTester(a0, a1, a2)
  let snow = BlockPatternBuilder.start(region)
  discard snow.aisle(3, @["^", "#", "#"]).define('^', Block.mPumpkin.blockId, tester).define('#', Block.mSnow.blockId, nil).build()
  if snow.isReadyForMatch():
    let m = snow.match(pos, 0, 0)
    if m.matched:
      let x = m.center.x + 0.5'f32
      let z = 0.5'f32 + m.center.z
      var y = 0.05'f32
      if cast[uint8](m.up - 1) < 5'u8:
        y = cast[float32](0x40033333'u32)
      y = y + m.center.y
      let entity = EntityFactory.createSpawnedEntity(initEntityDefinitionIdentifier(EntityType(0x315)), nil, Vec3(x: x, y: y, z: z), Vec2.ZERO)
      if entity != nil:
        snow.replaceBlocks(' ', m, BlockID.AIR, false)
        discard region.getLevel2().addEntity(region, entity)
        return true
  let iron = BlockPatternBuilder.start(region)
  discard iron.aisle(3, @["~^~", "###", "~#~"]).define('~', Block.mAir.blockId, nil).define('^', Block.mPumpkin.blockId, tester).define('#', Block.mIronBlock.blockId, nil).build()
  if not iron.isReadyForMatch():
    return false
  let m = iron.match(pos)
  if not m.matched:
    return false
  var at = m.center
  if cast[uint8](m.up - 1) < 5'u8:
    at.y = at.y + 2'f32
  let identifier = initEntityDefinitionIdentifier("minecraft", GlobalScope.entityTypeToString(EntityType(0x314), EntityTypeNamespaceRules(0)), "minecraft:from_player")
  let entity = EntityFactory.createSpawnedEntity(identifier, nil, at, Vec2.ZERO)
  if entity == nil:
    return false
  if (cast[uint8](m.forward) and 0xfe'u8) == 2'u8:
    let mob = Mob(entity)
    mob.yBodyRot = mob.yBodyRot + 90'f32
  iron.replaceBlocks(' ', m, BlockID.AIR, false)
  discard region.getLevel2().addEntity(region, entity)
  true

proc getVariant(self: PumpkinBlock, a0: int32): int32 {.impl: "pumpkinblock_getVariant".} =
  typeof(result)(ord(self.lit))

proc getMappedFace(self: PumpkinBlock, a0: int8, a1: int32): int32 {.impl: "pumpkinblock_getMappedFace".} =
  let st = self.getBlockState(BlockStateBlockStates(0xc))
  let face = cast[uint8](a0)
  if face < 6:
    let dir = stateGet(st, a1 and 0xff)
    case face
    of 2:
      if dir == 2: return 3
    of 3:
      if dir == 0: return 3
    of 4:
      if dir == 1: return 3
    of 5:
      if dir == 3: return 3
    else:
      return 1
  2

proc onPlace(self: PumpkinBlock, a0: BlockSource, a1: BlockPos) {.impl: "pumpkinblock_onPlace".} =
  Block_onPlace(self, a0, a1)
  discard self.canSpawnGolem(a0, a1)

proc mayPlace(self: PumpkinBlock, a0: BlockSource, a1: BlockPos): bool {.impl: "pumpkinblock_mayPlace".} =
  let id = a0.getBlockID(a1).value
  if id != 0:
    if not Block.mBlocks[id].material.isReplaceable():
      return false
  a0.canProvideSupport(BlockPos(x: a1.x, y: a1.y - 1, z: a1.z), 1, BlockSupportType(2))

proc destruct(self: PumpkinBlock) {.impl: "pumpkinblock_destruct".} =
  Block_destruct(self)
