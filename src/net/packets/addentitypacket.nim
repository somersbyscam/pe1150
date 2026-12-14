import api, serialize

proc destruct(self: AddEntityPacket) {.impl: "addentitypacket_destruct".} =
  discard

proc getId(self: AddEntityPacket): int32 {.impl: "addentitypacket_getId".} =
  13

proc getName(self: AddEntityPacket): string {.impl: "addentitypacket_getName".} =
  "AddEntityPacket"

proc write(self: AddEntityPacket, stream: BinaryStream) {.impl: "addentitypacket_write".} =
  stream.writeUniqueId(self.uniqueId)
  stream.writeRuntimeId(self.runtimeId)
  stream.writeUnsignedVarInt(self.entityType)
  stream.writeVec3(self.pos)
  stream.writeVec3(self.velocity)
  stream.writeVec2(self.rot)
  stream.writeUnsignedVarInt(uint32(self.attributes.len))
  for handle in self.attributes:
    let instance = handle.getInstance()
    stream.writeString(instance.getAttribute()[].getName())
    stream.writeFloat(instance.getMinValue())
    stream.writeFloat(instance.getCurrentValue())
    stream.writeFloat(instance.getMaxValue())
  stream.writeDataItems(self.entityData[].packAll())
  stream.writeUnsignedVarInt(uint32(self.links.len))
  for link in self.links:
    stream.writeEntityLink(link)

proc read(self: AddEntityPacket, stream: BinaryStream) {.impl: "addentitypacket_read".} =
  self.uniqueId = stream.getUniqueId()
  self.runtimeId = stream.getRuntimeId()
  self.entityType = stream.getUnsignedVarInt()
  self.pos = stream.getVec3()
  self.velocity = stream.getVec3()
  self.rot = stream.getVec2()
  self.syncedAttributes.setLen(0)
  var n = stream.getUnsignedVarInt()
  if not listFits(n, 16):
    stream.skipToEnd()
  else:
    while n != 0:
      var attribute: SyncedAttribute
      attribute.name = stream.getString()
      attribute.unk4 = stream.getFloat()
      attribute.unk8 = stream.getFloat()
      attribute.unkc = stream.getFloat()
      self.syncedAttributes.add attribute
      dec n
  self.unpackedData = stream.getDataItems()
  self.links.setLen(0)
  n = stream.getUnsignedVarInt()
  if not listFits(n, 24):
    stream.skipToEnd()
  else:
    while n != 0:
      self.links.add stream.getEntityLink()
      dec n

proc handle(self: AddEntityPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "addentitypacket_handle".} =
  callback.handle(source, self)

proc construct(self: AddEntityPacket, entity: Entity) {.impl: "addentitypacket_construct".} =
  self.unk4 = 2
  self.unk8 = 1
  self.links = @[]
  for i in 0 ..< entity.riderIDs.len:
    var link: EntityLink
    link.kind = uint8(ord(i != 0)) + 1
    link.a = entity.getUniqueID()
    link.b = entity.riderIDs[i]
    link.immediate = false
    self.links.add link
  self.unpackedData = @[]
  self.rot = entity.getRotation()
  self.uniqueId = entity.getUniqueID()
  self.runtimeId = entity.runtimeID
  self.entityData = addr entity.entityData
  self.entityType = cast[uint32](entity.getEntityTypeId())
  let p = entity.getPos()
  let h = entity.heightOffset
  self.pos.x = p.x - Vec3.UNIT_Y.x * h
  self.pos.y = p.y - Vec3.UNIT_Y.y * h
  self.pos.z = p.z - h * Vec3.UNIT_Y.z
  self.velocity = entity.getVelocity()
  self.attributes = @[]
  self.syncedAttributes = @[]
  if (entity.categories and 2) != 0:
    self.attributes = Mob(entity).getAttributes()[].getSyncableAttributes()
