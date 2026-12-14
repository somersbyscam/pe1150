import api, serialize

proc destruct(self: InteractPacket) {.impl: "interactpacket_destruct".} =
  discard

proc getId(self: InteractPacket): int32 {.impl: "interactpacket_getId".} =
  33

proc getName(self: InteractPacket): string {.impl: "interactpacket_getName".} =
  "InteractPacket"

proc write(self: InteractPacket, stream: BinaryStream) {.impl: "interactpacket_write".} =
  stream.writeByte(self.action)
  stream.writeRuntimeId(self.targetId)

proc read(self: InteractPacket, stream: BinaryStream) {.impl: "interactpacket_read".} =
  self.action = stream.getByte()
  self.targetId = stream.getRuntimeId()

proc handle(self: InteractPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "interactpacket_handle".} =
  callback.handle(source, self)
