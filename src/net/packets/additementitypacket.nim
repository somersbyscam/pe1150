import api, serialize

proc destruct(self: AddItemEntityPacket) {.impl: "additementitypacket_destruct".} =
  discard

proc getId(self: AddItemEntityPacket): int32 {.impl: "additementitypacket_getId".} =
  15

proc getName(self: AddItemEntityPacket): string {.impl: "additementitypacket_getName".} =
  "AddItemEntityPacket"

proc write(self: AddItemEntityPacket, stream: BinaryStream) {.impl: "additementitypacket_write".} =
  stream.writeUniqueId(self.uniqueId)
  stream.writeRuntimeId(self.runtimeId)
  stream.writeItem(self.item)
  stream.writeVec3(self.pos)
  stream.writeVec3(self.velocity)
  stream.writeDataItems(self.entityData[].packAll())

proc read(self: AddItemEntityPacket, stream: BinaryStream) {.impl: "additementitypacket_read".} =
  self.uniqueId = stream.getUniqueId()
  self.runtimeId = stream.getRuntimeId()
  self.item = stream.getItem()
  self.pos = stream.getVec3()
  self.velocity = stream.getVec3()
  self.unpackedData = stream.getDataItems()

proc handle(self: AddItemEntityPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "additementitypacket_handle".} =
  callback.handle(source, self)

proc construct(self: AddItemEntityPacket, entity: ItemEntity) {.impl: "additementitypacket_construct".} =
  self.unk4 = 2
  self.unk8 = 1
  self.unpackedData = @[]
  self.entityData = addr entity.getEntityData()
  self.uniqueId = entity.getUniqueID()
  self.runtimeId = entity.getRuntimeID()
  self.item = initItemInstance(entity.item)
  self.pos = entity.getPos()
  self.velocity = entity.getVelocity()
