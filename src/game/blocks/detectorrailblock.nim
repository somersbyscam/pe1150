import api
import game/blocks/blockstypes

proc construct(self: DetectorRailBlock, name: string, id: int32) {.impl: "detectorrailblock_construct".} =
  construct(BaseRailBlock(self), name, id, true)
  Block_setTicking(self, false)

proc getTickDelay(self: DetectorRailBlock): int32 {.impl: "detectorrailblock_getTickDelay".} =
  20

proc searchBox(pos: BlockPos): AABB =
  initAABB(float32(pos.x) + 0.2'f32, float32(pos.y), float32(pos.z) + 0.2'f32,
    float32(pos.x + 1) + -0.2'f32, float32(pos.y + 1) + -0.2'f32, float32(pos.z + 1) + -0.2'f32)

proc getVariant(self: DetectorRailBlock, aux: int32): int32 {.impl: "detectorrailblock_getVariant".} =
  int32(stateValue(Block.mDetectorRail, 0x1f, uint8(aux and 0xff)))

proc entityInside(self: DetectorRailBlock, region: BlockSource, pos: BlockPos, entity: Entity) {.impl: "detectorrailblock_entityInside".} =
  if not region.getLevel2().isClientSide():
    let data = region.getData(pos)
    if stateValue(Block.mDetectorRail, 0x1f, data) == 0:
      if entity.hasCategory(EntityCategory(0x10000)):
        self.handlePressed(region, pos, int32(data), true)

proc handlePressed(self: DetectorRailBlock, region: BlockSource, pos: BlockPos, aux: int32, pressed: bool) {.impl: "detectorrailblock_handlePressed".} =
  let st = Block.mDetectorRail.getBlockState(BlockStateBlockStates(0x1f))
  let cur = blockStateValue(st, uint8(aux and 0xff))
  var data = uint32(aux)
  if cur == 0 and pressed:
    data = (st.getMask() xor 0xff'u32) and uint32(aux) or (1'u32 shl ((st.endBit + 1'u32 - st.numBits) and 0x1f))
    discard region.setBlockAndData(pos, self.blockId, uint8(data and 0xff), 3, nil)
  if not pressed and cur != 0:
    discard region.setBlockAndData(pos, self.blockId, uint8(not st.getMask() and data and 0xff), 3, nil)
  if pressed:
    region.getTickQueue(pos)[].add(region, pos, self.blockId, 0x14, 0)
  if (cur != 0) != pressed:
    if not region.getLevel2().isClientSide():
      region.getDimension2().getCircuitSystem()[].setStrength(pos, (if pressed: Redstone.SIGNAL_MAX else: Redstone.SIGNAL_NONE))

proc shouldConnectToRedstone(self: DetectorRailBlock, region: BlockSource, pos: BlockPos, direction: int32): bool {.impl: "detectorrailblock_shouldConnectToRedstone".} =
  true

proc tick(self: DetectorRailBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "detectorrailblock_tick".} =
  let data = region.getData(pos)
  if not region.getLevel2().isClientSide():
    if stateValue(Block.mDetectorRail, 0x1f, data) != 0:
      self.checkPressed(region, pos, int32(data))

proc checkPressed(self: DetectorRailBlock, region: BlockSource, pos: BlockPos, aux: int32) {.impl: "detectorrailblock_checkPressed".} =
  let count = region.getEntities(EntityType(0x80000), searchBox(pos), nil)[].len
  self.handlePressed(region, pos, aux, count != 0)

proc hasComparatorSignal(self: DetectorRailBlock): bool {.impl: "detectorrailblock_hasComparatorSignal".} =
  true

proc getComparatorSignal(self: DetectorRailBlock, region: BlockSource, pos: BlockPos, face: int8, aux: int32): int32 {.impl: "detectorrailblock_getComparatorSignal".} =
  for e in region.getEntities(EntityType(0x80000), searchBox(pos), nil)[]:
    let cc = e.getContainerComponent()
    if cc != nil:
      return cc.container.getRedstoneSignalFromContainer()
  Redstone.SIGNAL_NONE

proc getSearchBB(self: DetectorRailBlock, pos: BlockPos): AABB {.impl: "detectorrailblock_getSearchBB".} =
  searchBox(pos)

proc onLoaded(self: DetectorRailBlock, region: BlockSource, pos: BlockPos) {.impl: "detectorrailblock_onLoaded".} =
  if not region.getLevel2().isClientSide():
    let system = region.getDimension2().getCircuitSystem()
    let c = createCircuit(system, pos, region, 0'i8, ProducerComponent, newProducerComponent(), 0x43535043'u64)
    if c != nil:
      let data = region.getData(pos)
      if stateValue(Block.mDetectorRail, 0x1f, data) != 0:
        c.setStrength(Redstone.SIGNAL_MAX)
      c.allowAttachments(true)

proc onRedstoneUpdate(self: DetectorRailBlock, region: BlockSource, pos: BlockPos, strength: int32, isFirstTime: bool) {.impl: "detectorrailblock_onRedstoneUpdate".} =
  discard

proc destruct(self: DetectorRailBlock) {.impl: "detectorrailblock_destruct".} =
  Block_destruct(self)
