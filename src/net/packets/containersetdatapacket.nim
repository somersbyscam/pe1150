import api

proc destruct(self: ContainerSetDataPacket) {.impl: "containersetdatapacket_destruct".} =
  discard

proc getId(self: ContainerSetDataPacket): int32 {.impl: "containersetdatapacket_getId".} =
  51

proc getName(self: ContainerSetDataPacket): string {.impl: "containersetdatapacket_getName".} =
  "ContainerSetDataPacket"

proc write(self: ContainerSetDataPacket, stream: BinaryStream) {.impl: "containersetdatapacket_write".} =
  stream.writeByte(self.containerId)
  stream.writeVarInt(self.id)
  stream.writeVarInt(self.value)

proc read(self: ContainerSetDataPacket, stream: BinaryStream) {.impl: "containersetdatapacket_read".} =
  self.containerId = stream.getByte()
  self.id = stream.getVarInt()
  self.value = stream.getVarInt()

proc handle(self: ContainerSetDataPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "containersetdatapacket_handle".} =
  callback.handle(source, self)
