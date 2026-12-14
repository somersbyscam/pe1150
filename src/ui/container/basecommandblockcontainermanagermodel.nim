import api

proc construct(self: BaseCommandBlockContainerManagerModel, containerId: ContainerID, player: Player, pos: BlockPos) {.impl: "basecommandblockcontainermanagermodel_construct".} =
  construct(LevelContainerManagerModel(self), containerId, player, pos, BlockEntityType(0x1a))
  self.trackOutput = true
  ContainerManagerModel_setContainerType(self, ContainerType(0x10))
  BaseCommandBlockContainerManagerModel_init(self)

proc construct(self: BaseCommandBlockContainerManagerModel, containerId: ContainerID, player: Player, entityId: EntityUniqueID) {.impl: "basecommandblockcontainermanagermodel_constructV2".} =
  construct(LevelContainerManagerModel(self), containerId, player, entityId)
  self.trackOutput = true
  ContainerManagerModel_setContainerType(self, ContainerType(0x10))
  BaseCommandBlockContainerManagerModel_init(self)

proc init(self: BaseCommandBlockContainerManagerModel) {.impl: "basecommandblockcontainermanagermodel_init".} =
  if self.getBaseCommandBlock() != nil:
    self.loadFromBaseCommandBlock()

proc loadFromBaseCommandBlock(self: BaseCommandBlockContainerManagerModel) {.impl: "basecommandblockcontainermanagermodel_loadFromBaseCommandBlock".} =
  let commandBlock = self.getBaseCommandBlock()
  if commandBlock == nil:
    return
  self.setCommand(commandBlock[].getCommand())
  self.setLastOutput(commandBlock[].getLastOutput())
  self.trackOutput = commandBlock[].getTrackOutput()
  let entity = self.getPlayer().getLevel().fetchEntity(self.getEntityUniqueID(), false)
  if entity != nil and entity.getEntityTypeId() == 0x80064:
    self.setHoverName(entity.getNameTag())

proc setCommand(self: BaseCommandBlockContainerManagerModel, command: string) {.impl: "basecommandblockcontainermanagermodel_setCommand".} =
  self.command = command

proc setHoverName(self: BaseCommandBlockContainerManagerModel, name: string) {.impl: "basecommandblockcontainermanagermodel_setHoverName".} =
  self.hoverName = name

proc setLastOutput(self: BaseCommandBlockContainerManagerModel, output: string) {.impl: "basecommandblockcontainermanagermodel_setLastOutput".} =
  self.lastOutput = output

proc toggleTrackOutput(self: BaseCommandBlockContainerManagerModel) {.impl: "basecommandblockcontainermanagermodel_toggleTrackOutput".} =
  self.trackOutput = not self.trackOutput

proc setTrackOutput(self: BaseCommandBlockContainerManagerModel, track: bool) {.impl: "basecommandblockcontainermanagermodel_setTrackOutput".} =
  self.trackOutput = track

proc saveAndExit(self: BaseCommandBlockContainerManagerModel) {.impl: "basecommandblockcontainermanagermodel_saveAndExit".} =
  let commandBlock = self.getBaseCommandBlock()
  if commandBlock != nil:
    self.saveToBaseCommandBlock(commandBlock[])

proc saveToBaseCommandBlock(self: BaseCommandBlockContainerManagerModel, commandBlock: var BaseCommandBlock) {.impl: "basecommandblockcontainermanagermodel_saveToBaseCommandBlock".} =
  let entity = self.getPlayer().getLevel().fetchEntity(self.getEntityUniqueID(), false)
  if entity != nil and entity.getEntityTypeId() == 0x80064:
    commandBlock.setCommand(entity.getRegion(), entity.getUniqueID(), self.getCommand())
    let component = entity.getCommandBlockComponent()
    if component != nil:
      component.setTrackOutput(self.getTrackOutput())
      component.setName(self.hoverName)
  if self.getCommand().len != 0:
    self.player.displayLocalizableMessage("advMode.setCommand.success", @[self.getCommand()], false)

proc getMinecartCommandBlock(self: BaseCommandBlockContainerManagerModel): MinecartCommandBlock {.impl: "basecommandblockcontainermanagermodel_getMinecartCommandBlock".} =
  let entity = self.getPlayer().getLevel().fetchEntity(self.getEntityUniqueID(), false)
  if entity != nil and entity.getEntityTypeId() == 0x80064:
    return MinecartCommandBlock(entity)

proc isCommandBlockValid(self: BaseCommandBlockContainerManagerModel, distance: float32): bool {.impl: "basecommandblockcontainermanagermodel_isCommandBlockValid".} =
  if not ContainerManagerModel_isValid(self, distance):
    return false
  let entity = self.getPlayer().getLevel().fetchEntity(self.getEntityUniqueID(), false)
  if entity == nil or entity.getEntityTypeId() != 0x80064:
    return false
  let pos = entity.getPosOld()
  let center = Vec3(x: pos.x + 0.5'f32, y: pos.y + 0.5'f32, z: 0.5'f32 + pos.z)
  not (self.player.distanceSqrToBlockPosCenter(initBlockPos(center)) > distance * distance)

proc setBlockTypeMode(self: BaseCommandBlockContainerManagerModel, mode: CommandBlockMode) {.impl: "basecommandblockcontainermanagermodel_setBlockTypeMode".} =
  discard

proc setConditional(self: BaseCommandBlockContainerManagerModel, conditional: bool) {.impl: "basecommandblockcontainermanagermodel_setConditional".} =
  discard

proc setRedstone(self: BaseCommandBlockContainerManagerModel, redstone: bool) {.impl: "basecommandblockcontainermanagermodel_setRedstone".} =
  discard

proc getCommand(self: BaseCommandBlockContainerManagerModel): string {.impl: "basecommandblockcontainermanagermodel_getCommand".} =
  self.command

proc getOutput(self: BaseCommandBlockContainerManagerModel): string {.impl: "basecommandblockcontainermanagermodel_getOutput".} =
  self.lastOutput

proc getTrackOutput(self: BaseCommandBlockContainerManagerModel): bool {.impl: "basecommandblockcontainermanagermodel_getTrackOutput".} =
  self.trackOutput

proc isConditionalMode(self: BaseCommandBlockContainerManagerModel): bool {.impl: "basecommandblockcontainermanagermodel_isConditionalMode".} =
  false

proc isRedstoneMode(self: BaseCommandBlockContainerManagerModel): bool {.impl: "basecommandblockcontainermanagermodel_isRedstoneMode".} =
  true

proc getCommandBlockTypeMode(self: BaseCommandBlockContainerManagerModel): CommandBlockMode {.impl: "basecommandblockcontainermanagermodel_getCommandBlockTypeMode".} =
  CommandBlockMode(1)

proc getLastPerformedConditionalMode(self: BaseCommandBlockContainerManagerModel): bool {.impl: "basecommandblockcontainermanagermodel_getLastPerformedConditionalMode".} =
  false

proc getLastPerformedRedstoneMode(self: BaseCommandBlockContainerManagerModel): bool {.impl: "basecommandblockcontainermanagermodel_getLastPerformedRedstoneMode".} =
  true

proc getLastPerformedCBMode(self: BaseCommandBlockContainerManagerModel): CommandBlockMode {.impl: "basecommandblockcontainermanagermodel_getLastPerformedCBMode".} =
  CommandBlockMode(1)

proc getHoverName(self: BaseCommandBlockContainerManagerModel): string {.impl: "basecommandblockcontainermanagermodel_getHoverName".} =
  self.hoverName

proc isMinecartCommandBlock(self: BaseCommandBlockContainerManagerModel): bool {.impl: "basecommandblockcontainermanagermodel_isMinecartCommandBlock".} =
  true

proc getBaseCommandBlock(self: BaseCommandBlockContainerManagerModel): ptr BaseCommandBlock {.impl: "basecommandblockcontainermanagermodel_getBaseCommandBlock".} =
  let entity = self.getPlayer().getLevel().fetchEntity(self.getEntityUniqueID(), false)
  if entity != nil and entity.getEntityTypeId() == 0x80064:
    if entity.getCommandBlockComponent() != nil:
      return entity.getCommandBlockComponent().getBaseCommandBlock2()

proc destruct(self: BaseCommandBlockContainerManagerModel) {.impl: "basecommandblockcontainermanagermodel_destruct".} =
  LevelContainerManagerModel_destruct(self)
