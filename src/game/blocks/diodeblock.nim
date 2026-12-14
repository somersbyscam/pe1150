import api
import game/blocks/blockstypes

proc isDiode(T: typedesc[DiodeBlock], other: Block): bool {.impl: "diodeblock_isDiode".} =
  if DiodeBlock(Block.mUnpoweredRepeater).isSameDiode(other):
    return true
  if Block.mUnpoweredComparator != other:
    return Block.mPoweredComparator == other
  true

proc construct(self: DiodeBlock, name: string, id: int32, on: bool) {.impl: "diodeblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(0xf)))
  self.on = on
  self.setSolid(false)
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc mayPlace(self: DiodeBlock, region: BlockSource, pos: BlockPos): bool {.impl: "diodeblock_mayPlace".} =
  if not region.canProvideSupport(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z), 1, BlockSupportType(2)):
    return false
  Block_mayPlace(self, region, pos)

proc canSurvive(self: DiodeBlock, region: BlockSource, pos: BlockPos): bool {.impl: "diodeblock_canSurvive".} =
  if not region.canProvideSupport(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z), 1, BlockSupportType(2)):
    return false
  Block_canSurvive(self, region, pos)

proc onRedstoneUpdate(self: DiodeBlock, region: BlockSource, pos: BlockPos, strength: int32, isFirstTime: bool) {.impl: "diodeblock_onRedstoneUpdate".} =
  if region.getLevel2().isClientSide():
    return
  let data = region.getData(pos)
  let id = region.getBlockID(pos)
  let system = region.getDimension2().getCircuitSystem()
  system.lockGraph = true
  let target = if strength == 0: self.getOffBlock() else: self.getOnBlock()
  if id.value != target.blockId.value:
    discard region.setBlockAndData(pos, target.blockId, data, 3, nil)
  system.lockGraph = false

proc getVariant(self: DiodeBlock, aux: int32): int32 {.impl: "diodeblock_getVariant".} =
  int32(self.on)

proc shouldRenderFace(self: DiodeBlock, region: BlockSource, pos: BlockPos, face: int8, shape: AABB): bool {.impl: "diodeblock_shouldRenderFace".} =
  cast[uint8](face) > 1

proc getDirectSignal(self: DiodeBlock, region: BlockSource, pos: BlockPos, direction: int32): int32 {.impl: "diodeblock_getDirectSignal".} =
  self.getSignal(region, pos, direction)

proc getSignal(self: DiodeBlock, region: BlockSource, pos: BlockPos, direction: int32): int32 {.impl: "diodeblock_getSignal".} =
  let data = region.getData(pos)
  if self.isOn(int32(data)):
    let d = stateValue(self, 0xc, data)
    if (direction == 3 and d == 0) or (direction == 4 and d == 1) or (direction == 2 and d == 2) or (direction == 5 and d == 3):
      return self.getOutputSignal(region, pos, int32(data))
  Redstone.SIGNAL_NONE

proc isSignalSource(self: DiodeBlock): bool {.impl: "diodeblock_isSignalSource".} =
  true

proc neighborChanged(self: DiodeBlock, region: BlockSource, pos: BlockPos, neighborPos: BlockPos) {.impl: "diodeblock_neighborChanged".} =
  if not self.canSurvive(region, pos):
    self.spawnResources(region, pos, int32(region.getData(pos)), 0'f32, 0)
    discard region.removeBlock(pos)
  else:
    self.checkTickOnNeighbor(region, pos, region.getBlockID(neighborPos))

proc isLocked(self: DiodeBlock, region: BlockSource, pos: BlockPos, aux: int32): bool {.impl: "diodeblock_isLocked".} =
  false

proc isSameDiode(self: DiodeBlock, other: Block): bool {.impl: "diodeblock_isSameDiode".} =
  if self.getOnBlock() == other:
    return true
  self.getOffBlock() == other

proc getPlacementDataValue(self: DiodeBlock, entity: Entity, pos: BlockPos, face: int8, clickPos: Vec3, itemValue: int32): int32 {.impl: "diodeblock_getPlacementDataValue".} =
  let f = entity.getRotation().y * 0.011111111380159855'f32 + 0.5'f32
  let i = ftoi(f)
  var k = -1'i32
  if not (float32(i) > f):
    k = 0
  (i + 2 + k) and 3

proc shouldPrioritize(self: DiodeBlock, region: BlockSource, pos: BlockPos, aux: int32): bool {.impl: "diodeblock_shouldPrioritize".} =
  let d = int(stateValue(self, 0xc, uint8(aux and 0xff)))
  let sx = Direction.STEP_X[d]
  let sz = Direction.STEP_Z[d]
  let blk = region.getBlock(BlockPos(x: pos.x - sx, y: pos.y, z: pos.z - sz))
  if DiodeBlock.isDiode(blk):
    let q = BlockPos(x: pos.x - sx, y: pos.y, z: pos.z - sz)
    return int(stateValue(self, 0xc, region.getData(q))) != d
  false

proc isOn(self: DiodeBlock, aux: int32): bool {.impl: "diodeblock_isOn".} =
  self.on

proc shouldTurnOn(self: DiodeBlock, region: BlockSource, pos: BlockPos, aux: int32): bool {.impl: "diodeblock_shouldTurnOn".} =
  Redstone.SIGNAL_NONE < self.getInputSignal(region, pos, aux)

proc checkTickOnNeighbor(self: DiodeBlock, region: BlockSource, pos: BlockPos, neighborId: BlockID) {.impl: "diodeblock_checkTickOnNeighbor".} =
  let data = region.getData(pos)
  if not self.isLocked(region, pos, int32(data)):
    let turnOn = self.shouldTurnOn(region, pos, int32(data))
    if (turnOn and not self.on) or ((turnOn or not self.on) != true):
      if not region.getTickQueue(pos)[].hasTickInCurrentTick(pos, self.blockId):
        var delay = -3'i32
        if not self.shouldPrioritize(region, pos, int32(data)):
          delay = -1
          if self.on:
            delay = -2
        region.getTickQueue(pos)[].add(region, pos, neighborId, delay, 0)

proc getInputSignal(self: DiodeBlock, region: BlockSource, pos: BlockPos, aux: int32): int32 {.impl: "diodeblock_getInputSignal".} =
  let d = int(stateValue(self, 0xc, uint8(aux and 0xff)))
  let p = BlockPos(x: pos.x + Direction.STEP_X[d], y: pos.y, z: pos.z + Direction.STEP_Z[d])
  var s = region.getDimension2().getCircuitSystem()[].getStrength(p)
  if s < Redstone.SIGNAL_MAX:
    var v = Redstone.SIGNAL_NONE
    if region.getBlockID(p).value == Block.mRedStoneDust.blockId.value:
      v = int32(region.getData(p))
    if s < v:
      s = v
  s

proc isAlternateInput(self: DiodeBlock, other: Block): bool {.impl: "diodeblock_isAlternateInput".} =
  if other.isType(Block.mAir):
    return false
  other.isSignalSource()

proc getAlternateSignal(self: DiodeBlock, region: BlockSource, pos: BlockPos, aux: int32): int32 {.impl: "diodeblock_getAlternateSignal".} =
  case stateValue(self, 0xc, uint8(aux and 0xff))
  of 0, 2:
    let a = self.getAlternateSignalAt(region, BlockPos(x: pos.x - 1, y: pos.y, z: pos.z), 4)
    let b = self.getAlternateSignalAt(region, BlockPos(x: pos.x + 1, y: pos.y, z: pos.z), 5)
    if a < b: b else: a
  of 1, 3:
    let a = self.getAlternateSignalAt(region, BlockPos(x: pos.x, y: pos.y, z: pos.z + 1), 3)
    let b = self.getAlternateSignalAt(region, BlockPos(x: pos.x, y: pos.y, z: pos.z - 1), 2)
    if a < b: b else: a
  else:
    Redstone.SIGNAL_NONE

proc getAlternateSignalAt(self: DiodeBlock, region: BlockSource, pos: BlockPos, direction: int32): int32 {.impl: "diodeblock_getAlternateSignalAt".} =
  let blk = region.getBlock(pos)
  if not self.isAlternateInput(blk):
    return Redstone.SIGNAL_NONE
  if not blk.isType(Block.mRedStoneDust):
    return blk.getDirectSignal(region, pos, direction)
  int32(region.getData(pos))

proc getOutputSignal(self: DiodeBlock, region: BlockSource, pos: BlockPos, aux: int32): int32 {.impl: "diodeblock_getOutputSignal".} =
  Redstone.SIGNAL_MAX

proc getTurnOffDelay(self: DiodeBlock, aux: int32): int32 {.impl: "diodeblock_getTurnOffDelay".} =
  self.getTurnOnDelay(aux)

proc destruct(self: DiodeBlock) {.impl: "diodeblock_destruct".} =
  Block_destruct(self)
