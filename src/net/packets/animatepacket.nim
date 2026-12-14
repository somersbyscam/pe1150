import api, serialize

proc destruct(self: AnimatePacket) {.impl: "animatepacket_destruct".} =
  discard

proc getId(self: AnimatePacket): int32 {.impl: "animatepacket_getId".} =
  44

proc getName(self: AnimatePacket): string {.impl: "animatepacket_getName".} =
  "AnimatePacket"

proc write(self: AnimatePacket, stream: BinaryStream) {.impl: "animatepacket_write".} =
  stream.writeVarInt(self.action)
  stream.writeRuntimeId(self.runtimeId)
  if (self.action and 0x80) != 0:
    stream.writeFloat(self.data)

proc read(self: AnimatePacket, stream: BinaryStream) {.impl: "animatepacket_read".} =
  self.action = stream.getVarInt()
  self.runtimeId = stream.getRuntimeId()
  if (self.action and 0x80) != 0:
    self.data = stream.getFloat()

proc handle(self: AnimatePacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "animatepacket_handle".} =
  callback.handle(source, self)
