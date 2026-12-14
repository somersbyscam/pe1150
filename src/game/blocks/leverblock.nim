import api
import game/blocks/blockstypes

proc construct(self: LeverBlock, name: string, id: int32) {.impl: "leverblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(0xf)))
  self.setSolid(false)
  self.properties = BlockProperty(0x2000000)
  self.renderLayer = BlockRenderLayer(9)

proc getAABB(self: LeverBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, aux: int32, isClipping: bool, clipData: int32): AABB {.impl: "leverblock_getAABB".} =
  if not isClipping:
    return AABB.EMPTY
  self.getShape(region.getData(pos), bufferAABB)
  bufferAABB.move(initVec3(pos))
  bufferAABB

proc getShape(self: LeverBlock, region: BlockSource, pos: BlockPos, outAABB: var AABB) {.impl: "leverblock_getShape".} =
  self.getShape(region.getData(pos), outAABB)

proc getVisualShape(self: LeverBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "leverblock_getVisualShape".} =
  self.getShape(region.getData(pos), bufferAABB)
  bufferAABB

proc getVisualShape(self: LeverBlock, aux: uint8, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "leverblock_getVisualShapeV2".} =
  self.getShape(aux, bufferAABB)
  bufferAABB

proc getShape(self: LeverBlock, aux: uint8, outAABB: var AABB) {.impl: "leverblock_getShapeV2".} =
  case stateValue(self, 0xf, aux)
  of 1: outAABB.set(Vec3(x: 0'f32, y: 0.25'f32, z: 0.3125'f32), Vec3(x: 0.375'f32, y: 0.75'f32, z: 0.6875'f32))
  of 2: outAABB.set(Vec3(x: 0.625'f32, y: 0.25'f32, z: 0.3125'f32), Vec3(x: 1'f32, y: 0.75'f32, z: 0.6875'f32))
  of 3: outAABB.set(Vec3(x: 0.3125'f32, y: 0.25'f32, z: 0'f32), Vec3(x: 0.6875'f32, y: 0.75'f32, z: 0.375'f32))
  of 4: outAABB.set(Vec3(x: 0.3125'f32, y: 0.25'f32, z: 0.625'f32), Vec3(x: 0.6875'f32, y: 0.75'f32, z: 1'f32))
  of 5, 6: outAABB.set(Vec3(x: 0.25'f32, y: 0'f32, z: 0.25'f32), Vec3(x: 0.75'f32, y: 0.6'f32, z: 0.75'f32))
  else: outAABB.set(Vec3(x: 0.25'f32, y: 0.4'f32, z: 0.25'f32), Vec3(x: 0.75'f32, y: 1'f32, z: 0.75'f32))

proc getDirectionFromData(self: LeverBlock, aux: int32): int32 {.impl: "leverblock_getDirectionFromData".} =
  int32(stateValue(self, 0xf, uint8(aux and 0xff)))

proc mayPlace(self: LeverBlock, region: BlockSource, pos: BlockPos, face: int8): bool {.impl: "leverblock_mayPlace".} =
  ButtonBlock.canAttachTo(region, pos, Facing.OPPOSITE_FACING[int(face)])

proc mayPlace(self: LeverBlock, region: BlockSource, pos: BlockPos): bool {.impl: "leverblock_mayPlaceV2".} =
  for face in 0'i8 .. 5'i8:
    if self.mayPlace(region, pos, face):
      return true
  false

proc getPlacementDataValue(self: LeverBlock, entity: Entity, pos: BlockPos, face: int8, clickPos: Vec3, itemValue: int32): int32 {.impl: "leverblock_getPlacementDataValue".} =
  const table = [0'i32, 5, 4, 3, 2, 1]
  let on = stateBool(self, 0x1a, uint8(itemValue and 0xff))
  var dir = -1'i32
  if uint8(face) < 6:
    dir = table[int(face)]
  let stf = self.getBlockState(BlockStateBlockStates(0xf))
  let st1a = self.getBlockState(BlockStateBlockStates(0x1a))
  let shiftF = (stf.endBit + 1'u32 - stf.numBits) and 0x1f
  let shift1a = (st1a.endBit + 1'u32 - st1a.numBits) and 0x1f
  var v = ((st1a.getMask() xor 0xff'u32) and (cast[uint32](dir) shl shiftF)) or (uint32(on) shl shift1a)
  if dir == 0:
    let f = Mob(entity).getYHeadRot() * 0.011111111380159855'f32 + 0.5'f32
    let i = ftoi(f)
    if ((int32(f < float32(i)) + i) and 1) != 0:
      v = v and (stf.getMask() xor 0xff'u32)
    else:
      v = (v and not stf.getMask() and 0xff'u32) or (7'u32 shl shiftF)
  elif dir == 5:
    let f = Mob(entity).getYHeadRot() * 0.011111111380159855'f32 + 0.5'f32
    let i = ftoi(f)
    let d = if ((int32(f < float32(i)) + i) and 1) == 0: 5'u32 else: 6'u32
    v = (v and not stf.getMask() and 0xff'u32) or (d shl shiftF)
  int32(v and 0xff)

proc getLeverFacing(T: typedesc[LeverBlock], direction: int32): int32 {.impl: "leverblock_getLeverFacing".} =
  const facing = [0'i32, 5, 4, 3, 2, 1]
  if uint32(direction) < 6: facing[direction] else: -1

proc neighborChanged(self: LeverBlock, region: BlockSource, pos: BlockPos, neighborPos: BlockPos) {.impl: "leverblock_neighborChanged".} =
  if not self.checkCanSurvive(region, pos):
    discard region.removeBlock(pos)

proc checkCanSurvive(self: LeverBlock, region: BlockSource, pos: BlockPos): bool {.impl: "leverblock_checkCanSurvive".} =
  let d = stateValue(self, 0xf, region.getData(pos))
  let fv = d - 1
  var face = int8(d - 5 < 2)
  if fv < 4:
    face = int8(5 - fv)
  result = self.mayPlace(region, pos, face)
  if not result:
    self.spawnResources(region, pos, int32(region.getData(pos)), 1.0'f32, 0)
    discard region.removeBlock(pos)

proc getFacingFromData(self: LeverBlock, aux: int32): int32 {.impl: "leverblock_getFacingFromData".} =
  let d = stateValue(self, 0xf, uint8(aux and 0xff))
  let fv = d - 1
  if fv < 4:
    return int32(int8(5 - fv))
  int32(d - 5 < 2)

proc isAttachedTo(self: LeverBlock, region: BlockSource, pos: BlockPos, outAttachedTo: var BlockPos): bool {.impl: "leverblock_isAttachedTo".} =
  let d = stateValue(self, 0xf, region.getData(pos))
  var b = uint8((6 - d) and 0xff)
  if 3 < d - 1:
    b = uint8(d - 5 < 2)
  let off = Facing.dIRECTION[int(cast[int8](b))]
  outAttachedTo = BlockPos(x: pos.x -% off.x, y: pos.y -% off.y, z: pos.z -% off.z)
  true

proc getOppositeDirectionFromData(self: LeverBlock, aux: int32): int32 {.impl: "leverblock_getOppositeDirectionFromData".} =
  int32(Facing.OPPOSITE_FACING[int(stateValue(self, 0xf, uint8(aux and 0xff)))])

proc updateShape(self: LeverBlock, region: BlockSource, pos: BlockPos) {.impl: "leverblock_updateShape".} =
  var box = initAABB()
  self.getShape(region.getData(pos), box)
  self.setVisualShape(box.min, box.max)

proc use(self: LeverBlock, player: Player, pos: BlockPos): bool {.impl: "leverblock_use".} =
  let region = player.getRegion()
  if not region.getLevel2().isClientSide():
    let full = region.getBlockAndData(pos)
    let on = stateBool(self, 0x1a, full.data)
    let st = self.getBlockState(BlockStateBlockStates(0x1a))
    let d = uint8(not st.getMask() and uint32(full.data) and 0xff) or uint8((uint32(not on) shl ((st.endBit + 1'u32 - st.numBits) and 0x1f)) and 0xff)
    discard region.setBlockAndData(pos, FullBlock(id: full.id, data: d), 3, player)
    if not region.getLevel2().isClientSide():
      region.getDimension2().getCircuitSystem()[].setStrength(pos, (if (region.getData(pos) and 8) != 0: Redstone.SIGNAL_MAX else: Redstone.SIGNAL_NONE))
    region.getLevel2().broadcastDimensionEvent(region, LevelEvent(0xdac), Vec3(x: float32(pos.x) + 0.5'f32, y: float32(pos.y) + 0.5'f32, z: float32(pos.z) + 0.5'f32), (if on: 600'i32 else: 500'i32), nil)
  true

proc getSignal(self: LeverBlock, region: BlockSource, pos: BlockPos, direction: int32): int32 {.impl: "leverblock_getSignal".} =
  if (region.getData(pos) and 8) != 0: Redstone.SIGNAL_MAX else: Redstone.SIGNAL_NONE

proc onLoaded(self: LeverBlock, region: BlockSource, pos: BlockPos) {.impl: "leverblock_onLoaded".} =
  let full = region.getBlockAndData(pos)
  let d = stateValue(self, 0xf, full.data)
  if not region.getLevel2().isClientSide():
    var face = int8(d - 5 < 2)
    if d - 1 < 4:
      face = int8(6 - d)
    let system = region.getDimension2().getCircuitSystem()
    let c = createCircuit(system, pos, region, Facing.OPPOSITE_FACING[int(face)], ProducerComponent, newProducerComponent(), 0x43535043'u64)
    if c != nil:
      c.setStrength(if (region.getData(pos) and 8) != 0: Redstone.SIGNAL_MAX else: Redstone.SIGNAL_NONE)
      c.allowAttachments(true)
      c.unk29 = true

proc onPlace(self: LeverBlock, region: BlockSource, pos: BlockPos) {.impl: "leverblock_onPlace".} =
  self.onLoaded(region, pos)

proc onRemove(self: LeverBlock, region: BlockSource, pos: BlockPos) {.impl: "leverblock_onRemove".} =
  if not region.getLevel2().isClientSide():
    region.getDimension2().getCircuitSystem()[].removeComponents(pos)
  Block_onRemove(self, region, pos)

proc asItemInstance(self: LeverBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "leverblock_asItemInstance".} =
  initItemInstance(Block.mLever)

proc getResourceCount(self: LeverBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "leverblock_getResourceCount".} =
  1

proc getResource(self: LeverBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "leverblock_getResource".} =
  int32(Block.mLever.blockId.value)

proc shouldConnectToRedstone(self: LeverBlock, region: BlockSource, pos: BlockPos, direction: int32): bool {.impl: "leverblock_shouldConnectToRedstone".} =
  true

proc destruct(self: LeverBlock) {.impl: "leverblock_destruct".} =
  Block_destruct(self)

proc isInteractiveBlock(self: LeverBlock): bool {.impl: "leverblock_isInteractiveBlock".} =
  true
