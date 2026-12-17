import api
from guidata import backgroundSize

proc handleButtonPress(self: Screen, button: int16, focusImpact: FocusImpact) {.impl: "screen_handleButtonPress".} =
  self.handleButtonPress(button)

proc handleButtonRelease(self: Screen, button: int16, focusImpact: FocusImpact) {.impl: "screen_handleButtonRelease".} =
  self.handleButtonRelease(button)

proc handlePointerLocation(self: Screen, data: PointerLocationEventData, focusImpact: FocusImpact): bool {.impl: "screen_handlePointerLocation".} =
  self.handlePointerLocation(data.x, data.y)
  true

proc handleDirection(self: Screen, direction: DirectionId, x: float32, y: float32, focusImpact: FocusImpact) {.impl: "screen_handleDirection".} =
  self.handleDirection(direction, x, y)

proc handleTextChar(self: Screen, text: string, a1: bool, focusImpact: FocusImpact) {.impl: "screen_handleTextChar".} =
  self.handleTextChar(text, a1)

proc handleCaretLocation(self: Screen, location: int32, focusImpact: FocusImpact) {.impl: "screen_handleCaretLocation".} =
  self.handleCaretLocation(location)

proc handleGazeGestureInput(self: Screen, a0: int16, a1: float32, a2: float32, a3: float32, focusImpact: FocusImpact) {.impl: "screen_handleGazeGestureInput".} =
  self.handleGazeGestureInput(a0, a1, a2, a3)

proc construct(self: Screen, game: MinecraftGame, client: ClientInstance) {.impl: "screen_construct".} =
  construct(BaseScreen(self))
  self.width = 1
  self.height = 1
  self.minecraftGame = game
  self.client = client
  self.buttonIndex = -1
  self.tabButtonIndex = -1
  self.pressedButton = nil
  self.unk70 = false
  self.guiComponent = newGuiComponent()
  self.stickDirections.clear()

proc destruct(self: Screen) {.impl: "screen_destruct".} =
  self.stickDirections.clear()
  self.pressedButton = nil
  if self.controllerButtonRenderer != nil:
    self.controllerButtonRenderer.destruct()
  self.controllerButtonRenderer = nil
  self.tabButtons = @[]
  self.guiElements = @[]
  self.tabElements = @[]
  self.textBoxes = @[]
  self.buttons = @[]
  if self.guiComponent != nil:
    GuiComponent_destruct(self.guiComponent)
  self.guiComponent = nil
  BaseScreen_destruct(self)

proc render(self: Screen, context: var ScreenContext) {.impl: "screen_render".} =
  self.setupForRendering(context)
  self.render(context.uiScreenContext.unk4, context.uiScreenContext.unk8, context.uiScreenContext.unkc)
  self.cleanupForRendering(context)

proc render(self: Screen, x: int32, y: int32, alpha: float32) {.impl: "screen_renderV2".} =
  if not self.supppressedBySubWindow():
    var i = 0
    while i < self.guiElements.len:
      self.guiElements[i].render(self.minecraftGame, x, y)
      inc i
    i = 0
    while i < self.buttons.len:
      let button = self.buttons[i]
      if not button.isOveridingScreenRendering():
        button.render(self.minecraftGame, x, y)
      inc i
  else:
    var i = 0
    while i < self.guiElements.len:
      self.guiElements[i].topRender(self.minecraftGame, x, y)
      inc i

proc init(self: Screen, width: int32, height: int32) {.impl: "screen_init".} =
  self.font = self.client.getFont()
  self.width = width
  self.height = height
  self.init()
  self.setupPositions()
  self.updateTabButtonSelection()
  self.controllerButtonRenderer = newControllerButtonRenderer(self.minecraftGame)

proc init(self: Screen) {.impl: "screen_initV2".} =
  discard

proc setButtonIndex(self: Screen, index: int32) {.impl: "screen_setButtonIndex".} =
  self.buttonIndex = index
  self.tabButtonIndex = index

proc setSize(self: Screen, width: int32, height: int32) {.impl: "screen_setSize".} =
  self.width = width
  self.height = height
  self.setupPositions()

proc handleBackEvent(self: Screen, a0: bool): bool {.impl: "screen_handleBackEvent".} =
  for element in self.guiElements:
    if element.backPressed(self.minecraftGame, a0):
      return true
  false

proc updateEvents(self: Screen) {.impl: "screen_updateEvents".} =
  self.checkForPointerEvent()
  self.controllerEvent()

proc checkForPointerEvent(self: Screen) {.impl: "screen_checkForPointerEvent".} =
  if not self.unk70:
    if MenuPointer.isPressed():
      self.handlePointerAction(int32(MenuPointer.getX()), int32(MenuPointer.getY()), true)
  elif not MenuPointer.isPressed():
    self.handlePointerAction(int32(MenuPointer.getX()), int32(MenuPointer.getY()), false)
  self.unk70 = MenuPointer.isPressed()

proc controllerEvent(self: Screen) {.impl: "screen_controllerEvent".} =
  self.processControllerDirection(1)
  self.processControllerDirection(2)

proc processControllerDirection(self: Screen, stick: int32) {.impl: "screen_processControllerDirection".} =
  let id = if stick == 2: 3'i32 else: stick
  let now = getTimeMs()
  let direction = MenuGamePad.getDirection(id)
  let previous = self.stickDirections.mgetOrPut(id, StickDirection(0))
  let sinceChange = now -% Screen.lastStickChangeTime
  let sinceRepeat = now -% Screen.lastStickRepeatTime
  var value = 0.0'f32
  if cast[uint32](int32(direction) -% 3) < 2'u32:
    value = MenuGamePad.getX(id)
  elif cast[uint32](int32(direction) -% 1) < 2'u32:
    value = MenuGamePad.getY(id)
  if int32(direction) != 0 and int32(previous) == int32(direction) and abs(value) >= 0.8'f32:
    if 0xf9 < sinceChange and 0x41 < sinceRepeat:
      self.controllerDirectionHeld(id, StickDirection(direction))
      Screen.lastStickRepeatTime = now
  elif int32(previous) != int32(direction):
    self.controllerDirectionChanged(id, StickDirection(direction))
    Screen.lastStickChangeTime = now
  self.stickDirections.mgetOrPut(id, StickDirection(0)) = StickDirection(direction)

proc getCursorMoveThrottle(T: typedesc[Screen]): int32 {.impl: "screen_getCursorMoveThrottle".} =
  0x41

proc controllerDirectionHeld(self: Screen, stick: int32, direction: StickDirection) {.impl: "screen_controllerDirectionHeld".} =
  if stick == 1:
    if int32(direction) == 2:
      self.tabButtonIndex += 1
      if self.tabButtonIndex == self.tabButtons.len:
        self.tabButtonIndex = 0
      self.buttonIndex += 1
      if self.buttonIndex == self.tabElements.len:
        self.buttonIndex = 0
    elif int32(direction) == 1:
      let tab = self.tabButtonIndex
      self.tabButtonIndex = tab - 1
      if tab == 0:
        self.tabButtonIndex = int32(self.tabButtons.len) - 1
      let index = self.buttonIndex
      self.buttonIndex = index - 1
      if index == 0:
        self.buttonIndex = int32(self.tabElements.len) - 1
    self.updateTabButtonSelection()

proc tabPrev(self: Screen) {.impl: "screen_tabPrev".} =
  let tab = self.tabButtonIndex
  self.tabButtonIndex = tab - 1
  if tab == 0:
    self.tabButtonIndex = self.tabButtons.len.int32 - 1
  let button = self.buttonIndex
  self.buttonIndex = button - 1
  if button == 0:
    self.buttonIndex = self.tabElements.len.int32 - 1

proc tabNext(self: Screen) {.impl: "screen_tabNext".} =
  self.tabButtonIndex += 1
  if self.tabButtonIndex == self.tabButtons.len.int32:
    self.tabButtonIndex = 0
  self.buttonIndex += 1
  if self.buttonIndex == self.tabElements.len.int32:
    self.buttonIndex = 0

proc controllerDirectionChanged(self: Screen, stick: int32, direction: StickDirection) {.impl: "screen_controllerDirectionChanged".} =
  if stick == 1:
    if int32(direction) == 2:
      self.tabButtonIndex += 1
      if self.tabButtonIndex == self.tabButtons.len:
        self.tabButtonIndex = 0
      self.buttonIndex += 1
      if self.buttonIndex == self.tabElements.len:
        self.buttonIndex = 0
    elif int32(direction) == 1:
      let tab = self.tabButtonIndex
      self.tabButtonIndex = tab - 1
      if tab == 0:
        self.tabButtonIndex = int32(self.tabButtons.len) - 1
      let index = self.buttonIndex
      self.buttonIndex = index - 1
      if index == 0:
        self.buttonIndex = int32(self.tabElements.len) - 1
    self.updateTabButtonSelection()

proc renderBackground(self: Screen, a0: int32) {.impl: "screen_renderBackground".} =
  if not self.client.getHoloInput().isVRMode():
    if not self.renderGameBehind():
      self.renderDirtBackground()
    else:
      let size = self.client.backgroundSize(GlmVec2(x: float32(self.width), y: float32(self.height)))
      initScreenRenderer().fill(0'f32, 0'f32, size.x, size.y, Color(r: 0.0'f32, g: 0.0'f32, b: 0.0'f32, a: cast[float32](0x3efeff00'u32)))

proc renderMenuBackground(self: Screen, alpha: float32) {.impl: "screen_renderMenuBackground".} =
  discard

proc renderToolBar(self: Screen, alpha: float32, a1: float32, a2: bool) {.impl: "screen_renderToolBar".} =
  let guiData = self.client.getGuiData()
  guiData.setToolbarWasRendered(true)
  let screenWidth = guiData.getScreenWidth()
  let screenHeight = guiData.getScreenHeight()
  let supplies = self.client.getLocalPlayer().getSupplies()
  let numSlots = guiData.getNumSlots()
  var left, top: int32
  guiData.getSlotPos(0, left, top)
  if guiData.isTouchEnabledOrHolographic():
    left += 10
  let firstLeft = left
  let barWidth = numSlots * 0x14
  ShaderColor.currentShaderColor.setColor(Color(r: 1.0, g: 1.0, b: 1.0, a: a1))
  let material = addr ScreenRenderer.mScreenMaterials[5]
  let barEnd = left + barWidth
  self.guiComponent.blit(ScreenRenderer.guiTex, (if guiData.isTouchEnabledOrHolographic(): 0x14'i32 else: 0'i32) + barEnd,
    top, 0xb4, 0, 2, 0x16, 0, 0, material)
  if guiData.isTouchEnabledOrHolographic():
    self.guiComponent.blit(ScreenRenderer.guiTex, left + barWidth, top, barWidth - 0x14, 0, 0x14, 0x16, 0, 0, material)
    self.guiComponent.blit(ScreenRenderer.guiTex, (barWidth or 3) + left, top + 3, 200, 0x2e, 0x10, 0x10, 0, 0, material)
  self.guiComponent.blit(ScreenRenderer.guiTex, left, top, 0, 0, barWidth, 0x16, 0, 0, material)
  let dropSlot = guiData.getCurrentDropSlot().slot
  if dropSlot > -1:
    let dropped = addr supplies.getItem(dropSlot, ContainerID(0))
    if dropped[].valid and dropped[].item != nil and not dropped[].isNull():
      let dropLeft = ((dropSlot * 0x14) or 3) + left
      let rise = ftoi((alpha + guiData.getCurrentDropTicks()) * 17.0'f32 / GuiData.DropTicks)
      if guiData.getCurrentDropTicks() >= 3.0'f32:
        ShaderColor.currentShaderColor.setColor(Color(r: 0.0, g: 1.0, b: 0.0, a: a1))
      self.guiComponent.fill(dropLeft, screenHeight - 6 - rise, dropLeft + 0x10, screenHeight - 6,
        Color(r: 0.0, g: 1.0, b: 0.0, a: cast[float32](0x3f008081'u32)))
  let rowTop = screenHeight - 0x16
  let selected = self.client.getLocalPlayer().getSupplies().getSelectedSlot().slot
  self.guiComponent.blit(ScreenRenderer.guiTex, left - 1 + selected * 0x14, top - 1, 0, 0x16, 0x18, 0x16, 0, 0, nil)
  ShaderColor.currentShaderColor.setColor(Color.WHITE)
  let flashSlot = guiData.getFlashSlotId()
  if flashSlot > -1:
    let now = getTimeS()
    let elapsed = float32(now - guiData.getFlashSlotStartTime())
    if not (elapsed > 0.2'f32):
      let wave = Math.mSin[ftoi(elapsed * cast[float32](0x427b3334'u32) * Math.mSinScale + 16384.0'f32) and 0xffff]
      let flash = Color(r: 1.0, g: 1.0, b: 1.0,
        a: float32(ftoi(wave * -80.0'f32 + 81.0'f32) and 0xff) * cast[float32](0x3b808081'u32))
      self.guiComponent.fill(left + 3 + flashSlot * 0x14, rowTop, left + 0x13 + flashSlot * 0x14, screenHeight - 6, flash)
  var textLeft = 4.0'f32 + float32(firstLeft)
  ShaderColor.currentShaderColor.setColor(Color.WHITE)
  if 0 < numSlots:
    var slotLeft = textLeft
    for slot in 0'i32 ..< numSlots:
      self.renderSlot(slot, ftoi(slotLeft), screenHeight - 0x17, 0)
      slotLeft = slotLeft + 20.0'f32
  if guiData.isTouchEnabledOrHolographic():
    self.guiComponent.blit(ScreenRenderer.guiTex, screenWidth div 2 + 4 + numSlots * 10, screenHeight - 0x10,
      0xe4, 0xf8, 0xe, 4, 0x1c, 8, nil)
  let tess = Tessellator.instance
  tess.begin(0'i32)
  tess.voidBeginAndEndCalls(true)
  if 0 < numSlots:
    var decorLeft = float32(firstLeft) + 3.0'f32
    for slot in 0'i32 ..< numSlots:
      let renderer = ItemRenderer.getInstance()
      renderer.renderGuiItemDecorations(self.client.getLocalPlayer().getSupplies().getItem(slot, ContainerID(0)),
        decorLeft, float32(rowTop))
      decorLeft = decorLeft + 20.0'f32
  tess.voidBeginAndEndCalls(false)
  tess.draw(ScreenRenderer.mScreenMaterials[2], ScreenRenderer.guiTex)
  var matrix = MatrixStack.World.push()
  let invScale = GuiData.getInvGuiScale()
  let m = matrix.deref()
  let doubled = invScale + invScale
  for i in 0 .. 7:
    m.m[i] = m.m[i] * doubled
  let guiScale = GuiData.getGuiScale()
  if 0 < numSlots and a2:
    let half = guiScale * 0.5'f32
    let textTop = float32(rowTop) * half + 1.0'f32
    var slot = 0'i32
    while true:
      let item = addr self.client.getLocalPlayer().getSupplies().getItem(slot, ContainerID(0))
      if item[].valid and item[].item != nil and not item[].isNull():
        self.renderSlotText(item[], textLeft * half, textTop, true, true, false, false)
      textLeft = textLeft + 20.0'f32
      slot += 1
      if not (slot < numSlots):
        break
  matrix.destruct()

proc renderSlot(self: Screen, slot: int32, x: int32, y: int32, alpha: float32) {.impl: "screen_renderSlot".} =
  let item = addr self.client.getLocalPlayer().getSupplies().getItem(slot, ContainerID(0))
  if item[].valid and item[].item != nil and not item[].isNull():
    let kind = item[].item
    var frame = 0'i32
    if kind.animatesInToolbar:
      frame = kind.getAnimationFrameFor(self.client.getLocalPlayer())
    ItemRenderer.getInstance().renderGuiItemNew(item[], frame, float32(x), float32(y), 1.0'f32, 1.0'f32, 1.0'f32, false)

proc renderSlotText(self: Screen, item: ItemInstance, x: float32, y: float32, a3: bool, a4: bool, a5: bool, a6: bool) {.impl: "screen_renderSlotText".} =
  let guiData = self.client.getGuiData()
  if not a5 and item.count <= 1:
    return
  var buffer: array[8, char]
  var digits = 0.0'f32
  var text = "\x9d"
  if a3:
    let length = GuiData.itemCountItoa(addr buffer[0], int32(item.count))
    digits = float32(length - 1)
    text = $cast[cstring](addr buffer[0])
  var matrix = MatrixStack.World.push()
  var factor = if a6: 0.9'f32 else: 0.5'f32
  let shift = if a6: 0.3'f32 else: 0.4'f32
  var px = x
  var py = y
  if not a6:
    let scale = 0.45454543'f32 / GuiData.getInvGuiScale()
    let m = matrix.deref()
    for i in 0 .. 11:
      m.m[i] = m.m[i] * scale
    let inverse = 1.0'f32 / scale
    px = x * inverse
    py = y * inverse
  var first, second, slotY: int32
  guiData.getSlotPos(0, first, slotY)
  guiData.getSlotPos(1, second, slotY)
  let m = matrix.deref()
  let ty = float32(second - first) * factor
  let tx = ty - digits * shift * ty
  for i in 0 .. 3:
    m.m[12 + i] = tx * m.m[i] + m.m[12 + i] + ty * m.m[4 + i]
  var color = Color.WHITE
  if item.count == 0:
    let grey = cast[float32](0x3f4cccce'u32)
    color = Color(r: grey, g: grey, b: grey, a: cast[float32](0x3ec0c0c2'u32))
  if a4:
    self.client.getFont().drawShadow(text, px, py, color, false, nil)
  else:
    self.client.getFont().draw(text, px, py, color, false, nil, -1)
  matrix.destruct()

proc renderOnSelectItemNameText(self: Screen, a0: int32, font: Font, a2: int32) {.impl: "screen_renderOnSelectItemNameText".} =
  let guiData = self.client.getGuiData()
  let time = guiData.getItemNameOverlayTime()
  if 1.0'f32 <= time:
    return
  let text = guiData.getLastPopupText()
  let width = font.getLineLength(guiData.getLastPopupText(), 1.0'f32, false)
  let height = font.getTextHeight(text, 1.0'f32)
  var alpha = 0xff'i32
  if time > 0.75'f32:
    let faded = GuiData.cubeSmoothStep((1.0'f32 - time) * 4.0'f32, 0.0'f32, 1.0'f32)
    alpha = ftoi(faded * 255.0'f32)
    if alpha == 0:
      return
  let subtitle = guiData.getLastPopupSubtitleText()
  let center = a0 div 2
  var y = float32(a2) - float32(height) + 8.0'f32
  let step = cast[float32](0x3b808081'u32)
  if subtitle.len != 0:
    let subWidth = font.getLineLength(subtitle, 1.0'f32, false)
    let subHeight = font.getTextHeight(subtitle, 1.0'f32)
    y = y - float32(subHeight - 8)
    let color = Color(r: 0.0'f32, g: 1.0'f32, b: 0.1'f32, a: float32(alpha) * step)
    font.drawShadow(subtitle, float32(center - subWidth div 2), y, color, false, nil)
    y = y + -10.0'f32
  let color = Color(r: 1.0'f32, g: 1.0'f32, b: 1.0'f32, a: float32(alpha and 0xff) * step)
  font.drawShadow(text, float32(center - width div 2), y, color, false, nil)

proc renderDirtBackground(self: Screen) {.impl: "screen_renderDirtBackground".} =
  ShaderColor.currentShaderColor.setColor(Color.WHITE)
  let tessellator = Tessellator.instance
  tessellator.begin(4'i32)
  tessellator.color(0x404040'i32)
  const size = 32.0'f32
  if 0 < self.height:
    var y = 0.0'f32
    while true:
      let nextY = y + size
      if 0 < self.width:
        var x = 0.0'f32
        while true:
          let nextX = x + size
          tessellator.vertexUV(x, nextY, 0.0'f32, 0.0'f32, 1.0'f32)
          tessellator.vertexUV(nextX, nextY, 0.0'f32, 1.0'f32, 1.0'f32)
          tessellator.vertexUV(nextX, y, 0.0'f32, 1.0'f32, 0.0'f32)
          tessellator.vertexUV(x, y, 0.0'f32, 0.0'f32, 0.0'f32)
          x = nextX
          if x >= float32(self.width):
            break
      y = nextY
      if y >= float32(self.height):
        break
  let texture = self.client.getTextures().getTexture(ResourceLocation(path: "textures/gui/background"), false)
  tessellator.draw(ScreenRenderer.mScreenMaterials[3], texture)
  texture.destruct()

proc renderProgressBar(self: Screen, progress: float32) {.impl: "screen_renderProgressBar".} =
  let halfWidth = self.width div 2
  let halfHeight = self.height div 2
  let tessellator = Tessellator.instance
  tessellator.begin(8'i32)
  tessellator.color(cast[int32](0xff808080'u32))
  let left = float32(halfWidth - 0x32)
  let top = float32(halfHeight + 0x10)
  tessellator.vertex(left, top, 0.0'f32)
  let bottom = float32(halfHeight + 0x12)
  tessellator.vertex(left, bottom, 0.0'f32)
  let right = float32(halfWidth + 0x32)
  tessellator.vertex(right, bottom, 0.0'f32)
  tessellator.vertex(right, top, 0.0'f32)
  tessellator.color(cast[int32](0xff80ff80'u32))
  tessellator.vertex(left, top, 0.0'f32)
  tessellator.vertex(left, bottom, 0.0'f32)
  tessellator.vertex(left + progress, bottom, 0.0'f32)
  tessellator.vertex(left + progress, top, 0.0'f32)
  tessellator.draw(ScreenRenderer.mScreenMaterials[2])

proc closeOnPlayerHurt(self: Screen): bool {.impl: "screen_closeOnPlayerHurt".} =
  false

proc confirmResult(self: Screen, result: bool, id: int32) {.impl: "screen_confirmResult".} =
  discard

proc handleInputModeChanged(self: Screen, mode: InputMode) {.impl: "screen_handleInputModeChanged".} =
  discard

proc handleHoloInputModeChanged(self: Screen, mode: HoloUIInputMode) {.impl: "screen_handleHoloInputModeChanged".} =
  discard

proc handleButtonPress(self: Screen, button: int16) {.impl: "screen_handleButtonPressV2".} =
  discard

proc handleButtonRelease(self: Screen, button: int16) {.impl: "screen_handleButtonReleaseV2".} =
  var i = 0
  while i < self.guiElements.len:
    self.guiElements[i].handleButtonRelease(self.minecraftGame, button)
    inc i
  let key = int32(button)
  if int32(int16(self.client.getInput().getNameId("button.menu_cancel"))) == key:
    discard self.minecraftGame.handleBack(false)
  let tabButtonCount = int32(self.tabButtons.len)
  let elementCount = int32(self.tabElements.len)
  if elementCount == 0 and tabButtonCount == 0:
    return
  let up = int32(int16(self.client.getInput().getNameId("button.menu_up")))
  let down = int32(int16(self.client.getInput().getNameId("button.menu_down")))
  let left = int32(int16(self.client.getInput().getNameId("button.menu_left")))
  let right = int32(int16(self.client.getInput().getNameId("button.menu_right")))
  if down == key or right == key:
    var next = self.tabButtonIndex + 1
    if next == self.tabButtons.len:
      next = 0
    self.tabButtonIndex = next
    next = self.buttonIndex + 1
    if next == self.tabElements.len:
      next = 0
    self.buttonIndex = next
    self.updateTabButtonSelection()
  if up == key or left == key:
    let tab = self.tabButtonIndex
    self.tabButtonIndex = tab - 1
    if tab == 0:
      self.tabButtonIndex = int32(self.tabButtons.len) - 1
    let index = self.buttonIndex
    self.buttonIndex = index - 1
    if index == 0:
      self.buttonIndex = int32(self.tabElements.len) - 1
    self.updateTabButtonSelection()
  if int32(int16(self.client.getInput().getNameId("button.menu_ok"))) != key:
    return
  var clickedElement = false
  var tried = true
  if tabButtonCount < 1 or self.tabButtonIndex < 0:
    if elementCount < 1 or self.buttonIndex < 0:
      tried = false
    else:
      clickedElement = self.guiElementClicked(self.tabElements[self.buttonIndex])
  else:
    clickedElement = self.guiElementClicked(self.tabButtons[self.tabButtonIndex])
  if tried and clickedElement:
    self.client.playUI("random.click", 1.0'f32, 1.0'f32)
    return
  if 0 < elementCount and -1 < self.buttonIndex:
    let element = self.tabElements[self.buttonIndex]
    if element.active:
      self.client.playUI("random.click", 1.0'f32, 1.0'f32)
      self.buttonClicked(Button(element))

proc handleRawInputEvent(self: Screen, id: int32, inputType: RawInputType, state: ButtonState, a3: bool) {.impl: "screen_handleRawInputEvent".} =
  discard

proc handlePointerAction(self: Screen, x: int32, y: int32, pressed: bool) {.impl: "screen_handlePointerAction".} =
  let guiX = (self.width *% x) div self.client.getUIWidth()
  let guiY = (self.height *% y) div self.client.getUIHeight() - 1
  if pressed:
    self.pointerPressed(guiX, guiY)
  else:
    self.pointerReleased(guiX, guiY)

proc updateTabButtonSelection(self: Screen) {.impl: "screen_updateTabButtonSelection".} =
  if not self.client.useTouchscreen():
    var i = 0
    while i < self.tabButtons.len:
      self.tabButtons[i].setSelected(i == self.tabButtonIndex)
      inc i
    i = 0
    while i < self.tabElements.len:
      self.tabElements[i].setSelected(i == self.buttonIndex)
      inc i

proc buttonClicked(self: Screen, button: Button) {.impl: "screen_buttonClicked".} =
  discard

proc guiElementClicked(self: Screen, element: GuiElement): bool {.impl: "screen_guiElementClicked".} =
  false

proc pointerPressed(self: Screen, x: int32, y: int32) {.impl: "screen_pointerPressed".} =
  if not self.supppressedBySubWindow():
    var i = 0
    while i < self.guiElements.len:
      self.guiElements[i].pointerPressed(self.minecraftGame, x, y)
      inc i
    i = 0
    while i < self.buttons.len:
      let button = self.buttons[i]
      if button.active and button.clicked(self.minecraftGame, x, y):
        button.pointerPressed(self.minecraftGame, x, y)
        button.setPressed()
        self.pressedButton = button
      inc i
  else:
    var i = 0
    while i < self.guiElements.len:
      if self.guiElements[i].suppressOtherGUI():
        self.guiElements[i].focusedMouseClicked(self.minecraftGame, x, y)
      inc i

proc pointerReleased(self: Screen, x: int32, y: int32) {.impl: "screen_pointerReleased".} =
  if not self.supppressedBySubWindow():
    var i = 0
    while i < self.guiElements.len:
      self.guiElements[i].pointerReleased(self.minecraftGame, x, y)
      inc i
    if self.pressedButton != nil:
      i = 0
      while i < self.buttons.len:
        let button = self.buttons[i]
        if self.pressedButton == button and button.clicked(self.minecraftGame, x, y):
          self.buttonClicked(button)
          self.client.playUI("random.click", 1.0'f32, 1.0'f32)
        inc i
      self.pressedButton.released(x, y)
      self.pressedButton = nil
  else:
    var i = 0
    while i < self.guiElements.len:
      if self.guiElements[i].suppressOtherGUI():
        self.guiElements[i].focusedMouseReleased(self.minecraftGame, x, y)
      inc i

proc renderGameBehind(self: Screen): bool {.impl: "screen_renderGameBehind".} =
  if self.client.getLevel() != nil and not self.client.getOptions().getFancyGraphics():
    return (self.client.getHoloInput().holographicMode() and 0xff) != 0
  true

proc absorbsInput(self: Screen): bool {.impl: "screen_absorbsInput".} =
  true

proc onFocusGained(self: Screen) {.impl: "screen_onFocusGained".} =
  discard

proc onFocusLost(self: Screen) {.impl: "screen_onFocusLost".} =
  discard

proc terminate(self: Screen) {.impl: "screen_terminate".} =
  discard

proc toGUICoordinate(self: Screen, x: int32, y: int32, guiX: var int32, guiY: var int32) {.impl: "screen_toGUICoordinate".} =
  guiX = (self.width * guiX) div x
  guiY = (self.height * guiY) div y - 1

proc handleTextChar(self: Screen, text: string, a1: bool) {.impl: "screen_handleTextCharV2".} =
  for element in self.guiElements:
    if element.suppressOtherGUI():
      element.handleTextChar(self.minecraftGame, text, a1)

proc handleCaretLocation(self: Screen, location: int32) {.impl: "screen_handleCaretLocationV2".} =
  discard

proc handleScrollWheel(self: Screen, delta: float32): bool {.impl: "screen_handleScrollWheel".} =
  false

proc handlePointerLocation(self: Screen, x: int16, y: int16) {.impl: "screen_handlePointerLocationV2".} =
  MenuPointer.setX(x)
  MenuPointer.setY(y)

proc handleDirection(self: Screen, direction: DirectionId, x: float32, y: float32) {.impl: "screen_handleDirectionV2".} =
  let id = int32(direction)
  if id == 2:
    discard self.handleScrollWheel(y)
  elif id == 3 or (id or 1) == 1:
    let stick = int32(id != 3) + id
    MenuGamePad.setX(stick, x)
    MenuGamePad.setY(stick, y)

proc handlePointerPressed(self: Screen, pressed: bool) {.impl: "screen_handlePointerPressed".} =
  MenuPointer.setPressed(pressed)

proc handleLicenseChanged(self: Screen) {.impl: "screen_handleLicenseChanged".} =
  discard

proc handleIdentityGained(self: Screen) {.impl: "screen_handleIdentityGained".} =
  discard

proc handleIdentityLost(self: Screen) {.impl: "screen_handleIdentityLost".} =
  discard

proc handleGazeGestureInput(self: Screen, a0: int16, a1: float32, a2: float32, a3: float32) {.impl: "screen_handleGazeGestureInputV2".} =
  discard

proc handleCommandEvent(self: Screen, command: VoiceCommand) {.impl: "screen_handleCommandEvent".} =
  discard

proc getWidth(self: Screen): int32 {.impl: "screen_getWidth".} =
  self.width

proc getHeight(self: Screen): int32 {.impl: "screen_getHeight".} =
  self.height

proc tick(self: Screen, a0: int32, a1: int32) {.impl: "screen_tick".} =
  for element in self.guiElements:
    element.tick(self.minecraftGame)
  self.tick()

proc tick(self: Screen) {.impl: "screen_tickV2".} =
  discard

proc setupPositions(self: Screen) {.impl: "screen_setupPositions".} =
  for element in self.guiElements:
    element.setupPositions()

proc setAssociatedBlockPos(self: Screen, pos: BlockPos) {.impl: "screen_setAssociatedBlockPos".} =
  discard

proc supppressedBySubWindow(self: Screen): bool {.impl: "screen_supppressedBySubWindow".} =
  for element in self.guiElements:
    if element.suppressOtherGUI():
      result = true

proc onTextBoxUpdated(self: Screen, id: int32) {.impl: "screen_onTextBoxUpdated".} =
  discard

proc onMojangConnectorStatus(self: Screen, status: MojangConnectionStatus) {.impl: "screen_onMojangConnectorStatus".} =
  discard

proc setTextboxText(self: Screen, text: string) {.impl: "screen_setTextboxText".} =
  for element in self.guiElements:
    if element.suppressOtherGUI():
      element.setTextboxText(text)

proc onInternetUpdate(self: Screen) {.impl: "screen_onInternetUpdate".} =
  discard

proc onSetKeyboardHeight(self: Screen, height: float32) {.impl: "screen_onSetKeyboardHeight".} =
  discard

proc getScreenName(self: Screen): string {.impl: "screen_getScreenName".} =
  "screen"

proc getScreenNameW(self: Screen): seq[uint32] {.impl: "screen_getScreenNameW".} =
  for c in "screen":
    result.add uint32(c)
