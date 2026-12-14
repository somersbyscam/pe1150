import api
import game/blocks/blockstypes

proc getAttachedFace(T: typedesc[HopperBlock], aux: int32): int32 {.impl: "hopperblock_getAttachedFace".} =
  int32(stateValue(Block.mHopper, 0xf, uint8(aux and 0xff)))

proc getAttachedOffset(T: typedesc[HopperBlock], aux: int32): BlockPos {.impl: "hopperblock_getAttachedOffset".} =
  let face = stateValue(Block.mHopper, 0xf, uint8(aux and 0xff))
  if face < 6:
    return Facing.dIRECTION[int(face)]
  BlockPos(x: 0, y: 0, z: 0)

proc isTurnedOn(T: typedesc[HopperBlock], aux: int32): bool {.impl: "hopperblock_isTurnedOn".} =
  not stateBool(Block.mHopper, 0x24, uint8(aux and 0xff))

proc getHopperBlockEntity(T: typedesc[HopperBlock], region: BlockSource, pos: BlockPos): HopperBlockEntity {.impl: "hopperblock_getHopperBlockEntity".} =
  HopperBlockEntity(region.getBlockEntity(pos))

proc construct(self: HopperBlock, name: string, id: int32) {.impl: "hopperblock_construct".} =
  construct(EntityBlock(self), name, id, Material.getMaterial(MaterialType(4)))
  Block_setVisualShape(self, Vec3(x: 0, y: 0, z: 0), Vec3(x: 1'f32, y: 1'f32, z: 1'f32))
  self.setSolid(false)
  self.blockEntityType = BlockEntityType(0xf)
  self.properties = BlockProperty(0x80004)
  self.renderLayer = BlockRenderLayer(9)
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc onPlace(self: HopperBlock, region: BlockSource, pos: BlockPos) {.impl: "hopperblock_onPlace".} =
  Block_onPlace(self, region, pos)
  let system = region.getDimension2().getCircuitSystem()
  let c = createCircuit(system, pos, region, 0'i8, ConsumerComponent, newConsumerComponent(), 0x43534343'u64)
  if c != nil:
    c.unk29 = true

proc installCircuit(self: HopperBlock, region: BlockSource, pos: BlockPos) {.impl: "hopperblock_installCircuit".} =
  let system = region.getDimension2().getCircuitSystem()
  let c = createCircuit(system, pos, region, 0'i8, ConsumerComponent, newConsumerComponent(), 0x43534343'u64)
  if c != nil:
    c.unk29 = true

proc onLoaded(self: HopperBlock, region: BlockSource, pos: BlockPos) {.impl: "hopperblock_onLoaded".} =
  let system = region.getDimension2().getCircuitSystem()
  let c = createCircuit(system, pos, region, 0'i8, ConsumerComponent, newConsumerComponent(), 0x43534343'u64)
  if c != nil:
    c.unk29 = true
  if not region.getLevel2().isClientSide():
    let be = region.getBlockEntity(pos)
    if be != nil:
      HopperBlockEntity(be).checkForSmeltEverythingAchievement(region)

proc onRemove(self: HopperBlock, region: BlockSource, pos: BlockPos) {.impl: "hopperblock_onRemove".} =
  if not region.getLevel2().isClientSide():
    let be = region.getBlockEntity(pos)
    if be != nil:
      HopperBlockEntity(be).container.dropContents(region, initVec3(pos), true)
    region.getDimension2().getCircuitSystem()[].removeComponents(pos)
  Block_onRemove(self, region, pos)

proc onRedstoneUpdate(self: HopperBlock, region: BlockSource, pos: BlockPos, strength: int32, isFirstTime: bool) {.impl: "hopperblock_onRedstoneUpdate".} =
  let full = region.getBlockAndData(pos)
  let bit = stateBool(Block.mHopper, 0x24, full.data)
  if (bit xor (strength == 0)) != true:
    let system = region.getDimension2().getCircuitSystem()
    system.lockGraph = true
    let st = self.getBlockState(BlockStateBlockStates(0x24))
    let d = uint8(not st.getMask() and uint32(full.data) and 0xff) or uint8((uint32(strength != 0) shl ((st.endBit + 1'u32 - st.numBits) and 0x1f)) and 0xff)
    discard region.setBlockAndData(pos, FullBlock(id: full.id, data: d), 4, nil)
    system.lockGraph = false

proc use(self: HopperBlock, player: Player, pos: BlockPos): bool {.impl: "hopperblock_use".} =
  let region = player.getRegion()
  if not region.getLevel2().isClientSide():
    let be = player.getRegion().getBlockEntity(pos)
    if be != nil and be.isType(BlockEntityType(0xf)):
      player.openHopper(be.getPosition())
  true

proc isInteractiveBlock(self: HopperBlock): bool {.impl: "hopperblock_isInteractiveBlock".} =
  true

proc addCollisionShapes(self: HopperBlock, region: BlockSource, pos: BlockPos, intersectTestBox: ptr AABB, shapes: var seq[AABB], entity: Entity): bool {.impl: "hopperblock_addCollisionShapes".} =
  self.addAABBs(region, pos, intersectTestBox, shapes)
  true

proc addAABBs(self: HopperBlock, region: BlockSource, pos: BlockPos, intersectTestBox: ptr AABB, shapes: var seq[AABB]) {.impl: "hopperblock_addAABBs".} =
  var box = initAABB(Vec3.ZERO, Vec3(x: 1'f32, y: 0.625'f32, z: 1'f32))
  box.move(initVec3(pos))
  discard self.addAABB(box, intersectTestBox, shapes)
  box.set(Vec3.ZERO, Vec3(x: 0.125'f32, y: 1'f32, z: 1'f32))
  box.move(initVec3(pos))
  discard self.addAABB(box, intersectTestBox, shapes)
  box.set(Vec3.ZERO, Vec3(x: 1'f32, y: 1'f32, z: 0.125'f32))
  box.move(initVec3(pos))
  discard self.addAABB(box, intersectTestBox, shapes)
  box.set(Vec3(x: 0.875'f32, y: 0'f32, z: 0'f32), Vec3.ONE)
  box.move(initVec3(pos))
  discard self.addAABB(box, intersectTestBox, shapes)
  box.set(Vec3(x: 0'f32, y: 0'f32, z: 0.875'f32), Vec3.ONE)
  box.move(initVec3(pos))
  discard self.addAABB(box, intersectTestBox, shapes)

proc canProvideSupport(self: HopperBlock, region: BlockSource, pos: BlockPos, face: int8, supportType: BlockSupportType): bool {.impl: "hopperblock_canProvideSupport".} =
  face == 1

proc getPlacementDataValue(self: HopperBlock, entity: Entity, pos: BlockPos, face: int8, clickPos: Vec3, itemValue: int32): int32 {.impl: "hopperblock_getPlacementDataValue".} =
  var v = 0'i32
  let opp = Facing.OPPOSITE_FACING[int(face)]
  if opp != 1:
    v = int32(opp)
  let st = self.getBlockState(BlockStateBlockStates(0xf))
  (v shl int32((st.endBit + 1'u32 - st.numBits) and 0x1f)) and 0xff

proc hasComparatorSignal(self: HopperBlock): bool {.impl: "hopperblock_hasComparatorSignal".} =
  true

proc getComparatorSignal(self: HopperBlock, region: BlockSource, pos: BlockPos, face: int8, aux: int32): int32 {.impl: "hopperblock_getComparatorSignal".} =
  let be = region.getBlockEntity(pos)
  if be == nil:
    return Block_getComparatorSignal(self, region, pos, face, aux)
  HopperBlockEntity(be).container.getRedstoneSignalFromContainer()

proc getResource(self: HopperBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "hopperblock_getResource".} =
  int32(Item.mHopper.id)

proc asItemInstance(self: HopperBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "hopperblock_asItemInstance".} =
  initItemInstance(Item.mHopper, 1, aux)

proc canBeSilkTouched(self: HopperBlock): bool {.impl: "hopperblock_canBeSilkTouched".} =
  false

proc destruct(self: HopperBlock) {.impl: "hopperblock_destruct".} =
  Block_destruct(self)
