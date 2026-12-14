import gamemath
import api

proc construct(self: BucketItem, name: string, id: int32) {.impl: "bucketitem_construct".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))
  for i in 0 ..< self.icons.len:
    self.icons[i] = initTextureUVCoordinateSet()
  discard self.setStackedByData(true)
  discard self.setMaxDamage(0)
  discard self.setMaxUseDuration(0x20)
  discard self.setUseAnimation(UseAnimation(2))

proc setIcon(self: BucketItem, name: string, index: int32): Item {.impl: "bucketitem_setIcon".} =
  discard Item_setIcon(self, name, index)
  let item = Item.getTextureItem("bucket")
  self.icons[0] = item.uvs[0][0]
  self.icons[2] = item.uvs[1][0]
  self.icons[3] = item.uvs[2][0]
  self.icons[1] = item.uvs[3][0]
  self

proc getMaxStackSize(self: BucketItem, inst: ItemInstance): uint8 {.impl: "bucketitem_getMaxStackSize".} =
  if cast[int16](uint16(inst.getAuxValue() and 0xffff)) == 0:
    return 0x10
  1

proc use(self: BucketItem, inst: var ItemInstance, player: Player): ptr ItemInstance {.impl: "bucketitem_use".} =
  if cast[int8](uint8(inst.getAuxValue() and 0xff)) == 1:
    player.startUsingItem(inst, self.maxUseDuration)
  addr inst

proc useTimeDepleted(self: BucketItem, inst: var ItemInstance, level: Level, player: Player) {.impl: "bucketitem_useTimeDepleted".} =
  if not level.isClientSide():
    player.removeAllEffects()
  if not player.abilities.getBool(Abilities.INSTABUILD):
    inst.remove(1)
    var empty = initItemInstance(Item.mBucket)
    if inst.count == 0:
      discard inst.assign(empty)
    else:
      discard player.getSupplies().add(empty, true)

proc useOn(self: BucketItem, inst: var ItemInstance, entity: Entity, pos: BlockPos, face: int8, clickX: float32, clickY: float32, clickZ: float32): bool {.impl: "bucketitem_useOn".} =
  var p = pos
  let kind = uint8(inst.getAuxValue() and 0xff)
  let region = entity.getRegion()
  if kind == 1:
    return false
  if kind == 0:
    return self.takeLiquid(inst, entity, p)
  var eye = entity.getInterpolatedPosition(1.0'f32)
  eye.y = eye.y + entity.getHeadHeight()
  var dx = (float32(p.x) + clickX) - eye.x
  var dy = (float32(p.y) + clickY) - eye.y
  var dz = (float32(p.z) + clickZ) - eye.z
  let dist = sqrt(dz * dz + dx * dx + dy * dy)
  if 9.999999747378752e-05'f32 <= dist:
    let inv = 1.0'f32 / dist
    dx = dx * inv
    dy = dy * inv
    dz = dz * inv
  else:
    dx = Vec3.ZERO.x
    dy = Vec3.ZERO.y
    dz = Vec3.ZERO.z
  let target = Vec3(x: eye.x + dx * 5.0'f32, y: eye.y + dy * 5.0'f32, z: eye.z + dz * 5.0'f32)
  let hit = entity.getRegion().clip(eye, target, false, true, 200, false)
  if (cast[uint32](int32(hit.kind)) and 0xfffffffe'u32) == 2:
    return false
  p = hit.blockPos
  case hit.face
  of 0: p.y = hit.blockPos.y - 1
  of 1: p.y = hit.blockPos.y + 1
  of 2: p.z = hit.blockPos.z - 1
  of 3: p.z = hit.blockPos.z + 1
  of 4: p.x = hit.blockPos.x - 1
  of 5: p.x = hit.blockPos.x + 1
  else: discard
  if not self.emptyBucket(region, FullBlock(id: BlockID(value: kind), data: 0), p, entity):
    return false
  var empty = initItemInstance(Item.mBucket, 1, 0)
  let mat = region.getMaterial(p)
  if mat.isType(MaterialType(5)):
    entity.getLevel().broadcastSoundEvent(region, LevelSoundEvent(0x53), entity.getAttachPos(EntityLocation(0)), -1, EntityType(1), false, false)
  elif mat.isType(MaterialType(6)):
    entity.getLevel().broadcastSoundEvent(region, LevelSoundEvent(0x54), entity.getAttachPos(EntityLocation(0)), -1, EntityType(1), false, false)
  entity.useItem(inst)
  if entity.hasCategory(EntityCategory(1)) and not entity.isCreative():
    if inst.count == 0:
      discard inst.assign(empty)
    else:
      discard entity.add(empty)
  true

proc takeLiquid(self: BucketItem, inst: var ItemInstance, entity: Entity, pos: BlockPos): bool {.impl: "bucketitem_takeLiquid".} =
  let region = entity.getRegion()
  let mat = region.getMaterial(pos.x, pos.y, pos.z)
  if not mat.isType(MaterialType(5)) and not mat.isType(MaterialType(6)):
    return false
  if region.getData(pos.x, pos.y, pos.z) != 0:
    return false
  discard region.removeBlock(pos.x, pos.y, pos.z)
  if mat.isType(MaterialType(5)):
    entity.getLevel().broadcastSoundEvent(region, LevelSoundEvent(0x51), entity.getAttachPos(EntityLocation(0)), -1, EntityType(1), false, false)
  elif mat.isType(MaterialType(6)):
    entity.getLevel().broadcastSoundEvent(region, LevelSoundEvent(0x52), entity.getAttachPos(EntityLocation(0)), -1, EntityType(1), false, false)
  let liquid = if mat.isType(MaterialType(5)): Block.mFlowingWater else: Block.mFlowingLava
  var filled = initItemInstance(Item.mBucket, 1, int32(liquid.blockId.value))
  if not entity.hasCategory(EntityCategory(1)) or not Player(entity).abilities.getBool(Abilities.INSTABUILD):
    inst.remove(1)
    if inst.count == 0:
      discard inst.assign(filled)
    elif not entity.add(filled):
      entity.drop(filled, false)
  true

proc emptyBucket(self: BucketItem, region: BlockSource, blk: FullBlock, pos: BlockPos, entity: Entity): bool {.impl: "bucketitem_emptyBucket".} =
  if blk.id.value == 0:
    return false
  let id = region.getBlockID(pos)
  let mat = region.getMaterial(pos)
  let solid = mat.isSolid()
  if not (id.value == 0 or not solid):
    return false
  if region.getDimensionConst().isUltraWarm() and blk.id.value == Block.mFlowingWater.blockId.value:
    let level = region.getLevel2()
    let at = initVec3(pos)
    level.broadcastSoundEvent(region, LevelSoundEvent(0x1a), Vec3(x: at.x + 0.5'f32, y: at.y + 0.5'f32, z: 0.5'f32 + at.z), -1, EntityType(1), false, false)
    for i in 0 ..< 8:
      let base = initVec3(pos)
      let rx = level.getRandom().genrand_int32()
      let ry = level.getRandom().genrand_int32()
      let rz = level.getRandom().genrand_int32()
      let spot = Vec3(x: float32(float64(rx) * 2.3283064365386963e-10) + base.x,
        y: float32(float64(ry) * 2.3283064365386963e-10) + base.y,
        z: float32(float64(rz) * 2.3283064365386963e-10) + base.z)
      discard level.addParticle(ParticleType(6), spot, Vec3.ZERO, 0)
  else:
    let old = Block.mBlocks[id.value]
    if old.waterSpreadCausesSpawn():
      old.spawnResources(region, pos, int32(region.getData(pos)), 1.0'f32, 0)
    discard region.setBlockAndData(pos, blk, 3, entity)
  if blk.id.value == Block.mFlowingWater.blockId.value and blk.data == 0:
    if Block.mBlocks[id.value].getMaterial().isSuperHot():
      let at = initVec3(pos)
      region.getLevel2().broadcastSoundEvent(region, LevelSoundEvent(0x1a), Vec3(x: at.x + 0.5'f32, y: at.y + 0.5'f32, z: 0.5'f32 + at.z), -1, EntityType(1), false, false)
  true

proc dispense(self: BucketItem, region: BlockSource, container: Container, slot: int32, pos: Vec3, face: int8): bool {.impl: "bucketitem_dispense".} =
  let stack = container.getItem(slot)
  let kind = uint8(stack.getAuxValue() and 0xff)
  let bp = initBlockPos(pos)
  if kind == 0:
    let fb = region.getBlockAndData(bp)
    if fb.id.value == Block.mAir.blockId.value:
      return false
    if fb.data != 0:
      return false
    let mat = Block.mBlocks[fb.id.value].getMaterial()
    var liquid: Block
    if mat.isType(MaterialType(5)):
      liquid = Block.mFlowingWater
    elif mat.isType(MaterialType(6)):
      liquid = Block.mFlowingLava
    else:
      return false
    if liquid == nil:
      return false
    discard region.removeBlock(bp)
    region.getLevel2().broadcastLevelEvent(LevelEvent(1000), pos, 1000, nil)
    container.removeItem(slot, 1)
    var filled = initItemInstance(Item.mBucket, 1, int32(liquid.blockId.value))
    if not container.addItemToFirstEmptySlot(filled):
      DispenserBlock.ejectItem(region, pos, face, filled)
  else:
    if kind != Block.mFlowingWater.blockId.value and kind != Block.mFlowingLava.blockId.value:
      return false
    if not self.emptyBucket(region, FullBlock(id: BlockID(value: kind), data: 0), bp, nil):
      return false
    region.getLevel2().broadcastLevelEvent(LevelEvent(1000), pos, 1000, nil)
    container.removeItem(slot, 1)
    var empty = initItemInstance(Item.mBucket, 1, 0)
    if not container.addItemToFirstEmptySlot(empty):
      DispenserBlock.ejectItem(region, pos, face, empty)
  true

proc getIcon(self: BucketItem, aux: int32, frame: int32, inventory: bool): ptr TextureUVCoordinateSet {.impl: "bucketitem_getIcon".} =
  if int32(Block.mFlowingWater.blockId.value) == aux:
    return addr self.icons[3]
  if int32(Block.mFlowingLava.blockId.value) == aux:
    return addr self.icons[1]
  if aux == 1:
    return addr self.icons[2]
  addr self.icons[0]

proc buildDescriptionName(self: BucketItem, inst: ItemInstance): string {.impl: "bucketitem_buildDescriptionName".} =
  let aux = uint16(inst.getAuxValue() and 0xffff)
  var key: string
  if aux == uint16(Block.mFlowingWater.blockId.value):
    key = Item.ICON_DESCRIPTION_PREFIX & "bucketWater"
  elif aux == uint16(Block.mFlowingLava.blockId.value):
    key = Item.ICON_DESCRIPTION_PREFIX & "bucketLava"
  elif aux == 1:
    key = Item.ICON_DESCRIPTION_PREFIX & "milk"
  else:
    key = Item.ICON_DESCRIPTION_PREFIX & "bucket"
  I18n.get(key & ".name")

proc isLiquidClipItem(self: BucketItem, aux: int32): bool {.impl: "bucketitem_isLiquidClipItem".} = aux == 0

proc isEmissive(self: BucketItem, aux: int32): bool {.impl: "bucketitem_isEmissive".} =
  int32(Block.mFlowingLava.blockId.value) == aux

proc isValidAuxValue(self: BucketItem, aux: int32): bool {.impl: "bucketitem_isValidAuxValue".} =
  if aux == 0 or int32(Block.mFlowingWater.blockId.value) == aux:
    return true
  aux == 1 or int32(Block.mFlowingLava.blockId.value) == aux

proc isDestructive(self: BucketItem, aux: int32): bool {.impl: "bucketitem_isDestructive".} =
  int32(Block.mFlowingLava.blockId.value) == aux

proc destruct(self: BucketItem) {.impl: "bucketitem_destruct".} = Item_destruct(self)
