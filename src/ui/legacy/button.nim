import api

proc setDefaultColors(self: Button) =
  let normal = cast[float32](0x3f60e0e2'u32)
  let grey = cast[float32](0x3f20a0a1'u32)
  self.color = Color(r: normal, g: normal, b: normal, a: 1.0'f32)
  self.selectedColor = Color(r: 1.0'f32, g: 1.0'f32, b: grey, a: 1.0'f32)
  self.disabledColor = Color(r: grey, g: grey, b: grey, a: 1.0'f32)

proc construct(self: Button, id: int32, msg: string, toggle: bool) {.impl: "button_construct".} =
  construct(GuiElement(self), true, true, 0, 0, 200, 0x18)
  self.unk2e = false
  self.setDefaultColors()
  self.id = id
  self.toggle = toggle
  self.pressed = false
  self.overrideScreenRendering = false
  self.msg = if msg.len == 0: "" else: I18n.get(msg)

proc construct(self: Button, id: int32, x: int32, y: int32, msg: string) {.impl: "button_constructV2".} =
  construct(GuiElement(self), true, true, x, y, 200, 0x18)
  self.unk2e = false
  self.setDefaultColors()
  self.id = id
  self.toggle = false
  self.pressed = false
  self.overrideScreenRendering = false
  self.msg = if msg.len == 0: "" else: I18n.get(msg)

proc construct(self: Button, id: int32, x: int32, y: int32, width: int32, height: int32, msg: string, toggle: bool) {.impl: "button_constructV3".} =
  construct(GuiElement(self), true, true, x, y, width, height)
  self.unk2e = false
  self.setDefaultColors()
  self.id = id
  self.toggle = toggle
  self.pressed = false
  self.overrideScreenRendering = false
  self.msg = if msg.len == 0: "" else: I18n.get(msg)

proc render(self: Button, game: MinecraftGame, x: int32, y: int32) {.impl: "button_render".} =
  if not self.visible:
    return
  if self.isSelected() and game.useController():
    self.drawSelected(int32(not self.unk2e))
  if self.unk2e and self.pressed:
    self.drawPressed(int32(not self.unk2e))
  if not self.unk2e:
    self.renderBg(game, x, y)
  self.renderFace(game, x, y)

proc drawPressed(self: Button, a0: int32) {.impl: "button_drawPressed".} =
  var renderer = initScreenRenderer()
  renderer.drawRect(self.x + 3, self.y + 3, a0 - 3 + self.x + self.width, a0 - 3 + self.y + self.height, Color.WHITE, 1)

proc released(self: Button, x: int32, y: int32) {.impl: "button_released".} =
  if not self.toggle:
    self.pressed = false

proc clicked(self: Button, game: MinecraftGame, x: int32, y: int32): bool {.impl: "button_clicked".} =
  self.active and x >= self.x and y >= self.y and x < self.x + self.width and y < self.y + self.height

proc setPressed(self: Button, pressed: bool) {.impl: "button_setPressed".} =
  self.pressed = pressed

proc setPressed(self: Button) {.impl: "button_setPressedV2".} =
  self.pressed = not self.pressed

proc getYImage(self: Button, hovered: bool): int32 {.impl: "button_getYImage".} =
  if not self.active:
    return 0
  int32(hovered) + 1

proc renderFace(self: Button, game: MinecraftGame, x: int32, y: int32) {.impl: "button_renderFace".} =
  let font = game.getFont()
  var renderer = initScreenRenderer()
  if not self.active:
    renderer.drawCenteredString(font, self.msg, self.width div 2 + self.x, (self.height - 8) div 2 + self.y, self.disabledColor)
    return
  var lit = true
  if x < self.x or y < self.y or self.width + self.x <= x or self.height + self.y <= y:
    lit = self.toggle
  let centerX = self.width div 2 + self.x
  var textY = (self.height - 8) div 2 + self.y
  if self.pressed and lit:
    textY += 1
    renderer.drawCenteredString(font, self.msg, centerX, textY, self.selectedColor)
  else:
    renderer.drawCenteredString(font, self.msg, centerX, textY, self.color)

proc hovered(self: Button, game: MinecraftGame, x: int32, y: int32): bool {.impl: "button_hovered".} =
  var inside = x >= self.x and y >= self.y and x < self.x + self.width and y < self.y + self.height
  if not inside:
    inside = self.toggle
  inside and self.pressed

proc renderBg(self: Button, game: MinecraftGame, x: int32, y: int32) {.impl: "button_renderBg".} =
  var lit = true
  if not self.isSelected():
    if x < self.x or y < self.y or self.x + self.width <= x or self.y + self.height <= y:
      lit = self.toggle
    lit = lit and self.pressed
  let v = self.getYImage(lit) * 0x14 + 0x2e
  var renderer = initScreenRenderer()
  renderer.blit(ScreenRenderer.guiTex, self.x, self.y, 0, v, self.width div 2, self.height, 0, 0x14, nil)
  let half = self.width div 2
  renderer.blit(ScreenRenderer.guiTex, self.x + half, self.y, 200 - half, v, half, self.height, 0, 0x14, nil)

proc isInside(self: Button, x: int32, y: int32): bool {.impl: "button_isInside".} =
  x >= self.x and y >= self.y and x < self.x + self.width and y < self.y + self.height

proc getWidth(self: Button, game: MinecraftGame, text: string, a2: int32): int32 {.impl: "button_getWidth".} =
  result = 0x42
  if game != nil:
    let width = game.getFont().getLineLength(text, 1.0'f32, false) + 10
    if 0x41 < width:
      result = width
    if a2 < width:
      result = a2

proc setMsg(self: Button, msg: string) {.impl: "button_setMsg".} =
  self.msg = if msg.len == 0: "" else: I18n.get(msg)

proc isPressed(self: Button, x: int32, y: int32): bool {.impl: "button_isPressed".} =
  self.pressed and x >= self.x and y >= self.y and x < self.x + self.width and y < self.y + self.height

proc setOverrideScreenRendering(self: Button, value: bool) {.impl: "button_setOverrideScreenRendering".} =
  self.overrideScreenRendering = value

proc isOveridingScreenRendering(self: Button): bool {.impl: "button_isOveridingScreenRendering".} =
  self.overrideScreenRendering

proc pointerReleased(self: Button, game: MinecraftGame, x: int32, y: int32) {.impl: "button_pointerReleased".} =
  discard

proc destruct(self: Button) {.impl: "button_destruct".} =
  self.msg = ""
  GuiElement_destruct(self)
