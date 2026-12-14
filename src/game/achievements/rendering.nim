import std/strutils
import api
import ui/core/uicoretypes
import ui/components/controlhelpers
import game/achievements/goals
import game/achievements/tree
import game/achievements/progress

{.push raises: [].}

const
  mapControlName* = "local_ach_map"
  inputControlName* = "local_ach_input"
  tipControlName* = "local_ach_tip"
  pressButton* = "button.local_map_press"
  arrowButtons* = ["button.local_map_left", "button.local_map_right", "button.local_map_up", "button.local_map_down"]
  keySpeed = 240'f32
  stickSpeed = 12'f32
  tipWidth = 120
  tipLine = 10'f32
  tileNames: array[AchTile, string] = ["sand", "dirt", "stone", "coal_ore", "iron_ore", "diamond_ore",
                                       "redstone_ore", "bedrock"]
  frameTexture = "textures/gui/newgui/ButtonWithBorder"
  frameTextureSpecial = "textures/gui/newgui/NormalButtonStroke"

type
  LocalAchMapState* = ref object
    map*: AchMap
    placed*: bool
    left*, top*: float32
    pointerX*, pointerY*: float32
    pointerKnown*: bool
    touch*: bool
    aim*: bool
    pressed*: bool
    travelled*: float32
    pinching*: bool
    pinchSpan*, pinchZoom*: float32
    pinchX*, pinchY*: float32
    selected*: int
    held*: array[4, bool]
    lastStep: float64

  LocalAchMapInput* = ref object of ScrollViewComponent
    state*: LocalAchMapState
    view* {.cursor.}: ScreenView
    pressId: int16
    arrowIds: array[4, int16]

  LocalAchMapRenderer* = ref object of UICustomRenderer
    state*: LocalAchMapState
    tip*: bool

var

  groundTexture, frameNormal, frameSpecial: MceTexturePtr
  localAchMapCurrent*: LocalAchMapState

func newLocalAchMapState*(): LocalAchMapState =
  LocalAchMapState(selected: -1)

proc localAchMapTexturesReady*(): bool =
  let item = if Item.mItems[340] == nil or ItemRenderer.getInstance() == nil: nil else: ItemRenderer.getGraphics(Item.mItems[340])
  groundTexture != nil and groundTexture.toBool() and groundTexture.deref()[].isCreated() and item != nil and
    item.toBool() and item.deref()[].isCreated()

func rgb(r, g, b: float32, a = 1'f32): Color =
  Color(r: r, g: g, b: b, a: a)

proc inside(state: LocalAchMapState, x, y: float32): bool =
  state.placed and x >= state.left and y >= state.top and x < state.left + state.map.w and y < state.top + state.map.h

proc fingers(xs, ys: var array[2, float32]): int =
  let scale = GuiData.getInvGuiScale()
  for i in 0 ..< 12:
    if Multitouch.pointers[i].isButtonDown(1):
      if result < 2:
        xs[result] = float32(Multitouch.pointers[i].getX()) * scale
        ys[result] = float32(Multitouch.pointers[i].getY()) * scale
      inc result

proc hovered*(state: LocalAchMapState): int =
  if not state.placed:
    return -1
  if state.touch:
    return state.selected
  if state.aim:
    return state.map.nodeAt(achievementsStore.unlocked, state.map.w * 0.5'f32, state.map.h * 0.5'f32)
  if not state.pointerKnown:
    return -1
  state.map.nodeAt(achievementsStore.unlocked, state.pointerX - state.left, state.pointerY - state.top)

proc press(state: LocalAchMapState, x, y: float32) =
  state.aim = false
  state.pressed = true
  state.travelled = 0
  state.pointerX = x
  state.pointerY = y
  state.pointerKnown = true

proc release(state: LocalAchMapState, x, y: float32) =
  if not state.pressed:
    return
  state.pressed = false
  if state.touch and not state.pinching and state.travelled < achTapSlop:

    state.selected = state.map.nodeAt(achievementsStore.unlocked, x - state.left, y - state.top)
    if state.selected >= 0 and not achTip(achievementsStore.unlocked, state.selected).shown:
      state.selected = -1

proc moved(state: LocalAchMapState, x, y: float32) =
  let dx = x - state.pointerX
  let dy = y - state.pointerY
  let known = state.pointerKnown
  state.pointerX = x
  state.pointerY = y
  state.pointerKnown = true
  if dx != 0'f32 or dy != 0'f32:
    state.aim = false
  if not state.pressed or not known:
    return
  var xs, ys: array[2, float32]
  if state.pinching or fingers(xs, ys) > 1:

    state.travelled = achTapSlop
    return
  let before = state.travelled
  state.travelled += abs(dx) + abs(dy)
  if state.touch and before < achTapSlop:
    return

  if state.inside(x, y):
    state.map.drag(dx, dy)

proc scrolled(self: LocalAchMapInput, x, y: float32) =
  let state = self.state
  if not state.placed or (x == 0'f32 and y == 0'f32):
    return
  if self.view != nil and x == 0'f32 and y == self.view.stickDirections[2].y:
    state.map.wheel(if y > 0'f32: 1 else: -1)
  else:
    state.aim = true
    state.map.drag(-x * stickSpeed, y * stickSpeed)

proc setMode*(state: LocalAchMapState, mode: InputMode) =
  let touch = mode == InputMode.touch
  if touch != state.touch:
    state.touch = touch
    state.selected = -1
    state.pointerKnown = false

method receive*(self: LocalAchMapInput, tree: VisualTree, inputContext: var ScreenInputContext, animationController: var AnimationController, event: ScreenEvent): ComponentReceiveActionType =
  let state = self.state
  if self.view != nil and event.kind in [1'i32, 3'i32]:
    state.setMode(self.view.inputMode)
  case event.kind
  of 1:
    let data = eventPayload[ButtonScreenEventData](event)
    if data.toButton == self.pressId:
      if data.state == 1:
        state.press(data.position.x, data.position.y)
      else:
        state.release(data.position.x, data.position.y)
    else:
      for i in 0 .. 3:
        if data.toButton == self.arrowIds[i]:
          state.held[i] = data.state == 1
  of 2:
    if not eventPayload[HoverScreenEventData](event).hover and not state.pressed:
      state.pointerKnown = false
  of 3:
    let data = eventPayload[PointerMoveScreenEventData](event)
    state.moved(data.position.x, data.position.y)
  of 10:
    self.scrolled(event.getF32(8), event.getF32(0xc))
  else:
    discard
  ComponentReceiveActionType(0)

method onLayoutChange*(self: LocalAchMapInput) =
  discard

method onNotifyChildRemoved*(self: LocalAchMapInput) =
  discard

proc step*(state: LocalAchMapState, mode: InputMode) =
  let now = getTimeS()
  let elapsed = if state.lastStep == 0: 0'f32 else: min(0.1'f32, float32(now - state.lastStep))
  state.lastStep = now
  state.setMode(mode)
  if not state.placed:
    return
  let dx = (if state.held[1]: 1'f32 else: 0'f32) - (if state.held[0]: 1'f32 else: 0'f32)
  let dy = (if state.held[3]: 1'f32 else: 0'f32) - (if state.held[2]: 1'f32 else: 0'f32)
  if dx != 0'f32 or dy != 0'f32:
    state.aim = not state.touch
    state.map.drag(-dx * keySpeed * elapsed, -dy * keySpeed * elapsed)
  var xs, ys: array[2, float32]
  let count = fingers(xs, ys)
  if count == 2:
    let span = max(1'f32, abs(xs[0] - xs[1]) + abs(ys[0] - ys[1]))
    let midX = (xs[0] + xs[1]) * 0.5'f32
    let midY = (ys[0] + ys[1]) * 0.5'f32
    if not state.pinching:
      if state.inside(xs[0], ys[0]) and state.inside(xs[1], ys[1]):
        state.pinching = true
        state.pinchSpan = span
        state.pinchZoom = state.map.zoom
        state.travelled = achTapSlop
    else:

      state.map.drag(midX - state.pinchX, midY - state.pinchY)
      state.map.zoomAt(state.pinchZoom * state.pinchSpan / span, midX - state.left, midY - state.top)
    state.pinchX = midX
    state.pinchY = midY
  elif state.pinching:
    state.pinching = false

    if count == 1:
      state.pointerX = xs[0]
      state.pointerY = ys[0]
    else:
      state.pointerKnown = false

proc toX(state: LocalAchMapState, x: float32): float32 =
  state.left + x / state.map.zoom

proc toY(state: LocalAchMapState, y: float32): float32 =
  state.top + y / state.map.zoom

proc quadUV(t: Tessellator, x0, y0, x1, y1, u0, v0, u1, v1: float32) =
  t.vertexUV(x0, y1, 0'f32, u0, v1)
  t.vertexUV(x1, y1, 0'f32, u1, v1)
  t.vertexUV(x1, y0, 0'f32, u1, v0)
  t.vertexUV(x0, y0, 0'f32, u0, v0)

proc quad(t: Tessellator, x0, y0, x1, y1: float32) =
  t.vertex(x0, y1, 0'f32)
  t.vertex(x1, y1, 0'f32)
  t.vertex(x1, y0, 0'f32)
  t.vertex(x0, y0, 0'f32)

proc texture(slot: var MceTexturePtr, client: ClientInstance, path: string): MceTexturePtr =
  if slot == nil:
    slot = newMceTexturePtr(client.getTextures(), ResourceLocation(path: path), false)
  slot

proc inset(uv: TextureUVCoordinateSet): TextureUVCoordinateSet =
  result = uv
  let du = (uv.u1 - uv.u0) / 320'f32
  let dv = (uv.v1 - uv.v0) / 320'f32
  result.u0 += du
  result.u1 -= du
  result.v0 += dv
  result.v1 -= dv

proc tileUV(name: string, uv: var TextureUVCoordinateSet): bool =
  let atlas = BlockGraphics.mTerrainTextureAtlas
  if atlas == nil:
    return false
  let item = atlas.getTextureItem(name)
  if item.uvs.len == 0 or item.uvs[0].len == 0:
    return false
  uv = item.uvs[0][0]
  true

proc drawGround(state: LocalAchMapState, client: ClientInstance) =
  var uvs: array[AchTile, TextureUVCoordinateSet]
  for tile in AchTile:
    if not tileUV(tileNames[tile], uvs[tile]):
      return
  let atlas = texture(groundTexture, client, "atlas.terrain")
  if not atlas.toBool():
    return
  let map = state.map
  let column = map.achTileColumn
  let row = map.achTileRow
  let shiftX = map.achTileShiftX
  let shiftY = map.achTileShiftY
  let right = map.w * map.zoom
  let bottom = map.h * map.zoom
  let t = Tessellator.instance
  t.begin(0'i32)
  var r = 0'i32
  while float32(r) * achTileSize - shiftY < bottom:
    let light = achTileBrightness(row + r)
    let y0 = state.toY(float32(r) * achTileSize - shiftY)
    let y1 = state.toY(float32(r + 1) * achTileSize - shiftY)
    var c = 0'i32
    while float32(c) * achTileSize - shiftX < right:
      let uv = inset(uvs[achTile(column + c, row + r)])
      t.color(light, light, light, 1'f32)
      t.quadUV(state.toX(float32(c) * achTileSize - shiftX), y0, state.toX(float32(c + 1) * achTileSize - shiftX), y1,
        uv.u0, uv.v0, uv.u1, uv.v1)
      inc c
    inc r
  t.draw(ScreenRenderer.mScreenMaterials[3], atlas)

proc lineColor(look: int): Color =
  case look
  of 1: rgb(0.627'f32, 0.627'f32, 0.627'f32)
  of 2: rgb(0'f32, 1'f32, 0'f32)
  else: rgb(0'f32, 0'f32, 0'f32)

proc drawLines(state: LocalAchMapState) =
  let t = Tessellator.instance
  t.begin(0'i32)
  for i in 0 ..< achCount:
    let line = state.map.nodeLine(achievementsStore.unlocked, i)
    if not line.shown:
      continue
    t.color(lineColor(line.look))
    t.quad(state.toX(line.hx0), state.toY(line.hy), state.toX(line.hx1), state.toY(line.hy + 1'f32))
    t.quad(state.toX(line.vx), state.toY(line.vy0), state.toX(line.vx + 1'f32), state.toY(line.vy1))

    for k in 0 .. 5:
      let s = float32(k)
      case line.arrow
      of aaRight:
        t.quad(state.toX(line.ax + s), state.toY(line.ay + s), state.toX(line.ax + s + 1'f32), state.toY(line.ay + 11'f32 - s))
      of aaLeft:
        t.quad(state.toX(line.ax + 6'f32 - s), state.toY(line.ay + s), state.toX(line.ax + 7'f32 - s), state.toY(line.ay + 11'f32 - s))
      of aaDown:
        t.quad(state.toX(line.ax + s), state.toY(line.ay + s), state.toX(line.ax + 11'f32 - s), state.toY(line.ay + s + 1'f32))
      of aaUp:
        t.quad(state.toX(line.ax + s), state.toY(line.ay + 6'f32 - s), state.toX(line.ax + 11'f32 - s), state.toY(line.ay + 7'f32 - s))
      of aaNone:
        discard
  t.draw(ScreenRenderer.mScreenMaterials[2])

proc drawFrames(state: LocalAchMapState, client: ClientInstance, special: bool) =
  let image = if special: texture(frameSpecial, client, frameTextureSpecial) else: texture(frameNormal, client, frameTexture)
  if not image.toBool():
    return
  let description = image.deref()[].getDescription()
  if description.width <= 0 or description.height <= 0:
    return
  let used = if special: 12'f32 else: 6'f32
  let corner = if special: 4'f32 else: 2'f32
  let du = 1'f32 / float32(description.width)
  let dv = 1'f32 / float32(description.height)
  let cuts = [0'f32, corner, used - corner, used]
  let t = Tessellator.instance
  t.begin(0'i32)
  for i in 0 ..< achCount:
    if achDefs[i].special != special or not state.map.nodeDrawn(achievementsStore.unlocked, i):
      continue
    let light = nodeBrightness(achLook(achievementsStore.unlocked, i))
    let x = state.map.nodeX(i) - 2'f32
    let y = state.map.nodeY(i) - 2'f32
    let xs = [x, x + corner, x + achFrameSize - corner, x + achFrameSize]
    let ys = [y, y + corner, y + achFrameSize - corner, y + achFrameSize]
    t.color(light, light, light, 1'f32)
    for row in 0 .. 2:
      for column in 0 .. 2:
        t.quadUV(state.toX(xs[column]), state.toY(ys[row]), state.toX(xs[column + 1]), state.toY(ys[row + 1]),
          cuts[column] * du, cuts[row] * dv, cuts[column + 1] * du, cuts[row + 1] * dv)
  t.draw(ScreenRenderer.mScreenMaterials[3], image)

proc drawIcons(state: LocalAchMapState) =
  let renderer = ItemRenderer.getInstance()
  if renderer == nil:
    return
  let scale = 1'f32 / state.map.zoom
  for i in 0 ..< achCount:
    if not state.map.nodeDrawn(achievementsStore.unlocked, i):
      continue
    let id = achDefs[i].iconId
    if id <= 0 or id >= 0x200 or Item.mItems[id] == nil:
      continue
    var item = initItemInstance(id, 1, achDefs[i].iconAux)
    if item.item == nil:
      continue
    let cx = state.toX(state.map.nodeX(i) + 11'f32)
    let cy = state.toY(state.map.nodeY(i) + 11'f32)
    let reachable = achCanUnlock(achievementsStore.unlocked, i)
    let light = if reachable: 1'f32 else: 0.1'f32
    let blk = item.blockObj
    if blk != nil and BlockTessellator.canRender(BlockGraphics.mBlocks[blk.blockId.value].getBlockShape()):

      renderer.renderGuiItemNew(item, 0'i32, cx - 7'f32, cy - 9'f32, 1'f32, light, scale, false)
      continue

    let icon = item.getIcon(0'i32, false)
    if icon == nil:
      continue
    let color =
      if blk != nil: blk.getColor(int32(cast[int16](item.getAuxValue()))) and 0xffffff'i32
      else: item.item.getColor(item).toARGB()
    let glint = if reachable and item.isGlint(): 1'i32 else: 0'i32
    renderer.iconBlit(ItemRenderer.getGraphics(item), cx - 8'f32, cy - 8'f32 + float32(item.item.getIconYOffset()),
      inset(icon[]), 16'f32, 16'f32, light, 1'f32, color, scale, IconBlitGlint(glint))
proc scissor(client: ClientInstance, x, y, w, h: float32) =
  let scale = GuiData.getGuiScale()
  let width = float32(client.getUIWidth())
  let height = float32(client.getUIHeight())
  if width <= 0'f32 or height <= 0'f32:
    return
  MceEnableScissorTest.mScissorTestEnabled = true
  MceEnableScissorTest.mActiveScissorBox = [x * scale / width, (height - (y + h) * scale) / height, w * scale / width,
    h * scale / height]

proc drawMap(state: LocalAchMapState, client: ClientInstance) =
  let wasEnabled = MceEnableScissorTest.mScissorTestEnabled
  let wasBox = MceEnableScissorTest.mActiveScissorBox
  scissor(client, state.left, state.top, state.map.w, state.map.h)
  ScreenRenderer.singleton()[].fill(state.left, state.top, state.left + state.map.w, state.top + state.map.h, rgb(0'f32, 0'f32, 0'f32))
  drawGround(state, client)
  drawLines(state)
  drawFrames(state, client, false)
  drawFrames(state, client, true)
  drawIcons(state)
  if state.aim and not state.touch:

    let x = GuiData.floorAlignToScreenPixel(state.left + state.map.w * 0.5'f32)
    let y = GuiData.floorAlignToScreenPixel(state.top + state.map.h * 0.5'f32)
    let renderer = ScreenRenderer.singleton()
    renderer[].fill(x - 5'f32, y - 1'f32, x + 5'f32, y + 1'f32, rgb(0'f32, 0'f32, 0'f32))
    renderer[].fill(x - 1'f32, y - 5'f32, x + 1'f32, y + 5'f32, rgb(0'f32, 0'f32, 0'f32))
    renderer[].fill(x - 4'f32, y - 0.5'f32, x + 4'f32, y + 0.5'f32, rgb(1'f32, 1'f32, 1'f32))
    renderer[].fill(x - 0.5'f32, y - 4'f32, x + 0.5'f32, y + 4'f32, rgb(1'f32, 1'f32, 1'f32))
  MceEnableScissorTest.mScissorTestEnabled = wasEnabled
  MceEnableScissorTest.mActiveScissorBox = wasBox

proc lineWidth(font: Font, text: string): int32 =
  font.getLineLength(text, 1'f32, false)

proc wrap(font: Font, text: string, width: int32): seq[string] =
  for paragraph in text.split('\n'):
    var line = ""
    for word in paragraph.split(' '):
      let candidate = if line.len == 0: word else: line & " " & word
      if lineWidth(font, candidate) <= width:
        line = candidate
        continue
      if line.len != 0:
        result.add line
      line = word
      while lineWidth(font, line) > width:
        var cut = line.len
        while cut > 0:
          dec cut
          while cut > 0 and (ord(line[cut]) and 0xc0) == 0x80:
            dec cut
          if lineWidth(font, line.substr(0, cut - 1)) <= width:
            break
        if cut <= 0:
          break
        result.add line.substr(0, cut - 1)
        line = line.substr(cut)
    if line.len != 0:
      result.add line

proc drawTip(state: LocalAchMapState, client: ClientInstance, area: var RectangleArea) =
  let index = state.hovered()
  if index < 0:
    return
  let unlocked = achievementsStore.unlocked
  let tip = achTip(unlocked, index)
  if not tip.shown:
    return
  let font = client.getFont()
  if font == nil:
    return
  let title = if tip.unknown: I18n.get("achievement.unknown") else: I18n.get(tip.title)
  let width = max(lineWidth(font, title), int32(tipWidth))
  var body: seq[string]
  var bodyColor = rgb(0.627'f32, 0.627'f32, 0.627'f32)
  if tip.body == 0:
    body = wrap(font, I18n.get(achDescKey(index)), width)
  elif tip.body == 1:
    body = wrap(font, I18n.get("achievement.requires", @[I18n.get(achNameKey(achDefs[index].parent))]), width)
    bodyColor = rgb(0.439'f32, 0.314'f32, 0.314'f32)
  var height = float32(body.len) * tipLine
  if tip.taken:
    height += 12'f32

  var x = state.pointerX + 12'f32
  var y = state.pointerY - 4'f32
  if state.aim and not state.touch:
    x = state.left + state.map.w * 0.5'f32 + 12'f32
    y = state.top + state.map.h * 0.5'f32 - 4'f32
  if state.touch:

    let cx = state.map.nodeX(index) + 11'f32
    let cy = state.map.nodeY(index) + 11'f32
    if cx < 0'f32 or cy < 0'f32 or cx > state.map.w * state.map.zoom or cy > state.map.h * state.map.zoom:
      return
    x = state.toX(state.map.nodeX(index) + achHitSize) + 6'f32
    y = state.toY(state.map.nodeY(index))
  let screenWidth = float32(client.getUIWidth()) * GuiData.getInvGuiScale()
  let screenHeight = float32(client.getUIHeight()) * GuiData.getInvGuiScale()
  let boxWidth = float32(width) + 6'f32
  let boxHeight = height + 12'f32 + 6'f32

  if x - 3'f32 + boxWidth > screenWidth:
    x = (if state.touch: state.toX(state.map.nodeX(index)) - 6'f32 else: x - 24'f32) - float32(width)
  x = max(3'f32, min(x, screenWidth - boxWidth + 3'f32))
  y = max(3'f32, min(y, screenHeight - boxHeight + 3'f32))
  x = GuiData.floorAlignToScreenPixel(x)
  y = GuiData.floorAlignToScreenPixel(y)
  ScreenRenderer.singleton()[].fill(x - 3'f32, y - 3'f32, x - 3'f32 + boxWidth, y - 3'f32 + boxHeight, rgb(0'f32, 0'f32, 0'f32, 0.75'f32))
  let reachable = achCanUnlock(unlocked, index)
  let titleColor =
    if reachable: (if tip.special: rgb(1'f32, 1'f32, 0.5'f32) else: rgb(1'f32, 1'f32, 1'f32))
    else: (if tip.special: rgb(0.5'f32, 0.5'f32, 0.25'f32) else: rgb(0.5'f32, 0.5'f32, 0.5'f32))
  font.drawShadow(title, x, y, titleColor, false, nil)
  for i, line in body:
    font.drawShadow(line, x, y + 12'f32 + float32(i) * tipLine, bodyColor, false, nil)
  if tip.taken:
    font.drawShadow(I18n.get("achievement.taken"), x, y + 12'f32 + float32(body.len) * tipLine + 4'f32,
      rgb(0.565'f32, 0.565'f32, 1'f32), false, nil)
  area.set(x - 3'f32, y - 3'f32, x - 3'f32 + boxWidth, y - 3'f32 + boxHeight)

method clone*(self: LocalAchMapRenderer): UICustomRenderer =
  LocalAchMapRenderer(state: self.state, tip: self.tip)

method update*(self: LocalAchMapRenderer, client: ClientInstance, owner: UIControl): bool =
  true

method render*(self: LocalAchMapRenderer, client: ClientInstance, owner: UIControl, pass: int32, renderAabb: var RectangleArea) =
  let state = self.state
  if state == nil or client == nil:
    return
  if self.tip:
    if state.placed:
      drawTip(state, client, renderAabb)
    return
  let position = owner.getPosition()
  let size = owner.getSize()
  if size.x < 1'f32 or size.y < 1'f32:
    return
  state.left = position.x
  state.top = position.y
  if not state.placed:
    state.map = initAchMap(size.x, size.y)
    state.placed = true
  else:
    state.map.resize(size.x, size.y)
  drawMap(state, client)
  renderAabb.set(position.x, position.y, position.x + size.x, position.y + size.y)

proc findNamed(control: UIControl, name: string): UIControl =
  if control == nil:
    return nil
  if control.name == name:
    return control
  for child in control.children:
    let found = findNamed(child, name)
    if found != nil:
      return found

proc attach*(state: LocalAchMapState, view: ScreenView, pressId: int16, arrowIds: array[4, int16]) =
  if view == nil or view.visualTree == nil:
    return
  let root = view.visualTree.getRootControl()
  let map = findNamed(root, mapControlName)
  let input = findNamed(root, inputControlName)
  let tip = findNamed(root, tipControlName)
  if map == nil or input == nil or tip == nil:
    return
  for (control, isTip) in [(map, false), (tip, true)]:
    let render = control.getComponent(CustomRenderComponent)
    if render != nil and (render.renderer == nil or not (render.renderer of LocalAchMapRenderer) or
        LocalAchMapRenderer(render.renderer).state != state):
      render.setRenderer(LocalAchMapRenderer(state: state, tip: isTip))
  let existing = input.getComponent(ScrollViewComponent)
  if existing == nil or not (existing of LocalAchMapInput) or LocalAchMapInput(existing).state != state:

    let component = LocalAchMapInput(state: state, view: view)
    construct(ScrollViewComponent(component), input)
    component.setScrollViewPort(weak(input.weakRef()))
    component.pressId = pressId
    component.arrowIds = arrowIds
    input.setComponent(ScrollViewComponent(component))
    view.visualTree.updateControlCollectionFromRoot()
    localAchMapCurrent = state

    state.pointerX = view.pointerLocation.x
    state.pointerY = view.pointerLocation.y
    state.pointerKnown = true

{.pop.}
