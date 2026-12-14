import api
import game/blockentity/blockentitycontainer

proc commandBlockAt(self: CommandBlockEntity, region: BlockSource): CommandBlock =
  let id = region.getBlockAndData(self.position).id.value
  if id == Block.mCommandBlock.blockId.value:
    return CommandBlock(Block.mCommandBlock)
  if id == Block.mChainCommandBlock.blockId.value:
    return CommandBlock(Block.mChainCommandBlock)
  if id == Block.mRepeatingCommandBlock.blockId.value:
    return CommandBlock(Block.mRepeatingCommandBlock)
  nil

proc construct(self: CommandBlockEntity, pos: BlockPos, mode: CommandBlockMode) {.impl: "commandblockentity_construct".} =
  construct(BlockEntity(self), betCommandBlock, pos, "CommandBlock")
  construct(self.baseCommandBlock)
  self.powered = false
  self.conditionMet = false
  self.redstoneMode = true
  self.setCustomNameSaved(false)
  if mode.int32 == 2:
    self.redstoneMode = false
  self.rendererId = BlockEntityRendererId(15)
  self.unk60 = true

proc save(self: CommandBlockEntity, tag: CompoundTag): bool {.impl: "commandblockentity_save".} =
  discard BlockEntity_save(self, tag)
  tag.putBoolean("powered", self.powered)
  tag.putBoolean("auto", not self.redstoneMode)
  tag.putBoolean("conditionMet", self.conditionMet)
  tag.putBoolean("LPCondionalMode", self.lastPerformedConditionalMode)
  tag.putBoolean("LPRedstoneMode", self.lastPerformedRedstoneMode)
  tag.putInt("LPCommandMode", int32(uint8(self.lastPerformedCBMode.int32)))
  self.baseCommandBlock.save(tag)

proc isAutomatic(self: CommandBlockEntity): bool {.impl: "commandblockentity_isAutomatic".} =
  not self.redstoneMode

proc getBaseCommandBlock(self: CommandBlockEntity): BaseCommandBlock {.impl: "commandblockentity_getBaseCommandBlock".} =
  self.baseCommandBlock

proc saveBlockData(self: CommandBlockEntity, tag: CompoundTag, region: BlockSource) {.impl: "commandblockentity_saveBlockData".} =
  BlockEntity_saveBlockData(self, tag, region)
  let blk = self.commandBlockAt(region)
  if blk != nil:
    tag.putBoolean("conditionalMode", blk.getConditionalMode(region, self.position))

proc getCommandBlock(self: CommandBlockEntity, region: BlockSource): CommandBlock {.impl: "commandblockentity_getCommandBlock".} =
  self.commandBlockAt(region)

proc load(self: CommandBlockEntity, tag: CompoundTag) {.impl: "commandblockentity_load".} =
  BlockEntity_load(self, tag)
  self.powered = tag.getBoolean("powered")
  self.redstoneMode = not tag.getBoolean("auto")
  self.conditionMet = tag.getBoolean("conditionMet")
  self.lastPerformedConditionalMode = tag.getBoolean("LPCondionalMode")
  self.lastPerformedRedstoneMode = tag.getBoolean("LPRedstoneMode")
  self.lastPerformedCBMode = CommandBlockMode(int32(uint8(tag.getInt("LPCommandMode") and 0xff)))
  self.baseCommandBlock.load(tag)

proc loadAutomatic(self: CommandBlockEntity, automatic: bool) {.impl: "commandblockentity_loadAutomatic".} =
  self.redstoneMode = not automatic

proc getBaseCommandBlock2(self: CommandBlockEntity): var BaseCommandBlock {.impl: "commandblockentity_getBaseCommandBlock2".} =
  self.baseCommandBlock

proc loadBlockData(self: CommandBlockEntity, tag: CompoundTag, region: BlockSource) {.impl: "commandblockentity_loadBlockData".} =
  BlockEntity_loadBlockData(self, tag, region)
  let blk = self.commandBlockAt(region)
  if blk != nil:
    let current = self.commandBlockAt(region)
    var mode = CommandBlockMode(0)
    if current != nil:
      mode = current.getMode()
    let conditional = tag.getBoolean("conditionalMode")
    blk.updateBlock(region, self.position, mode, conditional)

proc getMode(self: CommandBlockEntity, region: BlockSource): CommandBlockMode {.impl: "commandblockentity_getMode".} =
  let blk = self.commandBlockAt(region)
  if blk != nil:
    return blk.getMode()
  CommandBlockMode(0)

proc getUpdatePacket(self: CommandBlockEntity, region: BlockSource): Packet {.impl: "commandblockentity_getUpdatePacket".} =
  let tag = newCompoundTag()
  if not self.save(tag):
    return nil
  self.saveBlockData(tag, region)
  updatePacket(self.position, tag)

proc onUpdatePacket(self: CommandBlockEntity, tag: CompoundTag, region: BlockSource) {.impl: "commandblockentity_onUpdatePacket".} =
  self.load(tag)
  self.loadBlockData(tag, region)

proc onChanged(self: CommandBlockEntity, region: BlockSource) {.impl: "commandblockentity_onChanged".} =
  if not region.getLevel2().isClientSide():
    discard region.setBlockAndData(self.position, region.getBlockAndData(self.position), 0x13, nil)

proc onPlace(self: CommandBlockEntity, region: BlockSource) {.impl: "commandblockentity_onPlace".} =
  BlockEntity_onPlace(self, region)
  self.baseCommandBlock.setTrackOutput(region.getLevel2().getGameRules().getBool("sendcommandfeedback"))

proc updateLastPerformedModes(self: CommandBlockEntity, conditional: bool, redstone: bool, mode: CommandBlockMode) {.impl: "commandblockentity_updateLastPerformedModes".} =
  self.lastPerformedConditionalMode = conditional
  self.lastPerformedRedstoneMode = redstone
  self.lastPerformedCBMode = mode

proc performCommand(self: CommandBlockEntity, region: BlockSource) {.impl: "commandblockentity_performCommand".} =
  var blk = self.commandBlockAt(region)
  var conditional = false
  if blk != nil:
    conditional = blk.getConditionalMode(region, self.position)
  let redstone = self.redstoneMode
  blk = self.commandBlockAt(region)
  var mode = CommandBlockMode(0)
  if blk != nil:
    mode = blk.getMode()
  self.lastPerformedConditionalMode = conditional
  self.lastPerformedRedstoneMode = redstone
  self.lastPerformedCBMode = mode
  self.baseCommandBlock.performCommand(region, self.position)
  self.setChanged()

proc getConditionalMode(self: CommandBlockEntity, region: BlockSource): bool {.impl: "commandblockentity_getConditionalMode".} =
  let blk = self.commandBlockAt(region)
  if blk != nil:
    return blk.getConditionalMode(region, self.position)
  false

proc isRedstoneMode(self: CommandBlockEntity): bool {.impl: "commandblockentity_isRedstoneMode".} =
  self.redstoneMode

proc updateBlock(self: CommandBlockEntity, region: BlockSource, command: string, name: string, mode: CommandBlockMode, conditional: bool, redstoneMode: bool, lastOutput: string, trackOutput: bool) {.impl: "commandblockentity_updateBlock".} =
  let wasRedstone = self.redstoneMode
  var blk = self.commandBlockAt(region)
  var oldMode = CommandBlockMode(0)
  if blk != nil:
    oldMode = blk.getMode()
  self.baseCommandBlock.setCommand(region, self.position, command)
  self.baseCommandBlock.setLastOutput(lastOutput)
  self.baseCommandBlock.setTrackOutput(trackOutput)
  blk = self.commandBlockAt(region)
  if blk != nil:
    blk.updateBlock(region, self.position, mode, conditional)
  self.redstoneMode = redstoneMode
  self.setRedstoneMode(region, not wasRedstone, oldMode)
  self.baseCommandBlock.setName(name)
  self.setChanged()

proc setRedstoneMode(self: CommandBlockEntity, region: BlockSource, redstoneMode: bool, mode: CommandBlockMode) {.impl: "commandblockentity_setRedstoneMode".} =
  var blk = self.commandBlockAt(region)
  var current = 0'i32
  if blk != nil:
    current = blk.getMode().int32
  if (not redstoneMode or (mode.int32 != 1 and current == 1)) and not self.redstoneMode and current != 2 and not self.powered:
    blk = self.commandBlockAt(region)
    if blk != nil:
      let other = self.commandBlockAt(region)
      var met = true
      if other != nil:
        if other.getConditionalMode(region, self.position):
          met = blk.isConditionMet(region, self.position)
      self.conditionMet = met
      let queue = region.getTickQueue(self.position)
      queue[].add(region, self.position, blk.blockId, blk.getTickDelay(), 0)
      if self.conditionMet:
        blk.triggerSequence(region, self.position)

proc setCustomName(self: CommandBlockEntity, name: string) {.impl: "commandblockentity_setCustomName".} =
  self.baseCommandBlock.setName(name)

proc setPowered(self: CommandBlockEntity, powered: bool) {.impl: "commandblockentity_setPowered".} =
  self.powered = powered

proc getPowered(self: CommandBlockEntity): bool {.impl: "commandblockentity_getPowered".} =
  self.powered

proc setConditionMet(self: CommandBlockEntity, met: bool) {.impl: "commandblockentity_setConditionMet".} =
  self.conditionMet = met

proc getConditionMet(self: CommandBlockEntity): bool {.impl: "commandblockentity_getConditionMet".} =
  self.conditionMet

proc getSuccessCount(self: CommandBlockEntity): int32 {.impl: "commandblockentity_getSuccessCount".} =
  self.baseCommandBlock.getSuccessCount()

proc setSuccessCount(self: CommandBlockEntity, count: int32) {.impl: "commandblockentity_setSuccessCount".} =
  self.baseCommandBlock.setSuccessCount(count)

proc getCommand(self: CommandBlockEntity): string {.impl: "commandblockentity_getCommand".} =
  self.baseCommandBlock.getCommand()

proc getLastOutput(self: CommandBlockEntity): string {.impl: "commandblockentity_getLastOutput".} =
  self.baseCommandBlock.getLastOutput()

proc getTrackOutput(self: CommandBlockEntity): bool {.impl: "commandblockentity_getTrackOutput".} =
  self.baseCommandBlock.getTrackOutput()

proc getLastPerformedConditionalMode(self: CommandBlockEntity): bool {.impl: "commandblockentity_getLastPerformedConditionalMode".} =
  self.lastPerformedConditionalMode

proc getLastPerformedRedstoneMode(self: CommandBlockEntity): bool {.impl: "commandblockentity_getLastPerformedRedstoneMode".} =
  self.lastPerformedRedstoneMode

proc getLastPerformedCBMode(self: CommandBlockEntity): CommandBlockMode {.impl: "commandblockentity_getLastPerformedCBMode".} =
  self.lastPerformedCBMode

proc getCustomName(self: CommandBlockEntity): string {.impl: "commandblockentity_getCustomName".} =
  self.baseCommandBlock.getRawName()

proc destruct(self: CommandBlockEntity) {.impl: "commandblockentity_destruct".} =
  BlockEntity_destruct(self)
