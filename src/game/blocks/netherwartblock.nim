import api

template stateGet(st: BlockState, data: untyped): uint32 =
  (uint32(uint8(data)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

proc construct(self: NetherWartBlock, name: string, id: int32) {.impl: "netherwartblock_construct".} =
  construct(BushBlock(self), name, id, Material.getMaterial(MaterialType(8)))
  Block_setTicking(self, true)
  self.setVisualShape(Vec3(x: 0, y: 0, z: 0), Vec3(x: 1, y: 0.25, z: 1))

proc tick(self: NetherWartBlock, a0: BlockSource, a1: BlockPos, a2: var Random) {.impl: "netherwartblock_tick".} =
  let data = a0.getData(a1)
  let age = stateGet(self.getBlockState(BlockStateBlockStates(1)), data)
  if age < 3:
    let r = a2.genrand_int32()
    if r == (r div 5 and 0x3ffffffe'u32) * 5:
      let st = self.getBlockState(BlockStateBlockStates(1))
      let v = (not st.getMask() and uint32(data)) or (((age + 1) shl ((st.endBit + 1 - st.numBits) and 0x1f)) and 0xff)
      discard a0.setBlockAndData(a1.x, a1.y, a1.z, self.blockId, uint8(v and 0xff), 2)
  BushBlock_tick(self, a0, a1, a2)

proc getResource(self: NetherWartBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "netherwartblock_getResource".} =
  -1

proc getResourceCount(self: NetherWartBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "netherwartblock_getResourceCount".} =
  0

proc canSurvive(self: NetherWartBlock, a0: BlockSource, a1: BlockPos): bool {.impl: "netherwartblock_canSurvive".} =
  self.mayPlaceOn(a0.getBlock(BlockPos(x: a1.x, y: a1.y - 1, z: a1.z)))

proc spawnResources(self: NetherWartBlock, a0: BlockSource, a1: BlockPos, a2: int32, a3: float32, a4: int32) {.impl: "netherwartblock_spawnResources".} =
  if not a0.getLevelConst().isClientSide():
    var count = 1'i32
    if stateGet(self.getBlockState(BlockStateBlockStates(1)), a2 and 0xff) > 2:
      count = int32(a0.getLevel2().getRandom().genrand_int32() mod 3'u32) + 2
    var i = 0'i32
    while true:
      discard self.popResource(a0, a1, initItemInstance(Item.mNether_wart))
      inc i
      if i >= count:
        break

proc growCropsToMax(self: NetherWartBlock, region: BlockSource, pos: BlockPos) {.impl: "netherwartblock_growCropsToMax".} =
  let st = self.getBlockState(BlockStateBlockStates(1))
  discard st.getMask()
  discard region.setBlockAndData(pos, self.blockId, uint8((3'u32 shl ((st.endBit + 1 - st.numBits) and 0x1f)) and 0xff), 2, nil)

proc canBeSilkTouched(self: NetherWartBlock): bool {.impl: "netherwartblock_canBeSilkTouched".} =
  false

proc mayPlaceOn(self: NetherWartBlock, other: Block): bool {.impl: "netherwartblock_mayPlaceOn".} =
  other.isType(Block.mSoulSand)

proc asItemInstance(self: NetherWartBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "netherwartblock_asItemInstance".} =
  initItemInstance(Item.mNether_wart)

proc destruct(self: NetherWartBlock) {.impl: "netherwartblock_destruct".} =
  Block_destruct(self)
