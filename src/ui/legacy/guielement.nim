import api

proc tick(self: GuiElement) {.impl: "guielement_tick".} =
  discard

proc tick(self: GuiElement, game: MinecraftGame) {.impl: "guielement_tickV2".} =
  discard

proc topRender(self: GuiElement, game: MinecraftGame, x: int32, y: int32) {.impl: "guielement_topRender".} =
  discard

proc setupPositions(self: GuiElement) {.impl: "guielement_setupPositions".} =
  discard

proc pointerPressed(self: GuiElement, game: MinecraftGame, x: int32, y: int32) {.impl: "guielement_pointerPressed".} =
  discard

proc focusedMouseClicked(self: GuiElement, game: MinecraftGame, x: int32, y: int32) {.impl: "guielement_focusedMouseClicked".} =
  discard

proc focusedMouseReleased(self: GuiElement, game: MinecraftGame, x: int32, y: int32) {.impl: "guielement_focusedMouseReleased".} =
  discard

proc handleButtonPress(self: GuiElement, game: MinecraftGame, button: int16) {.impl: "guielement_handleButtonPress".} =
  discard

proc handleButtonRelease(self: GuiElement, game: MinecraftGame, button: int16) {.impl: "guielement_handleButtonRelease".} =
  discard

proc handleTextChar(self: GuiElement, game: MinecraftGame, text: string, a2: bool) {.impl: "guielement_handleTextChar".} =
  discard

proc handleCaretLocation(self: GuiElement, location: int32) {.impl: "guielement_handleCaretLocation".} =
  discard

proc backPressed(self: GuiElement, game: MinecraftGame, a1: bool): bool {.impl: "guielement_backPressed".} =
  false

proc setKeyboardHeight(self: GuiElement, game: MinecraftGame, height: float32, a2: Vec2) {.impl: "guielement_setKeyboardHeight".} =
  discard

proc suppressOtherGUI(self: GuiElement): bool {.impl: "guielement_suppressOtherGUI".} =
  false

proc setTextboxText(self: GuiElement, text: string) {.impl: "guielement_setTextboxText".} =
  discard

proc hasFocus(self: GuiElement): bool {.impl: "guielement_hasFocus".} =
  self.focused

proc setFocus(self: GuiElement, focus: bool) {.impl: "guielement_setFocus".} =
  self.focused = focus

proc handleControllerDirectionHeld(self: GuiElement, a0: int32, direction: StickDirection): bool {.impl: "guielement_handleControllerDirectionHeld".} =
  false

proc hasChildren(self: GuiElement): bool {.impl: "guielement_hasChildren".} =
  false

proc pointerReleased(self: GuiElement, game: MinecraftGame, x: int32, y: int32) {.impl: "guielement_pointerReleased".} =
  discard

proc drawPressed(self: GuiElement, a0: int32) {.impl: "guielement_drawPressed".} =
  discard

proc construct(self: GuiElement, active: bool, visible: bool, x: int32, y: int32, width: int32, height: int32) {.impl: "guielement_construct".} =
  self.active = active
  self.visible = visible
  self.x = x
  self.y = y
  self.width = width
  self.height = height
  self.backgroundLayer = nil
  self.selected = false
  self.focused = false
  self.backgroundColor = Color.NIL

proc destruct(self: GuiElement) {.impl: "guielement_destruct".} =
  self.backgroundLayer = nil

proc pointInside(self: GuiElement, x: int32, y: int32): bool {.impl: "guielement_pointInside".} =
  not (x < self.x or self.x + self.width <= x or y < self.y or self.y + self.height <= y)

proc setVisible(self: GuiElement, visible: bool) {.impl: "guielement_setVisible".} =
  self.visible = visible

proc render(self: GuiElement, game: MinecraftGame, x: int32, y: int32) {.impl: "guielement_render".} =
  let color = self.backgroundColor
  if feq(color.r, 0.0'f32) and feq(color.g, 0.0'f32) and feq(color.b, 0.0'f32) and feq(color.a, 0.0'f32):
    if self.backgroundLayer != nil:
      self.backgroundLayer.setSize(float32(self.width), float32(self.height))
      self.backgroundLayer.draw(Tessellator.instance, float32(self.x), float32(self.y))
  else:
    initScreenRenderer().fill(self.x, self.y, self.width +% self.x, self.height +% self.y, self.backgroundColor)

proc drawSelected(self: GuiElement, margin: int32) {.impl: "guielement_drawSelected".} =
  var renderer = initScreenRenderer()
  renderer.drawRect(self.x - margin, self.y - margin, self.x + margin + self.width, self.y + margin + self.height, Color.WHITE, 1)

proc drawSliderSelected(self: GuiElement) {.impl: "guielement_drawSliderSelected".} =
  var renderer = initScreenRenderer()
  renderer.drawRect(self.x - 3, self.y - 2, self.x + 5 + self.width, self.y - 1 + self.height, Color.WHITE, 1)

proc clearBackground(self: GuiElement) {.impl: "guielement_clearBackground".} =
  self.backgroundLayer = nil
  self.backgroundColor = Color.NIL

proc setBackground(self: GuiElement, color: Color) {.impl: "guielement_setBackground".} =
  self.backgroundLayer = nil
  self.backgroundColor = color

proc setBackground(self: GuiElement, game: MinecraftGame, texture: ResourceLocation, rect: IntRectangle, a3: int32, a4: int32) {.impl: "guielement_setBackgroundV2".} =
  self.backgroundLayer = nil
  self.backgroundColor = Color.NIL
  let factory = initNinePatchFactory(game.getTextures(), texture)
  self.backgroundLayer = factory.createSymmetrical(rect, a3, a4, float32(self.width), float32(self.height))

proc setBackground(self: GuiElement, game: MinecraftGame, texture: string, rect: IntRectangle, a3: int32, a4: int32) {.impl: "guielement_setBackgroundV3".} =
  self.setBackground(game, ResourceLocation(path: texture), rect, a3, a4)

proc setActiveAndVisibility(self: GuiElement, active: bool, visible: bool) {.impl: "guielement_setActiveAndVisibility".} =
  self.active = active
  self.visible = visible

proc setActiveAndVisibility(self: GuiElement, activeAndVisible: bool) {.impl: "guielement_setActiveAndVisibilityV2".} =
  self.active = activeAndVisible
  self.visible = activeAndVisible

proc setSelected(self: GuiElement, selected: bool) {.impl: "guielement_setSelected".} =
  let old = self.selected
  self.selected = selected
  if old != selected:
    self.onSelectedChanged()

proc isSelected(self: GuiElement): bool {.impl: "guielement_isSelected".} =
  self.selected

proc onSelectedChanged(self: GuiElement) {.impl: "guielement_onSelectedChanged".} =
  discard
