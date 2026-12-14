import api, serialize

proc destruct(self: SetEntityMotionPacket) {.impl: "setentitymotionpacket_destruct".} =
  discard

proc getId(self: SetEntityMotionPacket): int32 {.impl: "setentitymotionpacket_getId".} =
  40

proc getName(self: SetEntityMotionPacket): string {.impl: "setentitymotionpacket_getName".} =
  "SetEntityMotionPacket"

proc write(self: SetEntityMotionPacket, stream: BinaryStream) {.impl: "setentitymotionpacket_write".} =
  stream.writeRuntimeId(self.runtimeId)
  stream.writeVec3(self.motion)

proc read(self: SetEntityMotionPacket, stream: BinaryStream) {.impl: "setentitymotionpacket_read".} =
  self.runtimeId = stream.getRuntimeId()
  self.motion = stream.getVec3()

proc handle(self: SetEntityMotionPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "setentitymotionpacket_handle".} =
  callback.handle(source, self)
