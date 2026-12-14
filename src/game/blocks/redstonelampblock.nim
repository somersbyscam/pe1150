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

proc construct(self: RedstoneLampBlock, name: string, id: int32, a2: bool) {.impl: "redstonelampblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(0x1e)))
  self.lit = a2
  if a2:
    discard Block_setLightEmission(self, 1'f32)

proc getResource(self: RedstoneLampBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "redstonelampblock_getResource".} =
  int32(Block.mUnlitRedStoneLamp.blockId.value)

proc asItemInstance(self: RedstoneLampBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "redstonelampblock_asItemInstance".} =
  initItemInstance(Block.mUnlitRedStoneLamp)

proc getSilkTouchItemInstance(self: RedstoneLampBlock, a0: uint8): ItemInstance {.impl: "redstonelampblock_getSilkTouchItemInstance".} =
  initItemInstance(Block.mUnlitRedStoneLamp)

proc shouldConnectToRedstone(self: RedstoneLampBlock, a0: BlockSource, a1: BlockPos, a2: int32): bool {.impl: "redstonelampblock_shouldConnectToRedstone".} =
  false

proc onRedstoneUpdate(self: RedstoneLampBlock, a0: BlockSource, a1: BlockPos, a2: int32, a3: bool) {.impl: "redstonelampblock_onRedstoneUpdate".} =
  if not a0.getLevel2().isClientSide():
    let system = a0.getDimension2().getCircuitSystem()
    system.lockGraph = true
    let queue = a0.getTickQueue(a1)
    if a2 == 0:
      queue[].add(a0, a1, self.blockId, 4, 0)
    else:
      queue[].remove(a1, self.blockId)
      if not self.lit:
        discard a0.setBlock(a1, Block.mLitRedStoneLamp.blockId, 3)
    system.lockGraph = false

proc onLoaded(self: RedstoneLampBlock, a0: BlockSource, a1: BlockPos) {.impl: "redstonelampblock_onLoaded".} =
  if not a0.getLevel2().isClientSide():
    let system = a0.getDimension2().getCircuitSystem()
    let c = circuitCreate(system, a1, a0, 0, ConsumerComponent, newConsumerComponent(), 0x43534343'u64)
    if not c.isNil:
      c.propagatePower = true

proc onPlace(self: RedstoneLampBlock, a0: BlockSource, a1: BlockPos) {.impl: "redstonelampblock_onPlace".} =
  Block_onPlace(self, a0, a1)
  self.onLoaded(a0, a1)

proc tick(self: RedstoneLampBlock, a0: BlockSource, a1: BlockPos, a2: var Random) {.impl: "redstonelampblock_tick".} =
  if not a0.getLevel2().isClientSide():
    let system = a0.getDimension2().getCircuitSystem()
    let strength = system[].getStrength(a1)
    if self.lit and strength == Redstone.SIGNAL_MIN:
      system.lockGraph = true
      discard a0.setBlock(a1, Block.mUnlitRedStoneLamp.blockId, 3)
      system.lockGraph = false

proc destruct(self: RedstoneLampBlock) {.impl: "redstonelampblock_destruct".} =
  Block_destruct(self)
