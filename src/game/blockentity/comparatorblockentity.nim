import api

proc construct(self: ComparatorBlockEntity, pos: BlockPos) {.impl: "comparatorblockentity_construct".} =
  construct(BlockEntity(self), betComparator, pos, "Comparator")
  self.outputSignal = 0

proc save(self: ComparatorBlockEntity, tag: CompoundTag): bool {.impl: "comparatorblockentity_save".} =
  discard BlockEntity_save(self, tag)
  tag.putInt("OutputSignal", self.outputSignal)
  true

proc load(self: ComparatorBlockEntity, tag: CompoundTag) {.impl: "comparatorblockentity_load".} =
  BlockEntity_load(self, tag)
  self.outputSignal = tag.getInt("OutputSignal")

proc tick(self: ComparatorBlockEntity, region: BlockSource) {.impl: "comparatorblockentity_tick".} =
  if not region.getLevel2().isClientSide() and not region.getDimension2().isRedstoneTick():
    let pos = self.position
    let data = region.getData(pos)
    let state = Block.mPoweredComparator.getBlockState(BlockStateBlockStates(0xc))
    let dir = (uint32(data) shr ((1'u32 - state.numBits + state.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - state.numBits) and 0x1f))
    let face = Direction.DIRECTION_FACING[dir]
    let front = pos.relative(face, 1)
    let blk = region.getBlock(front)
    var strength = 0'i32
    var has = false
    if blk.hasComparatorSignal():
      strength = blk.getComparatorSignal(region, front, face, int32(region.getData(front)))
      has = true
    elif blk.isSolidBlockingBlock() and not blk.isSignalSource():
      let behind = front.relative(face, 1)
      let blk2 = region.getBlock(behind)
      if blk2.hasComparatorSignal():
        strength = blk2.getComparatorSignal(region, behind, face, int32(region.getData(behind)))
        has = true
    let circuit = region.getDimension2().getCircuitSystem()
    var comp = circuit[].sceneGraph.getComponent(pos, 0x4d434352'u64)
    if comp == nil:
      comp = circuit[].sceneGraph.getFromPendingAdd(pos, 0x4d434352'u64)
    if comp != nil:
      if has:
        ComparatorCapacitor(comp).setAnalogStrength(strength, face)
      else:
        ComparatorCapacitor(comp).clearAnalogStrength(face)
  BlockEntity_tick(self, region)

proc getOutputSignal(self: ComparatorBlockEntity): int32 {.impl: "comparatorblockentity_getOutputSignal".} =
  self.outputSignal

proc setOutputSignal(self: ComparatorBlockEntity, signal: int32) {.impl: "comparatorblockentity_setOutputSignal".} =
  const signalMax = 15'i32
  self.outputSignal = min(signal, signalMax)
  self.setChanged()

proc destruct(self: ComparatorBlockEntity) {.impl: "comparatorblockentity_destruct".} =
  BlockEntity_destruct(self)
