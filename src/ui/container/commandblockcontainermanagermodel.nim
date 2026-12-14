import api

proc construct(self: CommandBlockContainerManagerModel, containerId: ContainerID, player: Player, pos: BlockPos) {.impl: "commandblockcontainermanagermodel_construct".} =
  construct(BaseCommandBlockContainerManagerModel(self), containerId, player, pos)
  self.conditional = false
  self.redstone = false
  BaseCommandBlockContainerManagerModel_init(self)
  let blockEntity = self.player.getRegion().getBlockEntity(self.getBlockPos())
  if blockEntity != nil and blockEntity.isType(BlockEntityType(0x1a)):
    self.loadFromEntity()

proc construct(self: CommandBlockContainerManagerModel, containerId: ContainerID, player: Player, entityId: EntityUniqueID) {.impl: "commandblockcontainermanagermodel_constructV2".} =
  construct(BaseCommandBlockContainerManagerModel(self), containerId, player, entityId)
  self.conditional = false
  self.redstone = false
  BaseCommandBlockContainerManagerModel_init(self)
  let blockEntity = self.player.getRegion().getBlockEntity(self.getBlockPos())
  if blockEntity != nil and blockEntity.isType(BlockEntityType(0x1a)):
    self.loadFromEntity()

proc init(self: CommandBlockContainerManagerModel) {.impl: "commandblockcontainermanagermodel_init".} =
  BaseCommandBlockContainerManagerModel_init(self)
  let blockEntity = self.player.getRegion().getBlockEntity(self.getBlockPos())
  if blockEntity != nil and blockEntity.isType(BlockEntityType(0x1a)):
    self.loadFromEntity()

proc getCommandBlockEntity(self: CommandBlockContainerManagerModel): CommandBlockEntity {.impl: "commandblockcontainermanagermodel_getCommandBlockEntity".} =
  let blockEntity = self.player.getRegion().getBlockEntity(self.getBlockPos())
  if blockEntity == nil or not blockEntity.isType(BlockEntityType(0x1a)):
    return nil
  CommandBlockEntity(blockEntity)

proc loadFromEntity(self: CommandBlockContainerManagerModel) {.impl: "commandblockcontainermanagermodel_loadFromEntity".} =
  let commandBlock = self.getCommandBlockEntity()
  if commandBlock == nil:
    return
  self.mode = commandBlock.getMode(self.player.getRegion())
  self.conditional = commandBlock.getConditionalMode(self.player.getRegion())
  self.redstone = commandBlock.isRedstoneMode()
  self.setHoverName(commandBlock.getCustomName())

proc isCommandBlockValid(self: CommandBlockContainerManagerModel, distance: float32): bool {.impl: "commandblockcontainermanagermodel_isCommandBlockValid".} =
  if not ContainerManagerModel_isValid(self, distance):
    return false
  if self.getCommandBlockEntity() == nil:
    return false
  let pos = self.getBlockPos()
  let half = initBlockPos(Vec3(x: 0.5'f32, y: 0.5'f32, z: 0.5'f32))
  let center = initVec3(BlockPos(x: half.x +% pos.x, y: half.y +% pos.y, z: half.z +% pos.z))
  not (self.player.distanceSqrToBlockPosCenter(initBlockPos(center)) > distance * distance)

proc setBlockTypeMode(self: CommandBlockContainerManagerModel, mode: CommandBlockMode) {.impl: "commandblockcontainermanagermodel_setBlockTypeMode".} =
  if self.getCommandBlockEntity() != nil:
    self.mode = mode

proc setConditional(self: CommandBlockContainerManagerModel, conditional: bool) {.impl: "commandblockcontainermanagermodel_setConditional".} =
  self.conditional = conditional

proc setRedstone(self: CommandBlockContainerManagerModel, redstone: bool) {.impl: "commandblockcontainermanagermodel_setRedstone".} =
  self.redstone = redstone

proc saveAndExit(self: CommandBlockContainerManagerModel) {.impl: "commandblockcontainermanagermodel_saveAndExit".} =
  BaseCommandBlockContainerManagerModel_saveAndExit(self)
  let commandBlock = self.getCommandBlockEntity()
  if commandBlock != nil:
    commandBlock.updateBlock(self.player.getRegion(), self.getCommand(), self.getHoverName(), self.mode,
      self.conditional, self.redstone, commandBlock.getLastOutput(), self.getTrackOutput())

proc getCommandBlockTypeMode(self: CommandBlockContainerManagerModel): CommandBlockMode {.impl: "commandblockcontainermanagermodel_getCommandBlockTypeMode".} =
  self.mode

proc isConditionalMode(self: CommandBlockContainerManagerModel): bool {.impl: "commandblockcontainermanagermodel_isConditionalMode".} =
  self.conditional

proc isRedstoneMode(self: CommandBlockContainerManagerModel): bool {.impl: "commandblockcontainermanagermodel_isRedstoneMode".} =
  self.redstone

proc getLastPerformedConditionalMode(self: CommandBlockContainerManagerModel): bool {.impl: "commandblockcontainermanagermodel_getLastPerformedConditionalMode".} =
  let commandBlock = self.getCommandBlockEntity()
  if commandBlock == nil:
    return true
  commandBlock.getLastPerformedConditionalMode()

proc getLastPerformedRedstoneMode(self: CommandBlockContainerManagerModel): bool {.impl: "commandblockcontainermanagermodel_getLastPerformedRedstoneMode".} =
  let commandBlock = self.getCommandBlockEntity()
  if commandBlock == nil:
    return true
  commandBlock.getLastPerformedRedstoneMode()

proc getLastPerformedCBMode(self: CommandBlockContainerManagerModel): CommandBlockMode {.impl: "commandblockcontainermanagermodel_getLastPerformedCBMode".} =
  let commandBlock = self.getCommandBlockEntity()
  if commandBlock == nil:
    return CommandBlockMode(0)
  commandBlock.getLastPerformedCBMode()

proc getBaseCommandBlock(self: CommandBlockContainerManagerModel): ptr BaseCommandBlock {.impl: "commandblockcontainermanagermodel_getBaseCommandBlock".} =
  let commandBlock = self.getCommandBlockEntity()
  if commandBlock == nil:
    return nil
  addr commandBlock.getBaseCommandBlock2()

proc isMinecartCommandBlock(self: CommandBlockContainerManagerModel): bool {.impl: "commandblockcontainermanagermodel_isMinecartCommandBlock".} =
  false

proc destruct(self: CommandBlockContainerManagerModel) {.impl: "commandblockcontainermanagermodel_destruct".} =
  BaseCommandBlockContainerManagerModel_destruct(self)
