import api, serialize

proc destruct(self: CraftingEventPacket) {.impl: "craftingeventpacket_destruct".} =
  discard

proc getId(self: CraftingEventPacket): int32 {.impl: "craftingeventpacket_getId".} =
  54

proc getName(self: CraftingEventPacket): string {.impl: "craftingeventpacket_getName".} =
  "CraftingEventPacket"

proc write(self: CraftingEventPacket, stream: BinaryStream) {.impl: "craftingeventpacket_write".} =
  stream.writeByte(self.containerId)
  stream.writeVarInt(self.containerType)
  stream.writeUuid(self.recipeId)
  stream.writeUnsignedVarInt(uint32(self.input.len))
  for it in self.input:
    stream.writeItem(it)
  stream.writeUnsignedVarInt(uint32(self.output.len))
  for it in self.output:
    stream.writeItem(it)

proc read(self: CraftingEventPacket, stream: BinaryStream) {.impl: "craftingeventpacket_read".} =
  self.containerId = stream.getByte()
  self.containerType = stream.getVarInt()
  self.recipeId = stream.getUuid()
  self.input.setLen(0)
  var n = stream.getUnsignedVarInt()
  if listFits(n, 0x2c):
    while n != 0:
      self.input.add stream.getItem()
      dec n
  else:
    stream.skipToEnd()
  self.output.setLen(0)
  n = stream.getUnsignedVarInt()
  if listFits(n, 0x2c):
    while n != 0:
      self.output.add stream.getItem()
      dec n
  else:
    stream.skipToEnd()

proc handle(self: CraftingEventPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "craftingeventpacket_handle".} =
  callback.handle(source, self)
