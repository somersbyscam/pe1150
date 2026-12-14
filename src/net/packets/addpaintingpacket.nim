import api, serialize

proc destruct(self: AddPaintingPacket) {.impl: "addpaintingpacket_destruct".} =
  discard

proc getId(self: AddPaintingPacket): int32 {.impl: "addpaintingpacket_getId".} =
  23

proc getName(self: AddPaintingPacket): string {.impl: "addpaintingpacket_getName".} =
  "AddPaintingPacket"

proc write(self: AddPaintingPacket, stream: BinaryStream) {.impl: "addpaintingpacket_write".} =
  stream.writeUniqueId(self.uniqueId)
  stream.writeRuntimeId(self.runtimeId)
  stream.writeNetBlockPos(self.pos)
  stream.writeVarInt(self.direction)
  stream.writeString(self.motive)

proc read(self: AddPaintingPacket, stream: BinaryStream) {.impl: "addpaintingpacket_read".} =
  self.uniqueId = stream.getUniqueId()
  self.runtimeId = stream.getRuntimeId()
  self.pos = stream.getNetBlockPos()
  self.direction = stream.getVarInt()
  self.motive = stream.getString()

proc handle(self: AddPaintingPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "addpaintingpacket_handle".} =
  callback.handle(source, self)

proc construct(self: AddPaintingPacket, painting: Painting) {.impl: "addpaintingpacket_construct".} =
  self.unk4 = 2
  self.unk8 = 1
  self.uniqueId = painting.getUniqueID()
  self.runtimeId = painting.getRuntimeID()
  self.pos = painting.getBlockPos()
  self.direction = painting.dir
  self.motive = painting.motive[].getName()
