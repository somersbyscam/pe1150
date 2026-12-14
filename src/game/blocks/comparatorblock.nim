import api
import game/blocks/blockstypes

proc construct(self: ComparatorBlock, name: string, id: int32, on: bool) {.impl: "comparatorblock_construct".} =
  construct(EntityBlock(self), name, id, Material.getMaterial(MaterialType(0xf)))
  self.blockEntityType = BlockEntityType(0xc)
  Block_setVisualShape(self, Vec3(x: 0, y: 0, z: 0), Vec3(x: 1'f32, y: 0.125'f32, z: 1'f32))
  self.renderLayer = BlockRenderLayer(9)
  self.properties = BlockProperty(0x2000000)
  self.setSolid(false)
  self.on = on
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc getVariant(self: ComparatorBlock, aux: int32): int32 {.impl: "comparatorblock_getVariant".} =
  int32(self.on)

proc shouldRenderFace(self: ComparatorBlock, region: BlockSource, pos: BlockPos, face: int8, shape: AABB): bool {.impl: "comparatorblock_shouldRenderFace".} =
  cast[uint8](face) > 1

proc findCapacitor(system: ptr CircuitSystem, pos: BlockPos): BaseCircuitComponent =
  result = system.sceneGraph.getComponent(pos, 0x4d434352'u64)
  if result.isNil:
    result = system.sceneGraph.getFromPendingAdd(pos, 0x4d434352'u64)

proc use(self: ComparatorBlock, player: Player, pos: BlockPos): bool {.impl: "comparatorblock_use".} =
  let region = player.getRegion()
  var data = region.getData(pos)
  let subtract = stateBool(self, 0x1b, data)
  let powered = stateBool(self, 0x1c, data)
  let sub = self.getBlockState(BlockStateBlockStates(0x1b))
  data = uint8(not sub.getMask() and uint32(data) and 0xff) or blockStateShift(sub, uint32(not subtract))
  if not region.getLevel2().isClientSide():
    let system = region.getDimension2().getCircuitSystem()
    let c = findCapacitor(system, pos)
    if c != nil:
      system.lockGraph = true
      let strength = c.getStrength()
      let pw = self.getBlockState(BlockStateBlockStates(0x1c))
      data = uint8(not pw.getMask() and uint32(data) and 0xff) or blockStateShift(pw, uint32(powered or 0 < strength))
      ComparatorCapacitor(c).setMode(ComparatorCapacitorMode(int32(not subtract)))
      self.refreshOutputState(region, pos, c.getStrength())
      system.lockGraph = false
  region.getLevel2().broadcastDimensionEvent(region, LevelEvent(0xdac), initVec3(pos), (if subtract: 500'i32 else: 0x226'i32), nil)
  discard region.setBlockAndData(pos, FullBlock(id: self.blockId, data: data), 3, player)
  true

proc refreshOutputState(self: ComparatorBlock, region: BlockSource, pos: BlockPos, strength: int32) {.impl: "comparatorblock_refreshOutputState".} =
  let data = region.getData(pos)
  let system = region.getDimension2().getCircuitSystem()
  let c = findCapacitor(system, pos)
  if c.isNil:
    return
  system.lockGraph = true
  let cap = ComparatorCapacitor(c)
  let old = cap.getOldStrength()
  if old == strength and cap.isSubtractMode():
    system.lockGraph = false
    return
  let pw = self.getBlockState(BlockStateBlockStates(0x1c))
  if strength == 0 and 0 < old:
    discard region.setBlockAndData(pos, Block.mUnpoweredComparator.blockId, uint8(not pw.getMask() and uint32(data) and 0xff), 3, nil)
  elif 0 < strength and old == 0:
    discard region.setBlockAndData(pos, Block.mPoweredComparator.blockId, uint8(not pw.getMask() and uint32(data) and 0xff) or uint8(blockStateShift(pw, 1) and 0xff), 3, nil)
  let be = region.getBlockEntity(pos)
  if be != nil and int32(be.getType()) == 0xc:
    ComparatorBlockEntity(be).setOutputSignal(strength)
  system.lockGraph = false

proc isInteractiveBlock(self: ComparatorBlock): bool {.impl: "comparatorblock_isInteractiveBlock".} =
  true

proc onRedstoneUpdate(self: ComparatorBlock, region: BlockSource, pos: BlockPos, strength: int32, isFirstTime: bool) {.impl: "comparatorblock_onRedstoneUpdate".} =
  if not region.getLevel2().isClientSide():
    self.refreshOutputState(region, pos, strength)

proc onPlace(self: ComparatorBlock, region: BlockSource, pos: BlockPos) {.impl: "comparatorblock_onPlace".} =
  Block_onPlace(self, region, pos)
  self.installCircuit(region, pos, false)

proc installCircuit(self: ComparatorBlock, region: BlockSource, pos: BlockPos, loading: bool) {.impl: "comparatorblock_installCircuit".} =
  if not region.getLevel2().isClientSide():
    let face = Direction.DIRECTION_FACING[int(stateValue(self, 0xc, region.getData(pos)))]
    let system = region.getDimension2().getCircuitSystem()
    let c = createCircuit(system, pos, region, face, ComparatorCapacitor, newComparatorCapacitor(), 0x4d434352'u64)
    if c != nil:
      if loading:
        let be = region.getBlockEntity(pos)
        if be != nil and int32(be.getType()) == 0xc:
          let v = ComparatorBlockEntity(be).getOutputSignal()
          c.oldStrength = v
          c.rearAnalogStrength = v
          c.setStrength(v)
      c.allowAttachments(true)
      c.setMode(ComparatorCapacitorMode(int32(stateBool(self, 0x1b, region.getData(pos)))))

proc onLoaded(self: ComparatorBlock, region: BlockSource, pos: BlockPos) {.impl: "comparatorblock_onLoaded".} =
  self.installCircuit(region, pos, true)

proc mayPlace(self: ComparatorBlock, region: BlockSource, pos: BlockPos): bool {.impl: "comparatorblock_mayPlace".} =
  if not region.canProvideSupport(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z), 1, BlockSupportType(2)):
    return false
  Block_mayPlace(self, region, pos)

proc canSurvive(self: ComparatorBlock, region: BlockSource, pos: BlockPos): bool {.impl: "comparatorblock_canSurvive".} =
  if not region.canProvideSupport(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z), 1, BlockSupportType(2)):
    return false
  Block_canSurvive(self, region, pos)

proc getPlacementDataValue(self: ComparatorBlock, entity: Entity, pos: BlockPos, face: int8, clickPos: Vec3, itemValue: int32): int32 {.impl: "comparatorblock_getPlacementDataValue".} =
  let f = entity.getRotation().y * 0.011111111380159855'f32 + 0.5'f32
  let i = ftoi(f)
  var k = -1'i32
  if not (float32(i) > f):
    k = 0
  (i + 2 + k) and 3

proc triggerEvent(self: ComparatorBlock, region: BlockSource, pos: BlockPos, b0: int32, b1: int32) {.impl: "comparatorblock_triggerEvent".} =
  EntityBlock_triggerEvent(self, region, pos, b0, b1)
  let be = region.getBlockEntity(pos)
  if be != nil:
    be.triggerEvent(b0, b1)

proc getDirectSignal(self: ComparatorBlock, region: BlockSource, pos: BlockPos, direction: int32): int32 {.impl: "comparatorblock_getDirectSignal".} =
  let dir = Direction.DIRECTION_FACING[int(stateValue(self, 0xc, region.getData(pos)))]
  if int32(dir) == direction and self.on: Redstone.SIGNAL_MAX else: Redstone.SIGNAL_NONE

proc getSignal(self: ComparatorBlock, region: BlockSource, pos: BlockPos, direction: int32): int32 {.impl: "comparatorblock_getSignal".} =
  let dir = Direction.DIRECTION_FACING[int(stateValue(self, 0xc, region.getData(pos)))]
  if int32(dir) == direction and self.on: Redstone.SIGNAL_MAX else: Redstone.SIGNAL_NONE

proc shouldConnectToRedstone(self: ComparatorBlock, region: BlockSource, pos: BlockPos, direction: int32): bool {.impl: "comparatorblock_shouldConnectToRedstone".} =
  true

proc isSignalSource(self: ComparatorBlock): bool {.impl: "comparatorblock_isSignalSource".} =
  true

proc neighborChanged(self: ComparatorBlock, region: BlockSource, pos: BlockPos, neighborPos: BlockPos) {.impl: "comparatorblock_neighborChanged".} =
  if not self.canSurvive(region, pos):
    discard self.popResource(region, pos, initItemInstance(Item.mComparator))
    discard region.removeBlock(pos)

proc getResource(self: ComparatorBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "comparatorblock_getResource".} =
  int32(Item.mComparator.id)

proc asItemInstance(self: ComparatorBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "comparatorblock_asItemInstance".} =
  initItemInstance(Item.mComparator)

proc canBeSilkTouched(self: ComparatorBlock): bool {.impl: "comparatorblock_canBeSilkTouched".} =
  false

proc isSubtractMode(self: ComparatorBlock, region: BlockSource, pos: BlockPos): bool {.impl: "comparatorblock_isSubtractMode".} =
  stateBool(self, 0x1b, region.getData(pos))

proc destruct(self: ComparatorBlock) {.impl: "comparatorblock_destruct".} =
  Block_destruct(self)
