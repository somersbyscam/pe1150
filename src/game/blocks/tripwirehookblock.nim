import api

template stateGet(st: BlockState, data: untyped): uint32 =
  (uint32(uint8(data)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

template circuitCreate(system: ptr CircuitSystem, pos: BlockPos, region: BlockSource, dir: int8, T: typedesc, make: untyped, typeId: uint64): untyped =
  block:
    var r: BaseCircuitComponent
    if not system.lockGraph:
      r = system[].createComponent(pos, dir, make)
      if not region.isNil:
        r.chunkPos = region.placeChunkPos
    else:
      r = system.sceneGraph.getComponent(pos, typeId)
      if r.isNil:
        r = system.sceneGraph.getFromPendingAdd(pos, typeId)
    T(r)

proc signalFor(powered: bool): int32 =
  if powered: Redstone.SIGNAL_MAX else: Redstone.SIGNAL_NONE

proc hookBox(shape: var AABB, x0, y0, z0, x1, y1, z1: float32) =
  shape.set(Vec3(x: x0, y: y0, z: z0), Vec3(x: x1, y: y1, z: z1))

proc construct(self: TripWireHookBlock, name: string, id: int32) {.impl: "tripwirehookblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(0xf)))
  Block_setTicking(self, true)
  self.setSolid(false)
  self.properties = BlockProperty(0x2000000)
  self.renderLayer = BlockRenderLayer(6)
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc getAABB(self: TripWireHookBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, aux: int32, isClipping: bool, clipData: int32): AABB {.impl: "tripwirehookblock_getAABB".} =
  if not isClipping:
    return AABB.EMPTY
  self.getShape(region.getData(pos), bufferAABB)
  bufferAABB.move(initVec3(pos))
  bufferAABB

proc getShape(self: TripWireHookBlock, region: BlockSource, pos: BlockPos, shape: var AABB) {.impl: "tripwirehookblock_getShape".} =
  self.getShape(region.getData(pos), shape)

proc getVisualShape(self: TripWireHookBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "tripwirehookblock_getVisualShape".} =
  self.getShape(region.getData(pos), bufferAABB)
  bufferAABB

proc getVisualShape(self: TripWireHookBlock, aux: uint8, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "tripwirehookblock_getVisualShapeV2".} =
  self.getShape(aux, bufferAABB)
  bufferAABB

proc getShape(self: TripWireHookBlock, a0: uint8, shape: var AABB) {.impl: "tripwirehookblock_getShapeV2".} =
  case stateGet(self.getBlockState(BlockStateBlockStates(0xc)), a0)
  of 0: hookBox(shape, 0.375'f32, 0.0625'f32, 0'f32, 0.625'f32, 0.5625'f32, 0.375'f32)
  of 1: hookBox(shape, 0.625'f32, 0.0625'f32, 0.375'f32, 1'f32, 0.5625'f32, 0.625'f32)
  of 3: hookBox(shape, 0'f32, 0.0625'f32, 0.375'f32, 0.375'f32, 0.5625'f32, 0.625'f32)
  else: hookBox(shape, 0.375'f32, 0.0625'f32, 0.625'f32, 0.625'f32, 0.5625'f32, 1'f32)

proc getDirection(self: TripWireHookBlock, a0: uint8): uint32 {.impl: "tripwirehookblock_getDirection".} =
  stateGet(self.getBlockState(BlockStateBlockStates(0xc)), a0)

proc getTickDelay(self: TripWireHookBlock): int32 {.impl: "tripwirehookblock_getTickDelay".} =
  0xa

proc mayPlace(self: TripWireHookBlock, a0: BlockSource, a1: BlockPos, a2: int8): bool {.impl: "tripwirehookblock_mayPlace".} =
  if uint8(a2) < 2:
    return false
  ButtonBlock.canAttachTo(a0, a1, Facing.OPPOSITE_FACING[int(a2)])

proc mayPlace(self: TripWireHookBlock, a0: BlockSource, a1: BlockPos): bool {.impl: "tripwirehookblock_mayPlaceV2".} =
  self.mayPlace(a0, a1, 2) or self.mayPlace(a0, a1, 3) or self.mayPlace(a0, a1, 4) or self.mayPlace(a0, a1, 5)

proc getPlacementDataValue(self: TripWireHookBlock, a0: Entity, a1: BlockPos, a2: int8, a3: Vec3, a4: int32): int32 {.impl: "tripwirehookblock_getPlacementDataValue".} =
  var v = 0'u32
  case a2
  of 2, 4, 5:
    let st = self.getBlockState(BlockStateBlockStates(0xc))
    let dir = if a2 == 2: 2'u32 elif a2 == 4: 1'u32 else: 3'u32
    v = dir shl ((st.endBit + 1 - st.numBits) and 0x1f)
  else:
    discard
  int32(v and 0xff)

proc neighborChanged(self: TripWireHookBlock, a0: BlockSource, a1: BlockPos, a2: BlockPos) {.impl: "tripwirehookblock_neighborChanged".} =
  if a1.x != a2.x or a1.y != a2.y or a1.z != a2.z:
    var face: int8
    case stateGet(self.getBlockState(BlockStateBlockStates(0xc)), a0.getData(a1))
    of 0: face = 2
    of 1: face = 5
    of 2: face = 3
    of 3: face = 4
    else: return
    let n = a1.neighbor(face)
    if a2.x != n.x or a2.y != n.y or a2.z != n.z:
      return
    if not self.checkCanSurvive(a0, a1):
      discard a0.removeBlock(a1)

proc checkCanSurvive(self: TripWireHookBlock, region: BlockSource, pos: BlockPos): bool {.impl: "tripwirehookblock_checkCanSurvive".} =
  var face: int8
  case stateGet(self.getBlockState(BlockStateBlockStates(0xc)), region.getData(pos))
  of 0: face = 2
  of 1: face = 5
  of 2: face = 3
  of 3: face = 4
  else: return true
  if ButtonBlock.canAttachTo(region, pos, face):
    return true
  self.spawnResources(region, pos, int32(region.getData(pos)), 1'f32, 0)
  false

proc calculateState(self: TripWireHookBlock, region: BlockSource, pos: BlockPos, a2: bool, a3: int32, a4: bool, a5: int32, a6: int32) {.impl: "tripwirehookblock_calculateState".} =
  let removing = a2
  let data = uint8(a3 and 0xff)
  let dir = stateGet(self.getBlockState(BlockStateBlockStates(0xc)), data)
  let wasAttached = self.getBlockState(BlockStateBlockStates(2)).getBool(data)
  let wasPowered = self.getBlockState(BlockStateBlockStates(0x1e)).getBool(data)
  var attached = not removing
  let sx = Direction.STEP_X[dir]
  let sz = Direction.STEP_Z[dir]
  var anyPowered = false
  var wires: array[42, int32]
  var i = 1'i32
  var hookAt = 0'i32
  while true:
    let p = BlockPos(x: pos.x + sx * i, y: pos.y, z: pos.z + sz * i)
    let blk = region.getBlock(p)
    if blk.isType(Block.mTripwireHook):
      let other = stateGet(self.getBlockState(BlockStateBlockStates(0xc)), region.getData(p))
      hookAt = 0
      if other == uint32(uint8(Direction.DIRECTION_OPPOSITE[dir])):
        hookAt = i
      break
    let isWire = blk.isType(Block.mTripwire)
    if a5 == i or isWire:
      var w = a6
      if a5 != i:
        w = int32(region.getData(p))
      let disarmed = Block.mTripwire.getBlockState(BlockStateBlockStates(9)).getBool(uint8(w and 0xff))
      let pressed = Block.mTripwire.getBlockState(BlockStateBlockStates(0x1e)).getBool(uint8(w and 0xff))
      anyPowered = (pressed and not disarmed) or anyPowered
      wires[i] = w
      if a5 == i:
        region.getTickQueue(pos)[].add(region, pos, self.blockId, 10, 0)
        attached = attached and not disarmed
    else:
      wires[i] = -1
      attached = false
    inc i
    hookAt = 0
    if i >= 0x2a:
      break
  attached = 1 < hookAt and attached
  let powered = anyPowered and attached
  let dirState = self.getBlockState(BlockStateBlockStates(0xc))
  let powerState = self.getBlockState(BlockStateBlockStates(0x1e))
  let attachState = self.getBlockState(BlockStateBlockStates(2))
  var bits = uint8(not powerState.getMask() and 0xff) and uint8((dir shl ((dirState.endBit + 1 - dirState.numBits) and 0x1f)) and 0xff)
  bits = bits or uint8((uint32(powered) shl ((powerState.endBit + 1 - powerState.numBits) and 0x1f)) and 0xff)
  let newData = uint8(not attachState.getMask() and 0xff) and bits or
    uint8((uint32(attached) shl ((attachState.endBit + 1 - attachState.numBits) and 0x1f)) and 0xff)
  if 0 < hookAt:
    let other = BlockPos(x: hookAt * sx + pos.x, y: pos.y, z: hookAt * sz + pos.z)
    let opposite = uint32(uint8(Direction.DIRECTION_OPPOSITE[dir]))
    let fb = region.getBlockAndData(other)
    let st = self.getBlockState(BlockStateBlockStates(0xc))
    let od = uint8(not st.getMask() and 0xff) and newData or uint8((opposite shl ((st.endBit + 1 - st.numBits) and 0x1f)) and 0xff)
    discard region.setBlockAndData(other, FullBlock(id: fb.id, data: od), 3, nil)
    if not region.getLevel2().isClientSide():
      region.getDimension2().getCircuitSystem()[].setStrength(other, signalFor(powered))
    self.playSound(region, other, attached, powered, wasAttached, wasPowered)
  self.playSound(region, pos, attached, powered, wasAttached, wasPowered)
  if not removing:
    let fb = region.getBlockAndData(pos)
    discard region.setBlockAndData(pos, FullBlock(id: fb.id, data: newData), 3, nil)
    if not region.getLevel2().isClientSide():
      region.getDimension2().getCircuitSystem()[].setStrength(pos, signalFor(powered))
  if wasAttached != attached and 1 < hookAt:
    for k in 1'i32 ..< hookAt:
      let p = BlockPos(x: pos.x + sx * k, y: pos.y, z: pos.z + sz * k)
      let w = wires[k]
      if w >= 0:
        let st = self.getBlockState(BlockStateBlockStates(2))
        var wd = uint8(w and 0xff) and uint8(not st.getMask() and 0xff)
        if attached:
          wd = wd or uint8((1'u32 shl ((st.endBit + 1 - st.numBits) and 0x1f)) and 0xff)
        let fb = region.getBlockAndData(p)
        discard region.setBlockAndData(p, FullBlock(id: fb.id, data: wd), 3, nil)

proc isAttached(self: TripWireHookBlock, a0: uint8): bool {.impl: "tripwirehookblock_isAttached".} =
  self.getBlockState(BlockStateBlockStates(2)).getBool(a0)

proc isPowered(self: TripWireHookBlock, a0: uint8): bool {.impl: "tripwirehookblock_isPowered".} =
  self.getBlockState(BlockStateBlockStates(0x1e)).getBool(a0)

proc playSound(self: TripWireHookBlock, region: BlockSource, pos: BlockPos, a2: bool, a3: bool, a4: bool, a5: bool) {.impl: "tripwirehookblock_playSound".} =
  let level = region.getLevel2()
  let off = initBlockPos(Vec3(x: 0.5'f32, y: 0.1'f32, z: 0.5'f32))
  let v = initVec3(BlockPos(x: off.x + pos.x, y: off.y + pos.y, z: off.z + pos.z))
  var sound: int32
  if not a3 or a5:
    if a3 or not a5:
      if not a2 or a4:
        if a2:
          return
        if not a4:
          return
        sound = 0x43
      else:
        sound = 0x42
    else:
      sound = 0x41
  else:
    sound = 0x40
  level.broadcastSoundEvent(region, LevelSoundEvent(sound), v, -1, EntityType(1), false, false)

proc tick(self: TripWireHookBlock, a0: BlockSource, a1: BlockPos, a2: var Random) {.impl: "tripwirehookblock_tick".} =
  self.calculateState(a0, a1, false, int32(a0.getData(a1)), false, -1, 0)

proc asItemInstance(self: TripWireHookBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "tripwirehookblock_asItemInstance".} =
  initItemInstance(Block.mTripwireHook)

proc onLoaded(self: TripWireHookBlock, a0: BlockSource, a1: BlockPos) {.impl: "tripwirehookblock_onLoaded".} =
  let data = a0.getData(a1)
  let dirState = self.getBlockState(BlockStateBlockStates(0xc))
  let fb = a0.getBlockAndData(a1)
  let power = self.getBlockState(BlockStateBlockStates(0x1e))
  discard a0.setBlockAndData(a1, FullBlock(id: fb.id, data: uint8(not power.getMask() and 0xff) and fb.data), 3, nil)
  if not a0.getLevel2().isClientSide():
    let v = stateGet(dirState, data)
    var face = uint8((0x4030502'u32 shr ((v * 8) and 0x1f)) and 0xff)
    if 3 < v:
      face = 6
    let system = a0.getDimension2().getCircuitSystem()
    let c = circuitCreate(system, a1, a0, cast[int8](face), ProducerComponent, newProducerComponent(), 0x43535043'u64)
    if not c.isNil:
      c.setStrength(Redstone.SIGNAL_NONE)
      c.allowAttachments(true)
      c.unk29 = true

proc onRemove(self: TripWireHookBlock, a0: BlockSource, a1: BlockPos) {.impl: "tripwirehookblock_onRemove".} =
  let data = a0.getData(a1)
  if self.getBlockState(BlockStateBlockStates(2)).getBool(data) or self.getBlockState(BlockStateBlockStates(0x1e)).getBool(data):
    self.calculateState(a0, a1, true, int32(data), false, -1, 0)
  Block_onRemove(self, a0, a1)

proc onPlace(self: TripWireHookBlock, a0: BlockSource, a1: BlockPos) {.impl: "tripwirehookblock_onPlace".} =
  Block_onPlace(self, a0, a1)
  self.onLoaded(a0, a1)
  self.calculateState(a0, a1, false, int32(a0.getData(a1)), false, -1, 0)

proc getResourceCount(self: TripWireHookBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "tripwirehookblock_getResourceCount".} =
  1

proc shouldConnectToRedstone(self: TripWireHookBlock, a0: BlockSource, a1: BlockPos, a2: int32): bool {.impl: "tripwirehookblock_shouldConnectToRedstone".} =
  true

proc getResource(self: TripWireHookBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "tripwirehookblock_getResource".} =
  int32(Block.mTripwireHook.blockId.value)

proc destruct(self: TripWireHookBlock) {.impl: "tripwirehookblock_destruct".} =
  Block_destruct(self)
