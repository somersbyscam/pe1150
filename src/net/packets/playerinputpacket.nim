import api, serialize

proc destruct(self: PlayerInputPacket) {.impl: "playerinputpacket_destruct".} =
  discard

proc getId(self: PlayerInputPacket): int32 {.impl: "playerinputpacket_getId".} =
  57

proc getName(self: PlayerInputPacket): string {.impl: "playerinputpacket_getName".} =
  "PlayerInputPacket"

proc write(self: PlayerInputPacket, stream: BinaryStream) {.impl: "playerinputpacket_write".} =
  stream.writeVec2(self.move)
  stream.writeBool(self.jumping)
  stream.writeBool(self.sneaking)

proc read(self: PlayerInputPacket, stream: BinaryStream) {.impl: "playerinputpacket_read".} =
  self.move = stream.getVec2()
  self.jumping = stream.getBool()
  self.sneaking = stream.getBool()

proc handle(self: PlayerInputPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "playerinputpacket_handle".} =
  callback.handle(source, self)
