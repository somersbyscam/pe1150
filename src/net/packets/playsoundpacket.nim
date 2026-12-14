import api, serialize

proc destruct(self: PlaySoundPacket) {.impl: "playsoundpacket_destruct".} =
  discard

proc getId(self: PlaySoundPacket): int32 {.impl: "playsoundpacket_getId".} =
  87

proc getName(self: PlaySoundPacket): string {.impl: "playsoundpacket_getName".} =
  "PlaySoundPacket"

proc write(self: PlaySoundPacket, stream: BinaryStream) {.impl: "playsoundpacket_write".} =
  stream.writeString(self.name)
  stream.writeNetBlockPos(self.pos)
  stream.writeFloat(self.volume)
  stream.writeFloat(self.pitch)

proc read(self: PlaySoundPacket, stream: BinaryStream) {.impl: "playsoundpacket_read".} =
  self.name = stream.getString()
  self.pos = stream.getNetBlockPos()
  self.volume = stream.getFloat()
  self.pitch = stream.getFloat()

proc handle(self: PlaySoundPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "playsoundpacket_handle".} =
  callback.handle(source, self)
