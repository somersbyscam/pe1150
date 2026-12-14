import std/strutils
import api
import ui/controllers/screenproperties

proc construct(self: CreditsScreenController, model: MinecraftScreenModel, callback: proc () {.closure, raises: [].}) {.impl: "creditsscreencontroller_construct".} =
  let self {.cursor.} = self
  let model {.cursor.} = model
  construct(MinecraftScreenController(self), model)
  self.callback = callback
  self.unk1b8 = false
  self.registerAnimationEventHandler(int16(self.getNameId("scroll_end")), proc (): UiViewRequest {.closure, raises: [].} =
    let bag = newUIPropertyBag()
    bag.setProp("name", "fade_out_image")
    bag.setProp("control_id", "fade_out_image")
    self.controlFactoryCreateCallback("credits_factory", bag)
    UiViewRequest(1))
  self.registerAnimationEventHandler(int16(self.getNameId("credits_end")), proc (): UiViewRequest {.closure, raises: [].} =
    self.model.leaveScreen()
    UiViewRequest(8))
  self.registerEventHandlers()

proc registerEventHandlers(self: CreditsScreenController) {.impl: "creditsscreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  self.registerButtonClickHandler(int16(self.getNameId("button.show_skip")), proc (event: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    let bag = newUIPropertyBag()
    bag.setProp("name", "skip_button")
    bag.setProp("control_id", "skip_button")
    bag.setProp("exclusive", true)
    self.controlFactoryCreateCallback("credits_factory", bag)
    UiViewRequest(1))

proc onOpen(self: CreditsScreenController) {.impl: "creditsscreencontroller_onOpen".} =
  let self {.cursor.} = self
  if self.unk1b8:
    return
  var random: Random
  construct(random)
  let placeholder = "XXXXXXXX"

  let marker = ColorFormat.WHITE & ColorFormat.OBFUSCATED & ColorFormat.GREEN & ColorFormat.AQUA
  let lines = self.model.readEndPoem()
  self.createCreditsFromFile(lines, proc (line: var string) {.closure, raises: [].} =
    Util.stringReplace(line, "PLAYERNAME", self.model.getPlayerName(), -1)
    var position = line.find(marker, 0)
    while position != -1:
      let markerLen = marker.len
      var text = ColorFormat.WHITE & ColorFormat.OBFUSCATED
      var extra = 0'u32
      if placeholder.len != 3:
        extra = random.genrand_int32() mod uint32(placeholder.len - 3)
      text.add placeholder.substr(0, int(extra + 3) - 1)
      text.add ColorFormat.RESET
      line = line.substr(0, position - 1) & text & line.substr(position + markerLen)
      position = line.find(marker, position))
  self.unk1b8 = true

proc createCreditsFromFile(self: CreditsScreenController, lines: seq[string], callback: proc (a0: var string) {.closure, raises: [].}) {.impl: "creditsscreencontroller_createCreditsFromFile".} =
  for line in lines:
    var text = line
    callback(text)
    self.createCreditsObjects(text)

proc onTerminate(self: CreditsScreenController) {.impl: "creditsscreencontroller_onTerminate".} =
  self.callback()

proc createCreditsObjects(self: CreditsScreenController, line: string) {.impl: "creditsscreencontroller_createCreditsObjects".} =
  let bag = newUIPropertyBag()
  if line.len == 0:
    bag.setProp("name", "padding")
    bag.setProp("control_id", "padding")
  else:
    bag.setProp("name", "credits_text")
    bag.setProp("control_id", "credits_text")
    bag.setProp("#credits_text", line)
  self.controlFactoryCreateCallback("credits_text_factory", bag)

proc destruct(self: CreditsScreenController) {.impl: "creditsscreencontroller_destruct".} =
  MinecraftScreenController_destruct(self)
