import api, serialize

proc destruct(self: MoveEntityPacket) {.impl: "moveentitypacket_destruct".} =
  discard

proc getId(self: MoveEntityPacket): int32 {.impl: "moveentitypacket_getId".} =
  18

proc getName(self: MoveEntityPacket): string {.impl: "moveentitypacket_getName".} =
  "MoveEntityPacket"

proc write(self: MoveEntityPacket, stream: BinaryStream) {.impl: "moveentitypacket_write".} =
  stream.writeMoveData(self.data)

proc read(self: MoveEntityPacket, stream: BinaryStream) {.impl: "moveentitypacket_read".} =
  self.data = stream.getMoveData()

proc handle(self: MoveEntityPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "moveentitypacket_handle".} =
  callback.handle(source, self)
