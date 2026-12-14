import api, serialize

proc destruct(self: SetEntityDataPacket) {.impl: "setentitydatapacket_destruct".} =
  discard

proc getId(self: SetEntityDataPacket): int32 {.impl: "setentitydatapacket_getId".} =
  39

proc getName(self: SetEntityDataPacket): string {.impl: "setentitydatapacket_getName".} =
  "SetEntityDataPacket"

proc write(self: SetEntityDataPacket, stream: BinaryStream) {.impl: "setentitydatapacket_write".} =
  stream.writeRuntimeId(self.runtimeId)
  stream.writeDataItems(self.items)

proc read(self: SetEntityDataPacket, stream: BinaryStream) {.impl: "setentitydatapacket_read".} =
  self.runtimeId = stream.getRuntimeId()
  self.items = stream.getDataItems()

proc handle(self: SetEntityDataPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "setentitydatapacket_handle".} =
  callback.handle(source, self)
