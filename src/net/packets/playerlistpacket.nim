import api, serialize

proc destruct(self: PlayerListPacket) {.impl: "playerlistpacket_destruct".} =
  discard

proc getId(self: PlayerListPacket): int32 {.impl: "playerlistpacket_getId".} =
  63

proc getName(self: PlayerListPacket): string {.impl: "playerlistpacket_getName".} =
  "PlayerListPacket"

proc write(self: PlayerListPacket, stream: BinaryStream) {.impl: "playerlistpacket_write".} =
  stream.writeByte(self.action)
  stream.writeUnsignedVarInt(uint32(self.entries.len))
  if self.action == 1:
    for e in self.entries:
      stream.writeUuid(e.uuid)
  elif self.action == 0:
    for e in self.entries:
      e.write(stream)

proc read(self: PlayerListPacket, stream: BinaryStream) {.impl: "playerlistpacket_read".} =
  self.action = stream.getByte()
  var n = stream.getUnsignedVarInt()
  if self.action == 0:
    while n != 0:
      var e = PlayerListEntry(id: EntityUniqueID(id: -1))
      e.read(stream)
      self.entries.add e
      dec n
  elif self.action == 1:
    while n != 0:
      var e = PlayerListEntry(id: EntityUniqueID(id: -1))
      e.uuid = stream.getUuid()
      self.entries.add e
      dec n

proc handle(self: PlayerListPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "playerlistpacket_handle".} =
  callback.handle(source, self)

proc construct(self: PlayerListPacket, uuid: MceUUID) {.impl: "playerlistpacket_construct".} =
  self.unk4 = 2
  self.unk8 = 1
  self.action = 1
  self.entries = @[PlayerListEntry(id: EntityUniqueID(id: -1), uuid: uuid)]
