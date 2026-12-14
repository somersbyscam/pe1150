import api
import game/blocks/blockstypes

proc construct(self: AnvilBlock, name: string, id: int32, material: Material) {.impl: "anvilblock_construct".} =
  construct(HeavyBlock(self), name, id, Material.getMaterial(MaterialType(4)))
  self.setSolid(false)
  self.setPushesOutItems(true)
  self.properties = BlockProperty(0x1000)
  self.renderLayer = BlockRenderLayer(6)
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc isCubeShaped(T: typedesc[AnvilBlock]): bool {.impl: "anvilblock_isCubeShaped".} =
  false

proc isSolidRender(self: AnvilBlock): bool {.impl: "anvilblock_isSolidRender".} =
  false

proc shouldRenderFace(self: AnvilBlock, region: BlockSource, pos: BlockPos, face: int8, shape: AABB): bool {.impl: "anvilblock_shouldRenderFace".} =
  true

proc getDustColor(self: AnvilBlock, aux: uint8): Color {.impl: "anvilblock_getDustColor".} =
  Color.NIL

proc animateTick(self: AnvilBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "anvilblock_animateTick".} =
  discard

proc buildDescriptionName(self: AnvilBlock, aux: uint8): string {.impl: "anvilblock_buildDescriptionName".} =
  var s = if aux == 2: "tile.anvil.veryDamaged" elif aux == 1: "tile.anvil.slightlyDamaged" else: "tile.anvil.intact"
  s.add ".name"
  I18n.get(s)

proc getPlacementDataValue(self: AnvilBlock, entity: Entity, pos: BlockPos, face: int8, clickPos: Vec3, itemValue: int32): int32 {.impl: "anvilblock_getPlacementDataValue".} =
  let f = entity.getRotation().y * 0.011111111380159855'f32 + 0.5'f32
  var t = ftoi(f)
  if float32(t) > f:
    t = t -% 1
  let q = (t +% 1) and 3
  let damage = blockStateShift(Block.mAnvil.getBlockState(BlockStateBlockStates(8)), uint32(itemValue and 0xff))
  int32(stateWith(Block.mAnvil, 0xc, damage, uint32(q)))

proc getSpawnResourcesAuxValue(self: AnvilBlock, aux: uint8): uint8 {.impl: "anvilblock_getSpawnResourcesAuxValue".} =
  uint8(stateValue(Block.mAnvil, 8, aux))

proc asItemInstance(self: AnvilBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "anvilblock_asItemInstance".} =
  initItemInstance(Block.mAnvil, 1'i32, int32(stateValue(Block.mAnvil, 8, uint8(aux and 0xff))))

proc getVariant(self: AnvilBlock, aux: int32): int32 {.impl: "anvilblock_getVariant".} =
  let v = stateValue(Block.mAnvil, 8, uint8(aux and 0xff))
  if v > 2: 3'i32 else: int32(v)

proc getDataForSide(T: typedesc[AnvilBlock], aux: int32): int32 {.impl: "anvilblock_getDataForSide".} =
  int32(stateValue(Block.mAnvil, 0xc, uint8(aux and 0xff)))

proc breaksFallingBlocks(self: AnvilBlock, aux: int32): bool {.impl: "anvilblock_breaksFallingBlocks".} =
  false

proc isCraftingBlock(self: AnvilBlock): bool {.impl: "anvilblock_isCraftingBlock".} =
  true

proc canBeSilkTouched(self: AnvilBlock): bool {.impl: "anvilblock_canBeSilkTouched".} =
  false

proc falling(self: AnvilBlock): bool {.impl: "anvilblock_falling".} =
  true

proc onLand(self: AnvilBlock, region: BlockSource, pos: BlockPos) {.impl: "anvilblock_onLand".} =
  region.getLevel2().broadcastDimensionEvent(region, LevelEvent(0x3fe), initVec3(pos), 0, nil)

proc use(self: AnvilBlock, player: Player, pos: BlockPos): bool {.impl: "anvilblock_use".} =
  if not player.getLevel().isClientSide():
    player.openAnvil(pos)
  true

proc destruct(self: AnvilBlock) {.impl: "anvilblock_destruct".} =
  Block_destruct(self)
