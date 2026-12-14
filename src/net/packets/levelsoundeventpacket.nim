import api, serialize

proc destruct(self: LevelSoundEventPacket) {.impl: "levelsoundeventpacket_destruct".} =
  discard

proc getId(self: LevelSoundEventPacket): int32 {.impl: "levelsoundeventpacket_getId".} =
  25

proc getName(self: LevelSoundEventPacket): string {.impl: "levelsoundeventpacket_getName".} =
  "LevelSoundEventPacket"

proc write(self: LevelSoundEventPacket, stream: BinaryStream) {.impl: "levelsoundeventpacket_write".} =
  stream.writeByte(self.sound)
  stream.writeVec3(self.pos)
  stream.writeVarInt(self.extraData)
  stream.writeVarInt(self.pitch)
  stream.writeBool(self.unk24)
  stream.writeBool(self.unk25)

proc read(self: LevelSoundEventPacket, stream: BinaryStream) {.impl: "levelsoundeventpacket_read".} =
  self.sound = stream.getByte()
  self.pos = stream.getVec3()
  self.extraData = stream.getVarInt()
  self.pitch = stream.getVarInt()
  self.unk24 = stream.getBool()
  self.unk25 = stream.getBool()

proc handle(self: LevelSoundEventPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "levelsoundeventpacket_handle".} =
  callback.handle(source, self)
