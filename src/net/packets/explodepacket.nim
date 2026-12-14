import api, serialize

proc destruct(self: ExplodePacket) {.impl: "explodepacket_destruct".} =
  discard

proc getId(self: ExplodePacket): int32 {.impl: "explodepacket_getId".} =
  24

proc getName(self: ExplodePacket): string {.impl: "explodepacket_getName".} =
  "ExplodePacket"

proc write(self: ExplodePacket, stream: BinaryStream) {.impl: "explodepacket_write".} =
  stream.writeVec3(self.pos)
  stream.writeFixedFloat(self.radius, 32.0)
  let origin = initBlockPos(self.pos)
  stream.writeUnsignedVarInt(uint32(self.blocks.len))
  for b in self.blocks:
    stream.writeBlockPos(BlockPos(x: b.x -% origin.x, y: b.y -% origin.y, z: b.z -% origin.z))

proc read(self: ExplodePacket, stream: BinaryStream) {.impl: "explodepacket_read".} =
  self.pos = stream.getVec3()
  self.radius = stream.getFixedFloat(32.0)
  let origin = initBlockPos(self.pos)
  self.blocks.setLen(0)
  var n = stream.getUnsignedVarInt()
  if listFits(n, 12):
    while n != 0:
      let d = stream.getBlockPos()
      self.blocks.add BlockPos(x: origin.x +% d.x, y: origin.y +% d.y, z: origin.z +% d.z)
      dec n
  else:
    stream.skipToEnd()

proc handle(self: ExplodePacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "explodepacket_handle".} =
  callback.handle(source, self)
