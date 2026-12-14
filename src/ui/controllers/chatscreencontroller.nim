import api
import ui/controllers/screenproperties
import ui/controllers/controlbindings

proc construct(self: ChatScreenController, model: MinecraftScreenModel, a1: bool) {.impl: "chatscreencontroller_construct".} =
  construct(MinecraftScreenController(self), model)
  self.unk1a8 = nil
  self.unk1b8 = nil
  self.messageText = ""
  self.unk1cc = int32(ChatScreenController.mSentMessages.len)
  self.needsLayoutUpdate = true
  self.keyboardWasActive = false
  self.sendRequested = false
  self.intellisenseDirty = false
  construct(self.intellisense)
  if a1:
    self.intellisense.updateIntellisense(self.model, self.messageText)
  self.registerEventHandlers()
  self.registerBindings()

proc onMessageTextChanged(self: ChatScreenController, data: var TextEditScreenEventData): UiViewRequest {.raises: [].} =
  let bag = textEditBag(data)
  let field = bag.propString("#property_field", "")
  self.messageText = bag.propString(field, "")
  if textEditMode(data) == 1:
    self.sendRequested = true
  self.intellisenseDirty = true
  UiViewRequest(1)

proc registerEventHandlers(self: ChatScreenController) {.impl: "chatscreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  self.registerTextEditChangedEventHandler(int16(self.getNameId("#message_text_box")), proc (data: var TextEditScreenEventData, a1: int32): UiViewRequest {.closure, raises: [].} =
    self.onMessageTextChanged(data))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_autocomplete")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.intellisense.handleTabComplete(self.model, self.messageText, self.intellisense.getLastTabCompleteIndex() + 1)
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_autocomplete_back")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.intellisense.handleTabComplete(self.model, self.messageText, self.intellisense.getLastTabCompleteIndex() - 1)
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_textedit_up")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.handleSelectSentMessage(self.unk1cc - 1)
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_textedit_down")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.handleSelectSentMessage(self.unk1cc + 1)
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("button.reopen_keyboard")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    if not self.model.isKeyboardActive():
      self.unk1a8()
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_cancel")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    if self.getInputMode() != 2 or not self.keyboardWasActive:
      self.model.leaveScreen()
    self.model.resetInput()
    self.unk1b8()
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("button.hide_chat")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.model.toggleChatMute()
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("button.send_message")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.sendChatMessage()
    self.intellisense.updateIntellisense(self.model, self.messageText)
    self.intellisense.resetTabCompleteProgress()
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("button.keyboard_toggle")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    if self.keyboardWasActive:
      self.model.resetInput()
      self.unk1b8()
    elif not self.model.isKeyboardActive():
      self.unk1a8()
    UiViewRequest(1))

proc registerBindings(self: ChatScreenController) {.impl: "chatscreencontroller_registerBindings".} =
  let self {.cursor.} = self
  self.bindForCollection(bindingHash("auto_complete"), bindingHash("#get_grid_size"), proc (index: int32, name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    let size = bag.propInt("#grid_number_size", 0)
    if size != self.intellisense.getAutoCompleteGridSize():
      self.needsLayoutUpdate = true
    self.intellisense.setAutoCompleteGridSize(size))
  self.bindString(bindingHash("#text_box_text"), proc (): string {.closure, raises: [].} =
    self.messageText, bindAlways)
  self.bindBool(bindingHash("#chat_visible"), proc (): bool {.closure, raises: [].} =
    self.intellisense.getIntellisenseMessages().len == 0, bindAlways)
  self.bindBool(bindingHash("#keyboard_being_used"), proc (): bool {.closure, raises: [].} =
    self.model.isKeyboardActive(), bindAlways)
  self.bindBool(bindingHash("#keyboard_not_being_used"), proc (): bool {.closure, raises: [].} =
    not self.model.isKeyboardActive(), bindAlways)
  self.bindBool(bindingHash("#send_button_visible"), proc (): bool {.closure, raises: [].} =
    self.messageText.len != 0 and self.model.canInteractWhileKeyboardIsOpen(), bindAlways)
  self.bindBool(bindingHash("#buttons_visible"), proc (): bool {.closure, raises: [].} =
    self.getInputMode() != 3, bindAlways)
  self.bindIntForCollection(bindingHash("auto_complete"), bindingHash("#auto_complete_item"), proc (index: int32): int32 {.closure, raises: [].} =
    self.intellisense.getAutoCompleteItemId(index), bindAlwaysAt)
  self.bindStringForCollection(bindingHash("auto_complete"), bindingHash("#auto_complete_text"), proc (index: int32): string {.closure, raises: [].} =
    self.intellisense.getAutoCompleteText(index), bindAlwaysAt)
  self.bindIntForCollection(bindingHash("auto_complete"), bindingHash("#auto_complete_dimension"), proc (index: int32): int32 {.closure, raises: [].} =
    int32(self.intellisense.getAutoCompleteMessages().len), bindAlwaysAt)

proc onOpen(self: ChatScreenController) {.impl: "chatscreencontroller_onOpen".} =
  self.controlFactoryDestroyAllCallback("messages_factory")
  for message in self.model.getGuiMessageList():
    self.handleChatMessage(message.getString())
  ScreenController_onOpen(self)

proc handleChatMessage(self: ChatScreenController, message: string) {.impl: "chatscreencontroller_handleChatMessage".} =
  let bag = newUIPropertyBag()
  bag.setProp("name", "message")
  bag.setProp("#text", message)
  self.controlFactoryCreateCallback("messages_factory", bag)

proc handleGameEventNotification(self: ChatScreenController, notification: UiGameEventNotification) {.impl: "chatscreencontroller_handleGameEventNotification".} =
  if int32(notification) == 4:
    let message = self.model.getLastChatMessage()
    if message.len != 0:
      self.handleChatMessage(message)
  ScreenController_handleGameEventNotification(self, notification)

proc tick(self: ChatScreenController): uint32 {.impl: "chatscreencontroller_tick".} =
  let active = self.model.isKeyboardActive()
  var flags = uint32(self.keyboardWasActive != active)
  if flags != 0:
    self.keyboardWasActive = active
  if self.needsLayoutUpdate or self.intellisense.getNeedsLayoutUpdate():
    self.needsLayoutUpdate = false
    self.intellisense.setNeedsLayoutUpdate(false)
    flags = flags or 4
  if self.intellisenseDirty:
    self.intellisense.resetTabCompleteProgress()
    self.intellisense.updateIntellisense(self.model, self.messageText)
    self.intellisenseDirty = false
  if self.sendRequested:
    self.sendChatMessage()
    self.sendRequested = false
  flags

proc isKeyboardActive(self: ChatScreenController): bool {.impl: "chatscreencontroller_isKeyboardActive".} =
  self.model.isKeyboardActive()

proc sendChatMessage(self: ChatScreenController) {.impl: "chatscreencontroller_sendChatMessage".} =
  if self.messageText.len == 0:
    return
  if self.messageText[0] == '/':
    discard self.model.executeCommand(self.messageText)
    self.model.leaveScreen()
  else:
    self.model.sendChatMessage(self.messageText)
  while ChatScreenController.mSentMessages.len > 100:
    ChatScreenController.mSentMessages.delete(0)
  ChatScreenController.mSentMessages.add(self.messageText)
  self.unk1cc = int32(ChatScreenController.mSentMessages.len)
  self.messageText = ""
  if self.model.isKeyboardEnabled():
    self.model.updateTextBoxText(self.messageText)

proc setViewCommand(self: ChatScreenController, command: var ScreenViewCommand) {.impl: "chatscreencontroller_setViewCommand".} =
  self.unk1a8 = command.showKeyboard
  self.unk1b8 = command.hideKeyboard

proc showKeyboard(self: ChatScreenController) {.impl: "chatscreencontroller_showKeyboard".} =
  if not self.model.isKeyboardActive():
    self.unk1a8()

proc hideKeyboard(self: ChatScreenController) {.impl: "chatscreencontroller_hideKeyboard".} =
  self.model.resetInput()
  self.unk1b8()

proc isSendButtonVisible(self: ChatScreenController): bool {.impl: "chatscreencontroller_isSendButtonVisible".} =
  if self.messageText.len == 0:
    return false
  self.model.canInteractWhileKeyboardIsOpen()

proc handleSelectSentMessage(self: ChatScreenController, index: int32) {.impl: "chatscreencontroller_handleSelectSentMessage".} =
  let size = int32(ChatScreenController.mSentMessages.len)
  var clamped = index
  if size <= clamped:
    clamped = size
  var selected = 0'i32
  if -1 < clamped:
    selected = clamped
  self.unk1cc = selected
  if selected == size:
    self.messageText = ""
  else:
    self.messageText = ChatScreenController.mSentMessages[selected]
  self.model.updateTextBoxText(self.messageText)
  self.intellisense.updateIntellisense(self.model, self.messageText)

proc destruct(self: ChatScreenController) {.impl: "chatscreencontroller_destruct".} =
  self.intellisense.destruct()
  MinecraftScreenController_destruct(self)
