import api
import game/blocks/blockstypes

proc construct(self: FurnaceBlock, name: string, id: int32, lit: bool) {.impl: "furnaceblock_construct".} =
  construct(EntityBlock(self), name, id, Material.getMaterial(MaterialType(3)))
  self.lit = lit
  self.blockEntityType = BlockEntityType(1)

proc getResource(self: FurnaceBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "furnaceblock_getResource".} =
  int32(Block.mFurnace.blockId.value)

proc getMappedFace(self: FurnaceBlock, face: int8, aux: int32): int32 {.impl: "furnaceblock_getMappedFace".} =
  if cast[uint8](face) > 1:
    if int32(face) == int32(blockStateValue(self.getBlockState(BlockStateBlockStates(0xf)), uint8(aux and 0xff))):
      return if self.lit: 5 else: 3
    return 2
  1

proc animateTick(self: FurnaceBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "furnaceblock_animateTick".} =
  if self.lit:
    let dir = stateValue(self, 0xf, region.getData(pos))
    let fx = float32(pos.x)
    let y = randUnit(random) * 0.375'f32 + float32(pos.y)
    let fz = float32(pos.z)
    let off = (randUnit(random) * 0.6'f32 + -0.3'f32) + 0.5'f32
    let level = region.getLevel2()
    var at: Vec3
    case dir
    of 2: at = Vec3(x: off + fx, y: y, z: -0.01999998'f32 + fz)
    of 3: at = Vec3(x: off + fx, y: y, z: fz + 1.02'f32)
    of 4: at = Vec3(x: fx + -0.01999998'f32, y: y, z: fz + off)
    of 5: at = Vec3(x: fx + 1.02'f32, y: y, z: fz + off)
    else: return
    discard level.addParticle(ParticleType(4), at, Vec3.ZERO, 0)
    discard level.addParticle(ParticleType(7), at, Vec3.ZERO, 0)

proc use(self: FurnaceBlock, player: Player, pos: BlockPos): bool {.impl: "furnaceblock_use".} =
  if not player.getLevel().isClientSide():
    let be = player.getRegion().getBlockEntity(pos)
    if be != nil and be.isType(BlockEntityType(1)):
      player.openFurnace(be.getPosition())
  true

proc setLit(T: typedesc[FurnaceBlock], lit: bool, region: BlockSource, pos: BlockPos) {.impl: "furnaceblock_setLit".} =
  let cur = region.getBlockAndData(pos)
  let be = region.getBlockEntity(pos)
  if be != nil and be.isType(BlockEntityType(1)):
    FurnaceBlock.mNoDrop = true
    let blk = if lit: Block.mLitFurnace else: Block.mFurnace
    discard region.setBlockAndData(pos, FullBlock(id: blk.blockId, data: cur.data), 3, nil)
    FurnaceBlock.mNoDrop = false

proc getPlacementDataValue(self: FurnaceBlock, entity: Entity, pos: BlockPos, face: int8, clickPos: Vec3, itemValue: int32): int32 {.impl: "furnaceblock_getPlacementDataValue".} =
  facingPlacementData(self, entity)

proc onPlace(self: FurnaceBlock, region: BlockSource, pos: BlockPos) {.impl: "furnaceblock_onPlace".} =
  let cur = region.getBlockAndData(pos)
  let shifted = (if cur.data < 2: 0xd'i32 else: -2'i32) + int32(cur.data)
  discard region.setBlockAndData(pos, FullBlock(id: cur.id, data: uint8((shifted mod 4 + 2) and 0xff)), 3, nil)

proc onRemove(self: FurnaceBlock, region: BlockSource, pos: BlockPos) {.impl: "furnaceblock_onRemove".} =
  if not FurnaceBlock.mNoDrop:
    if not region.getLevel2().isClientSide():
      let be = region.getBlockEntity(pos)
      if be != nil:
        FurnaceBlockEntity(be).container.dropContents(region, initVec3(pos), false)
  Block_onRemove(self, region, pos)

proc isInteractiveBlock(self: FurnaceBlock): bool {.impl: "furnaceblock_isInteractiveBlock".} =
  true

proc isContainerBlock(self: FurnaceBlock): bool {.impl: "furnaceblock_isContainerBlock".} =
  true

proc isCraftingBlock(self: FurnaceBlock): bool {.impl: "furnaceblock_isCraftingBlock".} =
  true

proc hasComparatorSignal(self: FurnaceBlock): bool {.impl: "furnaceblock_hasComparatorSignal".} =
  true

proc getComparatorSignal(self: FurnaceBlock, region: BlockSource, pos: BlockPos, face: int8, aux: int32): int32 {.impl: "furnaceblock_getComparatorSignal".} =
  let be = region.getBlockEntity(pos)
  if be == nil:
    return Block_getComparatorSignal(self, region, pos, face, aux)
  FurnaceBlockEntity(be).container.getRedstoneSignalFromContainer()

proc getSilkTouchItemInstance(self: FurnaceBlock, aux: uint8): ItemInstance {.impl: "furnaceblock_getSilkTouchItemInstance".} =
  initItemInstance(Block.mFurnace)

proc destruct(self: FurnaceBlock) {.impl: "furnaceblock_destruct".} =
  Block_destruct(self)
