import api, serialize

proc destruct(self: AddPlayerPacket) {.impl: "addplayerpacket_destruct".} =
  discard

proc getId(self: AddPlayerPacket): int32 {.impl: "addplayerpacket_getId".} =
  12

proc getName(self: AddPlayerPacket): string {.impl: "addplayerpacket_getName".} =
  "AddPlayerPacket"

proc write(self: AddPlayerPacket, stream: BinaryStream) {.impl: "addplayerpacket_write".} =
  stream.writeUuid(self.uuid)
  stream.writeString(self.name)
  stream.writeUniqueId(self.uniqueId)
  stream.writeRuntimeId(self.runtimeId)
  stream.writeVec3(self.pos)
  stream.writeVec3(self.velocity)
  stream.writeVec2(self.rot)
  stream.writeFloat(self.yHeadRot)
  stream.writeItem(self.carriedItem.getStrippedNetworkItem())
  stream.writeDataItems(self.entityData[].packAll())

proc read(self: AddPlayerPacket, stream: BinaryStream) {.impl: "addplayerpacket_read".} =
  self.uuid = stream.getUuid()
  self.name = stream.getString()
  self.uniqueId = stream.getUniqueId()
  self.runtimeId = stream.getRuntimeId()
  self.pos = stream.getVec3()
  self.velocity = stream.getVec3()
  self.rot = stream.getVec2()
  self.yHeadRot = stream.getFloat()
  self.carriedItem = stream.getItem()
  self.unpackedData = stream.getDataItems()

proc handle(self: AddPlayerPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "addplayerpacket_handle".} =
  callback.handle(source, self)

proc construct(self: AddPlayerPacket, player: Player) {.impl: "addplayerpacket_construct".} =
  self.unk4 = 2
  self.unk8 = 1
  self.name = player.unkfb0
  self.uuid = player.uuid
  self.uniqueId = player.getUniqueID()
  self.runtimeId = player.getRuntimeID()
  self.pos = Vec3(x: player.pos.x, y: player.pos.y - player.heightOffset, z: player.pos.z)
  self.velocity = player.getVelocity()
  self.rot = player.rot
  self.yHeadRot = player.yHeadRot
  self.carriedItem = initItemInstance()
  self.unpackedData = @[]
  self.entityData = addr player.getEntityData()
  let selected = player.inventory.getSelectedItem()[]
  if selected.valid and not selected.item.isNil:
    if not selected.isNull():
      discard self.carriedItem.assign(player.inventory.getSelectedItem()[])
