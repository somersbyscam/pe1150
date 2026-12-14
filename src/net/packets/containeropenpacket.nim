import api, serialize

proc destruct(self: ContainerOpenPacket) {.impl: "containeropenpacket_destruct".} =
  discard

proc getId(self: ContainerOpenPacket): int32 {.impl: "containeropenpacket_getId".} =
  48

proc getName(self: ContainerOpenPacket): string {.impl: "containeropenpacket_getName".} =
  "ContainerOpenPacket"

proc write(self: ContainerOpenPacket, stream: BinaryStream) {.impl: "containeropenpacket_write".} =
  stream.writeByte(self.containerId)
  stream.writeByte(self.containerType)
  stream.writeNetBlockPos(self.pos)
  stream.writeUniqueId(self.entityId)

proc read(self: ContainerOpenPacket, stream: BinaryStream) {.impl: "containeropenpacket_read".} =
  self.containerId = stream.getByte()
  self.containerType = stream.getByte()
  self.pos = stream.getNetBlockPos()
  self.entityId = stream.getUniqueId()

proc handle(self: ContainerOpenPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "containeropenpacket_handle".} =
  callback.handle(source, self)
