import api
import game/blocks/blockstypes

proc construct(self: ChestBlock, name: string, id: int32, chestType: ChestBlockChestType, materialType: MaterialType) {.impl: "chestblock_construct".} =
  construct(EntityBlock(self), name, id, Material.getMaterial(materialType))
  self.chestType = chestType
  Block_setVisualShape(self, Vec3(x: 0.02500000037252903'f32, y: 0'f32, z: 0.02500000037252903'f32), Vec3(x: 0.9750000238418579'f32, y: 0.95000005'f32, z: 0.9750000238418579'f32))
  self.setSolid(false)
  self.setPushesOutItems(true)
  self.properties = BlockProperty(0x10000)
  self.blockEntityType = BlockEntityType(2)

proc init(self: ChestBlock): Block {.impl: "chestblock_init".} =
  Block.mTranslucency[self.blockId.value] = 0.5'f32
  self

proc getPlacementDataValue(self: ChestBlock, entity: Entity, pos: BlockPos, face: int8, clickPos: Vec3, itemValue: int32): int32 {.impl: "chestblock_getPlacementDataValue".} =
  facingPlacementData(self, entity)

proc updateSignalStrength(self: ChestBlock, region: BlockSource, pos: BlockPos, strength: int32) {.impl: "chestblock_updateSignalStrength".} =
  if not region.getLevel2().isClientSide() and int32(self.chestType) == 1:
    var signal = 0'i32
    if signal < strength:
      signal = strength
    if 15 < strength:
      signal = 15
    let circuit = region.getDimension2().getCircuitSystem()
    circuit[].setStrength(pos, signal)
    let be = ChestBlockEntity(region.getBlockEntity(pos))
    if be != nil and be.isLargeChest():
      region.getDimension2().getCircuitSystem()[].setStrength(be.getPairedChestPosition(), signal)

proc hasComparatorSignal(self: ChestBlock): bool {.impl: "chestblock_hasComparatorSignal".} =
  true

proc getComparatorSignal(self: ChestBlock, region: BlockSource, pos: BlockPos, face: int8, aux: int32): int32 {.impl: "chestblock_getComparatorSignal".} =
  let be = region.getBlockEntity(pos)
  if be == nil:
    return Block_getComparatorSignal(self, region, pos, face, aux)
  ChestBlockEntity(be).container.getRedstoneSignalFromContainer()

proc getMappedFace(self: ChestBlock, face: int8, aux: int32): int32 {.impl: "chestblock_getMappedFace".} =
  if cast[uint8](face) > 1:
    if int32(face) != int32(blockStateValue(self.getBlockState(BlockStateBlockStates(0xf)), uint8(aux and 0xff))):
      return 5
    return 3
  1

proc onLoaded(self: ChestBlock, region: BlockSource, pos: BlockPos) {.impl: "chestblock_onLoaded".} =
  if int32(self.chestType) == 1:
    if not region.getLevel2().isClientSide():
      let system = region.getDimension2().getCircuitSystem()
      let c = createCircuit(system, pos, region, 0'i8, ProducerComponent, newProducerComponent(), 0x43535043'u64)
      if c != nil:
        c.setStrength(Redstone.SIGNAL_NONE)
        c.allowAttachments(true)
        c.unk29 = true
        c.setStopPower(true)
  let full = region.getBlockAndData(pos)
  if uint8(full.data - 2'u8) > 3'u8:
    discard region.setBlockAndData(pos, FullBlock(id: full.id, data: 2), 3, nil)

proc shouldConnectToRedstone(self: ChestBlock, region: BlockSource, pos: BlockPos, direction: int32): bool {.impl: "chestblock_shouldConnectToRedstone".} =
  int32(self.chestType) == 1

proc onPlace(self: ChestBlock, region: BlockSource, pos: BlockPos) {.impl: "chestblock_onPlace".} =
  Block_onPlace(self, region, pos)
  self.onLoaded(region, pos)

proc onRemove(self: ChestBlock, region: BlockSource, pos: BlockPos) {.impl: "chestblock_onRemove".} =
  let be = region.getBlockEntity(pos)
  if be != nil:
    if int32(be.getType()) == 2:
      ChestBlockEntity(be).unpair()
      if not region.getLevel2().isClientSide():
        ChestBlockEntity(be).container.dropContents(region, initVec3(pos), true)
  Block_onRemove(self, region, pos)

proc use(self: ChestBlock, player: Player, pos: BlockPos): bool {.impl: "chestblock_use".} =
  var region = player.getRegion()
  var chest = ChestBlockEntity(region.getBlockEntity(pos))
  if chest == nil:
    return false
  region = player.getRegion()
  if not player.getLevel().isClientSide():
    if chest.canOpen(region):
      chest.openBy(player)
      if int32(self.chestType) == 1:
        var opened = chest.getOpenCount()
        if chest.isLargeChest():
          chest = ChestBlockEntity(region.getBlockEntity(chest.getPairedChestPosition()))
          if chest != nil:
            opened = opened + chest.getOpenCount()
        self.updateSignalStrength(region, pos, opened)
  true

proc getSecondPart(self: ChestBlock, region: BlockSource, pos: BlockPos, outPos: var BlockPos): bool {.impl: "chestblock_getSecondPart".} =
  let be = ChestBlockEntity(region.getBlockEntity(pos))
  if be == nil:
    return false
  if be.isMainSubchest():
    return false
  if not be.isLargeChest():
    return false
  outPos = be.getPairedChestPosition()
  true

proc isInteractiveBlock(self: ChestBlock): bool {.impl: "chestblock_isInteractiveBlock".} =
  true

proc isContainerBlock(self: ChestBlock): bool {.impl: "chestblock_isContainerBlock".} =
  true

proc canBeSilkTouched(self: ChestBlock): bool {.impl: "chestblock_canBeSilkTouched".} =
  false

proc onMove(self: ChestBlock, region: BlockSource, fromPos: BlockPos, toPos: BlockPos) {.impl: "chestblock_onMove".} =
  let be = ChestBlockEntity(region.getBlockEntity(fromPos))
  if be != nil:
    be.onMove(region, fromPos, toPos)

proc detachesOnPistonMove(self: ChestBlock, region: BlockSource, pos: BlockPos): bool {.impl: "chestblock_detachesOnPistonMove".} =
  true

proc checkIsPathable(self: ChestBlock, entity: Entity, lastPathPos: BlockPos, pathPos: BlockPos): bool {.impl: "chestblock_checkIsPathable".} =
  true

proc destruct(self: ChestBlock) {.impl: "chestblock_destruct".} =
  Block_destruct(self)
