import api, serialize

proc readPackId(stream: BinaryStream): PackIdVersion {.raises: [].} =
  result = initPackIdVersion()
  result.id = MceUUID.fromString(stream.getString())
  discard SemVersion.fromString(stream.getString(), result.version)

proc destruct(self: ResourcePackStackPacket) {.impl: "resourcepackstackpacket_destruct".} =
  discard

proc getId(self: ResourcePackStackPacket): int32 {.impl: "resourcepackstackpacket_getId".} =
  7

proc getName(self: ResourcePackStackPacket): string {.impl: "resourcepackstackpacket_getName".} =
  "ResourcePacksStackPacket"

proc write(self: ResourcePackStackPacket, stream: BinaryStream) {.impl: "resourcepackstackpacket_write".} =
  stream.writeBool(self.mustAccept)
  stream.writeUnsignedVarInt(uint32(self.behaviorPacks.len))
  for p in self.behaviorPacks:
    stream.writeString(p.id.asString())
    stream.writeString(p.version.asString())
  stream.writeUnsignedVarInt(uint32(self.resourcePacks.len))
  for p in self.resourcePacks:
    stream.writeString(p.id.asString())
    stream.writeString(p.version.asString())

proc read(self: ResourcePackStackPacket, stream: BinaryStream) {.impl: "resourcepackstackpacket_read".} =
  self.mustAccept = stream.getBool()
  self.behaviorPacks.setLen(0)
  var n = stream.getUnsignedVarInt()
  if listFits(n, 0x28):
    while n != 0:
      self.behaviorPacks.add readPackId(stream)
      dec n
  else:
    stream.skipToEnd()
  self.resourcePacks.setLen(0)
  n = stream.getUnsignedVarInt()
  if listFits(n, 0x28):
    while n != 0:
      self.resourcePacks.add readPackId(stream)
      dec n
  else:
    stream.skipToEnd()

proc handle(self: ResourcePackStackPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "resourcepackstackpacket_handle".} =
  callback.handle(source, self)
