import api, serialize

proc destruct(self: StartGamePacket) {.impl: "startgamepacket_destruct".} =
  discard

proc getId(self: StartGamePacket): int32 {.impl: "startgamepacket_getId".} =
  11

proc getName(self: StartGamePacket): string {.impl: "startgamepacket_getName".} =
  "StartGamePacket"

proc write(self: StartGamePacket, stream: BinaryStream) {.impl: "startgamepacket_write".} =
  stream.writeUniqueId(self.uniqueId)
  stream.writeRuntimeId(self.runtimeId)
  stream.writeVarInt(self.gameType)
  stream.writeVec3(self.spawn)
  stream.writeVec2(self.rotation)
  stream.writeLevelSettings(self.settings)
  stream.writeString(self.levelId)
  stream.writeString(self.worldName)
  stream.writeString(self.templateName)
  stream.writeBool(self.isTrial)
  stream.writeUnsignedInt64(self.time)

proc read(self: StartGamePacket, stream: BinaryStream) {.impl: "startgamepacket_read".} =
  self.uniqueId = stream.getUniqueId()
  self.runtimeId = stream.getRuntimeId()
  self.gameType = stream.getVarInt()
  self.spawn = stream.getVec3()
  self.rotation = stream.getVec2()
  self.settings = stream.getLevelSettings()
  self.levelId = stream.getString()
  self.worldName = stream.getString()
  self.templateName = stream.getString()
  self.isTrial = stream.getBool()
  self.time = stream.getUnsignedInt64()

proc handle(self: StartGamePacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "startgamepacket_handle".} =
  callback.handle(source, self)

proc construct(self: StartGamePacket, settings: LevelSettings, uniqueId: EntityUniqueID, runtimeId: EntityRuntimeID, gameType: GameType, spawn: Vec3, rotation: Vec2, levelId: string, worldName: string, templateName: string, isTrial: bool, time: uint64) {.impl: "startgamepacket_construct".} =
  self.unk4 = 2
  self.unk8 = 1
  self.settings = settings
  self.uniqueId = uniqueId
  self.runtimeId = runtimeId
  self.gameType = int32(gameType)
  self.spawn = spawn
  self.rotation = rotation
  self.levelId = levelId
  self.worldName = worldName
  self.templateName = templateName
  self.isTrial = isTrial
  self.time = time
