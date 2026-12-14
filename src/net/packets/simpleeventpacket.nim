import api

proc destruct(self: SimpleEventPacket) {.impl: "simpleeventpacket_destruct".} =
  discard

proc getId(self: SimpleEventPacket): int32 {.impl: "simpleeventpacket_getId".} =
  64

proc getName(self: SimpleEventPacket): string {.impl: "simpleeventpacket_getName".} =
  "SimpleEventPacket"

proc write(self: SimpleEventPacket, stream: BinaryStream) {.impl: "simpleeventpacket_write".} =
  stream.writeUnsignedShort(uint16(self.eventType and 0xffff))

proc read(self: SimpleEventPacket, stream: BinaryStream) {.impl: "simpleeventpacket_read".} =
  self.eventType = uint32(stream.getUnsignedShort())

proc handle(self: SimpleEventPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "simpleeventpacket_handle".} =
  callback.handle(source, self)
