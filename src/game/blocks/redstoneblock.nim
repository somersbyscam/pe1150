import api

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

proc construct(self: RedstoneBlock, name: string, id: int32) {.impl: "redstoneblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(4)))

proc shouldConnectToRedstone(self: RedstoneBlock, a0: BlockSource, a1: BlockPos, a2: int32): bool {.impl: "redstoneblock_shouldConnectToRedstone".} =
  true

proc onLoaded(self: RedstoneBlock, a0: BlockSource, a1: BlockPos) {.impl: "redstoneblock_onLoaded".} =
  if not a0.getLevel2().isClientSide():
    let system = a0.getDimension2().getCircuitSystem()
    let c = circuitCreate(system, a1, a0, 6, ProducerComponent, newProducerComponent(), 0x43535043'u64)
    if not c.isNil:
      c.setStrength(Redstone.SIGNAL_MAX)

proc isSignalSource(self: RedstoneBlock): bool {.impl: "redstoneblock_isSignalSource".} =
  true

proc onPlace(self: RedstoneBlock, a0: BlockSource, a1: BlockPos) {.impl: "redstoneblock_onPlace".} =
  self.onLoaded(a0, a1)

proc destruct(self: RedstoneBlock) {.impl: "redstoneblock_destruct".} =
  Block_destruct(self)
