import api

proc construct(self: Label, game: MinecraftGame, text: string, color: Color, a3: int32, a4: int32, width: int32, a6: bool, wrap: bool) {.impl: "label_construct".} =
  construct(GuiElement(self), true, true, 0, 0, 0x18, 0x18)
  self.game = game
  self.color = color
  self.unk48 = a3
  self.unk4c = a4
  self.hasWidth = 0 < width
  self.unk51 = a6
  self.centered = false
  self.unk53 = false
  self.wrap = wrap
  self.width = width
  self.text = ""
  if text.len != 0:
    self.text = I18n.get(text)
    self.setupPositions()
  self.setupPositions()

proc render(self: Label, game: MinecraftGame, x: int32, y: int32) {.impl: "label_render".} =
  if not self.visible:
    return
  GuiElement_render(self, game, x, y)
  if not self.wrap:
    var px = float32(self.unk48 + self.x)
    if self.centered:
      px = px * -0.5'f32
    game.getFont().draw(self.text, px, float32(self.unk4c + self.y), self.color, self.unk51, nil, -1)
  else:
    game.getFont().drawWordWrap(self.text, float32(self.unk48 + self.x), float32(self.unk4c + self.y), (1.0'f32 - float32(self.unk48)) + float32(self.width), self.color, 1.0'f32, self.unk51, self.centered, false, nil)

proc setupPositions(self: Label) {.impl: "label_setupPositions".} =
  if not self.hasWidth:
    self.width = self.unk48 + self.game.getFont().getLineLength(self.text, 1.0'f32, false)
  var height: int32
  if not self.wrap:
    height = self.game.getFont().getTextHeight(self.text, 1.0'f32)
  else:
    height = self.game.getFont().getTextHeight(self.text, self.width - self.unk48, 1.0'f32, false)
  self.height = height + self.unk4c

proc setTextRaw(self: Label, text: string) {.impl: "label_setTextRaw".} =
  self.text = text
  self.setupPositions()

proc setText(self: Label, text: string) {.impl: "label_setText".} =
  self.text = I18n.get(text)
  self.setupPositions()

proc getText(self: Label): string {.impl: "label_getText".} =
  self.text

proc setWidth(self: Label, width: int32) {.impl: "label_setWidth".} =
  self.hasWidth = true
  self.width = width

proc setCentered(self: Label, centered: bool) {.impl: "label_setCentered".} =
  self.centered = centered

proc setWrap(self: Label, wrap: bool) {.impl: "label_setWrap".} =
  self.wrap = wrap

proc setColor(self: Label, color: Color) {.impl: "label_setColor".} =
  self.color = color

proc pointerPressed(self: Label, game: MinecraftGame, x: int32, y: int32) {.impl: "label_pointerPressed".} =
  if self.active and self.visible:
    self.unk53 = self.pointInside(x, y)

proc pointerReleased(self: Label, game: MinecraftGame, x: int32, y: int32) {.impl: "label_pointerReleased".} =
  if self.active and self.visible:
    self.unk53 = false

proc destruct(self: Label) {.impl: "label_destruct".} =
  self.text = ""
  GuiElement_destruct(self)
