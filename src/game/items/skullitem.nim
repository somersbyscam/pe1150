import api, itemutil

proc construct(self: SkullItem, name: string, id: int32) {.impl: "skullitem_construct".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))
  discard Item_setStackedByData(self, true)
  self.maxDamage = 0

proc useOn(self: SkullItem, inst: var ItemInstance, entity: Entity, pos: BlockPos, face: int8, clickX: float32, clickY: float32, clickZ: float32): bool {.impl: "skullitem_useOn".} =
  let region = entity.getRegion()
  let level = region.getLevel2()
  if not Block.mSkull.mayPlace(region, pos):
    return false
  if not level.isClientSide():
    discard region.setBlockAndData(pos, FullBlock(id: Block.mSkull.blockId, data: cast[uint8](face)), 3, entity)
    var rotation = 0'i32
    if cast[uint8](face) == 1:
      let f = entity.rot.y * 0.04444444552063942'f32 + 0.5'f32
      let i = ftoi(f)
      rotation = (i -% int32(float32(i) > f)) and 0xf
    let be = region.getBlockEntity(pos)
    if be != nil:
      be.setChanged()
      if be.isType(BlockEntityType(6)):
        SkullBlockEntity(be).setSkullType(int32(cast[int16](uint16(inst.getAuxValue() and 0xffff))))
        SkullBlockEntity(be).setRotation(rotation)
        SkullBlock(Block.mSkull).checkMobSpawn(level, region, pos, SkullBlockEntity(be))
  entity.useItem(inst)
  true

proc calculatePlacePos(self: SkullItem, inst: var ItemInstance, entity: Entity, face: var int8, pos: var BlockPos): bool {.impl: "skullitem_calculatePlacePos".} =
  if face == 0:
    return false
  if not entity.getRegion().getMaterial(pos).isSolid():
    return false
  if face == 1:
    pos.y = pos.y +% 1
  if face == 2:
    pos.z = pos.z -% 1
  if face == 3:
    pos.z = pos.z +% 1
  if face == 4:
    pos.x = pos.x -% 1
  if face == 5:
    pos.x = pos.x +% 1
  true

proc getIcon(self: SkullItem, aux: int32, frame: int32, inventory: bool): ptr TextureUVCoordinateSet {.impl: "skullitem_getIcon".} =
  var desc = SkullBlock.getTypeDescriptionId(aux)
  if desc.len == 0:
    return self.icon
  if aux == 3:
    desc = "steve"
  let item = Item.getTextureItem("skull_" & desc)
  if item.uvs.len == 0:
    return self.icon
  firstUv(item[], 0)

proc buildDescriptionName(self: SkullItem, inst: ItemInstance): string {.impl: "skullitem_buildDescriptionName".} =
  let desc = SkullBlock.getTypeDescriptionId(int32(cast[int16](uint16(inst.getAuxValue() and 0xffff))))
  if desc.len == 0:
    return Item_buildDescriptionName(self, inst)
  I18n.get("item.skull." & desc & ".name")

proc isValidAuxValue(self: SkullItem, aux: int32): bool {.impl: "skullitem_isValidAuxValue".} = cast[uint32](aux) < 6

proc dispense(self: SkullItem, region: BlockSource, container: Container, slot: int32, pos: Vec3, face: int8): bool {.impl: "skullitem_dispense".} =
  let item = container.getItem(slot)
  if cast[int16](uint16(item.getAuxValue() and 0xffff)) != 1:
    return false
  if region.getBlock(initBlockPos(pos)).isType(Block.mAir) and self.canDispense(region, pos, 0):
    discard region.setBlockAndData(initBlockPos(pos), FullBlock(id: Block.mSkull.blockId, data: 1), 3, nil)
    let be = region.getBlockEntity(initBlockPos(pos))
    if be != nil and be.isType(BlockEntityType(6)):
      SkullBlockEntity(be).setSkullType(int32(cast[int16](uint16(item.getAuxValue() and 0xffff))))
      SkullBlockEntity(be).setRotation(0xc)
      SkullBlock(Block.mSkull).checkMobSpawn(region.getLevel2(), region, be.getPosition(), SkullBlockEntity(be))
      container.removeItem(slot, 1)
      region.getLevel2().broadcastLevelEvent(LevelEvent(1000), pos, 1000, nil)
      return true
  region.getLevel2().broadcastLevelEvent(LevelEvent(0x3e9), pos, 0x4b0, nil)
  true

proc canDispense(self: SkullItem, region: BlockSource, pos: Vec3, face: int8): bool {.impl: "skullitem_canDispense".} =
  var builder = BlockPatternBuilder.start(region)
  builder = builder.aisle(2, @["###", "~#~"])
  builder = builder.define('#', Block.mSoulSand.blockId, nil)
  builder = builder.define('~', Block.mAir.blockId, nil)
  builder = builder.build()
  if builder.isReadyForMatch():
    return builder.match(initBlockPos(pos)).matched
  false

proc getBlockShape(self: SkullItem): int32 {.impl: "skullitem_getBlockShape".} = 0x53

proc destruct(self: SkullItem) {.impl: "skullitem_destruct".} = Item_destruct(self)

proc getLevelDataForAuxValue(self: SkullItem, aux: int32): int32 {.impl: "skullitem_getLevelDataForAuxValue".} = aux
