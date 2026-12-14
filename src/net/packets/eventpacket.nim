import api, serialize

proc joinI64(lo: int32, hi: int32): int64 =
  cast[int64](uint64(cast[uint32](lo)) or (uint64(cast[uint32](hi)) shl 32))

proc lowI32(v: int64): int32 =
  cast[int32](uint32(cast[uint64](v) and 0xffffffff'u64))

proc highI32(v: int64): int32 =
  cast[int32](uint32(cast[uint64](v) shr 32))

proc setLow16(old: int32, v: int16): int32 =
  cast[int32]((cast[uint32](old) and 0xffff0000'u32) or uint32(cast[uint16](v)))

proc construct(self: EventPacket, player: Player, data: EventPacketData) {.impl: "eventpacket_construct".} =
  self.unk4 = 2
  self.unk8 = 1
  self.playerId = player.getUniqueID()
  self.data = data

proc construct(self: EventPacket, player: Player, data: EventPacketData, details: EventPacketEventDetails) {.impl: "eventpacket_constructV2".} =
  self.unk4 = 2
  self.unk8 = 1
  self.playerId = player.getUniqueID()
  self.data = data
  self.details = details

proc construct(self: var EventPacketEventDetails, other: EventPacketEventDetails) {.impl: "eventpacket_constructV3".} =
  self.unk0 = other.unk0
  self.unk4 = other.unk4
  self.unk8 = other.unk8

proc construct(self: EventPacket) {.impl: "eventpacket_constructV4".} =
  self.unk4 = 2
  self.unk8 = 1
  self.playerId.id = -1
  self.data.usePlayerId = 1

proc construct(self: EventPacket, player: Player, achievementId: MinecraftEventingAchievementIds, usePlayerId: bool) {.impl: "eventpacket_constructV5".} =
  self.unk4 = 2
  self.unk8 = 1
  self.playerId.id = -1
  if not player.isNil:
    self.playerId = player.getUniqueID()
  self.data.eventType = 0
  self.data.usePlayerId = uint8(usePlayerId)
  self.data.unk8 = int32(achievementId)

proc construct(self: EventPacket, player: Player, dimension: DimensionId) {.impl: "eventpacket_constructV6".} =
  self.unk4 = 2
  self.unk8 = 1
  self.playerId = player.getUniqueID()
  self.data.eventType = 2
  self.data.usePlayerId = 1
  self.data.unk8 = int32(dimension)

proc construct(self: EventPacket, player: Player, fromDimension: DimensionId, toDimension: DimensionId) {.impl: "eventpacket_constructV7".} =
  self.unk4 = 2
  self.unk8 = 1
  self.playerId = player.getUniqueID()
  self.data.eventType = 3
  self.data.usePlayerId = 1
  self.data.unk8 = int32(fromDimension)
  self.data.unkc = int32(toDimension)

proc construct(self: EventPacket, player: Player, entity: Entity, interactionType: MinecraftEventingInteractionType) {.impl: "eventpacket_constructV8".} =
  self.unk4 = 2
  self.unk8 = 1
  self.playerId = player.getUniqueID()
  self.data.eventType = 1
  self.data.usePlayerId = 1
  self.data.unk8 = int32(EntityClassTree.getEntityTypeIdLegacy(EntityType(entity.getEntityTypeId())))
  self.data.unkc = int32(interactionType)

proc construct(self: EventPacket, player: Player, killer: Entity, victim: Mob, cause: EntityDamageCause) {.impl: "eventpacket_constructV9".} =
  self.unk4 = 2
  self.unk8 = 1
  self.playerId = player.getUniqueID()
  self.data.eventType = 4
  self.data.usePlayerId = 1
  let killerId = killer.getUniqueID()
  self.data.unk8 = lowI32(killerId.id)
  self.data.unkc = highI32(killerId.id)
  let victimId = victim.getUniqueID()
  self.data.unk10 = lowI32(victimId.id)
  self.data.unk14 = highI32(victimId.id)
  self.data.unk18 = int32(cause)

proc construct(self: EventPacket, player: Player, a1: int16, a2: uint32, a3: int16) {.impl: "eventpacket_constructV10".} =
  self.unk4 = 2
  self.unk8 = 1
  self.playerId = player.getUniqueID()
  self.data.usePlayerId = 1
  self.data.eventType = 5
  self.data.unk8 = setLow16(self.data.unk8, a1)
  self.data.unkc = int32(a2)
  self.data.unk10 = setLow16(self.data.unk10, a3)

proc construct(self: EventPacket, player: Player, a1: int32, cause: EntityDamageCause) {.impl: "eventpacket_constructV11".} =
  self.unk4 = 2
  self.unk8 = 1
  self.playerId = player.getUniqueID()
  self.data.usePlayerId = 1
  self.data.eventType = 6
  self.data.unk8 = a1
  self.data.unkc = int32(cause)

proc construct(self: EventPacket, player: Player, a1: int32, entity: Entity) {.impl: "eventpacket_constructV12".} =
  self.unk4 = 2
  self.unk8 = 1
  self.playerId = player.getUniqueID()
  self.data.usePlayerId = 1
  self.data.eventType = 7
  self.data.unk8 = a1
  let entityId = entity.getUniqueID()
  self.data.unkc = lowI32(entityId.id)
  self.data.unk10 = highI32(entityId.id)
  self.data.unk14 = int32(EntityClassTree.getEntityTypeIdLegacy(EntityType(entity.getEntityTypeId())))

proc construct(self: EventPacket, player: Player, agentResult: EventPacketAgentResult, a2: string, a3: string, a4: string) {.impl: "eventpacket_constructV13".} =
  self.unk4 = 2
  self.unk8 = 1
  self.playerId = player.getUniqueID()
  self.data.usePlayerId = 1
  self.details.unk0 = a2
  self.details.unk4 = a3
  self.details.unk8 = a4
  self.data.eventType = 8
  self.data.unk8 = int32(agentResult)
  self.data.unkc = -1

proc construct(self: EventPacket, player: Player, agentResult: EventPacketAgentResult, a2: string, a3: string, a4: int32) {.impl: "eventpacket_constructV14".} =
  self.unk4 = 2
  self.unk8 = 1
  self.playerId = player.getUniqueID()
  self.data.usePlayerId = 1
  self.details.unk0 = a2
  self.details.unk4 = a3
  self.data.eventType = 8
  self.data.unk8 = int32(agentResult)
  self.data.unkc = a4

proc getId(self: EventPacket): int32 {.impl: "eventpacket_getId".} =
  65

proc write(self: EventPacket, stream: BinaryStream) {.impl: "eventpacket_write".} =
  stream.writeUniqueId(self.playerId)
  stream.writeVarInt(self.data.eventType)
  stream.writeByte(self.data.usePlayerId)
  var last = 0'i32
  case self.data.eventType
  of 1:
    stream.writeVarInt(self.data.unkc)
    last = self.data.unk8
  of 0, 2:
    last = self.data.unk8
  of 3, 6:
    stream.writeVarInt(self.data.unk8)
    last = self.data.unkc
  of 4:
    stream.writeVarInt64(joinI64(self.data.unk8, self.data.unkc))
    stream.writeVarInt64(joinI64(self.data.unk10, self.data.unk14))
    last = self.data.unk18
  of 5:
    stream.writeUnsignedVarInt(cast[uint32](self.data.unkc))
    stream.writeVarInt(int32(cast[int16](self.data.unk8 and 0xffff)))
    last = int32(cast[int16](self.data.unk10 and 0xffff))
  of 7:
    stream.writeVarInt64(joinI64(self.data.unkc, self.data.unk10))
    stream.writeVarInt(self.data.unk8)
    last = self.data.unk14
  of 8:
    stream.writeString(self.details.unk0)
    stream.writeVarInt(self.data.unk8)
    stream.writeString(self.details.unk4)
    stream.writeString(self.details.unk8)
    last = self.data.unkc
  else:
    return
  stream.writeVarInt(last)

proc read(self: EventPacket, stream: BinaryStream) {.impl: "eventpacket_read".} =
  self.playerId = stream.getUniqueId()
  self.data.eventType = stream.getVarInt()
  self.data.usePlayerId = stream.getByte()
  case self.data.eventType
  of 1:
    self.data.unkc = stream.getVarInt()
    self.data.unk8 = stream.getVarInt()
  of 0, 2:
    self.data.unk8 = stream.getVarInt()
  of 3, 6:
    self.data.unk8 = stream.getVarInt()
    self.data.unkc = stream.getVarInt()
  of 4:
    let a = stream.getVarInt64()
    self.data.unk8 = lowI32(a)
    self.data.unkc = highI32(a)
    let b = stream.getVarInt64()
    self.data.unk10 = lowI32(b)
    self.data.unk14 = highI32(b)
    self.data.unk18 = stream.getVarInt()
  of 5:
    self.data.unkc = cast[int32](stream.getUnsignedVarInt())
    self.data.unk8 = setLow16(self.data.unk8, cast[int16](stream.getVarInt() and 0xffff))
    self.data.unk10 = setLow16(self.data.unk10, cast[int16](stream.getVarInt() and 0xffff))
  of 7:
    let a = stream.getVarInt64()
    self.data.unkc = lowI32(a)
    self.data.unk10 = highI32(a)
    self.data.unk8 = stream.getVarInt()
    self.data.unk14 = stream.getVarInt()
  of 8:
    self.details.unk0 = stream.getString()
    self.data.unk8 = stream.getVarInt()
    self.details.unk4 = stream.getString()
    self.details.unk8 = stream.getString()
    self.data.unkc = stream.getVarInt()
  else: discard

proc handle(self: EventPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "eventpacket_handle".} =
  callback.handle(source, self)

proc getEventDetails(self: EventPacket): EventPacketEventDetails {.impl: "eventpacket_getEventDetails".} =
  self.details

proc getEventData(self: EventPacket): EventPacketData {.impl: "eventpacket_getEventData".} =
  self.data

proc getPlayerUniqueId(self: EventPacket): EntityUniqueID {.impl: "eventpacket_getPlayerUniqueId".} =
  self.playerId

proc usePlayerID(self: EventPacket): bool {.impl: "eventpacket_usePlayerID".} =
  self.data.usePlayerId != 0

proc construct(self: var EventPacketEventDetails) {.impl: "eventpacket_constructV15".} =
  self.unk0 = ""
  self.unk4 = ""
  self.unk8 = ""

proc construct(self: var EventPacketEventDetails, a0: string, a1: string) {.impl: "eventpacket_constructV16".} =
  self.unk0 = a0
  self.unk4 = a1
  self.unk8 = ""

proc destruct(self: EventPacket) {.impl: "eventpacket_destruct".} =
  discard

proc getName(self: EventPacket): string {.impl: "eventpacket_getName".} =
  "TelemetryEventPacket"
