import api, serialize

proc destruct(self: StopSoundPacket) {.impl: "stopsoundpacket_destruct".} =
  discard

proc getId(self: StopSoundPacket): int32 {.impl: "stopsoundpacket_getId".} =
  88

proc getName(self: StopSoundPacket): string {.impl: "stopsoundpacket_getName".} =
  "StopSoundPacket"

proc write(self: StopSoundPacket, stream: BinaryStream) {.impl: "stopsoundpacket_write".} =
  stream.writeString(self.name)
  stream.writeBool(self.stopAll)

proc read(self: StopSoundPacket, stream: BinaryStream) {.impl: "stopsoundpacket_read".} =
  self.name = stream.getString()
  self.stopAll = stream.getBool()

proc handle(self: StopSoundPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "stopsoundpacket_handle".} =
  callback.handle(source, self)
