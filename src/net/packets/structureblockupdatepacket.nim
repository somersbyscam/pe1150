import api, serialize

proc destruct(self: StructureBlockUpdatePacket) {.impl: "structureblockupdatepacket_destruct".} =
  discard

proc getId(self: StructureBlockUpdatePacket): int32 {.impl: "structureblockupdatepacket_getId".} =
  91

proc getName(self: StructureBlockUpdatePacket): string {.impl: "structureblockupdatepacket_getName".} =
  "StructureBlockUpdatePacket"

proc write(self: StructureBlockUpdatePacket, stream: BinaryStream) {.impl: "structureblockupdatepacket_write".} =
  stream.writeNetBlockPos(self.pos)
  stream.writeUnsignedVarInt(self.structureType)
  stream.writeStructureEditorData(self.data)
  stream.writeBool(self.unk74)
  stream.writeBool(self.unk75)

proc read(self: StructureBlockUpdatePacket, stream: BinaryStream) {.impl: "structureblockupdatepacket_read".} =
  self.pos = stream.getNetBlockPos()
  self.structureType = stream.getUnsignedVarInt()
  self.data = stream.getStructureEditorData()
  self.unk74 = stream.getBool()
  self.unk75 = stream.getBool()

proc handle(self: StructureBlockUpdatePacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "structureblockupdatepacket_handle".} =
  callback.handle(source, self)
