import api, serialize

proc destruct(self: CameraPacket) {.impl: "camerapacket_destruct".} =
  discard

proc getId(self: CameraPacket): int32 {.impl: "camerapacket_getId".} =
  74

proc getName(self: CameraPacket): string {.impl: "camerapacket_getName".} =
  "CameraPacket"

proc write(self: CameraPacket, stream: BinaryStream) {.impl: "camerapacket_write".} =
  stream.writeUniqueId(self.cameraId)
  stream.writeUniqueId(self.targetPlayerId)

proc read(self: CameraPacket, stream: BinaryStream) {.impl: "camerapacket_read".} =
  self.cameraId = stream.getUniqueId()
  self.targetPlayerId = stream.getUniqueId()

proc handle(self: CameraPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "camerapacket_handle".} =
  callback.handle(source, self)
