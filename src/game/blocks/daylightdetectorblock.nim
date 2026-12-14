import gamemath
import api
import game/blocks/blockstypes

proc construct(self: DaylightDetectorBlock, name: string, id: int32, isInverted: bool) {.impl: "daylightdetectorblock_construct".} =
  construct(EntityBlock(self), name, id, Material.getMaterial(MaterialType(2)))
  self.isInverted = isInverted
  Block_setVisualShape(self, Vec3(x: 0, y: 0, z: 0), Vec3(x: 1'f32, y: 0.375'f32, z: 1'f32))
  self.setSolid(false)
  self.setPushesOutItems(true)
  self.properties = BlockProperty(0)
  self.blockEntityType = BlockEntityType(10)

proc updateShape(self: DaylightDetectorBlock, region: BlockSource, pos: BlockPos) {.impl: "daylightdetectorblock_updateShape".} =
  self.setVisualShape(Vec3(x: 0, y: 0, z: 0), Vec3(x: 1'f32, y: 0.375'f32, z: 1'f32))

proc onLoaded(self: DaylightDetectorBlock, region: BlockSource, pos: BlockPos) {.impl: "daylightdetectorblock_onLoaded".} =
  if not region.getLevel2().isClientSide():
    let system = region.getDimension2().getCircuitSystem()
    let c = createCircuit(system, pos, region, 1'i8, ProducerComponent, newProducerComponent(), 0x43535043'u64)
    if c != nil:
      c.setStrength(int32(stateValue(self, 0x21, region.getData(pos))))
      c.unk29 = true

proc onPlace(self: DaylightDetectorBlock, region: BlockSource, pos: BlockPos) {.impl: "daylightdetectorblock_onPlace".} =
  self.onLoaded(region, pos)

proc onRemove(self: DaylightDetectorBlock, region: BlockSource, pos: BlockPos) {.impl: "daylightdetectorblock_onRemove".} =
  if not region.getLevel2().isClientSide():
    region.getDimension2().getCircuitSystem()[].removeComponents(pos)

proc updateSignalStrength(self: DaylightDetectorBlock, region: BlockSource, pos: BlockPos) {.impl: "daylightdetectorblock_updateSignalStrength".} =
  let dim = region.getDimension2()
  if dim.defaultBrightness.sky.value != Brightness.MIN.value:
    let pair = region.getBrightnessPair(pos)
    let darken = dim.getSkyDarken()
    let angle = dim.getSunAngle(1.0'f32)
    var f: float32
    if angle >= Math.PI:
      f = ((Math.PI + Math.PI) - angle) * 0.2'f32
    else:
      f = -0.2'f32 * angle
    let idx = int(ftoi((angle + f) * Math.mSinScale + 16384.0'f32)) and 0xffff
    let r = round(float32(int32(pair.sky.value) - int32(darken.value)) * Math.mSin[idx])
    let v = ftoi(r)
    var s = 0'i32
    if -1 < v:
      s = v
    if Redstone.SIGNAL_MAX < v:
      s = Redstone.SIGNAL_MAX
    if self.isInverted:
      s = Redstone.SIGNAL_MAX - s
    let full = region.getBlockAndData(pos)
    discard region.setBlockAndData(pos, FullBlock(id: full.id, data: stateWith(self, 0x21, full.data, cast[uint32](s))), 3, nil)
    if not region.getLevel2().isClientSide():
      dim.getCircuitSystem()[].setStrength(pos, s)

proc use(self: DaylightDetectorBlock, player: Player, pos: BlockPos): bool {.impl: "daylightdetectorblock_use".} =
  let region = player.getRegion()
  if not region.getLevel2().isClientSide():
    let system = region.getDimension2().getCircuitSystem()
    system.lockGraph = true
    let level = int8(Redstone.SIGNAL_MAX - int32(stateValue(self, 0x21, region.getData(pos))))
    let blk = if not self.isInverted: Block.mDaylightDetectorInverted else: Block.mDaylightDetector
    discard player.getRegion().setBlockAndData(pos, FullBlock(id: blk.blockId, data: cast[uint8](level)), 2, player)
    DaylightDetectorBlock(blk).updateSignalStrength(player.getRegion(), pos)
    system.lockGraph = false
  true

proc shouldConnectToRedstone(self: DaylightDetectorBlock, region: BlockSource, pos: BlockPos, direction: int32): bool {.impl: "daylightdetectorblock_shouldConnectToRedstone".} =
  true

proc getVariant(self: DaylightDetectorBlock, aux: int32): int32 {.impl: "daylightdetectorblock_getVariant".} =
  int32(self.isInverted)

proc getResource(self: DaylightDetectorBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "daylightdetectorblock_getResource".} =
  int32(Block.mDaylightDetector.blockId.value)

proc asItemInstance(self: DaylightDetectorBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "daylightdetectorblock_asItemInstance".} =
  initItemInstance(Block.mDaylightDetector)

proc getSilkTouchItemInstance(self: DaylightDetectorBlock, aux: uint8): ItemInstance {.impl: "daylightdetectorblock_getSilkTouchItemInstance".} =
  initItemInstance(Block.mDaylightDetector)

proc destruct(self: DaylightDetectorBlock) {.impl: "daylightdetectorblock_destruct".} =
  Block_destruct(self)

proc isInteractiveBlock(self: DaylightDetectorBlock): bool {.impl: "daylightdetectorblock_isInteractiveBlock".} =
  true
