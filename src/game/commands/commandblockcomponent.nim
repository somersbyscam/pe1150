import api
import game/commands/commandstypes
import game/components/componentstypes
import game/entity/entitydatautil

proc construct(self: CommandBlockComponent, entity: Entity) {.impl: "commandblockcomponent_construct".} =
  self.entity = entity
  self.baseCommandBlock = initBaseCommandBlock()
  self.currentTickCount = 0
  self.unk2c = 1
  self.shouldTick = false

proc tick(self: CommandBlockComponent) {.impl: "commandblockcomponent_tick".} =
  if not self.shouldTick:
    return
  if self.entity.getLevel().isClientSide():
    return
  if self.entity.getEntityTypeId() != 0x80064:
    return
  if self.currentTickCount != 0:
    dec self.currentTickCount
    return
  self.baseCommandBlock.performCommand(self.entity.getRegion(), self.entity.getUniqueID())
  self.currentTickCount = self.unk2c - 1
  if self.baseCommandBlock.getTrackOutput():
    self.entity.entityData.setString(0x48, self.baseCommandBlock.getLastOutput())

proc resetCurrentTick(self: CommandBlockComponent) {.impl: "commandblockcomponent_resetCurrentTick".} =
  self.currentTickCount = self.unk2c - 1

proc addAdditionalSaveData(self: CommandBlockComponent, tag: CompoundTag) {.impl: "commandblockcomponent_addAdditionalSaveData".} =
  tag.putBoolean("Ticking", self.shouldTick)
  tag.putInt("CurrentTickCount", self.currentTickCount)
  discard self.baseCommandBlock.save(tag)

proc readAdditionalSaveData(self: CommandBlockComponent, tag: CompoundTag) {.impl: "commandblockcomponent_readAdditionalSaveData".} =
  if tag.contains("Ticking", tagByte):
    self.shouldTick = tag.getBoolean("Ticking")
  if tag.contains("CurrentTickCount", tagInt):
    self.currentTickCount = tag.getInt("CurrentTickCount")
  self.baseCommandBlock.load(tag)
  self.entity.entityData.setByte(0x46, 1)
  self.entity.entityData.setString(0x47, self.baseCommandBlock.getCommand())
  self.entity.entityData.setString(0x48, self.baseCommandBlock.getLastOutput())
  self.entity.entityData.setByte(0x49, int8(self.baseCommandBlock.getTrackOutput()))

proc initFromDefinition(self: CommandBlockComponent) {.impl: "commandblockcomponent_initFromDefinition".} =
  let description = self.entity.description
  self.entity.entityData.setByte(0x46, 1)
  self.entity.entityData.setString(0x47, "")
  self.entity.entityData.setString(0x48, "")
  self.entity.entityData.setByte(0x49, 1)
  let definition = description.commandBlock
  self.currentTickCount = definition.currentTickCount
  self.unk2c = if definition.ticksPerCommand > 0: definition.ticksPerCommand else: 1
  self.shouldTick = definition.ticking

proc getShouldTick(self: CommandBlockComponent): bool {.impl: "commandblockcomponent_getShouldTick".} =
  self.shouldTick

proc setShouldTick(self: CommandBlockComponent, value: bool) {.impl: "commandblockcomponent_setShouldTick".} =
  self.shouldTick = value
  if not value:
    self.currentTickCount = 0

proc getBaseCommandBlock(self: CommandBlockComponent): ptr BaseCommandBlock {.impl: "commandblockcomponent_getBaseCommandBlock".} =
  addr self.baseCommandBlock

proc getBaseCommandBlock2(self: CommandBlockComponent): ptr BaseCommandBlock {.impl: "commandblockcomponent_getBaseCommandBlock2".} =
  addr self.baseCommandBlock

proc setTrackOutput(self: CommandBlockComponent, track: bool) {.impl: "commandblockcomponent_setTrackOutput".} =
  self.baseCommandBlock.setTrackOutput(track)
  self.entity.entityData.setByte(0x49, int8(track))
  self.entity.entityData.setString(0x48, self.baseCommandBlock.getLastOutput())

proc setName(self: CommandBlockComponent, name: string) {.impl: "commandblockcomponent_setName".} =
  self.baseCommandBlock.setName(name)
  self.entity.setNameTag(name)

proc onCommandBlockUpdate(self: CommandBlockComponent, command: string, name: string, trackOutput: bool, a3: string) {.impl: "commandblockcomponent_onCommandBlockUpdate".} =
  self.baseCommandBlock.setCommand(self.entity.getRegion(), self.entity.getUniqueID(), command)
  self.entity.entityData.setString(0x47, command)
  self.baseCommandBlock.setLastOutput(name)
  self.entity.entityData.setString(0x48, name)
  self.setTrackOutput(trackOutput)
  self.baseCommandBlock.setName(a3)
  self.entity.setNameTag(a3)
