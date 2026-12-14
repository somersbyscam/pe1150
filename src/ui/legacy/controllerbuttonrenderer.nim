import api

func colorBits(r, g, b, a: uint32): Color =
  Color(r: cast[float32](r), g: cast[float32](g), b: cast[float32](b), a: cast[float32](a))

func defaultButtonColor(): Color =
  colorBits(0x3f6eeef0'u32, 0x3f69e9eb'u32, 0x3f69e9eb'u32, 0x3f800000'u32)

proc destruct(self: ControllerButtonRenderer) {.impl: "controllerbuttonrenderer_destruct".} =
  self.buttonColors.clear()
  self.buttonNames.clear()
  GuiElement_destruct(self)

proc construct(self: ControllerButtonRenderer, game: MinecraftGame) {.impl: "controllerbuttonrenderer_construct".} =
  construct(GuiElement(self), true, true, 0, 0, 0x18, 0x18)
  self.game = game
  self.buttonNames.mgetOrPut(0, "") = "A"
  self.buttonNames.mgetOrPut(1, "") = "B"
  self.buttonNames.mgetOrPut(2, "") = "X"
  self.buttonNames.mgetOrPut(3, "") = "Y"
  self.buttonColors.mgetOrPut(0, Color()) = colorBits(0x3eececee'u32, 0x3f53d3d5'u32, 0x3d989899'u32, 0x3f800000'u32)
  self.buttonColors.mgetOrPut(1, Color()) = colorBits(0x3f78f8fa'u32, 0x3c40c0c2'u32, 0x3c40c0c2'u32, 0x3f800000'u32)
  self.buttonColors.mgetOrPut(2, Color()) = colorBits(0'u32, 0x3ef4f4f6'u32, 0x3f800000'u32, 0x3f800000'u32)
  self.buttonColors.mgetOrPut(3, Color()) = colorBits(0x3f6cecee'u32, 0x3f66e6e8'u32, 0x3d808081'u32, 0x3f800000'u32)

proc renderStandardControllerButtons(self: ControllerButtonRenderer) {.impl: "controllerbuttonrenderer_renderStandardControllerButtons".} =
  self.renderControllerButtonA()
  self.renderControllerButtonB(10)
  self.renderControllerButtonX()
  self.renderControllerButtonY()

proc renderStandardBottomLeftABButtons(self: ControllerButtonRenderer) {.impl: "controllerbuttonrenderer_renderStandardBottomLeftABButtons".} =
  self.renderControllerButtonA()
  self.renderControllerButtonB(10)

proc renderControllerButtonX(self: ControllerButtonRenderer) {.impl: "controllerbuttonrenderer_renderControllerButtonX".} =
  let width = self.game.getUIWidth()
  let textWidth = self.game.getFont().getLineLength(I18n.get("controller.buttonTip.new"), 1.0'f32, false)
  let height = self.game.getUIHeight()
  self.renderControllerButtons((width + -0x37) - textWidth, height + -0x14, ControllerButtonRendererButtonIcon(2), I18n.get("controller.buttonTip.new"))

proc renderControllerButtonY(self: ControllerButtonRenderer) {.impl: "controllerbuttonrenderer_renderControllerButtonY".} =
  let width = self.game.getUIWidth()
  let textWidth = self.game.getFont().getLineLength(I18n.get("controller.buttonTip.edit"), 1.0'f32, false)
  let height = self.game.getUIHeight()
  self.renderControllerButtons((width + -0x14) - textWidth, height + -0x14, ControllerButtonRendererButtonIcon(3), I18n.get("controller.buttonTip.edit"))

proc renderControllerButtonA(self: ControllerButtonRenderer) {.impl: "controllerbuttonrenderer_renderControllerButtonA".} =
  let height = self.game.getUIHeight()
  self.renderControllerButtons(10, height + -0x14, ControllerButtonRendererButtonIcon(0), I18n.get("controller.buttonTip.select"))

proc renderControllerButtonB(self: ControllerButtonRenderer, offset: int32) {.impl: "controllerbuttonrenderer_renderControllerButtonB".} =
  let height = self.game.getUIHeight()
  self.renderControllerButtons(offset + 0x19, height + -0x14, ControllerButtonRendererButtonIcon(1), I18n.get("controller.buttonTip.back"))

proc renderControllerButtons(self: ControllerButtonRenderer, x: int32, y: int32, icon: ControllerButtonRendererButtonIcon, text: string) {.impl: "controllerbuttonrenderer_renderControllerButtons".} =
  if not self.game.useController():
    return
  var coords: ControllerButtonCoordinates
  let sheetX = if AppPlatform.singleton().useXboxControlHelpers(): 0xf1'i32 else: 0x71'i32
  coords.fill(sheetX, 0x73, 0xf, 0xd, 0xf, 0xd)
  var renderer = initScreenRenderer()
  renderer.blit(ScreenRenderer.spritesheetTex, x, y, coords.getSX(), coords.getSY(), coords.getW(), coords.getH(), coords.getSW(), coords.getSH(), nil)
  let font = self.game.getFont()
  let name = self.buttonNames.mgetOrPut(int32(icon), "")
  let width = coords.getW()
  let height = coords.getH()
  var color = defaultButtonColor()
  if AppPlatform.singleton().useXboxControlHelpers():
    let index = self.buttonColors.lowerBound(int32(icon))
    if index < self.buttonColors.len and self.buttonColors.keyAt(index) == int32(icon):
      color = self.buttonColors.valAt(index)
  renderer.drawString(font, name, width div 3 + x, height div 4 + y, color)
  let label = I18n.get(text)
  renderer.drawString(self.game.getFont(), label, ftoi(float32(coords.getW() + x) + 1.5'f32), ftoi(float32(y) + 3.75'f32), defaultButtonColor())

proc getButtonColor(self: ControllerButtonRenderer, icon: ControllerButtonRendererButtonIcon): Color {.impl: "controllerbuttonrenderer_getButtonColor".} =
  if AppPlatform.singleton().useXboxControlHelpers():
    let index = self.buttonColors.lowerBound(int32(icon))
    if index < self.buttonColors.len and self.buttonColors.keyAt(index) == int32(icon):
      return self.buttonColors.valAt(index)
  defaultButtonColor()

proc retrieveCoordinatesForIcon(self: ControllerButtonRenderer, icon: ControllerButtonRendererButtonIcon, coordinates: var ControllerButtonCoordinates) {.impl: "controllerbuttonrenderer_retrieveCoordinatesForIcon".} =
  let flag = if AppPlatform.singleton().useXboxControlHelpers(): 1'i32 else: 0'i32
  var sx = flag shl 7
  var sy, w, h, sw, sh: int32
  case int32(icon)
  of 4:
    sx = sx or 0x5b
    sh = 0x15; sw = 0x15; h = 0x10; w = 0x10; sy = 0x6b
  of 5, 6:
    sx = sx or (if int32(icon) == 5: 0x71'i32 else: 0x5e'i32)
    sh = 0x1b; sw = 0xd; h = 0x1b; w = 0xd; sy = 0x47
  of 7:
    sh = 0xbe; sw = 0xa0; h = 0x7d; w = 0xa5; sy = 0
  of 8:
    sx = sx or 0x5f
    sh = 9; sw = 0xc; h = 9; w = 0xc; sy = 0x3a
  of 9:
    sx = sx or 0x71
    sh = 0xd; sw = 0xf; h = 0xd; w = 0xf; sy = 0x73
  else:
    return
  coordinates.fill(sx, sy, w, h, sw, sh)

proc renderTriggerButton(self: ControllerButtonRenderer, x: int32, y: int32, icon: ControllerButtonRendererButtonIcon, text: string) {.impl: "controllerbuttonrenderer_renderTriggerButton".} =
  let controller = self.game.useController()
  if cast[uint32](int32(icon) -% 5) < 2'u32 and controller:
    var coords: ControllerButtonCoordinates
    self.retrieveCoordinatesForIcon(icon, coords)
    var renderer = initScreenRenderer()
    renderer.blit(ScreenRenderer.spritesheetTex, x, y, coords.getSX(), coords.getSY(), coords.getW(), coords.getH(), coords.getSW(), coords.getSH(), nil)
    renderer.drawString(self.game.getFont(), text, ftoi(float32(coords.getW() + x) + 1.5'f32), ftoi(float32(y) + 10.0'f32), defaultButtonColor())

proc renderJoystick(self: ControllerButtonRenderer, x: int32, y: int32, text: string) {.impl: "controllerbuttonrenderer_renderJoystick".} =
  if self.game.useController():
    var coords: ControllerButtonCoordinates
    let sheetX = if AppPlatform.singleton().useXboxControlHelpers(): 0xdf'i32 else: 0x5f'i32
    coords.fill(sheetX, 0x3a, 0xc, 9, 0xc, 9)
    var renderer = initScreenRenderer()
    renderer.blit(ScreenRenderer.spritesheetTex, x, y + 2, coords.getSX(), coords.getSY(), coords.getW(), coords.getH(), coords.getSW(), coords.getSH(), nil)
    renderer.drawString(self.game.getFont(), text, ftoi(float32(coords.getW() + x) + 1.5'f32), ftoi(float32(y) + 3.25'f32), defaultButtonColor())

proc renderInventoryCursor(self: ControllerButtonRenderer, x: int32, y: int32, force: bool) {.impl: "controllerbuttonrenderer_renderInventoryCursor".} =
  if self.game.useController() or force:
    var renderer = initScreenRenderer()
    renderer.blit(ScreenRenderer.guiTex, x, y, 0, 0x16, 0x1a, 0x1a, 0x18, 0x16, nil)

proc renderDPadIcon(self: ControllerButtonRenderer, x: int32, y: int32, text: string) {.impl: "controllerbuttonrenderer_renderDPadIcon".} =
  if self.game.useController():
    var coords: ControllerButtonCoordinates
    let sheetX = if AppPlatform.singleton().useXboxControlHelpers(): 0xdb'i32 else: 0x5b'i32
    coords.fill(sheetX, 0x6b, 0x10, 0x10, 0x15, 0x15)
    var renderer = initScreenRenderer()
    renderer.blit(ScreenRenderer.spritesheetTex, x, y, coords.getSX(), coords.getSY(), coords.getW(), coords.getH(), coords.getSW(), coords.getSH(), nil)
    renderer.drawString(self.game.getFont(), text, ftoi(float32(coords.getW() + x) + 0.2'f32), ftoi(float32(y) + 6.5'f32), defaultButtonColor())
