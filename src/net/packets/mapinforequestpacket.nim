import api, serialize

proc destruct(self: MapInfoRequestPacket) {.impl: "mapinforequestpacket_destruct".} =
  discard

proc getId(self: MapInfoRequestPacket): int32 {.impl: "mapinforequestpacket_getId".} =
  68

proc getName(self: MapInfoRequestPacket): string {.impl: "mapinforequestpacket_getName".} =
  "MapInfoRequestPacket"

proc write(self: MapInfoRequestPacket, stream: BinaryStream) {.impl: "mapinforequestpacket_write".} =
  stream.writeUniqueId(self.mapId)

proc read(self: MapInfoRequestPacket, stream: BinaryStream) {.impl: "mapinforequestpacket_read".} =
  self.mapId = stream.getUniqueId()

proc handle(self: MapInfoRequestPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "mapinforequestpacket_handle".} =
  callback.handle(source, self)
