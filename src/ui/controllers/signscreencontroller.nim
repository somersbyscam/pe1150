import api
import ui/controllers/screenproperties

proc construct(self: SignScreenController, model: MinecraftScreenModel, pos: BlockPos, font: Font) {.impl: "signscreencontroller_construct".} =
  construct(MinecraftScreenController(self), model)
  self.unk1a8 = 4
  self.pos = pos
  self.font = font
  self.registerEventHandlers()
  self.registerBindings()

proc registerEventHandlers(self: SignScreenController) {.impl: "signscreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  self.registerButtonEventHandler(int16(self.getNameId("button.menu_continue")), ButtonState(0), ScreenControllerPreviousButtonStateRequirement(1), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.model.leaveScreen()
    UiViewRequest(8))
  self.registerTextEditChangedEventHandler(int16(self.getNameId("#sign_text_multi")), proc (data: var TextEditScreenEventData, a1: int32): UiViewRequest {.closure, raises: [].} =
    let bag = data.propertyBag()
    let field = bag.getString("#property_field", "")
    self.parseSignTextContent(bag.getString(field, ""))
    self.setMessagesToSign()
    UiViewRequest(1))

proc registerBindings(self: SignScreenController) {.impl: "signscreencontroller_registerBindings".} =
  self.bindColor(StringHash(hash: 0x3e4fcff6'u32), proc (): Color {.closure, raises: [].} = Color.BLACK, proc (): bool {.closure, raises: [].} = true)

proc destruct(self: SignScreenController) {.impl: "signscreencontroller_destruct".} =
  discard

proc tick(self: SignScreenController): uint32 {.impl: "signscreencontroller_tick".} =
  if self.model.getBlockEntity(self.pos, BlockEntityType(4)) == nil or not self.model.isPlayerValid():
    self.onTerminate()
    self.model.leaveScreen()
  MinecraftScreenController_tick(self)

proc onDictationEvent(self: SignScreenController, text: string) {.impl: "signscreencontroller_onDictationEvent".} =
  self.parseSignTextContent(text)
  let entity = self.model.getBlockEntity(self.pos, BlockEntityType(4))
  if entity != nil:
    let sign = SignBlockEntity(entity)
    var i = 0
    while i < min(self.lines.len, int(self.unk1a8)):
      sign.setMessage(self.lines[i], int32(i))
      inc i
    self.model.sendBlockEntityUpdatePacket(self.pos)

proc parseSignTextContent(self: SignScreenController, text: string) {.impl: "signscreencontroller_parseSignTextContent".} =
  let self {.cursor.} = self
  self.lines.setLen(0)
  discard self.font.processLinesInBox(text, 93.0'f32, 4'u32, false, proc (line: string, width: float32, remaining: var uint32): bool {.closure, raises: [].} =
    self.lines.add line
    dec remaining
    true)
  while self.lines.len < int(self.unk1a8):
    self.lines.add ""

proc setMessagesToSign(self: SignScreenController) {.impl: "signscreencontroller_setMessagesToSign".} =
  let entity = self.model.getBlockEntity(self.pos, BlockEntityType(4))
  if entity != nil:
    let sign = SignBlockEntity(entity)
    var i = 0
    while i < min(self.lines.len, int(self.unk1a8)):
      sign.setMessage(self.lines[i], int32(i))
      inc i
    self.model.sendBlockEntityUpdatePacket(self.pos)

proc addStaticScreenVars(self: SignScreenController, vars: var JsonValue) {.impl: "signscreencontroller_addStaticScreenVars".} =
  discard

proc setViewCommand(self: SignScreenController, command: var ScreenViewCommand) {.impl: "signscreencontroller_setViewCommand".} =
  self.unk1c8 = command.showKeyboard
  self.unk1d8 = command.hideKeyboard

proc onOpen(self: SignScreenController) {.impl: "signscreencontroller_onOpen".} =
  ScreenController_onOpen(self)
  if not self.model.isKeyboardActive():
    self.unk1c8()

proc onTerminate(self: SignScreenController) {.impl: "signscreencontroller_onTerminate".} =
  ScreenController_onTerminate(self)
  self.model.resetInput()
  self.unk1d8()

proc clearSignMessages(self: SignScreenController) {.impl: "signscreencontroller_clearSignMessages".} =
  self.lines.setLen(0)
