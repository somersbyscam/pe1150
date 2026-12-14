import api

proc readPackInfo(stream: BinaryStream): ResourcePackInfoData {.raises: [].} =
  let id = stream.getString()
  let version = stream.getString()
  let size = stream.getUnsignedInt64()
  let key = stream.getString()
  let uuid = MceUUID.fromString(id)
  var ver = initSemVersion()
  discard SemVersion.fromString(version, ver)
  result.identity = initPackIdVersion(uuid, ver)
  result.size = size
  result.contentKey = key

proc destruct(self: ResourcePacksInfoPacket) {.impl: "resourcepacksinfopacket_destruct".} =
  discard

proc getId(self: ResourcePacksInfoPacket): int32 {.impl: "resourcepacksinfopacket_getId".} =
  6

proc getName(self: ResourcePacksInfoPacket): string {.impl: "resourcepacksinfopacket_getName".} =
  "ResourcePacksInfoPacket"

proc write(self: ResourcePacksInfoPacket, stream: BinaryStream) {.impl: "resourcepacksinfopacket_write".} =
  stream.writeBool(self.mustAccept)
  stream.writeUnsignedShort(uint16(self.behaviorPacks.len and 0xffff))
  for p in self.behaviorPacks:
    stream.writeString(p.identity.id.asString())
    stream.writeString(p.identity.version.asString())
    stream.writeUnsignedInt64(p.size)
    stream.writeString(p.contentKey)
  stream.writeUnsignedShort(uint16(self.resourcePacks.len and 0xffff))
  for p in self.resourcePacks:
    stream.writeString(p.identity.id.asString())
    stream.writeString(p.identity.version.asString())
    stream.writeUnsignedInt64(p.size)
    stream.writeString(p.contentKey)

proc read(self: ResourcePacksInfoPacket, stream: BinaryStream) {.impl: "resourcepacksinfopacket_read".} =
  self.mustAccept = stream.getBool()
  self.behaviorPacks.setLen(int(stream.getUnsignedShort()))
  for i in 0 ..< self.behaviorPacks.len:
    self.behaviorPacks[i] = readPackInfo(stream)
  self.resourcePacks.setLen(int(stream.getUnsignedShort()))
  for i in 0 ..< self.resourcePacks.len:
    self.resourcePacks[i] = readPackInfo(stream)

proc handle(self: ResourcePacksInfoPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "resourcepacksinfopacket_handle".} =
  callback.handle(source, self)
