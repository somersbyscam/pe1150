import api

proc construct(self: BlockItem, name: string, id: int32) {.impl: "blockitem_construct".} =
  construct(Item(self), name, int16(id))
  self.blockId = BlockID(value: uint8(id and 0xff))
  let gfx = BlockGraphics.mBlocks[id and 0xff]
  if gfx != nil:

    discard Item_setIcon(self, gfx.textureItems[2].uvs[0][0])

proc useOn(self: BlockItem, inst: var ItemInstance, entity: Entity, pos: BlockPos, face: int8, clickX: float32, clickY: float32, clickZ: float32): bool {.impl: "blockitem_useOn".} =
  var p = pos
  let region = entity.getRegion()
  let level = region.getLevel2()
  if inst.count == 0:
    return false
  if not region.mayPlace(self.blockId, p, face, entity, false, nil):
    if p.y < int32(region.maxHeight):
      return false
    if not entity.hasCategory(EntityCategory(1)):
      return false
    if not Player(entity).isLocalPlayer():
      return false
    Player(entity).displayLocalizableMessage("build.tooHigh", @[$region.maxHeight], false)
    return false
  let blk = Block.mBlocks[self.blockId.value]
  if blk == nil:
    return false
  let aux = self.getLevelDataForAuxValue(int32(cast[int16](uint16(inst.getAuxValue() and 0xffff))))
  let data = uint8(blk.getPlacementDataValue(entity, p, face, Vec3(x: clickX, y: clickY, z: clickZ), aux) and 0xff)
  if not region.setBlockAndData(p, FullBlock(id: self.blockId, data: data), 3, entity):
    return true
  discard self.updateCustomBlockEntityTag(region, inst, p)
  let be = region.getBlockEntity(p)
  if be != nil:
    if be.isType(BlockEntityType(0x19)):
      ShulkerBoxBlockEntity(be).setFacingDir(face)
    if inst.hasUserData() and be.isType(BlockEntityType(0x19)):
      ChestBlockEntity(be).loadItems(inst.getUserData())
    if inst.hasCustomHoverName():
      be.setCustomName(inst.getCustomName())
  let now = region.getBlockID(p)
  if (self.blockId.value == Block.mPumpkin.blockId.value or self.blockId.value == Block.mLitPumpkin.blockId.value) and
      now.value == BlockID.AIR.value:
    let box = initAABB(float32(p.x) + -0.5'f32, -2.0'f32 + float32(p.y), -0.5'f32 + float32(p.z),
      float32(p.x) + 0.5'f32, float32(p.y) + 1.0'f32, float32(p.z) + 0.5'f32)
    var found = region.getEntities2(EntityType(0x314), box, false)
    if found[].len == 0:
      found = region.getEntities2(EntityType(0x315), box, false)
    if found[].len != 0 and entity.hasCategory(EntityCategory(1)):
      Player(entity).sendEventPacket(newEventPacket(Player(entity), found[][0], MinecraftEventingInteractionType(4)))
  let half = initBlockPos(Vec3(x: 0.5'f32, y: 0.5'f32, z: 0.5'f32))
  let soundPos = initVec3(BlockPos(x: half.x + p.x, y: half.y + p.y, z: half.z + p.z))
  level.broadcastSoundEvent(region, LevelSoundEvent(5), soundPos, int32(self.blockId.value), EntityType(1), false, false)
  entity.useItem(inst)
  if entity.hasCategory(EntityCategory(1)):
    MinecraftEventing.fireEventBlockPlaced(Player(entity), FullBlock(id: self.blockId, data: data))
  true

proc calculatePlacePos(self: BlockItem, inst: var ItemInstance, entity: Entity, face: var int8, pos: var BlockPos): bool {.impl: "blockitem_calculatePlacePos".} =
  let region = entity.getRegion()
  let blk = Block.mBlocks[region.getBlockID(pos).value]
  if blk != nil:
    if blk.canBeBuiltOver(region, pos):
      face = 1
    else:
      pos = pos.neighbor(face)
  true

proc isValidAuxValue(self: BlockItem, aux: int32): bool {.impl: "blockitem_isValidAuxValue".} =
  Block.mBlocks[self.blockId.value].isValidAuxValue(aux)

proc isEmissive(self: BlockItem, aux: int32): bool {.impl: "blockitem_isEmissive".} =
  Block.mLightEmission[self.blockId.value].value != 0

proc isDestructive(self: BlockItem, aux: int32): bool {.impl: "blockitem_isDestructive".} =
  Block.mTNT.blockId.value == self.blockId.value

proc buildDescriptionName(self: BlockItem, inst: ItemInstance): string {.impl: "blockitem_buildDescriptionName".} =
  Block.mBlocks[self.blockId.value].buildDescriptionName(uint8(inst.getAuxValue() and 0xff))

proc getIcon(self: BlockItem, aux: int32, frame: int32, inventory: bool): ptr TextureUVCoordinateSet {.impl: "blockitem_getIcon".} =
  let variant = Block.mBlocks[self.blockId.value].getVariant(aux)
  BlockGraphics.mBlocks[self.blockId.value].carriedTexturePtr(2, variant, 0)

proc getIconYOffset(self: BlockItem): int32 {.impl: "blockitem_getIconYOffset".} =
  Block.mBlocks[self.blockId.value].getIconYOffset()

proc destruct(self: BlockItem) {.impl: "blockitem_destruct".} = Item_destruct(self)
