import api

proc sameTarget(known: MapItemSavedDataTrackedMapEntityUniqueId, id: MapItemSavedDataTrackedMapEntityUniqueId): bool =
  if known.kind == 0:
    known.entityId.id == id.entityId.id
  else:
    known.blockPos.x == id.blockPos.x and known.blockPos.y == id.blockPos.y and known.blockPos.z == id.blockPos.z

proc construct(self: MapItemSavedData, mapId: EntityUniqueID) {.impl: "mapitemsaveddata_construct".} =
  self.dirty = false
  self.id = $mapId.id
  self.origin = BlockPos()
  self.pixels = newSeq[uint32](0x4000)
  self.trackedEntities = @[]
  self.unk38 = false
  self.decorations = @[]
  self.mapId = mapId
  self.parentMapId = EntityUniqueID(id: -1)
  self.fullyExplored = false
  self.unk59 = false

proc setOrigin(self: MapItemSavedData, pos: Vec3, scale: int32) {.impl: "mapitemsaveddata_setOrigin".} =
  let size = MapConstants.MAP_SIZE shl (scale and 0x1f)
  let half = float32(MapConstants.HALF_MAP_SIZE)
  let fx = (pos.x + half) * (1.0'f32 / float32(size))
  var cellX = ftoi(fx)
  if fx < float32(cellX):
    cellX = cellX -% 1
  let fz = (half + pos.z) * (1.0'f32 / float32(size))
  var cellZ = ftoi(fz)
  if fz < float32(cellZ):
    cellZ = cellZ -% 1
  let shift = size div 2 - MapConstants.HALF_MAP_SIZE
  self.origin.x = cellX *% size +% shift
  self.origin.z = cellZ *% size +% shift

proc load(self: MapItemSavedData, tag: CompoundTag) {.impl: "mapitemsaveddata_load".} =
  self.mapId = EntityUniqueID(id: tag.getInt64("mapId"))
  self.parentMapId = EntityUniqueID(id: tag.getInt64("parentMapId"))
  self.unk18 = int32(tag.getByte("dimension"))
  self.origin.x = tag.getInt("xCenter")
  self.origin.z = tag.getInt("zCenter")
  self.scale = cast[int8](tag.getByte("scale"))
  let rawScale = int32(self.scale)
  if rawScale < 0:
    self.scale = 0
  if MapConstants.MAX_SCALE < rawScale:
    self.scale = int8(MapConstants.MAX_SCALE)
  self.unk38 = tag.getBoolean("unlimitedTracking")
  self.unk59 = tag.getBoolean("previewIncomplete")
  let width = int32(tag.getShort("width"))
  let height = int32(tag.getShort("height"))
  if width == 128 and height == 128:
    let colors = tag.getByteArray("colors")

    let count = min(self.pixels.len * 4, colors.data.len)
    if count > 0:
      copyMem(addr self.pixels[0], unsafeAddr colors.data[0], count)
  else:
    let colors = tag.getByteArray("colors")
    if 0 < height and 0 < width:
      let offsetX = (128 - width) div 2
      let offsetY = (128 - height) div 2
      for y in 0'i32 ..< height:
        if cast[uint32](y + offsetY) < 128:
          for x in 0'i32 ..< width:
            if cast[uint32](offsetX + x) < 128:
              self.pixels[int((y + offsetY) * 128 + offsetX + x)] = uint32(uint8(colors.data[int(y * width + x)]))
  if tag.contains("fullyExplored"):
    self.fullyExplored = tag.getBoolean("fullyExplored")
  if tag.contains("decorations", tagList):
    let list = tag.getList("decorations")
    for i in 0'i32 ..< list.size():
      let element = list.get(i)
      if element.getId() != tagCompound:
        continue
      let entry = CompoundTag(element)
      if entry.contains("data", tagCompound):
        let decoration = new(MapDecoration)
        construct(decoration[])
        decoration[].load(entry.getCompound("data"))
        if entry.contains("key", tagCompound):
          var uniqueId: MapItemSavedDataTrackedMapEntityUniqueId
          uniqueId.kind = 2
          uniqueId.entityId = EntityUniqueID(id: -1)
          uniqueId.load(entry.getCompound("key"))
          self.decorations.add((uniqueId, decoration))

proc load(self: var MapItemSavedDataTrackedMapEntityUniqueId, tag: CompoundTag) {.impl: "mapitemsaveddata_loadV2".} =
  self.kind = tag.getInt("type")
  if self.kind == 0:
    self.entityId = EntityUniqueID(id: tag.getInt64("entityId"))
  elif self.kind == 1:
    self.blockPos.x = tag.getInt("blockX")
    self.blockPos.y = tag.getInt("blockY")
    self.blockPos.z = tag.getInt("blockZ")

proc save(self: MapItemSavedData, tag: CompoundTag) {.impl: "mapitemsaveddata_save".} =
  tag.putInt64("mapId", self.mapId.id)
  tag.putInt64("parentMapId", self.parentMapId.id)
  tag.putByte("dimension", cast[uint8](self.unk18 and 0xff))
  tag.putInt("xCenter", self.origin.x)
  tag.putInt("zCenter", self.origin.z)
  tag.putByte("scale", cast[uint8](self.scale))
  tag.putShort("width", 128)
  tag.putShort("height", 128)
  tag.putBoolean("unlimitedTracking", self.unk38)
  var colors = TagMemoryChunk(size: int32(self.pixels.len * 4), data: newString(self.pixels.len * 4))
  if self.pixels.len != 0:
    copyMem(addr colors.data[0], addr self.pixels[0], self.pixels.len * 4)
  tag.putByteArray("colors", colors)
  tag.putBoolean("fullyExplored", self.fullyExplored)
  if self.unk59:
    tag.putBoolean("previewIncomplete", self.unk59)
  let list = newListTag()
  for entry in self.decorations.mitems:
    let img = cast[uint8](int32(entry[1][].getImg()) and 0xff)
    if img > 0xd or ((0x2041'u32 shr (uint32(img) and 0x1f)) and 1) == 0:
      let element = newCompoundTag()
      let key = newCompoundTag()
      let data = newCompoundTag()
      entry[0].save(key)
      entry[1][].save(data)
      element.putCompound("data", data)
      element.putCompound("key", key)
      list.add(element)
  tag.put("decorations", list)

proc save(self: var MapItemSavedDataTrackedMapEntityUniqueId, tag: CompoundTag) {.impl: "mapitemsaveddata_saveV2".} =
  tag.putInt("type", self.kind)
  if self.kind == 0:
    tag.putInt64("entityId", self.entityId.id)
  elif self.kind == 1:
    tag.putInt("blockX", self.blockPos.x)
    tag.putInt("blockY", self.blockPos.y)
    tag.putInt("blockZ", self.blockPos.z)

proc tickCarriedBy(self: MapItemSavedData, entity: Entity, item: var ItemInstance) {.impl: "mapitemsaveddata_tickCarriedBy".} =
  if int32(entity.getDimensionId()) != self.unk18:
    var gone: MapItemSavedDataTrackedMapEntityUniqueId
    gone.kind = 0
    gone.entityId = entity.getUniqueID()
    gone.blockPos = BlockPos()
    self.removeTrackedMapEntity(gone)
    return
  var tracked: MapItemSavedDataTrackedMapEntity = nil
  for t in self.trackedEntities:
    if t.uniqueId.kind == 0 and entity.getUniqueID().id == t.uniqueId.entityId.id:
      tracked = t
      break
  if tracked.isNil:
    var own: MapItemSavedDataTrackedMapEntityUniqueId
    own.kind = 0
    own.entityId = entity.getUniqueID()
    own.blockPos = BlockPos()
    tracked = self.addTrackedMapEntity(own, entity.getRegion(), MapDecorationType(0))
  self.updateTrackedEntityDecorations(entity.getRegion())
  if item.hasUserData():
    if item.getUserData().contains("Decorations", tagList):
      let list = item.getUserData().getList("Decorations")
      var i = 0'i32
      while i < list.size():
        let entry = list.getCompound(cast[uint32](i))
        var id: MapItemSavedDataTrackedMapEntityUniqueId
        id.kind = 0
        id.entityId = EntityUniqueID(id: entry.getInt64("id"))
        id.blockPos = BlockPos()
        var known = false
        for d in self.decorations:
          if sameTarget(d[0], id):
            known = true
            break
        if not known:
          let x = entry.getFloat("x")
          let rot = entry.getFloat("rot")
          let z = entry.getFloat("z")
          let argb = cast[uint32](entry.getInt("color"))
          let inv255 = cast[float32](0x3b808081'u32)
          let color = Color(r: float32((argb shr 16) and 0xff) * inv255,
            g: float32((argb shr 8) and 0xff) * inv255, b: float32(argb and 0xff) * inv255,
            a: float32(argb shr 24) * inv255)
          let kind = int32(cast[int8](entry.getByte("type")))
          let level = entity.getRegion().getLevel2()
          self.addDecoration(MapDecorationType(kind), level, id, Vec3(x: x, y: rot, z: z), entry.getString("label"),
            color)
        inc i

proc removeTrackedMapEntity(self: MapItemSavedData, entity: Entity) {.impl: "mapitemsaveddata_removeTrackedMapEntity".} =
  var id: MapItemSavedDataTrackedMapEntityUniqueId
  id.kind = 0
  id.entityId = entity.getUniqueID()
  id.blockPos = BlockPos()
  self.removeTrackedMapEntity(id)

proc findTrackedMapEntity(self: MapItemSavedData, entity: Entity): MapItemSavedDataTrackedMapEntity {.impl: "mapitemsaveddata_findTrackedMapEntity".} =
  for tracked in self.trackedEntities:
    if tracked.uniqueId.kind == 0 and entity.getUniqueID().id == tracked.uniqueId.entityId.id:
      return tracked
  nil

proc addTrackedMapEntity(self: MapItemSavedData, entity: Entity, decoration: MapDecorationType): MapItemSavedDataTrackedMapEntity {.impl: "mapitemsaveddata_addTrackedMapEntity".} =
  var id: MapItemSavedDataTrackedMapEntityUniqueId
  id.kind = 0
  id.entityId = entity.getUniqueID()
  id.blockPos = BlockPos()
  self.addTrackedMapEntity(id, entity.getRegion(), decoration)

proc updateTrackedEntityDecorations(self: MapItemSavedData, region: BlockSource) {.impl: "mapitemsaveddata_updateTrackedEntityDecorations".} =
  var i = 0
  while i < self.trackedEntities.len:
    let tracked = self.trackedEntities[i]
    if not self.updateTrackedEntityDecoration(region, tracked):
      for j in 0 ..< self.decorations.len:
        if sameTarget(self.decorations[j][0], tracked.uniqueId):
          self.decorations.delete(j)
          break
      self.trackedEntities.delete(i)
    else:
      if tracked.uniqueId.kind == 0 and region.getDimensionId() == tracked.dimensionId:
        let entity = region.getLevel2().fetchEntity(tracked.uniqueId.entityId, false)
        if entity != nil:
          tracked.chunkViewSource.move(initBlockPos(entity.getPos()), 128)
      inc i

func truncToInt(v: float64): int32 =
  if v > -2147483649.0 and v < 2147483648.0: int32(v) else: low(int32)

proc eraseDecoration(self: MapItemSavedData, id: MapItemSavedDataTrackedMapEntityUniqueId) =
  for j in 0 ..< self.decorations.len:
    if sameTarget(self.decorations[j][0], id):
      self.decorations.delete(j)
      return

proc addDecoration(self: MapItemSavedData, decoration: MapDecorationType, level: Level, id: MapItemSavedDataTrackedMapEntityUniqueId, pos: Vec3, label: string, color: Color) {.impl: "mapitemsaveddata_addDecoration".} =
  var kind = cast[int8](int32(decoration) and 0xff)
  let sc = 1.0'f32 / float32(1'i32 shl (int32(self.scale) and 0x1f))
  let fx = (pos.x - float32(self.origin.x)) * sc
  let fz = (pos.z - float32(self.origin.z)) * sc
  var mx = truncToInt(float64(fx + fx) + 0.5)
  var mz = truncToInt(float64(fz + fz) + 0.5)
  let half = MapConstants.HALF_MAP_SIZE
  let lo = float32(1 - half)
  let edge = half - 1
  var rot = 0'i32
  if not (fx >= lo) or not (fz >= lo) or fx > float32(edge) or fz > float32(edge):
    if kind != 0:
      self.eraseDecoration(id)
      return
    let limit = float32(half * 5)
    var far = true
    if not (abs(fx) >= limit):
      kind = 6
      far = abs(fz) >= limit
    if far:
      kind = 0xd
      if not self.unk38:
        self.eraseDecoration(id)
        return
    if not (fx > lo):
      mx = truncToInt(float64(edge + edge) + 2.5)
    if not (fz > lo):
      mz = truncToInt(float64(edge + edge) + 2.5)
    if fx >= float32(edge):
      mx = edge + edge + 1
    if fz >= float32(edge):
      mz = edge + edge + 1
  else:
    let turn = pos.y
    let bias = if 0.0'f32 > turn: -8.0'f32 else: 8.0'f32
    rot = truncToInt(float64(turn + bias) * 0.044444444444444446)
    if self.unk18 == 1:
      var cur = rot
      for d in self.decorations:
        if sameTarget(d[0], id):
          cur = int32(d[1][].getRot())
      let r = Math.random()
      rot = truncToInt(float64((float32(int32(cast[int8](cur and 0xff))) + r) + r))
    if (int32(cast[uint8](kind)) or 1) == 0xf:
      rot = 8
  let dx = cast[int8](mx and 0xff)
  let dz = cast[int8](mz and 0xff)
  let dr = cast[int8](rot and 0xff)
  for j in 0 ..< self.decorations.len:
    if sameTarget(self.decorations[j][0], id):
      var fresh: MapDecoration
      construct(fresh, MapDecorationType(int32(kind)), dx, dz, dr, label, color)
      self.decorations[j][1][] = fresh
      return

  let created = new(MapDecoration)
  construct(created[], MapDecorationType(int32(kind)), dx, dz, dr, label, Color.WHITE)
  var key: MapItemSavedDataTrackedMapEntityUniqueId
  key.kind = id.kind
  key.entityId = EntityUniqueID(id: -1)
  key.blockPos = BlockPos()
  if id.kind == 0:
    key.entityId = id.entityId
  else:
    key.blockPos = id.blockPos
  self.decorations.add((key, created))

proc tickByBlock(self: MapItemSavedData, pos: BlockPos, region: BlockSource) {.impl: "mapitemsaveddata_tickByBlock".} =
  discard self.getTrackedMapEntity(pos, region)
  self.updateTrackedEntityDecorations(region)

proc findTrackedMapEntity(self: MapItemSavedData, pos: BlockPos): MapItemSavedDataTrackedMapEntity {.impl: "mapitemsaveddata_findTrackedMapEntityV2".} =
  for tracked in self.trackedEntities:
    if tracked.uniqueId.kind == 1 and tracked.uniqueId.blockPos.x == pos.x and
        tracked.uniqueId.blockPos.y == pos.y and tracked.uniqueId.blockPos.z == pos.z:
      return tracked
  nil

proc addTrackedMapEntity(self: MapItemSavedData, pos: BlockPos, region: BlockSource, decoration: MapDecorationType): MapItemSavedDataTrackedMapEntity {.impl: "mapitemsaveddata_addTrackedMapEntityV2".} =
  var id: MapItemSavedDataTrackedMapEntityUniqueId
  id.kind = 1
  id.entityId = EntityUniqueID(id: -1)
  id.blockPos = pos
  self.addTrackedMapEntity(id, region, decoration)

proc updateTrackedEntityDecoration(self: MapItemSavedData, region: BlockSource, tracked: MapItemSavedDataTrackedMapEntity): bool {.impl: "mapitemsaveddata_updateTrackedEntityDecoration".} =
  let dimension = int32(tracked.dimensionId)
  if dimension != self.unk18:
    return false
  if dimension != int32(region.getDimensionId()):
    return true
  var label = ""
  var color = Color.WHITE
  var x = 0.0'f32
  var z = 0.0'f32
  if tracked.uniqueId.kind == 1:
    x = float32(tracked.uniqueId.blockPos.x)
    z = float32(tracked.uniqueId.blockPos.z)
  elif tracked.uniqueId.kind == 0:
    if int32(region.getDimensionId()) != int32(tracked.dimensionId):
      return false
    let entity = region.getLevel2().fetchEntity(tracked.uniqueId.entityId, false)
    if entity == nil:
      return false
    if entity.getEntityTypeId() == 0x13f:
      if not entity.getLevel().getLevelData().isEduLevel() and not self.isPlayerHoldingMap(Player(entity)):
        return false
      if region.getLevel2().getLevelData().isEduLevel():
        color = entity.getLevel().getPlayerColor(Player(entity))
        label = entity.getNameTag()
    let pos = entity.getPos()
    x = pos.x
    z = pos.z
  let rotation = tracked.getDecorationRotation(region)
  self.addDecoration(MapDecorationType(int32(cast[int8](tracked.decorationType))), region.getLevel2(),
    tracked.uniqueId, Vec3(x: x, y: rotation, z: z), label, color)
  true

proc removeDecoration(self: MapItemSavedData, id: MapItemSavedDataTrackedMapEntityUniqueId) {.impl: "mapitemsaveddata_removeDecoration".} =
  for i in 0 ..< self.decorations.len:
    if sameTarget(self.decorations[i][0], id):
      self.decorations.delete(i)
      return

proc getEntity(self: MapItemSavedDataTrackedMapEntity, region: BlockSource): Entity {.impl: "mapitemsaveddata_getEntity".} =
  if self.uniqueId.kind == 0 and region.getDimensionId() == self.dimensionId:
    return region.getLevel2().fetchEntity(self.uniqueId.entityId, false)
  nil

proc getDimensionId(self: MapItemSavedDataTrackedMapEntity): DimensionId {.impl: "mapitemsaveddata_getDimensionId".} =
  self.dimensionId

proc isPlayerHoldingMap(self: MapItemSavedData, player: Player): bool {.impl: "mapitemsaveddata_isPlayerHoldingMap".} =
  let supplies = player.getSupplies()
  var slot = 0'i32
  while slot < supplies.getContainerSize(ContainerID(0)):
    let item = addr supplies.getItem(slot, ContainerID(0))
    if item[].valid and item[].item != nil and not item[].isNull() and item[].item == Item.mFilledMap:
      if MapItem.getMapId(item[]).id == self.mapId.id:
        return true
    inc slot
  false

proc getDecorationRotation(self: MapItemSavedDataTrackedMapEntity, region: BlockSource): float32 {.impl: "mapitemsaveddata_getDecorationRotation".} =
  var rotation = self.unk34
  if self.uniqueId.kind == 1:
    let blockEntity = region.getBlockEntity(self.uniqueId.blockPos)
    if blockEntity == nil or not blockEntity.isType(BlockEntityType(0x11)):
      return rotation
    let data = region.getData(self.uniqueId.blockPos)
    if data == 1:
      rotation = 90.0'f32
    elif data == 3:
      rotation = 180.0'f32
    elif data != 2:
      rotation = 270.0'f32
    else:
      rotation = 0.0'f32
  else:
    if self.uniqueId.kind != 0 or int32(region.getDimensionId()) != int32(self.dimensionId):
      return rotation
    let entity = region.getLevel2().fetchEntity(self.uniqueId.entityId, false)
    if entity == nil:
      return rotation
    rotation = entity.getMapDecorationRotation()
  self.unk34 = rotation
  rotation

proc addTrackedMapEntity(self: MapItemSavedData, id: MapItemSavedDataTrackedMapEntityUniqueId, region: BlockSource, decoration: MapDecorationType): MapItemSavedDataTrackedMapEntity {.impl: "mapitemsaveddata_addTrackedMapEntityV3".} =
  for tracked in self.trackedEntities:
    if sameTarget(tracked.uniqueId, id):
      result = tracked
      break
  if result == nil:
    result = newMapItemSavedDataTrackedMapEntity(id, region)
    self.trackedEntities.add(result)
  result.decorationType = cast[uint8](int32(decoration) and 0xff)
  discard self.updateTrackedEntityDecoration(region, result)

proc removeTrackedMapEntity(self: MapItemSavedData, id: MapItemSavedDataTrackedMapEntityUniqueId) {.impl: "mapitemsaveddata_removeTrackedMapEntityV2".} =
  for i in 0 ..< self.trackedEntities.len:
    if sameTarget(self.trackedEntities[i].uniqueId, id):
      self.removeDecoration(id)
      self.trackedEntities.delete(i)
      return

proc removeTrackedMapEntity(self: MapItemSavedData, pos: BlockPos) {.impl: "mapitemsaveddata_removeTrackedMapEntityV3".} =
  var id: MapItemSavedDataTrackedMapEntityUniqueId
  id.kind = 1
  id.entityId = EntityUniqueID(id: -1)
  id.blockPos = pos
  self.removeTrackedMapEntity(id)

proc getUpdatePacket(self: MapItemSavedData, item: ItemInstance, level: Level, entity: Entity): Packet {.impl: "mapitemsaveddata_getUpdatePacket".} =
  for tracked in self.trackedEntities:
    if tracked.uniqueId.kind == 0 and entity.getUniqueID().id == tracked.uniqueId.entityId.id:
      return tracked.nextUpdatePacket(self)
  nil

proc nextUpdatePacket(self: MapItemSavedDataTrackedMapEntity, map: MapItemSavedData): Packet {.impl: "mapitemsaveddata_nextUpdatePacket".} =
  if not self.dirty:
    let count = self.unk30
    self.unk30 = count +% 1
    if count mod 5 != 0:
      return nil
    return newClientboundMapItemDataPacket(map.mapId, map.scale, map.decorations, map.pixels, 0, 0, 0, 0)
  self.dirty = false
  newClientboundMapItemDataPacket(map.mapId, map.scale, map.decorations, map.pixels, self.minDirtyX,
    self.minDirtyY, self.maxDirtyX +% 1 -% self.minDirtyX, self.maxDirtyY +% 1 -% self.minDirtyY)

proc getUpdatePacket(self: MapItemSavedData, level: Level, pos: BlockPos): Packet {.impl: "mapitemsaveddata_getUpdatePacketV2".} =
  for tracked in self.trackedEntities:
    if tracked.uniqueId.kind == 1 and tracked.uniqueId.blockPos.x == pos.x and
        tracked.uniqueId.blockPos.y == pos.y and tracked.uniqueId.blockPos.z == pos.z:
      return tracked.nextUpdatePacket(self)
  nil

proc setDirty(self: MapItemSavedData, x: int32, y: int32) {.impl: "mapitemsaveddata_setDirty".} =
  self.dirty = true
  for tracked in self.trackedEntities:
    tracked.markDirty(x, y)

proc markDirty(self: MapItemSavedDataTrackedMapEntity, x: int32, y: int32) {.impl: "mapitemsaveddata_markDirty".} =
  if not self.dirty:
    self.dirty = true
    self.minDirtyX = x
    self.minDirtyY = y
    self.maxDirtyX = x
    self.maxDirtyY = y
  else:
    self.minDirtyX = min(self.minDirtyX, x)
    self.minDirtyY = min(self.minDirtyY, y)
    self.maxDirtyX = max(self.maxDirtyX, x)
    self.maxDirtyY = max(self.maxDirtyY, y)

proc getMapId(self: MapItemSavedData): EntityUniqueID {.impl: "mapitemsaveddata_getMapId".} =
  self.mapId

proc getTrackedMapEntity(self: MapItemSavedData, entity: Entity): MapItemSavedDataTrackedMapEntity {.impl: "mapitemsaveddata_getTrackedMapEntity".} =
  for tracked in self.trackedEntities:
    if tracked.uniqueId.kind == 0 and entity.getUniqueID().id == tracked.uniqueId.entityId.id:
      return tracked
  var id: MapItemSavedDataTrackedMapEntityUniqueId
  id.kind = 0
  id.entityId = entity.getUniqueID()
  id.blockPos = BlockPos()
  self.addTrackedMapEntity(id, entity.getRegion(), MapDecorationType(0))

proc getTrackedMapEntity(self: MapItemSavedData, pos: BlockPos, region: BlockSource): MapItemSavedDataTrackedMapEntity {.impl: "mapitemsaveddata_getTrackedMapEntityV2".} =
  for tracked in self.trackedEntities:
    if tracked.uniqueId.kind == 1 and tracked.uniqueId.blockPos.x == pos.x and
        tracked.uniqueId.blockPos.y == pos.y and tracked.uniqueId.blockPos.z == pos.z:
      return tracked
  var id: MapItemSavedDataTrackedMapEntityUniqueId
  id.kind = 1
  id.entityId = EntityUniqueID(id: -1)
  id.blockPos = pos
  self.addTrackedMapEntity(id, region, MapDecorationType(1))

proc addDecoration(self: MapItemSavedData, id: EntityUniqueID, decoration: ref MapDecoration) {.impl: "mapitemsaveddata_addDecorationV2".} =
  for entry in self.decorations.mitems:
    var matches: bool
    if entry[0].kind == 0:
      matches = entry[0].entityId.id == id.id
    else:

      matches = entry[0].blockPos.x == 0 and entry[0].blockPos.y == 0 and entry[0].blockPos.z == 0
    if matches:
      entry[1] = decoration
      return
  var uniqueId: MapItemSavedDataTrackedMapEntityUniqueId
  uniqueId.kind = 0
  uniqueId.entityId = id
  uniqueId.blockPos = BlockPos()
  self.decorations.add((uniqueId, decoration))

proc getParentMapId(self: MapItemSavedData): EntityUniqueID {.impl: "mapitemsaveddata_getParentMapId".} =
  self.parentMapId

proc setParentMapId(self: MapItemSavedData, id: EntityUniqueID) {.impl: "mapitemsaveddata_setParentMapId".} =
  self.parentMapId = id

proc hasParentMap(self: MapItemSavedData): bool {.impl: "mapitemsaveddata_hasParentMap".} =
  int32(self.scale) < MapConstants.MAX_SCALE

proc isAdjacent(self: MapItemSavedData, other: MapItemSavedData, face: int32): bool {.impl: "mapitemsaveddata_isAdjacent".} =
  if self.scale != other.scale:
    return false
  let side = face and 0xff
  let stepX = if side == 4: -1'i32 elif side == 5: 1'i32 else: 0'i32
  let stepZ = if side == 2: -1'i32 elif side == 3: 1'i32 else: 0'i32
  let size = 128'i32 shl (int32(self.scale) and 0x1f)
  other.origin.x == stepX *% size +% self.origin.x and other.origin.y == self.origin.y and
    other.origin.z == size *% stepZ +% self.origin.z

proc isFullyExplored(self: MapItemSavedData): bool {.impl: "mapitemsaveddata_isFullyExplored".} =
  if not self.fullyExplored:
    let empty = cast[uint32](Color.`NIL`.toARGB())
    for pixel in self.pixels:
      if pixel == empty:
        return false
    self.fullyExplored = true
  true

proc construct(self: MapItemSavedDataTrackedMapEntity, id: MapItemSavedDataTrackedMapEntityUniqueId, region: BlockSource) {.impl: "mapitemsaveddata_constructV2".} =
  self.uniqueId.kind = id.kind
  self.uniqueId.entityId = EntityUniqueID(id: -1)
  self.uniqueId.blockPos = BlockPos()
  if id.kind == 0:
    self.uniqueId.entityId = id.entityId
  else:
    self.uniqueId.blockPos = id.blockPos
  self.unk18 = 0
  self.dirty = true
  self.minDirtyX = 0
  self.minDirtyY = 0
  self.maxDirtyX = 127
  self.maxDirtyY = 127
  self.unk30 = 0
  self.unk34 = 0
  self.dimensionId = region.getDimensionId()
  self.chunkViewSource = newChunkViewSource(region.getDimension2().getChunkSource(), ChunkSourceLoadMode(1))

proc getFullDataPacket(self: MapItemSavedData): Packet {.impl: "mapitemsaveddata_getFullDataPacket".} =
  newClientboundMapItemDataPacket(self.mapId, self.scale, self.decorations, self.pixels, 0, 0, 127, 127)

proc setAllDirty(self: MapItemSavedData) {.impl: "mapitemsaveddata_setAllDirty".} =
  self.setDirty(0, 0)
  self.setDirty(127, 127)

proc isChunkAllEmpty(self: MapItemSavedData, bounds: MapItemSavedDataChunkBounds): bool {.impl: "mapitemsaveddata_isChunkAllEmpty".} =
  if bounds.maxY != bounds.minY and bounds.maxX != bounds.minX:
    for y in bounds.minY ..< bounds.maxY:
      for x in bounds.minX ..< bounds.maxX:
        if self.pixels[int(y * 128 + x)] != 0:
          return false
  true

proc setMapSection(self: MapItemSavedData, pixels: Buffer_span_unsigned_int, bounds: MapItemSavedDataChunkBounds) {.impl: "mapitemsaveddata_setMapSection".} =
  let rows = bounds.maxY - bounds.minY
  if rows != 0:
    var target = int(bounds.minY * 128 + bounds.minX)
    var source = 0
    let width = int(bounds.maxX - bounds.minX)
    for row in 0'i32 ..< rows:
      if width > 0:
        copyMem(addr self.pixels[target], addr pixels.data[source], width * 4)
      target += 128
      source += width
  self.setDirty(bounds.minX, bounds.minY)
  self.setDirty(bounds.maxX - 1, bounds.maxY - 1)

proc getBlockEntity(self: MapItemSavedDataTrackedMapEntity, region: BlockSource): BlockEntity {.impl: "mapitemsaveddata_getBlockEntity".} =
  if self.uniqueId.kind == 1 and region.getDimensionId() == self.dimensionId:
    return region.getBlockEntity(self.uniqueId.blockPos)
  nil

proc destruct(self: MapItemSavedData) {.impl: "mapitemsaveddata_destruct".} =
  self.decorations = @[]
  self.trackedEntities = @[]
  self.pixels = @[]
