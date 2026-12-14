import api, serialize

proc destruct(self: CommandBlockUpdatePacket) {.impl: "commandblockupdatepacket_destruct".} =
  discard

proc getId(self: CommandBlockUpdatePacket): int32 {.impl: "commandblockupdatepacket_getId".} =
  80

proc getName(self: CommandBlockUpdatePacket): string {.impl: "commandblockupdatepacket_getName".} =
  "CommandBlockUpdatePacket"

proc write(self: CommandBlockUpdatePacket, stream: BinaryStream) {.impl: "commandblockupdatepacket_write".} =
  stream.writeBool(self.isBlock)
  if not self.isBlock:
    stream.writeRuntimeId(self.runtimeId)
  else:
    stream.writeNetBlockPos(self.pos)
    stream.writeUnsignedVarInt(uint32(self.mode))
    stream.writeBool(self.redstoneMode)
    stream.writeBool(self.conditional)
  stream.writeString(self.command)
  stream.writeString(self.lastOutput)
  stream.writeString(self.name)
  stream.writeBool(self.trackOutput)

proc read(self: CommandBlockUpdatePacket, stream: BinaryStream) {.impl: "commandblockupdatepacket_read".} =
  self.isBlock = stream.getBool()
  if not self.isBlock:
    self.runtimeId = stream.getRuntimeId()
  else:
    self.pos = stream.getNetBlockPos()
    self.mode = uint8(stream.getUnsignedVarInt() and 0xff)
    self.redstoneMode = stream.getBool()
    self.conditional = stream.getBool()
  self.command = stream.getString()
  self.lastOutput = stream.getString()
  self.name = stream.getString()
  self.trackOutput = stream.getBool()

proc handle(self: CommandBlockUpdatePacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "commandblockupdatepacket_handle".} =
  callback.handle(source, self)

proc construct(self: CommandBlockUpdatePacket, region: BlockSource, blockEntity: CommandBlockEntity) {.impl: "commandblockupdatepacket_construct".} =
  self.unk4 = 2
  self.unk8 = 1
  self.pos = blockEntity.getPosition()
  self.mode = uint8(cast[uint32](blockEntity.getMode(region)) and 0xff)
  self.redstoneMode = blockEntity.isRedstoneMode()
  self.conditional = blockEntity.getConditionalMode(region)
  self.runtimeId = EntityRuntimeID(id: 0)
  self.command = blockEntity.getCommand()
  self.lastOutput = blockEntity.getLastOutput()
  self.name = blockEntity.getCustomName()
  self.trackOutput = blockEntity.getTrackOutput()
  self.isBlock = true

proc construct(self: CommandBlockUpdatePacket, runtimeId: EntityRuntimeID, commandBlock: BaseCommandBlock) {.impl: "commandblockupdatepacket_constructV2".} =
  self.unk4 = 2
  self.unk8 = 1
  self.pos = BlockPos(x: 0, y: 0, z: 0)
  self.mode = 0
  self.redstoneMode = true
  self.conditional = false
  self.runtimeId = runtimeId
  self.command = commandBlock.getCommand()
  self.lastOutput = commandBlock.getLastOutput()
  self.name = commandBlock.getRawName()
  self.trackOutput = commandBlock.getTrackOutput()
  self.isBlock = false
