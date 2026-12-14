import api

proc construct(self: CommandBlockContainerManagerController, model: BaseCommandBlockContainerManagerModel) {.impl: "commandblockcontainermanagercontroller_construct".} =
  construct(LevelContainerManagerController(self), model)
  self.commandBlockContainerManagerModel = weak(model)

proc destruct(self: CommandBlockContainerManagerController) {.impl: "commandblockcontainermanagercontroller_destruct".} =
  self.commandBlockContainerManagerModel.reset()
  LevelContainerManagerController_destruct(self)

proc isCommandBlockValid(self: CommandBlockContainerManagerController, distance: float32): bool {.impl: "commandblockcontainermanagercontroller_isCommandBlockValid".} =
  let model = self.commandBlockContainerManagerModel.lock()
  if model == nil:
    return false
  model.isCommandBlockValid(distance)

proc getCommandBlockTypeMode(self: CommandBlockContainerManagerController): CommandBlockMode {.impl: "commandblockcontainermanagercontroller_getCommandBlockTypeMode".} =
  let model = self.commandBlockContainerManagerModel.lock()
  if model == nil:
    return CommandBlockMode(0)
  model.getCommandBlockTypeMode()

proc getCommandBlockConditionalMode(self: CommandBlockContainerManagerController): bool {.impl: "commandblockcontainermanagercontroller_getCommandBlockConditionalMode".} =
  let model = self.commandBlockContainerManagerModel.lock()
  if model == nil:
    return true
  model.isConditionalMode()

proc getCommandBlockRedstoneMode(self: CommandBlockContainerManagerController): bool {.impl: "commandblockcontainermanagercontroller_getCommandBlockRedstoneMode".} =
  let model = self.commandBlockContainerManagerModel.lock()
  if model == nil:
    return true
  model.isRedstoneMode()

proc getLastPerformedCommandBlockTypeModeString(self: CommandBlockContainerManagerController): string {.impl: "commandblockcontainermanagercontroller_getLastPerformedCommandBlockTypeModeString".} =
  let model = self.commandBlockContainerManagerModel.lock()
  if model == nil:
    return ""
  case int32(model.getLastPerformedCBMode())
  of 0: "commandBlockScreen.blockType.impulse"
  of 1: "commandBlockScreen.blockType.repeat"
  of 2: "commandBlockScreen.blockType.chain"
  else: ""

proc getLastPerformedCommandBlockConditionalModeString(self: CommandBlockContainerManagerController): string {.impl: "commandblockcontainermanagercontroller_getLastPerformedCommandBlockConditionalModeString".} =
  let model = self.commandBlockContainerManagerModel.lock()
  if model == nil:
    return ""
  if model.getLastPerformedConditionalMode():
    "commandBlockScreen.condition.conditional"
  else:
    "commandBlockScreen.condition.unconditional"

proc getLastPerformedCommandBlockRedstoneModeString(self: CommandBlockContainerManagerController): string {.impl: "commandblockcontainermanagercontroller_getLastPerformedCommandBlockRedstoneModeString".} =
  let model = self.commandBlockContainerManagerModel.lock()
  if model == nil:
    return ""
  if model.getLastPerformedRedstoneMode():
    "commandBlockScreen.redstone.needs_redstone"
  else:
    "commandBlockScreen.redstone.always_on"

proc getCommandText(self: CommandBlockContainerManagerController): string {.impl: "commandblockcontainermanagercontroller_getCommandText".} =
  let model = self.commandBlockContainerManagerModel.lock()
  if model == nil:
    return ""
  model.getCommand()

proc getOutputText(self: CommandBlockContainerManagerController): string {.impl: "commandblockcontainermanagercontroller_getOutputText".} =
  let model = self.commandBlockContainerManagerModel.lock()
  if model == nil:
    return ""
  model.getOutput()

proc getHoverNameText(self: CommandBlockContainerManagerController): string {.impl: "commandblockcontainermanagercontroller_getHoverNameText".} =
  let model = self.commandBlockContainerManagerModel.lock()
  if model == nil:
    return ""
  model.getHoverName()

proc getTrackOutput(self: CommandBlockContainerManagerController): bool {.impl: "commandblockcontainermanagercontroller_getTrackOutput".} =
  let model = self.commandBlockContainerManagerModel.lock()
  if model == nil:
    return false
  model.getTrackOutput()

proc setTrackOutput(self: CommandBlockContainerManagerController, track: bool) {.impl: "commandblockcontainermanagercontroller_setTrackOutput".} =
  let model = self.commandBlockContainerManagerModel.lock()
  if model != nil:
    model.setTrackOutput(track)

proc getTrackOutputText(self: CommandBlockContainerManagerController): string {.impl: "commandblockcontainermanagercontroller_getTrackOutputText".} =
  let model = self.commandBlockContainerManagerModel.lock()
  if model == nil:
    return ""
  if model.getTrackOutput():
    "commandBlockScreen.displayOutputMode"
  else:
    "commandBlockScreen.hideOutputMode"

proc getLastPerformedCommandBlockMode(self: CommandBlockContainerManagerController): CommandBlockMode {.impl: "commandblockcontainermanagercontroller_getLastPerformedCommandBlockMode".} =
  let model = self.commandBlockContainerManagerModel.lock()
  if model == nil:
    return CommandBlockMode(0)
  model.getLastPerformedCBMode()

proc setCommandText(self: CommandBlockContainerManagerController, text: string) {.impl: "commandblockcontainermanagercontroller_setCommandText".} =
  let model = self.commandBlockContainerManagerModel.lock()
  if model != nil:
    model.setCommand(text)

proc setHoverName(self: CommandBlockContainerManagerController, name: string) {.impl: "commandblockcontainermanagercontroller_setHoverName".} =
  let model = self.commandBlockContainerManagerModel.lock()
  if model != nil:
    model.setHoverName(name)

proc setMode(self: CommandBlockContainerManagerController, mode: CommandBlockMode) {.impl: "commandblockcontainermanagercontroller_setMode".} =
  let model = self.commandBlockContainerManagerModel.lock()
  if model != nil:
    model.setBlockTypeMode(mode)

proc setConditional(self: CommandBlockContainerManagerController, conditional: bool) {.impl: "commandblockcontainermanagercontroller_setConditional".} =
  let model = self.commandBlockContainerManagerModel.lock()
  if model != nil:
    model.setConditional(conditional)

proc setRedstone(self: CommandBlockContainerManagerController, redstone: bool) {.impl: "commandblockcontainermanagercontroller_setRedstone".} =
  let model = self.commandBlockContainerManagerModel.lock()
  if model != nil:
    model.setRedstone(redstone)

proc toggleTrackOutput(self: CommandBlockContainerManagerController) {.impl: "commandblockcontainermanagercontroller_toggleTrackOutput".} =
  let model = self.commandBlockContainerManagerModel.lock()
  if model != nil:
    model.toggleTrackOutput()

proc saveAndExit(self: CommandBlockContainerManagerController) {.impl: "commandblockcontainermanagercontroller_saveAndExit".} =
  let model = self.commandBlockContainerManagerModel.lock()
  if model != nil:
    model.saveAndExit()

proc isMinecartCommandBlock(self: CommandBlockContainerManagerController): bool {.impl: "commandblockcontainermanagercontroller_isMinecartCommandBlock".} =
  let model = self.commandBlockContainerManagerModel.lock()
  if model == nil:
    return false
  model.isMinecartCommandBlock()
