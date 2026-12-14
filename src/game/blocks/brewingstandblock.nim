import api
import game/blocks/blockstypes

proc construct(self: BrewingStandBlock, name: string, id: int32) {.impl: "brewingstandblock_construct".} =
  construct(EntityBlock(self), name, id, Material.getMaterial(MaterialType(4)))
  self.setSolid(false)
  self.setPushesOutItems(true)
  self.properties = BlockProperty(0)
  self.renderLayer = BlockRenderLayer(6)
  self.blockEntityType = BlockEntityType(8)
  self.setVisualShape(Vec3(x: 0, y: 0, z: 0), Vec3(x: 1'f32, y: 1'f32, z: 1'f32))
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc getResource(self: BrewingStandBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "brewingstandblock_getResource".} =
  int32(Item.mBrewing_stand.id)

proc asItemInstance(self: BrewingStandBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "brewingstandblock_asItemInstance".} =
  initItemInstance(Item.mBrewing_stand)

proc buildDescriptionName(self: BrewingStandBlock, aux: uint8): string {.impl: "brewingstandblock_buildDescriptionName".} =
  I18n.get("item.brewing_stand.name")

proc addAABBs(self: BrewingStandBlock, region: BlockSource, pos: BlockPos, intersectTestBox: ptr AABB, shapes: var seq[AABB]) {.impl: "brewingstandblock_addAABBs".} =
  var box = initAABB(Vec3(x: 0.4375'f32, y: 0'f32, z: 0.4375'f32), Vec3(x: 0.5625'f32, y: 0.875'f32, z: 0.5625'f32))
  box.move(initVec3(pos))
  discard self.addAABB(box, intersectTestBox, shapes)
  box.set(Vec3.ZERO, Vec3(x: 1'f32, y: 0.125'f32, z: 1'f32))
  box.move(initVec3(pos))
  discard self.addAABB(box, intersectTestBox, shapes)

proc addCollisionShapes(self: BrewingStandBlock, region: BlockSource, pos: BlockPos, intersectTestBox: ptr AABB, shapes: var seq[AABB], entity: Entity): bool {.impl: "brewingstandblock_addCollisionShapes".} =
  self.addAABBs(region, pos, intersectTestBox, shapes)
  true

proc animateTick(self: BrewingStandBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "brewingstandblock_animateTick".} =
  let px = float32(pos.x)
  let x = randUnit(random) * 0.2'f32 + 0.4'f32 + px
  let by = float32(pos.y) + 0.7'f32
  let y = randUnit(random) * 0.3'f32 + by
  let z = randUnit(random) * 0.2'f32 + 0.4'f32 + float32(pos.z)
  discard region.getLevel2().addParticle(ParticleType(4), Vec3(x: x, y: y, z: z), Vec3.ZERO, 0)

proc use(self: BrewingStandBlock, player: Player, pos: BlockPos): bool {.impl: "brewingstandblock_use".} =
  if not player.getLevel().isClientSide():
    let be = player.getRegion().getBlockEntity(pos)
    if be != nil:
      player.openBrewingStand(be.getPosition())
  true

proc onRemove(self: BrewingStandBlock, region: BlockSource, pos: BlockPos) {.impl: "brewingstandblock_onRemove".} =
  if not BrewingStandBlock.mNoDrop:
    if not region.getLevel2().isClientSide():
      let be = region.getBlockEntity(pos)
      if be != nil:
        BrewingStandBlockEntity(be).container.dropContents(region, initVec3(pos), false)
  Block_onRemove(self, region, pos)

proc isInteractiveBlock(self: BrewingStandBlock): bool {.impl: "brewingstandblock_isInteractiveBlock".} =
  true

proc isContainerBlock(self: BrewingStandBlock): bool {.impl: "brewingstandblock_isContainerBlock".} =
  true

proc isCraftingBlock(self: BrewingStandBlock): bool {.impl: "brewingstandblock_isCraftingBlock".} =
  true

proc hasComparatorSignal(self: BrewingStandBlock): bool {.impl: "brewingstandblock_hasComparatorSignal".} =
  true

proc getComparatorSignal(self: BrewingStandBlock, region: BlockSource, pos: BlockPos, face: int8, aux: int32): int32 {.impl: "brewingstandblock_getComparatorSignal".} =
  let be = region.getBlockEntity(pos)
  if be == nil:
    return Block_getComparatorSignal(self, region, pos, face, aux)
  BrewingStandBlockEntity(be).container.getRedstoneSignalFromContainer()

proc canBeSilkTouched(self: BrewingStandBlock): bool {.impl: "brewingstandblock_canBeSilkTouched".} =
  false

proc destruct(self: BrewingStandBlock) {.impl: "brewingstandblock_destruct".} =
  Block_destruct(self)
