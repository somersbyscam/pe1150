import api, serialize

proc write(self: CraftingDataPacket, stream: BinaryStream) {.impl: "craftingdatapacket_write".} =
  stream.writeUnsignedVarInt(uint32(self.entries.len))
  for e in self.entries:
    e.write(stream)
  stream.writeBool(self.clearRecipes)

proc read(self: CraftingDataPacket, stream: BinaryStream) {.impl: "craftingdatapacket_read".} =
  self.entries.setLen(0)
  var n = stream.getUnsignedVarInt()
  if listFits(n, 0x3c):
    while n != 0:
      var e = CraftingDataEntry(result: initItemInstance(), entryType: 1)
      e.read(stream)
      self.entries.add e
      dec n
  else:
    stream.skipToEnd()
  self.clearRecipes = stream.getBool()

proc destruct(self: CraftingDataPacket) {.impl: "craftingdatapacket_destruct".} =
  discard

proc getId(self: CraftingDataPacket): int32 {.impl: "craftingdatapacket_getId".} =
  53

proc getName(self: CraftingDataPacket): string {.impl: "craftingdatapacket_getName".} =
  "CraftingDataPacket"

proc handle(self: CraftingDataPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "craftingdatapacket_handle".} =
  callback.handle(source, self)
