import api, serialize

proc destruct(self: MobEffectPacket) {.impl: "mobeffectpacket_destruct".} =
  discard

proc getId(self: MobEffectPacket): int32 {.impl: "mobeffectpacket_getId".} =
  29

proc getName(self: MobEffectPacket): string {.impl: "mobeffectpacket_getName".} =
  "MobEffectPacket"

proc write(self: MobEffectPacket, stream: BinaryStream) {.impl: "mobeffectpacket_write".} =
  stream.writeRuntimeId(self.runtimeId)
  stream.writeByte(self.eventId)
  stream.writeVarInt(self.effectId)
  stream.writeVarInt(self.amplifier)
  stream.writeBool(self.showParticles)
  stream.writeVarInt(self.duration)

proc read(self: MobEffectPacket, stream: BinaryStream) {.impl: "mobeffectpacket_read".} =
  self.runtimeId = stream.getRuntimeId()
  self.eventId = stream.getByte()
  self.effectId = stream.getVarInt()
  self.amplifier = stream.getVarInt()
  self.showParticles = stream.getBool()
  self.duration = stream.getVarInt()

proc handle(self: MobEffectPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "mobeffectpacket_handle".} =
  callback.handle(source, self)
