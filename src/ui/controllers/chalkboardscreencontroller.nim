import api
import ui/controllers/screenproperties
import game/components/componentstypes

proc construct(self: ChalkboardScreenController, model: MinecraftScreenModel, pos: BlockPos) {.impl: "chalkboardscreencontroller_construct".} =
  construct(MinecraftScreenController(self), model)
  self.pos = pos
  self.text = ""
  let board = ChalkboardBlockEntity(self.model.getBlockEntity(self.pos, BlockEntityType(0x14)))
  if board != nil:
    self.text = board.getText()
  self.registerEventHandlers()
  self.registerBindings()

proc getChalkboard(self: ChalkboardScreenController): ChalkboardBlockEntity {.impl: "chalkboardscreencontroller_getChalkboard".} =
  ChalkboardBlockEntity(self.model.getBlockEntity(self.pos, BlockEntityType(0x14)))

proc registerEventHandlers(self: ChalkboardScreenController) {.impl: "chalkboardscreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  self.registerTextEditChangedEventHandler(int16(self.getNameId("#text_box_name")), proc (data: var TextEditScreenEventData, a1: int32): UiViewRequest {.closure, raises: [].} =
    let bag = data.propertyBag()
    let field = bag.getString("#property_field", "")
    self.text = bag.getString(field, "")
    let board = ChalkboardBlockEntity(self.model.getBlockEntity(self.pos, BlockEntityType(0x14)))
    if board != nil:
      board.setText(self.text)
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("button.set_text")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    let board = ChalkboardBlockEntity(self.model.getBlockEntity(self.pos, BlockEntityType(0x14)))
    if board != nil:
      board.setText(self.text)
    UiViewRequest(8))

proc registerBindings(self: ChalkboardScreenController) {.impl: "chalkboardscreencontroller_registerBindings".} =
  let self {.cursor.} = self
  self.bindString(StringHash(hash: 0x5df25b83'u32), proc (): string {.closure, raises: [].} = self.text, proc (): bool {.closure, raises: [].} = true)

proc destruct(self: ChalkboardScreenController) {.impl: "chalkboardscreencontroller_destruct".} =
  self.model.sendBlockEntityUpdatePacket(self.pos)
  MinecraftScreenController_destruct(self)

proc isStillValid(self: ChalkboardScreenController): bool {.impl: "chalkboardscreencontroller_isStillValid".} =
  if self.model.isPlayerValid():
    if self.model.getBlockEntity(self.pos, BlockEntityType(0x14)) != nil:
      let range = self.model.getPickRange()
      if not (self.model.distanceSqrFromPlayerToBlockCenter(initVec3(self.pos)) > range * range):
        return true
  false

proc addStaticScreenVars(self: ChalkboardScreenController, vars: var JsonValue) {.impl: "chalkboardscreencontroller_addStaticScreenVars".} =
  var textBoxSize = newJsonArray()
  var textPanelSize = newJsonArray()
  var setButtonSize = newJsonArray()
  let textMaxLength = toJson(0xffffffff'u32)
  setButtonSize.mget(1) = toJson(28'i32)
  let board = self.model.getBlockEntity(self.pos, BlockEntityType(0x14))
  var name = "tile.chalkboard.oneByOne"
  if board == nil:
    textBoxSize.mget(0) = toJson("95%")
    textBoxSize.mget(1) = toJson("70%")
    textPanelSize.mget(0) = toJson("80%")
    textPanelSize.mget(1) = toJson("80%")
    setButtonSize.mget(0) = toJson("80%")
  else:
    let size = int32(self.model.getChalkboardType(self.pos)) and 0xff
    let width = if size == 1: 180'i32 elif size == 2: 275'i32 else: 85'i32
    let height = if size == 1: 74'i32 elif size == 2: 164'i32 else: 74'i32
    textBoxSize.mget(0) = toJson($width & "px")
    textBoxSize.mget(1) = toJson($height & "px")
    textPanelSize.mget(0) = toJson($(width + 26) & "px")
    textPanelSize.mget(1) = toJson($(height + 64) & "px")
    let first = textBoxSize.mget(0)
    setButtonSize.mget(0) = first
    if size == 1:
      name = "tile.chalkboard.twoByOne"
    elif size == 2:
      name = "tile.chalkboard.threeByTwo"
  vars.mget("$text_max_length") = textMaxLength
  vars.mget("$text_box_size") = textBoxSize
  vars.mget("$text_panel_size") = textPanelSize
  vars.mget("$set_button_size") = setButtonSize
  vars.mget("$chalkboard_name") = toJson(I18n.get(name & ".name"))
  ScreenController_addStaticScreenVars(self, vars)

proc getMaxPixelWidth(self: ChalkboardScreenController, size: ChalkboardSize): int32 {.impl: "chalkboardscreencontroller_getMaxPixelWidth".} =
  let kind = int32(size) and 0xff
  if kind == 1: 180'i32 elif kind == 2: 275'i32 else: 85'i32

proc getMaxPixelHeight(self: ChalkboardScreenController, size: ChalkboardSize): int32 {.impl: "chalkboardscreencontroller_getMaxPixelHeight".} =
  let kind = int32(size) and 0xff
  if kind == 1: 74'i32 elif kind == 2: 164'i32 else: 74'i32

proc onTerminate(self: ChalkboardScreenController) {.impl: "chalkboardscreencontroller_onTerminate".} =
  let board = ChalkboardBlockEntity(self.model.getBlockEntity(self.pos, BlockEntityType(0x14)))
  if board != nil:
    self.model.triggerBoardTextUpdatedTelemetry(board)
