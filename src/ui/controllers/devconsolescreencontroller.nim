import api
import ui/controllers/screenproperties
import game/components/componentstypes

proc construct(self: DevConsoleScreenController, model: MinecraftScreenModel) {.impl: "devconsolescreencontroller_construct".} =
  construct(MinecraftScreenController(self), model)
  self.unk1a8 = ""
  self.maxMessages = 100
  self.registerEventHandlers()
  self.registerBindings()
  self.model.setMaxDevConsoleMessages(self.maxMessages)

proc registerEventHandlers(self: DevConsoleScreenController) {.impl: "devconsolescreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  self.registerTextEditChangedEventHandler(int16(self.getNameId("#message_text_box")), proc (data: var TextEditScreenEventData, a1: int32): UiViewRequest {.closure, raises: [].} =
    let bag = data.propertyBag()
    let field = bag.getString("#property_field", "")
    self.unk1a8 = bag.getString(field, "")
    if data.unk10 == 1:
      self.sendMessage()
      self.unk1a8 = ""
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("button.send")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.sendMessage()
    UiViewRequest(1))

proc registerBindings(self: DevConsoleScreenController) {.impl: "devconsolescreencontroller_registerBindings".} =
  let self {.cursor.} = self
  self.bindString(StringHash(hash: 0xeeb2c667'u32), proc (): string {.closure, raises: [].} = self.unk1a8, proc (): bool {.closure, raises: [].} = true)

proc destruct(self: DevConsoleScreenController) {.impl: "devconsolescreencontroller_destruct".} =
  MinecraftScreenController_destruct(self)

proc onOpen(self: DevConsoleScreenController) {.impl: "devconsolescreencontroller_onOpen".} =
  self.controlFactoryDestroyAllCallback("messages_factory")
  for message in self.model.getDevConsoleScreenMessages():
    self.handleChatMessage(message)
  ScreenController_onOpen(self)

proc handleChatMessage(self: DevConsoleScreenController, message: string) {.impl: "devconsolescreencontroller_handleChatMessage".} =
  let bag = newUIPropertyBag()
  bag.setProp("name", "message")
  bag.setProp("#text", message)
  self.controlFactoryCreateCallback("messages_factory", bag)

proc handleGameEventNotification(self: DevConsoleScreenController, notification: UiGameEventNotification) {.impl: "devconsolescreencontroller_handleGameEventNotification".} =
  if int32(notification) == 5:
    self.handleChatMessage(self.model.getLastDevConsoleMessage())
  ScreenController_handleGameEventNotification(self, notification)

proc addStaticScreenVars(self: DevConsoleScreenController, vars: var JsonValue) {.impl: "devconsolescreencontroller_addStaticScreenVars".} =
  vars.mget("$max_messages") = toJson(self.maxMessages)
  ScreenController_addStaticScreenVars(self, vars)

proc getMaxMessages(self: DevConsoleScreenController): int32 {.impl: "devconsolescreencontroller_getMaxMessages".} =
  self.maxMessages

proc sendMessage(self: DevConsoleScreenController) {.impl: "devconsolescreencontroller_sendMessage".} =
  if self.unk1a8.len == 0:
    return
  self.model.sendDevConsoleMessage(self.unk1a8)
  if self.unk1a8[0] == '/':
    self.model.devConsoleExecuteCommand(self.unk1a8)
  else:
    self.model.devConsoleExecuteCommand("/" & self.unk1a8)
  self.unk1a8 = ""
  self.model.updateTextBoxText(self.unk1a8)
