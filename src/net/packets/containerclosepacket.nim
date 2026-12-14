import api

proc destruct(self: ContainerClosePacket) {.impl: "containerclosepacket_destruct".} =
  discard

proc getId(self: ContainerClosePacket): int32 {.impl: "containerclosepacket_getId".} =
  49

proc getName(self: ContainerClosePacket): string {.impl: "containerclosepacket_getName".} =
  "ContainerClosePacket"

proc write(self: ContainerClosePacket, stream: BinaryStream) {.impl: "containerclosepacket_write".} =
  stream.writeByte(self.containerId)

proc read(self: ContainerClosePacket, stream: BinaryStream) {.impl: "containerclosepacket_read".} =
  self.containerId = stream.getByte()

proc handle(self: ContainerClosePacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "containerclosepacket_handle".} =
  callback.handle(source, self)
