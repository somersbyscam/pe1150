import api
import game/blockentity/blockentitycontainer

proc construct(self: ItemFrameBlockEntity, pos: BlockPos) {.impl: "itemframeblockentity_construct".} =
  construct(BlockEntity(self), betItemFrame, pos, "item_frame")
  construct(self.clockSpriteCalc)
  construct(self.compassSpriteCalc)
  self.item = initItemInstance()
  self.dropChance = 1.0
  self.rotation = 0
  self.rendererId = BlockEntityRendererId(7)

proc construct(self: ItemFrameBlockEntity, pos: BlockPos, `type`: BlockEntityType) {.impl: "itemframeblockentity_constructV2".} =
  construct(BlockEntity(self), `type`, pos, "item_frame")
  construct(self.clockSpriteCalc)
  construct(self.compassSpriteCalc)
  self.item = initItemInstance()
  self.dropChance = 1.0
  self.rotation = 0
  self.rendererId = BlockEntityRendererId(7)

proc tick(self: ItemFrameBlockEntity, region: BlockSource) {.impl: "itemframeblockentity_tick".} =
  let held = self.item.item
  let center = initVec3(self.position)
  if held == Item.mClock:
    self.clockSpriteCalc.update(region, center, false)
  elif held == Item.mCompass:
    let direction = ItemFrameBlock.getDirection(int32(region.getData(self.position)))
    self.compassSpriteCalc.updateFromPosition(region, center.x, center.z, float32(direction), false)
  elif held == Item.mFilledMap:
    if not region.getLevel2().isClientSide():
      let id = MapItem.getMapId(self.item)
      if region.getLevel2().doesMapExist(id):
        let data = MapItem.getSavedData(id, region.getLevel2())
        MapItem(held).blockTick(self.item, region, initBlockPos(center))
        let packet = data.getUpdatePacket(region.getLevel2(), self.position)
        if packet != nil:
          region.getDimension2().sendBroadcast(packet, nil)
  BlockEntity_tick(self, region)

proc load(self: ItemFrameBlockEntity, tag: CompoundTag) {.impl: "itemframeblockentity_load".} =
  BlockEntity_load(self, tag)
  let stored = tag.getCompound("Item")
  if stored == nil or stored.isEmpty():
    self.item.setNull()
    return
  var loaded = initItemInstance()
  loaded.load(stored)
  self.item = loaded
  self.rotation = cast[int8](tag.getByte("ItemRotation"))
  if tag.contains("ItemDropChance"):
    self.dropChance = tag.getFloat("ItemDropChance")

proc save(self: ItemFrameBlockEntity, tag: CompoundTag): bool {.impl: "itemframeblockentity_save".} =
  if not BlockEntity_save(self, tag):
    return false
  if not self.item.isNull():
    tag.put("Item", self.item.save())
    tag.putByte("ItemRotation", cast[uint8](self.rotation))
    tag.putFloat("ItemDropChance", self.dropChance)
  true

proc getClockFrame(self: ItemFrameBlockEntity): int32 {.impl: "itemframeblockentity_getClockFrame".} =
  self.clockSpriteCalc.getFrame()

proc getCompassFrame(self: ItemFrameBlockEntity): int32 {.impl: "itemframeblockentity_getCompassFrame".} =
  self.compassSpriteCalc.getFrame()

proc getFramedItem(self: ItemFrameBlockEntity): var ItemInstance {.impl: "itemframeblockentity_getFramedItem".} =
  self.item

proc getShadowRadius(self: ItemFrameBlockEntity, region: BlockSource): float32 {.impl: "itemframeblockentity_getShadowRadius".} =
  0

proc getRotation(self: ItemFrameBlockEntity): int32 {.impl: "itemframeblockentity_getRotation".} =
  int32(cast[uint8](self.rotation))

proc rotateFramedItem(self: ItemFrameBlockEntity) {.impl: "itemframeblockentity_rotateFramedItem".} =
  self.rotation = cast[int8]((cast[uint8](self.rotation) + 1) and 7)
  self.setChanged()

proc dropFramedItem(self: ItemFrameBlockEntity, region: BlockSource, dropItem: bool) {.impl: "itemframeblockentity_dropFramedItem".} =
  let level = region.getLevel2()
  if self.item.item == Item.mFilledMap:
    let id = MapItem.getMapId(self.item)
    if region.getLevel2().doesMapExist(id):
      MapItem.getSavedData(id, region.getLevel2()).removeTrackedMapEntity(self.position)
  if not level.isClientSide():
    self.actuallyDropItem(region, dropItem)
  else:
    level.getPacketSender().send(ItemFrameDropItemPacket(unk4: 2, unk8: 1, pos: self.position))

proc checkMapRemoval(self: ItemFrameBlockEntity, region: BlockSource, item: var ItemInstance) {.impl: "itemframeblockentity_checkMapRemoval".} =
  if item.item == Item.mFilledMap:
    let id = MapItem.getMapId(item)
    if region.getLevel2().doesMapExist(id):
      MapItem.getSavedData(id, region.getLevel2()).removeTrackedMapEntity(self.position)

proc actuallyDropItem(self: ItemFrameBlockEntity, region: BlockSource, dropItem: bool) {.impl: "itemframeblockentity_actuallyDropItem".} =
  let level = region.getLevel2()
  if self.item.valid and self.item.item != nil:
    if not self.item.isNull() and self.item.count != 0:
      if not level.isClientSide() and dropItem:
        if level.getGameRules().getBool("dotiledrops"):
          if not (float32(float64(level.getRandom().genrand_int32()) * 2.3283064365386963e-10) >= self.dropChance):
            let spawner = region.getLevel2().getSpawner()
            let corner = initVec3(self.position)
            discard spawner[].spawnItem(region, self.item, nil, Vec3(x: corner.x + 0.5'f32, y: corner.y + 0.5'f32, z: 0.5'f32 + corner.z), 10)
      self.rotation = 0
      self.item = initItemInstance()
      self.setChanged()

proc setItem(self: ItemFrameBlockEntity, region: BlockSource, item: ItemInstance) {.impl: "itemframeblockentity_setItem".} =
  if self.item.item == Item.mFilledMap:
    let id = MapItem.getMapId(self.item)
    if region.getLevel2().doesMapExist(id):
      MapItem.getSavedData(id, region.getLevel2()).removeTrackedMapEntity(self.position)
  let held = item.item
  let center = initVec3(self.position)
  if held == Item.mClock:
    self.clockSpriteCalc.update(region, center, true)
  elif held == Item.mCompass:
    let direction = ItemFrameBlock.getDirection(int32(region.getData(self.position)))
    self.compassSpriteCalc.updateFromPosition(region, center.x, center.z, float32(direction), true)
  elif held == Item.mFilledMap:
    let id = MapItem.getMapId(item)
    if region.getLevel2().doesMapExist(id):
      discard MapItem.getSavedData(id, region.getLevel2()).addTrackedMapEntity(self.position, region, MapDecorationType(1))
  self.rotation = 0
  discard self.item.assign(item)
  self.item.count = (if self.item.getMaxStackSize() != 0: 1'u8 else: 0'u8)
  self.setChanged()

proc onChanged(self: ItemFrameBlockEntity, region: BlockSource) {.impl: "itemframeblockentity_onChanged".} =
  if not region.getLevel2().isClientSide():
    discard region.setBlockAndData(self.position, region.getBlockAndData(self.position), 0x13, nil)

proc getUpdatePacket(self: ItemFrameBlockEntity, region: BlockSource): Packet {.impl: "itemframeblockentity_getUpdatePacket".} =
  let tag = newCompoundTag()
  discard self.save(tag)
  updatePacket(self.position, tag)

proc onUpdatePacket(self: ItemFrameBlockEntity, tag: CompoundTag, region: BlockSource) {.impl: "itemframeblockentity_onUpdatePacket".} =
  self.load(tag)

proc destruct(self: ItemFrameBlockEntity) {.impl: "itemframeblockentity_destruct".} =
  self.item = initItemInstance()
  BlockEntity_destruct(self)
