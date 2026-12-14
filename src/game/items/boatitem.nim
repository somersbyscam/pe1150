import api, itemutil

proc construct(self: BoatItem, name: string, id: int32) {.impl: "boatitem_construct".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))
  discard Item_setMaxStackSize(self, 1)
  self.unk2b = true

proc setIcon(self: BoatItem, name: string, index: int32): Item {.impl: "boatitem_setIcon".} =
  discard Item_setIcon(self, name, index)
  self.uvItem = Item.getTextureItem("boat")[]
  self

proc useOn(self: BoatItem, inst: var ItemInstance, entity: Entity, pos: BlockPos, face: int8, clickX: float32, clickY: float32, clickZ: float32): bool {.impl: "boatitem_useOn".} =
  if face != 1:
    if not entity.getRegion().getMaterial(pos).isLiquid():
      return false
  let level = entity.getLevel()
  let variant = uint8(inst.getAuxValue() and 0xff)
  if not level.isClientSide():
    let ident = initEntityDefinitionIdentifier(EntityType(0x5a))
    let spawnPos = Vec3(x: float32(pos.x) + clickX, y: float32(pos.y) + clickY, z: float32(pos.z) + clickZ)
    let rot = entity.getRotation()
    let spawnRot = Vec2(x: 0.0'f32, y: rot.y + 90.0'f32)
    let boat = EntityFactory.createSpawnedEntity(ident, entity, spawnPos, spawnRot)
    if boat.isNil:
      return false
    boat.setVariant(int32(variant))
    discard level.addEntity(entity.getRegion(), boat)
  entity.useItem(inst)
  true

proc isValidAuxValue(self: BoatItem, aux: int32): bool {.impl: "boatitem_isValidAuxValue".} =
  WoodBlock.isValidWoodMaterial(aux)

proc getIcon(self: BoatItem, aux: int32, frame: int32, inventory: bool): ptr TextureUVCoordinateSet {.impl: "boatitem_getIcon".} =
  var i = if aux > -1: aux else: 0
  if aux >= 6:
    i = 5
  firstUv(self.uvItem, i)

proc buildDescriptionName(self: BoatItem, inst: ItemInstance): string {.impl: "boatitem_buildDescriptionName".} =
  let aux = cast[int16](uint16(inst.getAuxValue() and 0xffff))
  I18n.get(self.descriptionId & "." & WoodBlock.WOOD_NAMES[aux] & ".name")

proc isStackedByData(self: BoatItem): bool {.impl: "boatitem_isStackedByData".} = true

proc dispense(self: BoatItem, region: BlockSource, container: Container, slot: int32, pos: Vec3, face: int8): bool {.impl: "boatitem_dispense".} =
  let bp = initBlockPos(pos)
  let here = region.getBlock(bp)
  let below = region.getBlock(BlockPos(x: bp.x, y: bp.y - 1, z: bp.z))
  if not here.getMaterial().isType(MaterialType(5)):
    if not here.isType(Block.mAir):
      return false
    if not below.getMaterial().isType(MaterialType(5)):
      return false
  let stack = container.getItem(slot)
  let aux = uint16(stack.getAuxValue() and 0xffff)
  let ox = float32(Facing.STEP_X[face]) * 0.30000001192092896'f32 + 0.5'f32
  let oy = float32(Facing.STEP_Y[face]) * 0.30000001192092896'f32 + 1.0'f32
  let oz = float32(Facing.STEP_Z[face]) * 0.30000001192092896'f32 + 0.5'f32
  let ident = initEntityDefinitionIdentifier(EntityType(0x5a))
  let spawnPos = Vec3(x: ox + pos.x, y: oy + pos.y, z: oz + pos.z)
  var yaw = 0.0'f32
  if (cast[uint8](face) or 1) == 5:
    yaw = 90.0'f32
  let boat = EntityFactory.createSpawnedEntity(ident, nil, spawnPos, Vec2(x: 0.0'f32, y: yaw))
  if boat.isNil:
    return false
  boat.setVariant(int32(aux and 0xff))
  region.getLevel2().broadcastLevelEvent(LevelEvent(1000), pos, 1000, nil)
  discard region.getLevel2().addEntity(region, boat)
  container.removeItem(slot, 1)
  true

proc destruct(self: BoatItem) {.impl: "boatitem_destruct".} = Item_destruct(self)

proc isLiquidClipItem(self: BoatItem, aux: int32): bool {.impl: "boatitem_isLiquidClipItem".} = true
