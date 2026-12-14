import api
import game/components/componentstypes
import ui/controllers/containerevents
import ui/controllers/screenproperties

proc construct(self: AddExternalServerScreenController, model: MinecraftScreenModel, serverId: int32) {.impl: "addexternalserverscreencontroller_construct".} =
  construct(MinecraftScreenController(self), model)
  self.serverName = ""
  self.serverAddress = ""
  self.serverId = serverId
  self.unk1a8 = int32(serverId >= 0)
  let info = self.model.getExternalServerInfo(serverId)
  self.serverName = info.name
  self.serverAddress = info.address
  self.serverPort = if info.port > 0: info.port else: int32(SharedConstants.NetworkDefaultGamePort)
  self.registerEventHandlers()
  self.registerBindings()
  self.unk1ac = self.serverName.len != 0 and self.serverAddress.len != 0 and self.serverPort > 0
  if not RakNet.nonNumericHostString(cstring(self.serverAddress)):
    self.unk1ac = self.unk1ac and Util.isValidIP(self.serverAddress, true, true)

proc registerEventHandlers(self: AddExternalServerScreenController) {.impl: "addexternalserverscreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  self.registerButtonClickHandler(int16(self.getNameId("button.play_button")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.saveFormDataThen(proc () {.closure, raises: [].} =
      self.model.startExternalNetworkWorld(self.serverName, self.serverAddress, self.serverPort))
    UiViewRequest(8))
  self.registerButtonClickHandler(int16(self.getNameId("button.remove_button")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.removeServer()
    UiViewRequest(8))
  self.registerButtonClickHandler(int16(self.getNameId("button.save_button")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.saveFormDataThen(proc () {.closure, raises: [].} =
      self.model.leaveScreen())
    UiViewRequest(8))
  self.registerTextEditChangedEventHandler(int16(self.getNameId("#name_text_box")), proc (data: var TextEditScreenEventData, a1: int32): UiViewRequest {.closure, raises: [].} =
    self.serverName = bagTextEditValue(data.propertyBag())
    discard self.validateFormData()
    UiViewRequest(1))
  self.registerTextEditFinishedEventHandler(int16(self.getNameId("#name_text_box")), proc (data: var TextEditScreenEventData, a1: int32): UiViewRequest {.closure, raises: [].} =
    self.serverName = Util.stringTrim(bagTextEditValue(data.propertyBag()))
    discard self.validateFormData()
    UiViewRequest(1))
  self.registerTextEditChangedEventHandler(int16(self.getNameId("#ip_text_box")), proc (data: var TextEditScreenEventData, a1: int32): UiViewRequest {.closure, raises: [].} =
    self.serverAddress = bagTextEditValue(data.propertyBag())
    discard self.validateFormData()
    UiViewRequest(1))
  self.registerTextEditFinishedEventHandler(int16(self.getNameId("#ip_text_box")), proc (data: var TextEditScreenEventData, a1: int32): UiViewRequest {.closure, raises: [].} =
    self.serverAddress = Util.stringTrim(bagTextEditValue(data.propertyBag()))
    discard self.validateFormData()
    UiViewRequest(1))
  self.registerTextEditChangedEventHandler(int16(self.getNameId("#port_text_box")), proc (data: var TextEditScreenEventData, a1: int32): UiViewRequest {.closure, raises: [].} =
    self.serverPort = cStrtol0(bagTextEditValue(data.propertyBag()))
    discard self.validateFormData()
    UiViewRequest(1))
  self.registerTextEditFinishedEventHandler(int16(self.getNameId("#port_text_box")), proc (data: var TextEditScreenEventData, a1: int32): UiViewRequest {.closure, raises: [].} =
    self.serverPort = cStrtol0(Util.stringTrim(bagTextEditValue(data.propertyBag())))
    discard self.validateFormData()
    UiViewRequest(1))

proc registerBindings(self: AddExternalServerScreenController) {.impl: "addexternalserverscreencontroller_registerBindings".} =
  let self {.cursor.} = self
  self.bindString(initStringHash("#name_text_box_content"), proc (): string {.closure, raises: [].} = self.serverName, always)
  self.bindString(initStringHash("#ip_text_box_content"), proc (): string {.closure, raises: [].} = self.serverAddress, always)
  self.bindString(initStringHash("#port_text_box_content"), proc (): string {.closure, raises: [].} = $self.serverPort, always)
  self.bindString(initStringHash("#title_text"), proc (): string {.closure, raises: [].} =
    if self.unk1a8 == 0: "addExternalServerScreen.addTitle" else: "addExternalServerScreen.editTitle", always)
  self.bindBool(initStringHash("#play_button_enabled"), proc (): bool {.closure, raises: [].} = self.unk1ac, always)
  self.bindBool(initStringHash("#play_button_disabled"), proc (): bool {.closure, raises: [].} = not self.unk1ac, always)
  self.bindBool(initStringHash("#save_button_enabled"), proc (): bool {.closure, raises: [].} = self.unk1ac, always)
  self.bindBool(initStringHash("#save_button_disabled"), proc (): bool {.closure, raises: [].} = not self.unk1ac, always)

proc validateFormData(self: AddExternalServerScreenController): uint32 {.impl: "addexternalserverscreencontroller_validateFormData".} =
  self.unk1ac = self.serverName.len != 0 and self.serverAddress.len != 0 and self.serverPort > 0
  if not RakNet.nonNumericHostString(cstring(self.serverAddress)):
    self.unk1ac = self.unk1ac and Util.isValidIP(self.serverAddress, true, true)
  1

proc destruct(self: AddExternalServerScreenController) {.impl: "addexternalserverscreencontroller_destruct".} =
  MinecraftScreenController_destruct(self)

proc addStaticScreenVars(self: AddExternalServerScreenController, vars: var JsonValue) {.impl: "addexternalserverscreencontroller_addStaticScreenVars".} =
  vars.mget("$edit_mode") = toJson(self.unk1a8 == 1)

proc saveFormDataThen(self: AddExternalServerScreenController, callback: proc () {.closure, raises: [].}) {.impl: "addexternalserverscreencontroller_saveFormDataThen".} =
  if self.unk1a8 == 0:
    if not self.model.addExternalServer(self.serverName, self.serverAddress, self.serverPort):
      self.displayStandardModalPopup("addExternalServerScreen.addServer", "addExternalServerScreen.alreadyAdded", ModalScreenButtonMode(1), proc (accepted: bool) {.closure, raises: [].} = discard)
      return
  else:
    self.model.editExternalServer(self.serverId, self.serverName, self.serverAddress, self.serverPort)
  callback()

proc exitScreen(self: AddExternalServerScreenController) {.impl: "addexternalserverscreencontroller_exitScreen".} =
  self.model.leaveScreen()

proc removeServer(self: AddExternalServerScreenController) {.impl: "addexternalserverscreencontroller_removeServer".} =
  let self {.cursor.} = self
  self.displayStandardModalPopup("addExternalServerScreen.removeButtonLabel", "addExternalServerScreen.removeConfirmation", ModalScreenButtonMode(0), proc (accepted: bool) {.closure, raises: [].} =
    if accepted:
      self.model.removeExternalServer(self.serverId)
      self.model.leaveScreen())

proc joinWorld(self: AddExternalServerScreenController) {.impl: "addexternalserverscreencontroller_joinWorld".} =
  self.model.startExternalNetworkWorld(self.serverName, self.serverAddress, self.serverPort)
