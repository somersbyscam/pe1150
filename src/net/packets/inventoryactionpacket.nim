import api, serialize

proc construct(self: InventoryActionPacket) {.impl: "inventoryactionpacket_construct".} =
  self.unk4 = 2
  self.unk8 = 1
  self.item = initItemInstance()

proc construct(self: InventoryActionPacket, action: InventoryAction) {.impl: "inventoryactionpacket_constructV2".} =
  self.unk4 = 2
  self.unk8 = 1
  self.item = initItemInstance()
  self.action = uint8(cast[uint32](int32(action)) and 0xff)

proc construct(self: InventoryActionPacket, action: InventoryAction, item: ItemInstance) {.impl: "inventoryactionpacket_constructV3".} =
  self.unk4 = 2
  self.unk8 = 1
  self.item = initItemInstance(item)
  self.action = uint8(cast[uint32](int32(action)) and 0xff)

proc construct(self: InventoryActionPacket, item: ItemInstance, a1: int32, a2: int32) {.impl: "inventoryactionpacket_constructV4".} =
  self.unk4 = 2
  self.unk8 = 1
  self.item = initItemInstance(item)
  self.action = 2
  self.unk3c = a1
  self.unk40 = a2

proc getId(self: InventoryActionPacket): int32 {.impl: "inventoryactionpacket_getId".} =
  47

proc write(self: InventoryActionPacket, stream: BinaryStream) {.impl: "inventoryactionpacket_write".} =
  stream.writeUnsignedVarInt(uint32(self.action))
  stream.writeItem(self.item)
  stream.writeVarInt(self.unk3c)
  stream.writeVarInt(self.unk40)

proc read(self: InventoryActionPacket, stream: BinaryStream) {.impl: "inventoryactionpacket_read".} =
  self.action = uint8(stream.getUnsignedVarInt() and 0xff)
  self.item = stream.getItem()
  self.unk3c = stream.getVarInt()
  self.unk40 = stream.getVarInt()

proc handle(self: InventoryActionPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "inventoryactionpacket_handle".} =
  callback.handle(source, self)

proc destruct(self: InventoryActionPacket) {.impl: "inventoryactionpacket_destruct".} =
  discard

proc getName(self: InventoryActionPacket): string {.impl: "inventoryactionpacket_getName".} =
  "InventoryActionPacket"
