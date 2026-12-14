import api

template stateGet(st: BlockState, data: untyped): uint32 =
  (uint32(uint8(data)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

proc construct(self: WoodSlabBlockItem, name: string, id: int32) {.impl: "woodslabblock_construct".} =
  construct(AuxDataBlockItem(self), name, id, Block.mWoodenSlab)

proc useOn(self: WoodSlabBlockItem, a0: var ItemInstance, a1: Entity, a2: BlockPos, a3: int8, a4: float32, a5: float32, a6: float32): bool {.impl: "woodslabblock_useOn".} =
  if a0.count == 0:
    return false
  let region = a1.getRegion()
  let fb = region.getBlockAndData(a2)
  let slab = Block.mWoodenSlab
  let wood = stateGet(slab.getBlockState(BlockStateBlockStates(0x18)), a0.getAuxValue() and 0xff)
  let st = slab.getBlockState(BlockStateBlockStates(0x18))
  let bottom = SlabBlock.isBottomSlab(int32(fb.data))
  let st3 = slab.getBlockState(BlockStateBlockStates(0x18))
  let newData = uint8((not st3.getMask() and uint32(fb.data)) or (wood shl ((st3.endBit + 1 - st3.numBits) and 0x1f)))
  var face = a3

  let faceOk = (not bottom or a3 != 1) and (bottom or a3 != 0)
  if faceOk or wood != stateGet(st, fb.data) or fb.id.value != slab.blockId.value:
    var pos = a2
    discard BlockItem_calculatePlacePos(self, a0, a1, face, pos)
    return BlockItem_useOn(self, a0, a1, pos, face, a4, a5, a6)
  var box = initAABB()
  let dbl = Block.mDoubleWoodenSlab
  let shape = dbl.getAABB(region, a2, box, 0, false, 0)
  if region.isUnobstructedByEntities(shape, nil):
    if region.setBlockAndData(a2, FullBlock(id: dbl.blockId, data: newData), 3, a1):
      let level = region.getLevel2()
      let p = Vec3(x: float32(a2.x) + 0.5'f32, y: float32(a2.y) + 0.5'f32, z: float32(a2.z) + 0.5'f32)
      level.broadcastSoundEvent(region, LevelSoundEvent(0), p, int32(dbl.blockId.value), EntityType(1), false, false)
      a1.useItem(a0)
  true

proc calculatePlacePos(self: WoodSlabBlockItem, inst: var ItemInstance, entity: Entity, face: var int8, pos: var BlockPos): bool {.impl: "woodslabblock_calculatePlacePos".} =
  true

proc construct(self: WoodSlabBlock, name: string, id: int32, a2: bool) {.impl: "woodslabblock_constructV2".} =
  construct(SlabBlock(self), name, id, a2, Material.getMaterial(MaterialType(2)))
  self.unk27c = 0

proc getVariant(self: WoodSlabBlock, a0: int32): int32 {.impl: "woodslabblock_getVariant".} =
  int32(stateGet(self.getBlockState(BlockStateBlockStates(0x18)), a0 and 0xff))

proc getResource(self: WoodSlabBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "woodslabblock_getResource".} =
  int32(Block.mWoodenSlab.blockId.value)

proc getSpawnResourcesAuxValue(self: WoodSlabBlock, aux: uint8): uint8 {.impl: "woodslabblock_getSpawnResourcesAuxValue".} =
  uint8(stateGet(self.getBlockState(BlockStateBlockStates(0x18)), aux))

proc asItemInstance(self: WoodSlabBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "woodslabblock_asItemInstance".} =
  let st = self.getBlockState(BlockStateBlockStates(0x18))
  initItemInstance(Block.mWoodenSlab, 1, int32((stateGet(st, aux and 0xff) shl ((st.endBit + 1 - st.numBits) and 0x1f)) and 0xff))

proc isValidAuxValue(self: WoodSlabBlock, a0: int32): bool {.impl: "woodslabblock_isValidAuxValue".} =
  WoodBlock.isValidWoodMaterial(a0)

proc buildDescriptionName(self: WoodSlabBlock, aux: uint8): string {.impl: "woodslabblock_buildDescriptionName".} =
  let v = stateGet(self.getBlockState(BlockStateBlockStates(0x18)), aux)
  let idx = if v < 7: int(v) else: 0
  let names = ["oak", "spruce", "birch", "jungle", "acacia", "big_oak", ""]
  var s = self.descriptionId
  s.add "."
  s.add names[idx]
  s.add ".name"
  I18n.get(s)

proc destruct(self: WoodSlabBlockItem) {.impl: "woodslabblock_destruct".} =
  Item_destruct(self)

proc destruct(self: WoodSlabBlock) {.impl: "woodslabblock_destructV2".} =
  Block_destruct(self)
