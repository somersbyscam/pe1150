import gamemath
import api
import game/components/componentstypes

proc construct(self: MonsterPlacerItem, name: string, id: int32) {.impl: "monsterplaceritem_construct".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))
  for i in 0 ..< self.icons.len:
    self.icons[i] = initTextureUVCoordinateSet()
  self.unk67c = @[]
  discard self.setStackedByData(true)
  self.maxDamage = 0
  self.unk67c.add(int32(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x10b34))))
  self.unk67c.add(int32(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x314))))
  self.unk67c.add(int32(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x315))))

proc setIcon(self: MonsterPlacerItem, name: string, index: int32): Item {.impl: "monsterplaceritem_setIcon".} =
  discard Item_setIcon(self, name, index)
  let item = Item.getTextureItem("spawn_egg")
  self.icons[0] = item.uvs[0][0]
  self.icons[1] = item.uvs[1][0]
  self.icons[2] = item.uvs[2][0]
  self.icons[3] = item.uvs[3][0]
  self.icons[4] = item.uvs[4][0]
  self.icons[6] = item.uvs[5][0]
  self.icons[7] = item.uvs[6][0]
  self.icons[8] = item.uvs[7][0]
  self.icons[9] = item.uvs[8][0]
  self.icons[10] = item.uvs[9][0]
  self.icons[12] = item.uvs[10][0]
  self.icons[13] = item.uvs[11][0]
  self.icons[15] = item.uvs[12][0]
  self.icons[16] = item.uvs[13][0]
  self.icons[18] = item.uvs[14][0]
  self.icons[20] = item.uvs[15][0]
  self.icons[21] = item.uvs[16][0]
  self.icons[22] = item.uvs[17][0]
  self.icons[24] = item.uvs[18][0]
  self.icons[27] = item.uvs[19][0]
  self.icons[26] = item.uvs[20][0]
  self.icons[28] = item.uvs[21][0]
  self.icons[14] = item.uvs[22][0]
  self.icons[29] = item.uvs[23][0]
  self.icons[25] = item.uvs[24][0]
  self.icons[39] = item.uvs[25][0]
  self.icons[19] = item.uvs[26][0]
  self.icons[11] = item.uvs[27][0]
  self.icons[17] = item.uvs[28][0]
  self.icons[31] = item.uvs[29][0]
  self.icons[33] = item.uvs[30][0]
  self.icons[34] = item.uvs[31][0]
  self.icons[35] = item.uvs[32][0]
  self.icons[36] = item.uvs[33][0]
  self.icons[38] = item.uvs[34][0]
  self.icons[32] = item.uvs[35][0]
  self.icons[37] = item.uvs[36][0]
  self.icons[5] = item.uvs[37][0]
  self.icons[30] = item.uvs[38][0]
  self.icons[23] = item.uvs[39][0]
  self.icons[40] = item.uvs[40][0]
  self.icons[41] = item.uvs[41][0]
  self.icons[42] = item.uvs[40][0]
  self

proc useOn(self: MonsterPlacerItem, inst: var ItemInstance, entity: Entity, pos: BlockPos, face: int8, clickX: float32, clickY: float32, clickZ: float32): bool {.impl: "monsterplaceritem_useOn".} =
  if entity.getLevel().isClientSide():
    entity.useItem(inst)
    return true
  let region = entity.getRegion()
  let id = region.getBlockID(pos)
  if id.value == Block.mMobSpawner.blockId.value:
    let be = region.getBlockEntity(pos)
    if be == nil:
      discard region.setBlockAndData(pos, FullBlock(id: BlockID.AIR, data: 0), 3, entity)
    else:
      MobSpawnerBlockEntity(be).getSpawner().setEntityId(EntityType(int32(cast[int16](uint16(inst.getAuxValue() and 0xffff)))))
      be.setChanged()
      let packet = be.getUpdatePacket(region)
      if packet != nil:
        region.getDimension2().sendBroadcast(packet, nil)
    entity.useItem(inst)
    return true
  var target = pos
  target.x = target.x + Facing.STEP_X[face]
  target.y = target.y + Facing.STEP_Y[face]
  target.z = target.z + Facing.STEP_Z[face]
  var lift = 0.0'f32
  if (cast[uint8](face) == 1 and id.value == Block.mFence.blockId.value) or id.value == Block.mNetherFence.blockId.value:
    lift = 0.5'f32
  let aux = int32(cast[int16](uint16(inst.getAuxValue() and 0xffff)))
  for legacy in self.unk67c:
    if legacy == aux:
      entity.useItem(inst)
      return true
  if aux == int32(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x133))):
    if not entity.isWorldBuilder():
      return false
  let at = Vec3(x: float32(target.x) + 0.5'f32, y: float32(target.y) + lift, z: float32(target.z) + 0.5'f32)

  let mob = MonsterPlacerItem.spawnMobAt(region, EntityType(aux), at, entity.aabb.min, addr inst, entity)
  if mob != nil and entity.hasType(EntityType(0x13f)):
    MinecraftEventing.fireEventEntitySpawned(Player(entity), mob, MobSpawnMethod(1))
  entity.useItem(inst)
  true

proc spawnMobAt(T: typedesc[MonsterPlacerItem], region: BlockSource, entityType: EntityType, pos: Vec3, dir: Vec3, inst: ptr ItemInstance, owner: Entity): Mob {.impl: "monsterplaceritem_spawnMobAt".} =
  let level = region.getLevel2()
  let roll = level.getRandom().genrand_int32()
  let aux = int32(cast[int16](uint16(inst[].getAuxValue() and 0xffff)))
  var ident = initEntityDefinitionIdentifier()
  ident.namespace = "minecraft"
  ident.identifier = GlobalScope.entityTypeIdWithoutCategories(EntityType(aux), EntityTypeNamespaceRules(0))
  let rot = Vec2(x: 0.0'f32, y: float32(float64(roll) * 2.3283064365386963e-10) * 360.0'f32)
  let made = EntityFactory.createSpawnedEntity(ident, owner, pos, rot)
  if made.isNil:
    return nil
  var dx = dir.x - pos.x
  var dy = dir.y - pos.y
  var dz = dir.z - pos.z
  var length = sqrt(dz * dz + dx * dx + dy * dy)
  if abs(length) > 1.1920928955078125e-07'f32:
    let inv = 1.0'f32 / length
    dx = dx * inv
    dy = dy * inv
    dz = inv * dz
  else:
    dx = Vec3.UNIT_Y.x
    dy = Vec3.UNIT_Y.y
    dz = Vec3.UNIT_Y.z
    length = made.heightOffset
  var box = made.aabb
  var moved = 0.0'f32
  if length > 0.0'f32:
    while true:
      if region.fetchAABBs(box, true)[].len == 0:
        break
      box.move(dx, dy, dz)
      moved = moved + 1.0'f32
      if moved >= length:
        break
  let base = made.getPos()
  made.setPos(Vec3(x: dx * moved + base.x, y: dy * moved + base.y, z: dz * moved + base.z))
  made.setPersistent()
  if inst[].hasCustomHoverName():
    made.setNameTag(inst[].getCustomName())
    made.setNameTagVisible(true)

  result = cast[Mob](level.addEntity(region, made))
  if result != nil:
    result.playSpawnSound()

proc getIcon(self: MonsterPlacerItem, aux: int32, frame: int32, inventory: bool): ptr TextureUVCoordinateSet {.impl: "monsterplaceritem_getIcon".} =
  var i = 42
  case aux
  of 10: i = 0
  of 11: i = 1
  of 12: i = 2
  of 13: i = 3
  of 14: i = 4
  of 15: i = 18
  of 16: i = 6
  of 17: i = 20
  of 18: i = 25
  of 19: i = 24
  of 0x16: i = 21
  of 0x17: i = 29
  of 0x18: i = 33
  of 0x19: i = 34
  of 0x1a: i = 35
  of 0x1b: i = 36
  of 0x1c: i = 5
  of 0x1d: i = 30
  of 0x20: i = 15
  of 0x21: i = 7
  of 0x22: i = 10
  of 0x23: i = 13
  of 0x24: i = 16
  of 0x25: i = 12
  of 0x26: i = 8
  of 0x27: i = 9
  of 0x28: i = 14
  of 0x29: i = 27
  of 0x2a: i = 26
  of 0x2b: i = 28
  of 0x2d: i = 22
  of 0x2e: i = 11
  of 0x2f: i = 17
  of 0x30: i = 31
  of 0x31: i = 19
  of 0x32: i = 37
  of 0x36: i = 38
  of 0x37: i = 39
  of 0x39: i = 23
  of 0x68: i = 40
  of 0x69: i = 41
  else: discard
  addr self.icons[i]

proc spawnMobAt(self: MonsterPlacerItem, region: BlockSource, entityType: EntityType, pos: Vec3, inst: ptr ItemInstance): Mob {.impl: "monsterplaceritem_spawnMobAtV2".} =
  let level = region.getLevel2()
  let roll = level.getRandom().genrand_int32()
  let aux = int32(cast[int16](uint16(inst[].getAuxValue() and 0xffff)))
  var ident = initEntityDefinitionIdentifier()
  ident.namespace = "minecraft"
  ident.identifier = GlobalScope.entityTypeIdWithoutCategories(EntityType(aux), EntityTypeNamespaceRules(0))
  let rot = Vec2(x: 0.0'f32, y: float32(float64(roll) * 2.3283064365386963e-10) * 360.0'f32)
  let made = EntityFactory.createSpawnedEntity(ident, nil, pos, rot)
  if made.isNil:
    return nil

  cast[Mob](level.addEntity(region, made))

proc buildDescriptionName(self: MonsterPlacerItem, inst: ItemInstance): string {.impl: "monsterplaceritem_buildDescriptionName".} =
  var key = "item.spawn_egg"
  var aux = int32(cast[int16](uint16(inst.getAuxValue() and 0xffff)))
  for legacy in self.unk67c:
    if legacy == aux:
      aux = 0
  let name = "entity." & GlobalScope.entityTypeIdWithoutCategories(EntityType(aux), EntityTypeNamespaceRules(0))
  if name.len != 0:
    key.add("." & name)
  I18n.get(key & ".name")

proc isLiquidClipItem(self: MonsterPlacerItem, aux: int32): bool {.impl: "monsterplaceritem_isLiquidClipItem".} =
  int32(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x2311))) == aux

proc dispense(self: MonsterPlacerItem, region: BlockSource, container: Container, slot: int32, pos: Vec3, face: int8): bool {.impl: "monsterplaceritem_dispense".} =
  let item = container.getItem(slot)
  var kind = int32(cast[int16](uint16(item.getAuxValue() and 0xffff)))
  if kind == int32(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x30b20))):
    if not (float32(float64(Item.mRandom.genrand_int32()) * 2.3283064365386963e-10) > 0.05000000074505806'f32):
      kind = int32(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x30b2c)))
  let made = EntityFactory.createSpawnedEntity(initEntityDefinitionIdentifier(EntityType(kind)), nil, pos, Vec2.ZERO)
  if made.isNil:
    return false
  let spawned = region.getLevel2().addEntity(region, made)
  if not spawned.isNil:
    let sx = float32(Facing.STEP_X[face])
    let sy = float32(Facing.STEP_Y[face])
    let sz = float32(Facing.STEP_Z[face])
    let fx = floor(pos.x - sx)
    let fy = floor(pos.y - sy)
    let fz = floor(pos.z - sz)
    let side = spawned.width * 0.5'f32 + 0.5'f32
    let half = spawned.height * 0.5'f32
    let x = (fx + 0.5'f32) + sx * side
    var y = (fy + 0.5'f32) + (half + 0.5'f32) * sy
    let z = (0.5'f32 + fz) + side * sz
    if cast[uint8](face) <= 1:
      y = y - half
    spawned.moveTo(Vec3(x: x, y: y, z: z), Vec2.ZERO)
    region.getLevel2().broadcastLevelEvent(LevelEvent(0x3e8), pos, 0x3e8, nil)
    container.removeItem(slot, 1)
  true

proc isValidAuxValue(self: MonsterPlacerItem, aux: int32): bool {.impl: "monsterplaceritem_isValidAuxValue".} =
  if EntityClassTree.isOfType(EntityType(aux), EntityType(0x10b34)):
    return false
  if EntityClassTree.isOfType(EntityType(aux), EntityType(0xb35)):
    return false
  if EntityClassTree.isOfType(EntityType(aux), EntityType(0x314)):
    return false
  if EntityClassTree.isOfType(EntityType(aux), EntityType(0x315)):
    return false
  if EntityClassTree.isOfType(EntityType(aux), EntityType(0x13f)):
    return false
  if EntityClassTree.isOfType(EntityType(aux), EntityType(0x138)):
    return false
  if EntityClassTree.isOfType(EntityType(aux), EntityType(0x13e)):
    return false
  EntityClassTree.isTypeInstanceOf(GlobalScope.lookupActualEntityType(EntityType(aux)), EntityType(0x100))

proc destruct(self: MonsterPlacerItem) {.impl: "monsterplaceritem_destruct".} = Item_destruct(self)
