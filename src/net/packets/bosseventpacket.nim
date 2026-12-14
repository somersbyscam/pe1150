import api, serialize

proc destruct(self: BossEventPacket) {.impl: "bosseventpacket_destruct".} =
  discard

proc getId(self: BossEventPacket): int32 {.impl: "bosseventpacket_getId".} =
  76

proc getName(self: BossEventPacket): string {.impl: "bosseventpacket_getName".} =
  "BossEventPacket"

proc write(self: BossEventPacket, stream: BinaryStream) {.impl: "bosseventpacket_write".} =
  stream.writeUniqueId(self.bossId)
  stream.writeUnsignedVarInt(self.eventType)
  let t = self.eventType
  if t == 0:
    stream.writeString(self.name)
    stream.writeFloat(self.healthPercent)
  if t == 0 or t == 6:
    stream.writeUnsignedShort(uint16(self.darkenSky))
  if t == 0 or t == 6 or t == 7:
    stream.writeUnsignedVarInt(self.color)
    stream.writeUnsignedVarInt(self.overlay)
  elif t == 1 or t == 3:
    stream.writeUniqueId(self.playerId)
  elif t == 4:
    stream.writeFloat(self.healthPercent)
  elif t == 5:
    stream.writeString(self.name)

proc read(self: BossEventPacket, stream: BinaryStream) {.impl: "bosseventpacket_read".} =
  self.bossId = stream.getUniqueId()
  let t = stream.getUnsignedVarInt()
  self.eventType = t
  if t == 0:
    self.name = stream.getString()
    self.healthPercent = stream.getFloat()
  if t == 0 or t == 6:
    self.darkenSky = uint8(stream.getUnsignedShort() and 0xff)
  if t == 0 or t == 6 or t == 7:
    self.color = stream.getUnsignedVarInt()
    self.overlay = stream.getUnsignedVarInt()
  elif t == 1 or t == 3:
    self.playerId = stream.getUniqueId()
  elif t == 4:
    self.healthPercent = stream.getFloat()
  elif t == 5:
    self.name = stream.getString()

proc handle(self: BossEventPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "bosseventpacket_handle".} =
  callback.handle(source, self)
