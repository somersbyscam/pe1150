import api
import ui/controllers/containerevents

proc finishConstruct(self: CommandBlockScreenController, controller: CommandBlockContainerManagerController) {.raises: [].} =
  self.containerManagerController = controller
  controller.registerContainerCallbacks()
  self.commandBlockContainerManagerController = controller
  self.levelContainerManagerController = controller

proc registerBlockTypeMode(self: CommandBlockScreenController, name: string, mode: int32) {.raises: [].} =
  let self {.cursor.} = self
  self.bindBool(initStringHash(name), proc (): bool {.closure, raises: [].} =
    (int32(self.commandBlockContainerManagerController.getCommandBlockTypeMode()) and 0xff) == mode, always)
  self.registerToggleChangeEventHandler(int16(self.getNameId(name)), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
    self.commandBlockContainerManagerController.setMode(CommandBlockMode(mode))
    if data.state:
      self.unk2b1 = false
    UiViewRequest(1))

proc registerConditionMode(self: CommandBlockScreenController, name: string, conditional: bool) {.raises: [].} =
  let self {.cursor.} = self
  self.bindBool(initStringHash(name), proc (): bool {.closure, raises: [].} =
    conditional == self.commandBlockContainerManagerController.getCommandBlockConditionalMode(), always)
  self.registerToggleChangeEventHandler(int16(self.getNameId(name)), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
    self.commandBlockContainerManagerController.setConditional(conditional)
    if data.state:
      self.unk2b2 = false
    UiViewRequest(1))

proc registerRedstoneMode(self: CommandBlockScreenController, name: string, redstone: bool) {.raises: [].} =
  let self {.cursor.} = self
  self.bindBool(initStringHash(name), proc (): bool {.closure, raises: [].} =
    redstone == self.commandBlockContainerManagerController.getCommandBlockRedstoneMode(), always)
  self.registerToggleChangeEventHandler(int16(self.getNameId(name)), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
    self.commandBlockContainerManagerController.setRedstone(redstone)
    if data.state:
      self.unk2b3 = false
    UiViewRequest(1))

proc construct(self: CommandBlockScreenController, model: MinecraftScreenModel, pos: BlockPos, interactionModel: InteractionModel) {.impl: "commandblockscreencontroller_construct".} =
  construct(BlockScreenController(self), model, pos, interactionModel)
  self.unk298 = nil
  self.trackOutput = false
  self.unk2b1 = false
  self.unk2b2 = false
  self.unk2b3 = false
  self.unk2b4 = false
  let player = self.model.getPlayer()
  let managerModel = newCommandBlockContainerManagerModel(ContainerID(-1), player, self.associatedBlockPos)
  player.setContainerManager(managerModel)
  self.finishConstruct(newCommandBlockContainerManagerController(managerModel))
  self.trackOutput = self.commandBlockContainerManagerController.getTrackOutput()
  self.registerBindings()
  self.registerEventHandlers()
  self.registerBlockTypeDropdown()
  self.registerConditionDropdown()
  self.registerRedstoneDropdown()

proc registerBindings(self: CommandBlockScreenController) {.impl: "commandblockscreencontroller_registerBindings".} =
  let self {.cursor.} = self
  self.bindString(initStringHash("#command_text_edit"), proc (): string {.closure, raises: [].} =
    self.commandBlockContainerManagerController.getCommandText(), always)
  self.bindString(initStringHash("#command_output_text"), proc (): string {.closure, raises: [].} =
    self.getOutputText(), always)
  self.bindString(initStringHash("#command_hover_note"), proc (): string {.closure, raises: [].} =
    self.commandBlockContainerManagerController.getHoverNameText(), always)
  self.bindString(initStringHash("#previous_block_type_text"), proc (): string {.closure, raises: [].} =
    if not self.trackOutput or not self.commandBlockContainerManagerController.getTrackOutput():
      return ""
    self.commandBlockContainerManagerController.getLastPerformedCommandBlockTypeModeString(), always)
  self.bindString(initStringHash("#previous_condition_mode_text"), proc (): string {.closure, raises: [].} =
    if not self.trackOutput or not self.commandBlockContainerManagerController.getTrackOutput():
      return ""
    self.commandBlockContainerManagerController.getLastPerformedCommandBlockConditionalModeString(), always)
  self.bindString(initStringHash("#previous_redstone_mode_text"), proc (): string {.closure, raises: [].} =
    if not self.trackOutput or not self.commandBlockContainerManagerController.getTrackOutput():
      return ""
    self.commandBlockContainerManagerController.getLastPerformedCommandBlockRedstoneModeString(), always)
  self.bindString(initStringHash("#block_type_icon_texture"), proc (): string {.closure, raises: [].} =
    CommandBlockScreenController.getCommandBlockModeIconTexture(self.commandBlockContainerManagerController.getCommandBlockTypeMode()), always)
  self.bindBool(initStringHash("#maximized_input_visible"), proc (): bool {.closure, raises: [].} = self.unk2b4, always)
  self.bindBool(initStringHash("#minimize_button_visible_binding_name"), proc (): bool {.closure, raises: [].} = self.unk2b4, always)
  self.bindBool(initStringHash("#close_button_visible_binding_name"), proc (): bool {.closure, raises: [].} = not self.unk2b4, always)
  self.bindBool(initStringHash("#divider_visible"), proc (): bool {.closure, raises: [].} = not self.unk2b4, always)
  self.bindBool(initStringHash("#track_output_binding"), proc (): bool {.closure, raises: [].} =
    self.commandBlockContainerManagerController.getTrackOutput(), always)
  self.bindColor(initStringHash("#previous_block_type_text_color"), proc (): Color {.closure, raises: [].} =
    CommandBlockScreenController.getCommandBlockModeColor(self.commandBlockContainerManagerController.getLastPerformedCommandBlockMode(), CommandBlockScreenControllerCommandBlockColorContext(1)), always)
  self.bindColor(initStringHash("#block_type_dropdown_label_color_binding"), proc (): Color {.closure, raises: [].} =
    CommandBlockScreenController.getCommandBlockModeColor(self.commandBlockContainerManagerController.getCommandBlockTypeMode(), CommandBlockScreenControllerCommandBlockColorContext(0)), always)

proc registerExtendedBindings(self: CommandBlockScreenController) {.impl: "commandblockscreencontroller_registerExtendedBindings".} =
  discard

proc registerEventHandlers(self: CommandBlockScreenController) {.impl: "commandblockscreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  let menuExit = int16(self.getNameId("button.menu_exit"))
  let menuLeaveScreen = int16(self.getNameId("button.menu_leave_screen"))
  let commandText = int16(self.getNameId("command_block.command_text"))
  let hoverNote = int16(self.getNameId("command_block.hover_note_textbox"))
  let inputMaximize = int16(self.getNameId("command_block.input_maximize"))
  let inputMinimize = int16(self.getNameId("command_block.input_minimize"))
  self.registerButtonClickHandler(inputMaximize, proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.unk2b4 = true
    self.unk298("maximized_command_block_text")
    UiViewRequest(1))
  self.registerButtonClickHandler(inputMinimize, proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.unk2b4 = false
    UiViewRequest(1))
  self.registerButtonClickHandler(menuLeaveScreen, proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.model.leaveScreen()
    UiViewRequest(8))
  self.registerButtonClickHandler(menuExit, proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.commandBlockContainerManagerController.saveAndExit()
    UiViewRequest(8))
  self.registerTextEditChangedEventHandler(commandText, proc (data: var TextEditScreenEventData, a1: int32): UiViewRequest {.closure, raises: [].} =
    self.commandBlockContainerManagerController.setCommandText(bagTextEditValue(cast[UIPropertyBag](data.properties)))
    UiViewRequest(1))
  self.registerTextEditChangedEventHandler(hoverNote, proc (data: var TextEditScreenEventData, a1: int32): UiViewRequest {.closure, raises: [].} =
    self.commandBlockContainerManagerController.setHoverName(bagTextEditValue(cast[UIPropertyBag](data.properties)))
    UiViewRequest(1))
  self.registerToggleChangeEventHandler(int16(self.getNameId("track_output")), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
    self.commandBlockContainerManagerController.setTrackOutput(data.state)
    UiViewRequest(1))

proc registerExtendedHandlers(self: CommandBlockScreenController) {.impl: "commandblockscreencontroller_registerExtendedHandlers".} =
  discard

proc registerBlockTypeDropdown(self: CommandBlockScreenController) {.impl: "commandblockscreencontroller_registerBlockTypeDropdown".} =
  let self {.cursor.} = self
  self.bindBool(initStringHash("#block_type_dropdown_enabled"), proc (): bool {.closure, raises: [].} =
    not self.commandBlockContainerManagerController.isMinecartCommandBlock(), always)
  self.registerButtonClickHandler(int16(self.getNameId("button.dropdown_exit")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.unk2b1 = false
    UiViewRequest(1))
  self.registerToggleChangeEventHandler(int16(self.getNameId("block_type_dropdown")), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
    self.unk2b1 = data.state
    UiViewRequest(1))
  self.bindBool(initStringHash("#" & "block_type_dropdown"), proc (): bool {.closure, raises: [].} = self.unk2b1, always)
  self.bindString(initStringHash("#block_type_dropdown_toggle_label"), proc (): string {.closure, raises: [].} =
    case int32(self.commandBlockContainerManagerController.getCommandBlockTypeMode()) and 0xff
    of 0: "commandBlockScreen.blockType.impulse"
    of 2: "commandBlockScreen.blockType.chain"
    of 1: "commandBlockScreen.blockType.repeat"
    else:
      doAssert false
      "", always)

  self.registerBlockTypeMode("#command_repeat_mode", 1)
  self.registerBlockTypeMode("#command_chain_mode", 2)
  self.registerBlockTypeMode("#command_impulse_mode", 0)

proc registerConditionDropdown(self: CommandBlockScreenController) {.impl: "commandblockscreencontroller_registerConditionDropdown".} =
  let self {.cursor.} = self
  self.bindBool(initStringHash("#condition_dropdown_enabled"), proc (): bool {.closure, raises: [].} =
    not self.commandBlockContainerManagerController.isMinecartCommandBlock(), always)
  self.registerButtonClickHandler(int16(self.getNameId("button.dropdown_exit")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.unk2b2 = false
    UiViewRequest(1))
  self.registerToggleChangeEventHandler(int16(self.getNameId("condition_dropdown")), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
    self.unk2b2 = data.state
    UiViewRequest(1))
  self.bindBool(initStringHash("#" & "condition_dropdown"), proc (): bool {.closure, raises: [].} = self.unk2b2, always)
  self.bindString(initStringHash("#condition_dropdown_toggle_label"), proc (): string {.closure, raises: [].} =
    if self.commandBlockContainerManagerController.getCommandBlockConditionalMode(): "commandBlockScreen.condition.conditional"
    else: "commandBlockScreen.condition.unconditional", always)

  self.registerConditionMode("#command_unconditional_mode", false)
  self.registerConditionMode("#command_conditional_mode", true)

proc registerRedstoneDropdown(self: CommandBlockScreenController) {.impl: "commandblockscreencontroller_registerRedstoneDropdown".} =
  let self {.cursor.} = self
  self.bindBool(initStringHash("#redstone_dropdown_enabled"), proc (): bool {.closure, raises: [].} =
    not self.commandBlockContainerManagerController.isMinecartCommandBlock(), always)
  self.registerButtonClickHandler(int16(self.getNameId("button.dropdown_exit")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.unk2b3 = false
    UiViewRequest(1))
  self.registerToggleChangeEventHandler(int16(self.getNameId("redstone_dropdown")), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
    self.unk2b3 = data.state
    UiViewRequest(1))
  self.bindBool(initStringHash("#" & "redstone_dropdown"), proc (): bool {.closure, raises: [].} = self.unk2b3, always)
  self.bindString(initStringHash("#redstone_dropdown_toggle_label"), proc (): string {.closure, raises: [].} =
    if self.commandBlockContainerManagerController.getCommandBlockRedstoneMode(): "commandBlockScreen.redstone.needs_redstone"
    else: "commandBlockScreen.redstone.always_on", always)

  self.registerRedstoneMode("#command_always_on_mode", false)
  self.registerRedstoneMode("#command_needs_redstone_mode", true)

proc construct(self: CommandBlockScreenController, model: MinecraftScreenModel, entityId: EntityUniqueID, interactionModel: InteractionModel) {.impl: "commandblockscreencontroller_constructV2".} =
  construct(BlockScreenController(self), model, entityId, interactionModel)

  self.unk298 = nil
  self.unk2b1 = false
  self.unk2b2 = false
  self.unk2b3 = false
  self.unk2b4 = false
  let player = self.model.getPlayer()
  let managerModel = newBaseCommandBlockContainerManagerModel(ContainerID(-1), player, entityId)
  player.setContainerManager(managerModel)
  self.finishConstruct(newCommandBlockContainerManagerController(managerModel))
  self.registerBindings()
  self.registerEventHandlers()
  self.registerBlockTypeDropdown()
  self.registerConditionDropdown()
  self.registerRedstoneDropdown()

proc destruct(self: CommandBlockScreenController) {.impl: "commandblockscreencontroller_destruct".} =
  if not self.commandBlockContainerManagerController.isMinecartCommandBlock():
    self.model.sendCommandBlockUpdatePacket(self.associatedBlockPos)
  else:
    self.model.sendCommandBlockUpdatePacket(self.associatedEntityId)
  BlockScreenController_destruct(self)

proc isStillValid(self: CommandBlockScreenController): bool {.impl: "commandblockscreencontroller_isStillValid".} =
  if not self.model.isPlayerValid():
    return false
  self.commandBlockContainerManagerController.isCommandBlockValid(self.model.getPickRange())

proc registerCoalesceOrder(self: CommandBlockScreenController) {.impl: "commandblockscreencontroller_registerCoalesceOrder".} =
  discard

proc registerAutoPlaceOrder(self: CommandBlockScreenController) {.impl: "commandblockscreencontroller_registerAutoPlaceOrder".} =
  discard

proc getNameId(self: CommandBlockScreenController, name: string): int32 {.impl: "commandblockscreencontroller_getNameId".} =
  let registry = self.getNameRegistry()
  if not registry[].hasEntry(name):
    registry[].registerName(name)
  int32(registry[].getNameId(name))

proc getCommandBlockTypeMode(self: CommandBlockScreenController): CommandBlockMode {.impl: "commandblockscreencontroller_getCommandBlockTypeMode".} =
  self.commandBlockContainerManagerController.getCommandBlockTypeMode()

proc getCommandBlockModeColor(T: typedesc[CommandBlockScreenController], mode: CommandBlockMode, context: CommandBlockScreenControllerCommandBlockColorContext): Color {.impl: "commandblockscreencontroller_getCommandBlockModeColor".} =
  result = Color(r: 0'f32, g: 0'f32, b: 0'f32, a: 1'f32)
  case int32(mode) and 0xff
  of 2:
    if int32(context) != 0:
      result = Color(r: 0.631'f32, g: 0.765'f32, b: 0.706'f32, a: 1'f32)
    else:
      result = Color(r: 0.227'f32, g: 0.447'f32, b: 0.333'f32, a: 1'f32)
  of 1:
    result = Color(r: 0.32'f32, g: 0.239'f32, b: 0.6'f32, a: 1'f32)
  of 0:
    result = Color(r: 0.89'f32, g: 0.529'f32, b: 0.29'f32, a: 1'f32)
  else:
    discard

proc getCommandBlockModeIconTexture(T: typedesc[CommandBlockScreenController], mode: CommandBlockMode): string {.impl: "commandblockscreencontroller_getCommandBlockModeIconTexture".} =
  case int32(mode) and 0xff
  of 2: "textures/gui/newgui/ChainSquare"
  of 1: "textures/gui/newgui/RepeatSquare"
  of 0: "textures/gui/newgui/ImpulseSquare"
  else: ""

proc getCommandConditionMode(self: CommandBlockScreenController): bool {.impl: "commandblockscreencontroller_getCommandConditionMode".} =
  self.commandBlockContainerManagerController.getCommandBlockConditionalMode()

proc getCommandRedstoneMode(self: CommandBlockScreenController): bool {.impl: "commandblockscreencontroller_getCommandRedstoneMode".} =
  self.commandBlockContainerManagerController.getCommandBlockRedstoneMode()

proc onBlockTypeChange(self: CommandBlockScreenController, mode: CommandBlockMode) {.impl: "commandblockscreencontroller_onBlockTypeChange".} =
  self.commandBlockContainerManagerController.setMode(mode)

proc onConditionModeChange(self: CommandBlockScreenController, conditional: bool) {.impl: "commandblockscreencontroller_onConditionModeChange".} =
  self.commandBlockContainerManagerController.setConditional(conditional)

proc onRedstoneModeChange(self: CommandBlockScreenController, redstone: bool) {.impl: "commandblockscreencontroller_onRedstoneModeChange".} =
  self.commandBlockContainerManagerController.setRedstone(redstone)

proc getOutputText(self: CommandBlockScreenController): string {.impl: "commandblockscreencontroller_getOutputText".} =
  if not self.trackOutput or not self.commandBlockContainerManagerController.getTrackOutput():
    return ""
  let text = self.commandBlockContainerManagerController.getOutputText()
  if text.len == 0:
    return "-"
  text

proc getLastPerformedCommandBlockTypeModeString(self: CommandBlockScreenController): string {.impl: "commandblockscreencontroller_getLastPerformedCommandBlockTypeModeString".} =
  if not self.trackOutput or not self.commandBlockContainerManagerController.getTrackOutput():
    return ""
  self.commandBlockContainerManagerController.getLastPerformedCommandBlockTypeModeString()

proc getLastPerformedCommandBlockConditionalModeString(self: CommandBlockScreenController): string {.impl: "commandblockscreencontroller_getLastPerformedCommandBlockConditionalModeString".} =
  if not self.trackOutput or not self.commandBlockContainerManagerController.getTrackOutput():
    return ""
  self.commandBlockContainerManagerController.getLastPerformedCommandBlockConditionalModeString()

proc getLastPerformedCommandBlockRedstoneModeString(self: CommandBlockScreenController): string {.impl: "commandblockscreencontroller_getLastPerformedCommandBlockRedstoneModeString".} =
  if not self.trackOutput or not self.commandBlockContainerManagerController.getTrackOutput():
    return ""
  self.commandBlockContainerManagerController.getLastPerformedCommandBlockRedstoneModeString()

proc setViewCommand(self: CommandBlockScreenController, command: var ScreenViewCommand) {.impl: "commandblockscreencontroller_setViewCommand".} =
  ContainerScreenController_setViewCommand(self, command)
  self.unk298 = command.selectControl
