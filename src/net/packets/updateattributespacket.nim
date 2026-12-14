import api, serialize

proc construct(self: UpdateAttributesPacket) {.impl: "updateattributespacket_construct".} =
  self.unk4 = 2
  self.unk8 = 1
  self.runtimeId.id = 0

proc construct(self: UpdateAttributesPacket, mob: Mob, handles: seq[AttributeInstanceHandle]) {.impl: "updateattributespacket_constructV2".} =
  self.unk4 = 2
  self.unk8 = 1
  self.attributes = @[]
  self.runtimeId = mob.getRuntimeID()
  for handle in handles:
    let instance = handle.getInstance()
    var data: UpdateAttributesPacketAttributeData
    construct(data, instance)
    self.attributes.add data

proc write(self: UpdateAttributesPacket, stream: BinaryStream) {.impl: "updateattributespacket_write".} =
  stream.writeRuntimeId(self.runtimeId)
  stream.writeUnsignedVarInt(uint32(self.attributes.len))
  for data in self.attributes:
    data.write(stream)

proc read(self: UpdateAttributesPacket, stream: BinaryStream) {.impl: "updateattributespacket_read".} =
  self.runtimeId = stream.getRuntimeId()
  self.attributes.setLen(0)
  var n = stream.getUnsignedVarInt()
  if listFits(n, 20):
    while n != 0:
      var data: UpdateAttributesPacketAttributeData
      construct(data)
      data.read(stream)
      self.attributes.add data
      dec n
  else:
    stream.skipToEnd()

proc getRuntimeId(self: UpdateAttributesPacket): EntityRuntimeID {.impl: "updateattributespacket_getRuntimeId".} =
  self.runtimeId

proc getAttributeData(self: UpdateAttributesPacket): seq[UpdateAttributesPacketAttributeData] {.impl: "updateattributespacket_getAttributeData".} =
  self.attributes

proc construct(self: var UpdateAttributesPacketAttributeData, instance: AttributeInstance) {.impl: "updateattributespacket_constructV3".} =
  self.name = instance.getAttribute()[].getName()
  self.min = instance.getMinValue()
  self.max = instance.getMaxValue()
  self.current = instance.getCurrentValue()
  self.default = instance.getDefaultValue(2)

proc construct(self: var UpdateAttributesPacketAttributeData) {.impl: "updateattributespacket_constructV4".} =
  self.current = 0
  self.min = 0
  self.max = 0
  self.default = 0
  self.name = "Invalid"

proc write(self: UpdateAttributesPacketAttributeData, stream: BinaryStream) {.impl: "updateattributespacket_writeV2".} =
  stream.writeFloat(self.min)
  stream.writeFloat(self.max)
  stream.writeFloat(self.current)
  stream.writeFloat(self.default)
  stream.writeString(self.name)

proc read(self: var UpdateAttributesPacketAttributeData, stream: ReadOnlyBinaryStream) {.impl: "updateattributespacket_readV2".} =
  self.min = stream.getFloat()
  self.max = stream.getFloat()
  self.current = stream.getFloat()
  self.default = stream.getFloat()
  self.name = stream.getString()

proc destruct(self: UpdateAttributesPacket) {.impl: "updateattributespacket_destruct".} =
  discard

proc getId(self: UpdateAttributesPacket): int32 {.impl: "updateattributespacket_getId".} =
  30

proc getName(self: UpdateAttributesPacket): string {.impl: "updateattributespacket_getName".} =
  "UpdateAttributesPacket"

proc handle(self: UpdateAttributesPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "updateattributespacket_handle".} =
  callback.handle(source, self)
