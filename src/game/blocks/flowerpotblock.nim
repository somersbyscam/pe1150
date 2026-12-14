import api
import game/blocks/blockstypes

proc construct(self: FlowerPotBlock, name: string, id: int32) {.impl: "flowerpotblock_construct".} =
  construct(EntityBlock(self), name, id, Material.getMaterial(MaterialType(0xf)))
  Block_setVisualShape(self, Vec3(x: 0.3125'f32, y: 0, z: 0.3125'f32), Vec3(x: 0.6875'f32, y: 0.375'f32, z: 0.6875'f32))
  self.setSolid(false)
  Block.mTranslucency[id] = 0.5'f32
  self.properties = BlockProperty(0x2000000)
  self.renderLayer = BlockRenderLayer(6)
  self.blockEntityType = BlockEntityType(7)
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc isCubeShaped(T: typedesc[FlowerPotBlock]): bool {.impl: "flowerpotblock_isCubeShaped".} =
  false

proc isSolidRender(self: FlowerPotBlock): bool {.impl: "flowerpotblock_isSolidRender".} =
  false

proc isInteractiveBlock(self: FlowerPotBlock): bool {.impl: "flowerpotblock_isInteractiveBlock".} =
  true

proc use(self: FlowerPotBlock, player: Player, pos: BlockPos): bool {.impl: "flowerpotblock_use".} =
  var item = initItemInstance(player.getSelectedItem()[])
  if not item.valid or item.item == nil:
    return false
  if item.isNull():
    return false
  if item.blockObj == nil:
    return false
  let region = player.getRegion()
  let be = region.getBlockEntity(pos)
  if be == nil:
    return false
  if int32(be.getType()) != 7:
    return false
  let pot = FlowerPotBlockEntity(be)
  if pot.getPlantItem() != nil:
    return false
  let aux = uint32(item.getAuxValue())
  let plant = item.blockObj
  var v = 0'u32
  if plant.getBlockState(BlockStateBlockStates(0x18)).isInitialized():
    v = stateValue(plant, 0x18, uint8(aux and 0xff))
  if not self.isSupportedBlock(plant, int32(v)):
    return false
  if not player.getLevel().isClientSide():
    pot.setPlantItem(plant, int32(aux and 0xff))
    pot.setChanged()
    discard region.setBlockAndData(pos, FullBlock(id: Block.mFlowerPot.blockId, data: 1), 3, player)
  if not player.abilities.getBool(Abilities.INSTABUILD):
    item.remove(1)
    player.setSelectedItem(item)
  true

proc getFlowerPotEntity(self: FlowerPotBlock, region: BlockSource, pos: BlockPos): FlowerPotBlockEntity {.impl: "flowerpotblock_getFlowerPotEntity".} =
  let be = region.getBlockEntity(pos)
  if be == nil:
    return nil
  if int32(be.getType()) != 7:
    return nil
  FlowerPotBlockEntity(be)

proc isSupportedBlock(self: FlowerPotBlock, other: Block, aux: int32): bool {.impl: "flowerpotblock_isSupportedBlock".} =
  if other.isType(Block.mYellowFlower) or other.isType(Block.mRedFlower) or other.isType(Block.mCactus) or
      other.isType(Block.mBrownMushroom) or other.isType(Block.mRedMushroom) or other.isType(Block.mSapling) or
      other.isType(Block.mDeadBush):
    return true
  aux == 2 and other.isType(Block.mTallgrass)

proc neighborChanged(self: FlowerPotBlock, region: BlockSource, pos: BlockPos, neighborPos: BlockPos) {.impl: "flowerpotblock_neighborChanged".} =
  if not self.canSurvive(region, pos):
    let be = region.getBlockEntity(pos)
    if be != nil and int32(be.getType()) == 7:
      self.spawnResources(region, pos, FlowerPotBlockEntity(be).getItemData(), 1.0'f32, 0)
    discard region.removeBlock(pos)

proc mayPlace(self: FlowerPotBlock, region: BlockSource, pos: BlockPos): bool {.impl: "flowerpotblock_mayPlace".} =
  self.mayPlace(region, pos, 0)

proc mayPlace(self: FlowerPotBlock, region: BlockSource, pos: BlockPos, face: int8): bool {.impl: "flowerpotblock_mayPlaceV2".} =
  if not Block_mayPlace(self, region, pos):
    return false
  self.canSurvive(region, pos)

proc canSurvive(self: FlowerPotBlock, region: BlockSource, pos: BlockPos): bool {.impl: "flowerpotblock_canSurvive".} =
  region.canProvideSupport(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z), 1, BlockSupportType(0))

proc playerWillDestroy(self: FlowerPotBlock, player: Player, pos: BlockPos, aux: int32): bool {.impl: "flowerpotblock_playerWillDestroy".} =
  if player.abilities.getBool(Abilities.INSTABUILD):
    let be = player.getRegion().getBlockEntity(pos)
    if be != nil and int32(be.getType()) == 7:
      FlowerPotBlockEntity(be).setPlantItem(nil, 0)
  Block_playerWillDestroy(self, player, pos, aux)

proc onRemove(self: FlowerPotBlock, region: BlockSource, pos: BlockPos) {.impl: "flowerpotblock_onRemove".} =
  let be = region.getBlockEntity(pos)
  if be != nil and int32(be.getType()) == 7:
    let pot = FlowerPotBlockEntity(be)
    let plant = pot.getPlantItem()
    if plant != nil:
      discard self.popResource(region, pos, initItemInstance(int32(plant.blockId.value), 1'i32, pot.getItemData()))
  Block_onRemove(self, region, pos)

proc getResource(self: FlowerPotBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "flowerpotblock_getResource".} =
  int32(Item.mFlowerPot.id)

proc asItemInstance(self: FlowerPotBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "flowerpotblock_asItemInstance".} =
  let be = region.getBlockEntity(pos)
  if be == nil or int32(be.getType()) != 7 or FlowerPotBlockEntity(be).getPlantItem() == nil:
    return initItemInstance(Item.mFlowerPot)
  initItemInstance(FlowerPotBlockEntity(be).getPlantItem(), 1, FlowerPotBlockEntity(be).getItemData())

proc canBeSilkTouched(self: FlowerPotBlock): bool {.impl: "flowerpotblock_canBeSilkTouched".} =
  false

proc destruct(self: FlowerPotBlock) {.impl: "flowerpotblock_destruct".} =
  Block_destruct(self)
