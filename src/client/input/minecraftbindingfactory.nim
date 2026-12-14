import api

proc areaBinding(self: MinecraftBindingFactory, index: int): AreaBinding =
  let self {.cursor.} = self
  result = proc (): RectangleArea {.closure, raises: [].} = self.areas[index]

proc onConfigChanged(self: MinecraftBindingFactory, config: Config) {.impl: "minecraftbindingfactory_onConfigChanged".} =
  let w = float32(config.getWidth())
  let h = float32(config.getHeight())
  let dpad = config.getMinecraftGame().getDpadScale()
  let b16 = dpad[].millimetersToPixels(16'f32)
  let b20 = dpad[].millimetersToPixels(20'f32)
  let bottom = (if h > w: -80'f32 else: -8'f32) + h
  let size3 = 3'f32 * b16
  let top = bottom - size3
  let left = if not config.getOptions().isLeftHanded(): 8'f32 else: (-8'f32 + w) - size3
  self.areas[1] = initRectangleArea(left, top, size3 + left, bottom, true)
  self.areas[6] = initRectangleArea(0'f32, 0'f32, float32(config.getWidth()), float32(config.getHeight()), true)
  let cx = left + b16
  let dbl = b16 + b16
  let rx = left + dbl
  self.areas[7] = initRectangleArea(cx, top, rx, bottom, true)
  let cx2 = cx + b20
  let ty = top + b20
  self.areas[11] = initRectangleArea(cx, top, cx2, ty, true)
  self.areas[10] = initRectangleArea(cx, top, cx2, ty + b16, true)
  let lx2 = left + b20
  self.areas[18] = initRectangleArea(left, top, lx2, ty, true)
  let rx2 = rx + b20
  self.areas[19] = initRectangleArea(rx, top, rx2, ty, true)
  let my = top + b16
  let my2 = my + b20
  self.areas[25] = initRectangleArea(cx, my, cx2, my2, true).grow(0.1'f32 * b16)
  let dy = dbl + top
  self.areas[12] = initRectangleArea(cx, dy, cx2, b20 + dy, true)
  self.areas[8] = initRectangleArea(left, my, lx2, my2, true)
  self.areas[9] = initRectangleArea(rx, my, rx2, my2, true)
  self.areas[3] = self.areas[25].grow(b16 * 1.1'f32)
  let leftHanded = config.getOptions().isLeftHanded()
  let screenWidth = float32(config.getWidth())
  let edge = if leftHanded: float32(config.getWidth()) - self.areas[12].x0 else: self.areas[12].x1
  let span = screenWidth + edge * -2'f32
  let halfSpan = span * 0.5'f32
  let w2 = float32(config.getWidth())
  var toolbar = initRectangleArea()
  if halfSpan > 0'f32:
    let l = (w2 - span) * 0.5'f32
    let t = float32(config.getHeight()) + -23'f32
    let r = (w2 + span) * 0.5'f32
    let b = float32(config.getHeight()) + -3'f32
    toolbar = initRectangleArea(l, t, r, b, true)
  else:
    let l = w2 * 0.5'f32
    let t = float32(config.getHeight()) + -23'f32
    let b = float32(config.getHeight()) + -3'f32
    toolbar = initRectangleArea(l, t, l, b, true)
  toolbar = config.getMinecraftGame().getGuiData().setTouchToolbarArea(toolbar)
  if config.getOptions().isLeftHanded():
    self.areas[3].x0 = (if toolbar.x1 > self.areas[3].x0: toolbar.x1 else: self.areas[3].x0)
  else:
    self.areas[3].x1 = (if toolbar.x0 < self.areas[3].x1: toolbar.x0 else: self.areas[3].x1)
  discard config.getOptions()
  let safeZone = Options.mOptions[OptionID.safeZone].getFloat()
  let margin = config.getGuiScale() * -4'f32 + 3'f32
  let toolbarTop = toolbar.y0
  let screenHeight = float32(config.getHeight())
  var turnBottom = (1'f32 - safeZone) * -0.5'f32
  turnBottom = turnBottom * screenHeight
  turnBottom = turnBottom + toolbarTop
  turnBottom = turnBottom + margin
  self.areas[2] = initRectangleArea(0'f32, 0'f32, float32(config.getWidth()), turnBottom, true)
  let p10 = dpad[].millimetersToPixels(10'f32)
  let scaled = GuiData.getGuiScale() * 18'f32
  let s = if scaled < p10: scaled else: p10
  let e = 4'f32 + s
  var px = (w - e) * 0.5'f32
  let hasBack = AppPlatform.singleton().hasHardwareBackButton()
  if not hasBack:
    self.areas[15] = initRectangleArea(px, 4'f32, s + px, e, true)
    px = px - e
  let j20 = dpad[].millimetersToPixels(20'f32)
  let halfJump = 0.5'f32 * j20
  let jumpMargin = -4'f32 + halfJump
  let jx = if not config.getOptions().isLeftHanded(): (w - j20) - jumpMargin else: jumpMargin
  let centerX = 0.5'f32 * w
  let jb = (20'f32 + h) - j20
  let jt = jb - j20
  self.areas[17] = initRectangleArea(jx, jt, jx + j20, jb, true).scale(1.1'f32)
  self.areas[7] = self.areas[17]
  self.areas[4] = self.areas[17].scale(2'f32)
  self.areas[5] = initRectangleArea()
  self.areas[13] = self.areas[17].translate(0'f32, -0.85'f32 * j20).scale(0.8'f32)
  self.areas[14] = self.areas[17].translate(0'f32, 0.85'f32 * j20).scale(0.8'f32)
  if config.getOptions().getSwapJumpAndSneak():
    let saved = self.areas[17]
    self.areas[17] = self.areas[25]
    self.areas[25] = saved
    self.areas[17] = self.areas[17].scale(0.9'f32)
    self.areas[25] = self.areas[25].translate(0'f32, halfJump)
    self.areas[13] = self.areas[13].translate(0'f32, halfJump)
    self.areas[14] = self.areas[14].translate(0'f32, j20 * -0.5'f32)
    self.areas[5] = self.areas[4]
    self.areas[4] = initRectangleArea()
  let c10 = dpad[].millimetersToPixels(10'f32)
  let scaled2 = GuiData.getGuiScale() * 18'f32
  let s2 = if scaled2 < c10: scaled2 else: c10
  self.areas[16] = initRectangleArea(px, 4'f32, s2 + px, s2 + 4'f32, true)
  let interactY = GuiData.getGuiScale() * -34'f32 + h
  self.creativeInteractPoint = Vec2(x: centerX, y: interactY)
  let interactY2 = GuiData.getGuiScale() * -17'f32 + interactY
  self.interactPoint = Vec2(x: centerX, y: interactY2)
  let button = if hasBack: self.areas[16] else: self.areas[15]
  let buttonHeight = button.y1 - button.y0
  let below = button.y1 + buttonHeight
  let buttonLeft = button.x0 + -2'f32
  let ex = if not config.getOptions().isLeftHanded(): buttonLeft else: 8'f32
  self.areas[20] = initRectangleArea(ex, -2'f32 + below, (2'f32 + buttonHeight) + ex, buttonHeight * 5'f32 + below, true)
  let p32 = dpad[].millimetersToPixels(32'f32)
  let halfPaddle = 0.5'f32 * p32
  let py = (h - p32) + -40'f32
  let paddleLeft = 0.09999999403953552'f32 * w - halfPaddle
  let pyb = py + p32
  self.areas[23] = initRectangleArea(paddleLeft, py, paddleLeft + p32, pyb, true)
  self.areas[24] = self.areas[23].grow(halfPaddle)
  let paddleRight = w * 0.9'f32 - halfPaddle
  self.areas[21] = initRectangleArea(paddleRight, py, p32 + paddleRight, pyb, true)
  self.areas[22] = self.areas[21].grow(halfPaddle)

proc construct(self: MinecraftBindingFactory, inputHandler: MinecraftInputHandler) {.impl: "minecraftbindingfactory_construct".} =
  self.inputHandler = inputHandler
  for i in 0 ..< self.areas.len:
    construct(self.areas[i])
  construct(self.mobEffectsArea)
  construct(self.toastArea)
  self.creativeInteractPoint = Vec2(x: 0, y: 0)
  self.interactPoint = Vec2(x: 0, y: 0)

proc destruct(self: MinecraftBindingFactory) {.impl: "minecraftbindingfactory_destruct".} =
  BindingFactory_destruct(self)

proc getBooleanBinding(self: MinecraftBindingFactory, name: string): BooleanBinding {.impl: "minecraftbindingfactory_getBooleanBinding".} =
  let self {.cursor.} = self
  case name
  of "binding.bool.true":
    result = proc (): bool {.closure, raises: [].} = true
  of "binding.bool.can_interact":
    let handler {.cursor.} = self.inputHandler
    result = proc (): bool {.closure, raises: [].} = handler.canInteract()
  of "binding.bool.can_paddle":
    let handler {.cursor.} = self.inputHandler
    result = proc (): bool {.closure, raises: [].} = handler.canPaddle()
  of "binding.bool.is_moving_forward":
    let handler {.cursor.} = self.inputHandler
    result = proc (): bool {.closure, raises: [].} = handler.isMovingForward()
  of "binding.bool.show_boat_exit":
    let handler {.cursor.} = self.inputHandler
    result = proc (): bool {.closure, raises: [].} = handler.showBoatExit()
  of "binding.bool.sneaking":
    result = proc (): bool {.closure, raises: [].} = self.inputHandler.sneaking and self.inputHandler.sneakButtonVisible
  of "binding.bool.not_sneaking":
    result = proc (): bool {.closure, raises: [].} = not self.inputHandler.sneaking and self.inputHandler.sneakButtonVisible
  of "binding.bool.show_jump_button":
    result = proc (): bool {.closure, raises: [].} = self.inputHandler.jumpButtonVisible
  of "binding.bool.mobeffects":
    result = proc (): bool {.closure, raises: [].} = self.inputHandler.mobEffects
  of "binding.bool.toast":
    result = proc (): bool {.closure, raises: [].} = self.inputHandler.hasToast()
  else:
    result = proc (): bool {.closure, raises: [].} = false

proc getStringBinding(self: MinecraftBindingFactory, name: string): StringBinding {.impl: "minecraftbindingfactory_getStringBinding".} =
  case name
  of "binding.string.interact_text":
    let handler {.cursor.} = self.inputHandler
    result = proc (): string {.closure, raises: [].} = handler.getInteractText()
  of "binding.string.boat_exit_text":
    let handler {.cursor.} = self.inputHandler
    result = proc (): string {.closure, raises: [].} = handler.getBoatExitText()
  else:
    result = proc (): string {.closure, raises: [].} = ""

proc getPointBinding(self: MinecraftBindingFactory, name: string): PointBinding {.impl: "minecraftbindingfactory_getPointBinding".} =
  let self {.cursor.} = self
  if name == "binding.point.interact":
    result = proc (): Vec2 {.closure, raises: [].} =
      if self.inputHandler.creativeMode: self.creativeInteractPoint
      else: self.interactPoint
  else:
    result = proc (): Vec2 {.closure, raises: [].} = Vec2(x: 0, y: 0)

proc getAreaBinding(self: MinecraftBindingFactory, name: string): AreaBinding {.impl: "minecraftbindingfactory_getAreaBinding".} =
  let self {.cursor.} = self
  const rows = [
    ("binding.area.turn_interact", 2), ("binding.area.dpad_no_turn_interact", 3), ("binding.area.disable_jump", 4),
    ("binding.area.disable_sneak", 5), ("binding.area.gui_passthrough", 6), ("binding.area.changing_flight_height", 7),
    ("binding.area.move_left", 8), ("binding.area.move_right", 9), ("binding.area.move_up", 11),
    ("binding.area.move_up_invisible", 10), ("binding.area.move_down", 12), ("binding.area.ascend", 13),
    ("binding.area.descend", 14), ("binding.area.pause", 15), ("binding.area.chat", 16), ("binding.area.jump", 17),
    ("binding.area.move_up_left", 18), ("binding.area.move_up_right", 19), ("binding.area.player_effects", 20),
    ("binding.area.paddle_right", 21), ("binding.area.paddle_right_border", 22), ("binding.area.paddle_left", 23),
    ("binding.area.paddle_left_border", 24), ("binding.area.sneak", 25)]
  if name == "binding.area.mobeffects":
    return proc (): RectangleArea {.closure, raises: [].} = self.mobEffectsArea
  if name == "binding.area.toast":
    return proc (): RectangleArea {.closure, raises: [].} = self.toastArea
  for row in rows:
    if row[0] == name:
      return self.areaBinding(row[1])
  self.areaBinding(0)
