import api, serialize

proc destruct(self: MovePlayerPacket) {.impl: "moveplayerpacket_destruct".} =
  discard

proc getId(self: MovePlayerPacket): int32 {.impl: "moveplayerpacket_getId".} =
  19

proc getName(self: MovePlayerPacket): string {.impl: "moveplayerpacket_getName".} =
  "MovePlayerPacket"

proc write(self: MovePlayerPacket, stream: BinaryStream) {.impl: "moveplayerpacket_write".} =
  stream.writeRuntimeId(self.runtimeId)
  stream.writeVec3(self.pos)
  stream.writeVec2(self.rot)
  stream.writeFloat(self.yHeadRot)
  stream.writeByte(self.mode)
  stream.writeBool(self.onGround)
  stream.writeRuntimeId(self.ridingId)
  if self.mode == 2:
    stream.writeSignedInt(self.unk38)
    stream.writeSignedInt(self.unk3c)

proc read(self: MovePlayerPacket, stream: BinaryStream) {.impl: "moveplayerpacket_read".} =
  self.runtimeId = stream.getRuntimeId()
  self.pos = stream.getVec3()
  self.rot = stream.getVec2()
  self.yHeadRot = stream.getFloat()
  self.mode = stream.getByte()
  self.onGround = stream.getBool()
  self.ridingId = stream.getRuntimeId()
  if self.mode == 2:
    self.unk38 = stream.getSignedInt()
    self.unk3c = stream.getSignedInt()
  else:
    self.unk38 = 0
    self.unk3c = 0

proc handle(self: MovePlayerPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "moveplayerpacket_handle".} =
  callback.handle(source, self)
