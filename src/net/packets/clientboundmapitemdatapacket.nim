import api, serialize

proc construct(self: ClientboundMapItemDataPacket, mapId: EntityUniqueID, scale: int8, decorations: seq[(MapItemSavedDataTrackedMapEntityUniqueId, ref MapDecoration)], pixels: seq[uint32], startX: int32, startY: int32, width: int32, height: int32) {.impl: "clientboundmapitemdatapacket_construct".} =
  self.unk4 = 2
  self.unk8 = 1
  self.mapIds = @[mapId]
  self.scale = scale
  self.decorations = @[]
  self.startX = startX
  self.startY = startY
  self.width = width
  self.height = height
  self.typeFlags = 4
  self.mapPixels = pixels
  for d in decorations:
    self.decorations.add d[1]
  if self.width > 0:
    self.typeFlags = self.typeFlags or 2
    self.mapPixels.setLen(int(cast[uint32](self.width *% self.height)))
    if width > 0 and height > 0:
      for x in 0 ..< int(width):
        for y in 0 ..< int(height):
          self.mapPixels[x + y * int(width)] = pixels[int(startX) + int(startY) * 0x80 + x + y * 0x80]

proc construct(self: ClientboundMapItemDataPacket) {.impl: "clientboundmapitemdatapacket_constructV2".} =
  self.unk4 = 2
  self.unk8 = 1
  self.mapIds = @[EntityUniqueID(id: -1)]

proc construct(self: ClientboundMapItemDataPacket, mapData: MapItemSavedData, level: Level) {.impl: "clientboundmapitemdatapacket_constructV3".} =
  self.unk4 = 2
  self.unk8 = 1
  self.typeFlags = 8
  var data = mapData
  self.mapIds.add data.getMapId()
  while data.hasParentMap():
    data = level.getMapSavedData(data.getParentMapId())
    self.mapIds.add data.getMapId()

proc read(self: ClientboundMapItemDataPacket, stream: BinaryStream) {.impl: "clientboundmapitemdatapacket_read".} =
  self.mapIds[0] = stream.getUniqueId()
  self.typeFlags = stream.getUnsignedVarInt()
  if (self.typeFlags and 8) != 0:
    let n = int(stream.getListCount())
    let old = self.mapIds.len
    self.mapIds.setLen(n)
    for i in old ..< n:
      self.mapIds[i] = EntityUniqueID(id: -1)
    var i = 1
    while i < self.mapIds.len:
      self.mapIds[i] = stream.getUniqueId()
      inc i
  if (self.typeFlags and 6) != 0:
    self.scale = cast[int8](stream.getByte())
  if (self.typeFlags and 4) != 0:
    let n = int(stream.getListCount())
    self.decorations.setLen(n)
    for i in 0 ..< n:
      let b = uint8(cast[uint32](stream.getVarInt()) and 0xff)
      let x = cast[int8](stream.getByte())
      let y = cast[int8](stream.getByte())
      let label = stream.getString()
      let argb = stream.getUnsignedInt()
      var color: Color
      color.r = float32((argb shr 16) and 0xff) * 0.003921568859368563'f32
      color.g = float32((argb shr 8) and 0xff) * 0.003921568859368563'f32
      color.b = float32(argb and 0xff) * 0.003921568859368563'f32
      color.a = float32(argb shr 24) * 0.003921568859368563'f32
      var d: ref MapDecoration
      new(d)
      construct(d[], MapDecorationType(int32(b shr 4)), x, y, cast[int8](b and 0xf), label, color)
      self.decorations[i] = d
  if (self.typeFlags and 2) != 0:
    self.width = stream.getVarInt()
    self.height = stream.getVarInt()
    self.startX = stream.getVarInt()
    self.startY = stream.getVarInt()
    var total = int(cast[uint32](self.height *% self.width))
    # every pixel takes at least one byte
    if total > int(stream.bytesLeft()): total = 0
    self.mapPixels.setLen(total)
    for i in 0 ..< total:
      self.mapPixels[i] = stream.getUnsignedVarInt()

proc isOfType(self: ClientboundMapItemDataPacket, packetType: ClientboundMapItemDataPacketType): bool {.impl: "clientboundmapitemdatapacket_isOfType".} =
  (uint32(ord(packetType)) and self.typeFlags) != 0

proc getMapId(self: ClientboundMapItemDataPacket): EntityUniqueID {.impl: "clientboundmapitemdatapacket_getMapId".} =
  self.mapIds[0]

proc getMapIds(self: ClientboundMapItemDataPacket): seq[EntityUniqueID] {.impl: "clientboundmapitemdatapacket_getMapIds".} =
  self.mapIds

proc applyToMap(self: ClientboundMapItemDataPacket, mapData: MapItemSavedData) {.impl: "clientboundmapitemdatapacket_applyToMap".} =
  if (self.typeFlags and 6) != 0:
    mapData.scale = self.scale
  if (self.typeFlags and 4) != 0:
    mapData.decorations.setLen(0)
    var i = 0
    while i < self.decorations.len:
      mapData.addDecoration(EntityUniqueID(id: int64(i)), self.decorations[i])
      inc i
  if (self.typeFlags and 2) != 0 and self.width > 0:
    var x = 0
    while x < int(self.width):
      var y = 0
      while y < int(self.height):
        mapData.pixels[(int(self.startY) + y) * 0x80 + int(self.startX) + x] = self.mapPixels[int(self.width) * y + x]
        inc y
      inc x

proc isTextureUpdate(self: ClientboundMapItemDataPacket): bool {.impl: "clientboundmapitemdatapacket_isTextureUpdate".} =
  self.width != 0

proc getScale(self: ClientboundMapItemDataPacket): int32 {.impl: "clientboundmapitemdatapacket_getScale".} =
  int32(self.scale)

proc getId(self: ClientboundMapItemDataPacket): int32 {.impl: "clientboundmapitemdatapacket_getId".} =
  67

proc write(self: ClientboundMapItemDataPacket, stream: BinaryStream) {.impl: "clientboundmapitemdatapacket_write".} =
  stream.writeUniqueId(self.mapIds[0])
  stream.writeUnsignedVarInt(self.typeFlags)
  if (self.typeFlags and 8) != 0:
    stream.writeUnsignedVarInt(uint32(self.mapIds.len))
    var i = 1
    while i < self.mapIds.len:
      stream.writeUniqueId(self.mapIds[i])
      inc i
  if (self.typeFlags and 6) != 0:
    stream.writeByte(cast[uint8](self.scale))
  if (self.typeFlags and 4) != 0:
    stream.writeUnsignedVarInt(uint32(self.decorations.len))
    for d in self.decorations:
      let img = uint8(cast[uint32](int32(d[].getImg())) and 0xff)
      let rot = cast[uint32](int32(d[].getRot()))
      stream.writeVarInt(cast[int32]((rot and 0xf) or uint32(img shl 4)))
      stream.writeByte(cast[uint8](d[].getX()))
      stream.writeByte(cast[uint8](d[].getY()))
      stream.writeString(d[].getLabel())
      stream.writeUnsignedInt(cast[uint32](d[].getColor().toARGB()))
  if (self.typeFlags and 2) != 0:
    stream.writeVarInt(self.width)
    stream.writeVarInt(self.height)
    stream.writeVarInt(self.startX)
    stream.writeVarInt(self.startY)
    for p in self.mapPixels:
      stream.writeUnsignedVarInt(p)

proc handle(self: ClientboundMapItemDataPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "clientboundmapitemdatapacket_handle".} =
  callback.handle(source, self)

proc destruct(self: ClientboundMapItemDataPacket) {.impl: "clientboundmapitemdatapacket_destruct".} =
  discard

proc getName(self: ClientboundMapItemDataPacket): string {.impl: "clientboundmapitemdatapacket_getName".} =
  "MapItemDataPacket"
