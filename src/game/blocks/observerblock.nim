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

proc construct(self: ObserverBlock, name: string, id: int32) {.impl: "observerblock_construct".} =
  construct(FaceDirectionalBlock(self), name, id, Material.getMaterial(MaterialType(3)))
  self.setSolid(true)
  self.properties = BlockProperty(0)
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc destruct(self: ObserverBlock) {.impl: "observerblock_destruct".} =
  Block_destruct(self)

proc asItemInstance(self: ObserverBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "observerblock_asItemInstance".} =
  let st = self.getBlockState(BlockStateBlockStates(0xf))
  initItemInstance(Block.mObserver, 1, int32((3'u32 shl ((st.endBit + 1 - st.numBits) and 0x1f)) and 0xff))

proc neighborChanged(self: ObserverBlock, a0: BlockSource, a1: BlockPos, a2: BlockPos) {.impl: "observerblock_neighborChanged".} =
  if a0.getLevel2().isClientSide():
    return
  let data = a0.getData(a1)
  let facing = cast[int8](stateGet(self.getBlockState(BlockStateBlockStates(0xf)), data))
  if a1.neighbor(facing) == a2:
    let system = a0.getDimension2().getCircuitSystem()
    var c = system.sceneGraph.getComponent(a1, 0x4d435043'u64)
    if c.isNil:
      c = system.sceneGraph.getFromPendingAdd(a1, 0x4d435043'u64)
      if c.isNil:
        return
    c.setStrength(1)

proc onPlace(self: ObserverBlock, a0: BlockSource, a1: BlockPos) {.impl: "observerblock_onPlace".} =
  let data = a0.getData(a1)
  let facing = cast[int8](stateGet(self.getBlockState(BlockStateBlockStates(0xf)), data))
  let system = a0.getDimension2().getCircuitSystem()
  let c = circuitCreate(system, a1, a0, facing, PulseCapacitor, newPulseCapacitor(), 0x4d435043'u64)
  if not c.isNil:
    c.allowAttachments(true)
    c.unk29 = true
    c.setStrength(1)

proc onLoaded(self: ObserverBlock, a0: BlockSource, a1: BlockPos) {.impl: "observerblock_onLoaded".} =
  let data = a0.getData(a1)
  let facing = cast[int8](stateGet(self.getBlockState(BlockStateBlockStates(0xf)), data))
  let system = a0.getDimension2().getCircuitSystem()
  let c = circuitCreate(system, a1, a0, facing, PulseCapacitor, newPulseCapacitor(), 0x4d435043'u64)
  if not c.isNil:
    c.allowAttachments(true)
    c.unk29 = true

proc onRedstoneUpdate(self: ObserverBlock, a0: BlockSource, a1: BlockPos, a2: int32, a3: bool) {.impl: "observerblock_onRedstoneUpdate".} =
  discard

proc shouldConnectToRedstone(self: ObserverBlock, a0: BlockSource, a1: BlockPos, a2: int32): bool {.impl: "observerblock_shouldConnectToRedstone".} =
  int32(a0.getData(a1) and 7) == a2

proc getVariant(self: ObserverBlock, a0: int32): int32 {.impl: "observerblock_getVariant".} =
  -1
