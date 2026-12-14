import api, serialize

proc destruct(self: ContainerSetContentPacket) {.impl: "containersetcontentpacket_destruct".} =
  discard

proc getId(self: ContainerSetContentPacket): int32 {.impl: "containersetcontentpacket_getId".} =
  52

proc getName(self: ContainerSetContentPacket): string {.impl: "containersetcontentpacket_getName".} =
  "ContainerSetContentPacket"

proc write(self: ContainerSetContentPacket, stream: BinaryStream) {.impl: "containersetcontentpacket_write".} =
  stream.writeUnsignedVarInt(cast[uint32](int32(self.containerId)))
  stream.writeUniqueId(self.targetId)
  stream.writeUnsignedVarInt(uint32(self.items.len))
  for it in self.items:
    stream.writeItem(it)
  stream.writeUnsignedVarInt(uint32(self.hotbar.len))
  for h in self.hotbar:
    stream.writeVarInt(h)

proc read(self: ContainerSetContentPacket, stream: BinaryStream) {.impl: "containersetcontentpacket_read".} =
  self.containerId = cast[int8](uint8(stream.getUnsignedVarInt() and 0xff))
  self.targetId = stream.getUniqueId()
  self.items.setLen(0)
  var n = stream.getUnsignedVarInt()
  if listFits(n, 0x2c):
    while n != 0:
      self.items.add stream.getItem()
      dec n
  else:
    stream.skipToEnd()
  self.hotbar.setLen(0)
  n = stream.getUnsignedVarInt()
  if listFits(n, 4):
    while n != 0:
      self.hotbar.add stream.getVarInt()
      dec n
  else:
    stream.skipToEnd()

proc handle(self: ContainerSetContentPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "containersetcontentpacket_handle".} =
  callback.handle(source, self)
