import gamemath
import api

func fmodD(x, y: float64): float64 =
  x mod y

func absf(x: float32): float32 =
  cast[float32](cast[uint32](x) and 0x7fffffff'u32)

proc applySelection(self: ScrollingPane, item: int32) =
  if (self.flags and 0x20) == 0:
    let accepted = self.onSelect(item, true)
    if self.selectedItemId != item and accepted:
      discard self.onSelect(self.selectedItemId, false)
      self.selectedItemId = item
  else:
    let accepted = self.onSelect(item, not self.selection[item])
    self.selection[item] = accepted

proc snapTarget(self: ScrollingPane, x, y: var float32): bool =
  if not self.unkfb:
    if (self.flags and 0x10) != 0:
      return false
    x = if self.unk144 >= self.contentOffset.x: self.unk144 else: self.contentOffset.x
    if not (0 >= x):
      x = 0
    let current = self.contentOffset.y
    y = minss(0, maxss(current, self.unk148))
    return not (zfEq(x, self.contentOffset.x) and zfEq(y, current))
  let pageWidth = self.unk17c.width
  let current = self.contentOffset.y
  x = float32(pageWidth) * floor(self.contentOffset.x / float32(pageWidth) + 0.5'f32)
  let pageHeight = self.unk17c.height
  y = float32(pageHeight) * floor(current / float32(pageHeight) + 0.5'f32)
  true

proc placeContent(self: ScrollingPane, x, y: float32) =
  self.contentOffset = Vec3(x: x, y: y, z: 0)
  self.unk48 = -x
  self.unk4c = -y

proc indicator(viewSize, contentSize: int32, track, offset: float32, towardEnd: bool, length: var float32): float32 =
  length = maxss(floor(float32(viewSize div contentSize) * track + 0.5'f32), cast[float32](0x41355555'u32))

  if (if towardEnd: not (offset > 0) else: offset <= 0):
    if float32(-(contentSize - viewSize)) <= offset:
      if towardEnd:
        return (track - length) * (-offset / float32(contentSize - viewSize))
      return (length - track) * (offset / float32(contentSize - viewSize))
    var rest: float32
    if towardEnd:
      rest = float32(contentSize) - float32(viewSize) + offset + length
    else:
      rest = float32(contentSize) - float32(viewSize) + length + offset
    rest = maxss(rest, cast[float32](0x40155555'u32))
    length = floor(rest + 0.5'f32)
    return track - length
  let rest = maxss(length - offset, cast[float32](0x40155555'u32))
  length = floor(rest + 0.5'f32)
  1.0

proc didEndDragging(self: ScrollingPane) {.impl: "scrollingpane_didEndDragging".} =
  discard

proc didEndDecelerating(self: ScrollingPane) {.impl: "scrollingpane_didEndDecelerating".} =
  discard

proc willBeginDecelerating(self: ScrollingPane) {.impl: "scrollingpane_willBeginDecelerating".} =
  discard

proc willBeginDragging(self: ScrollingPane) {.impl: "scrollingpane_willBeginDragging".} =
  discard

proc construct(self: ScrollingPane, flags: int32, bounds: IntRectangle, itemRect: IntRectangle, columns: int32, numItems: int32, guiScale: float32, a6: IntRectangle) {.impl: "scrollingpane_construct".} =
  construct(GuiElement(self), true, true, 0, 0, 0x18, 0x18)
  self.flags = flags
  self.numItems = numItems
  self.unk48 = 0
  self.unk4c = 0
  self.guiScale = guiScale
  self.invGuiScale = 1.0'f32 / guiScale
  self.bounds = bounds
  self.itemRect = itemRect
  self.unkb4 = -1
  self.unkd4 = -1.0
  self.unkec = cast[float32](0x3f733333'u32)
  self.unk17c = bounds
  self.unk190 = true
  self.unk1a0 = -1
  self.holdTime = -1
  self.unk1a8 = -1
  self.unk1bc = false
  self.selectedItemId = -1
  construct(self.verticalScrollBar)
  construct(self.horizontalScrollBar)
  self.unk28c = 1
  self.unk290 = 1
  self.timer = initTimer(60.0'f32)
  self.unk2bc = false
  self.unk2bd = false
  self.unk2c0 = -9999.0
  self.unk2c4 = -9999.0
  self.dirty = true
  self.renderSelected = true
  self.scrollT = 0
  self.unk88 = initRectangleArea(float32(bounds.x), float32(bounds.y), float32(bounds.x + bounds.width), float32(bounds.y + bounds.height), true)
  self.unk98 = initRectangleArea(float32(bounds.x), float32(bounds.y), float32(bounds.x + bounds.width), float32(bounds.y + bounds.height), true)
  self.unk78 = IntRectangle(x: 0, y: 0, width: 1, height: 1)
  if a6.width < 1:
    self.unk78 = itemRect
  else:
    self.unk78 = a6
  self.deltas = newSeqOfCap[float32](0x80)
  var cols = columns
  if cols < 1:
    cols = self.bounds.width div self.unk78.width
  self.columns = if 0 < cols: cols else: 1
  self.unk194 = 0
  self.unk198 = 1
  self.recalculateRows(numItems)
  if (self.flags and 0x20) == 0:
    self.selectedItemId = 0
  else:
    self.selection[0] = true
  self.dirty = true
  self.verticalScrollBar.unk8 = cast[float32](0x40155555'u32)
  self.verticalScrollBar.unkc = cast[float32](0x40155555'u32)
  self.horizontalScrollBar.unk8 = cast[float32](0x40155555'u32)
  self.horizontalScrollBar.unkc = cast[float32](0x40155555'u32)
  self.verticalScrollBar.unk0 = float32(self.bounds.width + self.bounds.x) + cast[float32](0xc0155555'u32)
  self.verticalScrollBar.unk4 = float32(bounds.y)
  self.horizontalScrollBar.unk0 = 0.0'f32
  self.horizontalScrollBar.unk4 = float32(self.bounds.height + self.bounds.y) + cast[float32](0xc0155555'u32)
  self.verticalScrollBar.createMouseScrollBars()
  self.verticalScrollBar.unk44.unk8 = 2.0'f32
  self.verticalScrollBar.unk44.unkc = 2.0'f32

proc recalculateRows(self: ScrollingPane, numItems: int32) {.impl: "scrollingpane_recalculateRows".} =
  self.rows = (numItems - 1) div self.columns + 1
  self.selection = newSeq[bool](max(numItems, 0'i32))

proc setSelected(self: ScrollingPane, item: int32, selected: bool) {.impl: "scrollingpane_setSelected".} =
  if (self.flags and 0x20) == 0:
    if selected:
      self.selectedItemId = item
    elif self.selectedItemId == item:
      self.selectedItemId = -1
  else:
    self.selection[item] = selected
  self.dirty = true

proc tick(self: ScrollingPane) {.impl: "scrollingpane_tick".} =
  if (self.flags and 0x200) == 0:
    return
  self.updateScrollFade(self.verticalScrollBar)
  self.updateScrollFade(self.horizontalScrollBar)

proc updateScrollFade(self: ScrollingPane, bar: var ScrollBar) {.impl: "scrollingpane_updateScrollFade".} =
  if bar.unk18 == 0:
    bar.unk14 = bar.unk14 + -0.1'f32
    if 0.0'f32 < bar.unk14:
      return
    bar.unk14 = 0.0'f32
  elif bar.unk18 == 1:
    bar.unk14 = bar.unk14 + 0.33'f32
    if not (bar.unk14 >= 1.0'f32):
      return
    bar.unk14 = 1.0'f32
  else:
    return
  bar.unk18 = -1

proc getGridItemFor_slow(self: ScrollingPane, item: int32, gridItem: var ScrollingPaneGridItem): bool {.impl: "scrollingpane_getGridItemForslow".} =
  let offsetX = self.unk48
  let offsetY = self.unk4c
  let wrapX = (self.flags and 4) != 0
  let wrapY = (self.flags and 8) != 0
  let cellWidth = self.unk78.width
  let cellHeight = self.unk78.height
  var left = offsetX
  if wrapX:
    left = float32(fmodD(float64(offsetX), float64(float32(self.columns * cellWidth))))
  var top = offsetY
  if wrapY:
    top = float32(fmodD(float64(offsetY), float64(float32(self.rows * cellHeight))))
  left = left / float32(cellWidth)
  top = top / float32(cellHeight)
  var bottom = float32(self.bounds.height) + -1.0'f32
  var right = float32(self.bounds.width) + -1.0'f32 + offsetX
  if wrapX:
    right = float32(fmodD(float64(right), float64(float32(self.columns * cellWidth))))
  let firstColumn = ftoi(left)
  let firstRow = ftoi(top)
  bottom = bottom + offsetY
  if wrapY:
    bottom = float32(fmodD(float64(bottom), float64(float32(self.rows * cellHeight))))
  let row = item div self.columns
  gridItem.id = item
  let column = item - self.columns * row
  gridItem.x = float32(cellWidth * column) + float32(self.bounds.x) + ((left - float32(firstColumn)) - offsetX)
  gridItem.y = float32(cellHeight * row) + float32(self.bounds.y) + ((top - float32(firstRow)) - offsetY)
  gridItem.column = column
  gridItem.row = row
  if column < firstColumn:
    return false
  column <= ftoi(right / float32(cellWidth)) and row <= ftoi(bottom / float32(cellHeight)) and firstRow <= row

proc getItemForPos(self: ScrollingPane, x: float32, y: float32, a2: bool): ScrollingPaneGridItem {.impl: "scrollingpane_getItemForPos".} =
  var px = x
  var py = y
  if a2:
    px = px - float32(self.bounds.x)
    py = py - float32(self.bounds.y)
  px = px + self.unk48
  py = py + self.unk4c
  if (self.flags and 4) != 0:
    px = float32(fmodD(float64(px), float64(float32(self.columns * self.unk78.width))))
  if (self.flags and 8) != 0:
    py = float32(fmodD(float64(py), float64(float32(self.rows * self.unk78.height))))
  let cellHeight = self.unk78.height
  px = px / float32(self.unk78.width)
  result.x = px
  result.y = py / float32(cellHeight)
  result.column = ftoi(px)
  result.row = ftoi(py / float32(cellHeight))
  result.id = result.row *% self.columns +% result.column

proc renderPane(self: ScrollingPane, x: int32, y: int32, alpha: float32, game: MinecraftGame) {.impl: "scrollingpane_renderPane".} =
  var pointer = false
  if game != nil:
    pointer = true
    if game.getInput().getCurrentInputMode() != InputMode.mouse:
      pointer = game.getPrimaryClientInstance().getHoloInput().isVRMode()
  self.handleUserInput(pointer)
  if game.getPrimaryClientInstance().getHoloInput().isVRMode() and (self.flags and 0x10) == 0:
    let direction = int32(MenuGamePad.getDirection(3))
    if direction == 2:
      self.scrollDownBy(1.0)
      self.calculateAndSetCurrentMouseScrollT()
    elif direction == 1:
      self.scrollUpBy(1.0)
      self.calculateAndSetCurrentMouseScrollT()
  self.timer.advanceTime()
  if self.unk2bc and self.unk194 == 0:
    if self.timer.getTicks() > 0:
      var step = 0'i32
      while true:
        self.stepThroughDecelerationAnimation(false)
        step += 1
        if not (step < self.timer.getTicks()):
          break
    self.unk18c = getTimeMs()
  if self.dirty:
    self.dirty = false
    self.refreshItems()
  var items: seq[ScrollingPaneGridItem]
  let scrollX = self.unk48
  let scrollY = self.unk4c
  let wrapX = (self.flags and 4) != 0
  let wrapY = (self.flags and 8) != 0
  var firstX = scrollX
  if wrapX:
    firstX = float32(fmodD(float64(scrollX), float64(float32(self.columns * self.unk78.width))))
  let cellHeight = self.unk78.height
  var firstY = scrollY
  if wrapY:
    firstY = float32(fmodD(float64(scrollY), float64(float32(self.rows * cellHeight))))
  let columns = self.columns
  let cellWidth = self.unk78.width
  var lastY = float32(self.bounds.height) + -1.0'f32
  var lastX = float32(self.bounds.width) + -1.0'f32 + scrollX
  if wrapX:
    lastX = float32(fmodD(float64(lastX), float64(float32(columns * cellWidth))))
  lastY = lastY + scrollY
  if wrapY:
    lastY = float32(fmodD(float64(lastY), float64(float32(self.rows * cellHeight))))
  let controller = game.useController()
  firstY = firstY / float32(cellHeight)
  firstX = firstX / float32(cellWidth)
  let firstRow = ftoi(firstY)
  let firstColumn = ftoi(firstX)
  let lastColumn = ftoi(lastX / float32(cellWidth))
  let lastRow = ftoi(lastY / float32(cellHeight))
  block follow:
    if controller:
      let first = columns * firstRow + firstColumn
      if self.selectedItemId < first and (self.flags and 0x800) == 0:
        self.scrollUpBy(float32(self.unk78.height) * ((float32(first) - float32(self.selectedItemId)) / float32(self.columns)))
        break follow
    if game.useController():
      let last = columns * lastRow + lastColumn
      if last < self.selectedItemId and (self.flags and 0x800) == 0:
        self.scrollDownBy(float32(self.unk78.height) * ((float32(self.selectedItemId) - float32(last)) / float32(self.columns)))
  if firstRow <= lastRow:
    let originX = firstX - float32(firstColumn) - self.unk48 + float32(self.bounds.x)
    let originY = firstY - float32(firstRow) - self.unk4c + float32(self.bounds.y)
    var row = firstRow
    while true:
      if firstColumn <= lastColumn:
        var column = firstColumn
        while true:
          let id = self.columns * row + column
          if (id or row) > -1 and id < self.numItems and
              ((self.flags and 4) != 0 or (column > -1 and column < self.columns)):
            let selected = if (self.flags and 0x20) == 0: id == self.selectedItemId else: self.selection[id]
            let px = float32(self.unk78.width * column) + originX
            let py = float32(self.unk78.height * row) + originY
            if game.useController() and selected and (self.flags and 0x800) == 0:
              if not (py > float32(self.bounds.y)):
                self.scrollUpBy(float32(self.unk78.height) + 6.0'f32)
              if float32(self.bounds.y + self.bounds.height) < float32(self.unk78.height) + py:
                self.scrollDownBy(float32(self.unk78.height) + 6.0'f32)
            items.add ScrollingPaneGridItem(id: id, column: ftoi(px), row: ftoi(py), x: px, y: py, selected: selected)
          let more = column < lastColumn
          column += 1
          if not more:
            break
      let more = row < lastRow
      row += 1
      if not more:
        break
  self.renderBatch(items, alpha, self.unk48, self.unk4c)
  if (self.flags and 0x200) != 0:
    let custom = (self.flags and 0x1000) != 0
    if custom:
      let thumb = self.verticalScrollBar.unk44
      let track = self.verticalScrollBar.unk4c
      thumb.unk0 = 5.0
      thumb.unk4 = 0
      track.unk0 = 5.0
      track.unk4 = 0
      let edge = self.verticalScrollBar.margin1c + -5.0'f32 + float32(self.bounds.width + self.bounds.x)
      let top = float32(self.bounds.y)
      let height = float32(self.bounds.height)
      let startMargin = self.verticalScrollBar.margin24
      let endMargin = self.verticalScrollBar.margin20
      track.area = RectangleArea(x0: edge + 5.0'f32, x1: edge + 15.0'f32, y0: startMargin + top, y1: endMargin + (height + top))
      thumb.area.x0 = edge + thumb.unk0
      thumb.area.x1 = edge + thumb.unk0 + 10.0'f32
      let length = (track.area.y1 - track.area.y0) * self.verticalScrollBar.scale
      let start = (height + endMargin - length) * self.scrollT + top + (1.0'f32 - self.scrollT) * startMargin
      thumb.area.y0 = start
      thumb.area.y1 = start + length
    self.verticalScrollBar.render(game, custom)

proc shouldUseMouseScrollbarLayout(T: typedesc[ScrollingPane], game: MinecraftGame): bool {.impl: "scrollingpane_shouldUseMouseScrollbarLayout".} =
  if game == nil:
    return false
  if int32(game.getInput().getCurrentInputMode()) == 1:
    return true
  game.getPrimaryClientInstance().getHoloInput().isVRMode()

proc handleUserInput(self: ScrollingPane, a0: bool) {.impl: "scrollingpane_handleUserInput".} =
  let pressed = MenuPointer.isPressed()
  let px = float32(int32(MenuPointer.getX())) * self.invGuiScale
  let py = float32(int32(MenuPointer.getY())) * self.invGuiScale
  let now = getTimeMs()
  let inside = self.unk88.isInside(px, py)
  let still = feq(px, self.unk2c0) and feq(py, self.unk2c4)
  self.unk2c0 = px
  self.unk2c4 = py
  var idle: bool
  if not pressed:
    idle = true
    if self.unk2bd and a0:
      let item = self.unk1a8
      var last = -1'i32
      if item != -1:
        self.applySelection(item)
        self.dirty = true
        last = self.unk1a8
      self.unk1d8 = last
      self.unk1a8 = -1
  else:
    idle = self.unk2bd
    if a0 and not idle:
      self.UpdateHighlightItem(px, py)
      idle = false
  discard self.handleMouseInput(0.0, true)
  if not a0 or (self.flags and 0x1000) == 0:
    if self.unk198 < 1 or (not self.unk2bd or pressed):
      if idle or not inside:
        if not still and self.unk194 > 0 and pressed:
          self.touchesMoved(px, py, now)
      elif self.unk190:
        self.unk198 = 1
        self.beginTracking(px, py, now)
        self.unk194 = 2
        self.UpdateHighlightItem(px, py)
    else:
      self.touchesEnded(px, py, now)
    self.calculateAndSetCurrentMouseScrollT()
  if self.unk1a0 > -1 and (self.flags and 0x400) == 0 and getTimeMs() - self.unk1a0 > 0x95:
    let item = self.unk1a8
    if item != -1 and not self.unkf8 and self.unkfa:
      self.applySelection(item)
      self.dirty = true
    self.unk1a0 = -1
  self.verticalScrollBar.unk28 = pressed and self.verticalScrollBar.unk28
  self.unk2bd = pressed

proc scrollUpBy(self: ScrollingPane, amount: float32) {.impl: "scrollingpane_scrollUpBy".} =
  self.adjustContentSize()
  self.setContentOffsetWithAnimation(Vec3(x: 0, y: self.contentOffset.y + amount, z: 0), false)
  var x, y: float32
  if self.snapTarget(x, y):
    self.placeContent(x, y)

proc calculateAndSetCurrentMouseScrollT(self: ScrollingPane) {.impl: "scrollingpane_calculateAndSetCurrentMouseScrollT".} =
  if (self.flags and 0x1000) != 0:
    var t = 0'f32
    let range = self.rows * self.unk78.height - self.bounds.height
    if range != 0:
      t = -self.contentOffset.y / float32(range)
    self.setScrollT(t)

proc scrollDownBy(self: ScrollingPane, amount: float32) {.impl: "scrollingpane_scrollDownBy".} =
  self.adjustContentSize()
  self.setContentOffsetWithAnimation(Vec3(x: 0, y: self.contentOffset.y - amount, z: 0), false)
  var x, y: float32
  if self.snapTarget(x, y):
    self.placeContent(x, y)

proc stepThroughDecelerationAnimation(self: ScrollingPane, a0: bool) {.impl: "scrollingpane_stepThroughDecelerationAnimation".} =
  if not self.decelerating:
    return
  let now = getTimeMs()
  if not a0:
    var missed = ftoi(floor(float32(now - self.unk18c) * 0.060000002'f32 + -0.5'f32))
    while missed > 0:
      self.stepThroughDecelerationAnimation(true)
      missed -= 1
  var x = self.velocityX + self.contentOffset.x
  var y = self.velocityY + self.contentOffset.y
  if (self.flags and 0x10) != 0:
    var bound = minss(maxss(x, self.unk144), 0'f32)
    if fne(bound, x):
      self.velocityX = 0
      x = bound

    let limited = minss(0'f32, maxss(y, self.unk148))
    if fne(limited, y):
      self.velocityY = 0
      y = limited
  if a0:
    self.contentOffset.x = x
    self.contentOffset.y = y
  else:
    self.setContentOffsetWithAnimation(Vec3(x: x, y: y, z: 0), false)
  var speedX = self.velocityX
  var speedY: float32
  if not self.unkfb:
    speedX = speedX * 0.95'f32
    self.velocityX = speedX
    speedY = 0.95'f32 * self.velocityY
    self.velocityY = speedY
  else:
    speedY = self.velocityY
  if not (absf(speedX) > 0.05'f32) and not a0 and not (absf(speedY) > 0.05'f32):
    self.verticalScrollBar.unk18 = 0
    self.horizontalScrollBar.unk18 = 0
    if not (absf(speedX) > 0.01'f32) and not (absf(speedY) > 0.01'f32):
      self.decelerating = false
      self.didEndDecelerating()
      return
  if (self.flags and 0x10) == 0:
    var pullX: float32
    if self.unk124 <= x:
      pullX = 0
      if self.unk130 < x:
        pullX = self.unk130 - x
    else:
      pullX = self.unk124 - x
    var pullY: float32
    if self.unk128 <= y:
      pullY = 0
      if self.unk134 < y:
        pullY = self.unk134 - y
    else:
      pullY = self.unk128 - y
    if zfNe(pullX, 0):
      if not (speedX * pullX > 0):
        self.velocityX = pullX * self.unk13c + speedX
      else:
        self.velocityX = pullX * self.unk140
    if zfNe(pullY, 0):
      if not (speedY * pullY > 0):
        self.velocityY = pullY * self.unk13c + speedY
      else:
        self.velocityY = pullY * self.unk140
  if not a0:
    self.unk18c = now

proc getAdditionalScrollBarWidth(self: ScrollingPane): int32 {.impl: "scrollingpane_getAdditionalScrollBarWidth".} =
  if (self.flags and 0x1000) == 0:
    return 0
  10

proc getScrollT(self: ScrollingPane): float32 {.impl: "scrollingpane_getScrollT".} =
  self.scrollT

proc renderBatch(self: ScrollingPane, items: var seq[ScrollingPaneGridItem], a1: float32, a2: float32, a3: float32) {.impl: "scrollingpane_renderBatch".} =
  var i = 0
  while i < items.len:
    self.renderItem(items[i], a1)
    inc i

proc renderItem(self: ScrollingPane, item: var ScrollingPaneGridItem, alpha: float32) {.impl: "scrollingpane_renderItem".} =
  discard

proc addDeltaPos(self: ScrollingPane, x: float32, y: float32, dt: float32, a3: int32) {.impl: "scrollingpane_addDeltaPos".} =
  if not (0.0'f32 >= dt):
    let step = 1.0'f32 / dt
    self.deltas.add (self.lastX - x) * step
    self.deltas.add (self.lastY - y) * step
    self.lastX = x
    self.lastY = y
    self.unke0 = 0
    self.unkd4 = dt + self.unkd4

proc UpdateHighlightItem(self: ScrollingPane, x: float32, y: float32) {.impl: "scrollingpane_UpdateHighlightItem".} =
  var px = (x - float32(self.bounds.x)) + self.unk48
  var py = (y - float32(self.bounds.y)) + self.unk4c
  if (self.flags and 4) != 0:
    px = float32(fmodD(float64(px), float64(float32(self.columns * self.unk78.width))))
  let cellHeight = self.unk78.height
  if (self.flags and 8) != 0:
    py = float32(fmodD(float64(py), float64(float32(self.rows * cellHeight))))
  var item = ftoi(py / float32(cellHeight)) *% self.columns +% ftoi(px / float32(self.unk78.width))
  if item < 0 or self.numItems <= item:
    self.unk1a8 = -1
    self.unk1a0 = -1
    self.holdTime = -1
  else:
    let inside = self.unk98.isInside(x, y)
    if not inside:
      item = -1
    self.unk1a8 = item
    self.selectedItemId = item
    var time = -1'i32
    if self.unk98.isInside(x, y):
      time = getTimeMs()
    self.unk1a0 = time
    self.holdTime = time

proc onSelect(self: ScrollingPane, item: int32) {.impl: "scrollingpane_onSelect".} =
  if item != -1:
    if (self.flags and 0x20) == 0:
      let accepted = self.onSelect(item, true)
      if self.selectedItemId != item and accepted:
        discard self.onSelect(self.selectedItemId, false)
        self.selectedItemId = item
    else:
      let accepted = self.onSelect(item, not self.selection[item])
      self.selection[item] = accepted
    self.dirty = true

proc handleMouseInput(self: ScrollingPane, delta: float32, a1: bool): bool {.impl: "scrollingpane_handleMouseInput".} =
  if (self.flags and 0x1000) == 0:
    return false
  let pressed = MenuPointer.isPressed()
  let px = float32(int32(MenuPointer.getX())) * self.invGuiScale
  let py = float32(int32(MenuPointer.getY())) * self.invGuiScale
  if not pressed:
    if a1:
      return false
    let area = RectangleArea(x0: self.unk88.x0, x1: self.verticalScrollBar.unk4c.area.x1, y0: self.unk88.y0, y1: self.unk88.y1)
    if not area.isInside(px, py):
      return false
    self.setScrollT(delta * -0.1'f32 + self.scrollT)
    return true
  var t: float32
  if not self.verticalScrollBar.unk44.area.isInside(px, py) and not self.verticalScrollBar.unk28:
    let track = self.verticalScrollBar.unk4c
    if not track.area.isInside(px, py):
      return false
    let start = track.area.y0
    t = (py - start) / (track.area.y1 - start)
  else:
    self.verticalScrollBar.unk28 = true
    let thumbStart = self.verticalScrollBar.unk44.area.y0
    if not self.unk2bd:
      ScrollingPane.grabOffset = py - thumbStart
    let track = self.verticalScrollBar.unk4c
    let start = track.area.y0
    t = (py - start - ScrollingPane.grabOffset) / (track.area.y1 - start - self.verticalScrollBar.unk44.area.y1 + thumbStart)
  self.setScrollT(t)
  false

proc touchesEnded(self: ScrollingPane, x: float32, y: float32, a2: int32) {.impl: "scrollingpane_touchesEnded".} =
  self.unk198 = 0
  self.holdTime = -1
  self.unkfa = false
  var coasting = self.decelerating
  if self.unkf8:
    self.unkf8 = false
    if a2 - self.lastMoveTime < 0x65:
      self.snapshot = self.contentOffset
      self.startDecelerationAnimation(false)
    self.didEndDragging()
    coasting = self.decelerating
  if not coasting:
    if self.unk4c < 0 or float32(self.bounds.height) < self.unk4c:
      self.snapshot = self.contentOffset
      self.startDecelerationAnimation(true)
    else:
      var tx, ty: float32
      if self.snapTarget(tx, ty):
        self.placeContent(tx, ty)
      self.verticalScrollBar.unk18 = 0
      self.horizontalScrollBar.unk18 = 0
  let start = self.trackStartTouch
  if not (start.z * start.z + (start.x - x) * (start.x - x) + (start.y - y) * (start.y - y) > 36.0'f32) and self.unk1a8 > -1:
    self.applySelection(self.unk1a8)
    self.dirty = true
  self.unk194 = 0

proc touchesBegan(self: ScrollingPane, x: float32, y: float32, a2: int32) {.impl: "scrollingpane_touchesBegan".} =
  if self.unk190:
    self.unk198 = 1
    self.beginTracking(x, y, a2)
    self.unk194 = 2
    self.UpdateHighlightItem(x, y)

proc touchesMoved(self: ScrollingPane, x: float32, y: float32, a2: int32) {.impl: "scrollingpane_touchesMoved".} =
  self.unk191 = true
  let startX = self.trackStartTouch.x
  let startY = self.trackStartTouch.y
  if not self.unkf8:
    if not (absf(x - startX) >= 5.0'f32) or (self.flags and 1) != 0:
      if not (absf(y - startY) >= 5.0'f32):
        return
      if (self.flags and 2) != 0:
        return
    self.willBeginDragging()
    self.unkf8 = true
    self.firstMove = true
    if (self.flags and 0x200) != 0:
      if (self.flags and 1) == 0 and self.unk17c.width < self.unk28c:
        self.horizontalScrollBar.unk18 = 1
      if (self.flags and 2) == 0 and self.unk17c.height < self.unk290:
        self.verticalScrollBar.unk18 = 1
  var nx = if (self.flags and 1) == 0: x - startX + self.trackStartOffset.x else: self.contentOffset.x
  var ny = if (self.flags and 2) == 0: y - startY + self.trackStartOffset.y else: self.contentOffset.y
  if (self.flags and 0x10) == 0:
    var past = maxss(nx, 0'f32)
    nx = nx - (if nx < self.unk144: nx - self.unk144 else: past) * 0.5'f32

    past = maxss(0'f32, ny)
    ny = ny - (if ny < self.unk148: ny - self.unk148 else: past) * 0.5'f32
  else:
    if nx <= self.unk144:
      nx = self.unk144
    if not (0 >= nx):
      nx = 0
    if not (ny > self.unk148):
      ny = self.unk148
    if not (0 >= ny):
      ny = 0
  if self.firstMove:
    self.firstMove = false
    self.trackStartTouch = Vec3(x: x, y: y, z: 0)
  else:
    self.setContentOffsetWithAnimation(Vec3(x: nx, y: ny, z: 0), false)
    self.lastMoveTime = a2

proc onHoldItem(self: ScrollingPane) {.impl: "scrollingpane_onHoldItem".} =
  let item = self.unk1a8
  if item != -1 and not self.unkf8 and self.unkfa:
    if (self.flags and 0x20) == 0:
      let accepted = self.onSelect(item, true)
      if self.selectedItemId != item and accepted:
        discard self.onSelect(self.selectedItemId, false)
        self.selectedItemId = item
    else:
      let accepted = self.onSelect(item, not self.selection[item])
      self.selection[item] = accepted
    self.dirty = true
  self.unk1a0 = -1

proc handleMouseInput(self: ScrollingPane, delta: float32): bool {.impl: "scrollingpane_handleMouseInputV2".} =
  self.handleMouseInput(delta, false)

proc setScrollT(self: ScrollingPane, t: float32) {.impl: "scrollingpane_setScrollT".} =
  let clamped = if 1.0'f32 < t: 1.0'f32 else: maxss(0'f32, t)
  self.scrollT = clamped
  let viewHeight = self.bounds.height
  let contentHeight = self.rows * self.unk78.height
  if contentHeight <= viewHeight:
    return
  self.adjustContentSize()
  self.setContentOffsetWithAnimation(Vec3(x: 0, y: -(clamped * float32(contentHeight - viewHeight)), z: 0), false)
  var x, y: float32
  if self.snapTarget(x, y):
    self.placeContent(x, y)

proc contentOffset(self: ScrollingPane): var Vec3 {.impl: "scrollingpane_contentOffset".} =
  self.contentOffset

proc beginTracking(self: ScrollingPane, x: float32, y: float32, a2: int32) {.impl: "scrollingpane_beginTracking".} =
  if self.unkfa:
    return
  self.decelerating = false
  self.unk2bc = false
  self.adjustContentSize()
  block settle:
    var tx, ty: float32
    if not self.unkfb:
      if (self.flags and 0x10) != 0:
        break settle
      tx = if not (self.unk144 >= self.contentOffset.x): self.contentOffset.x else: self.unk144
      if not (0 >= tx):
        tx = 0
      let current = self.contentOffset.y
      ty = minss(0, maxss(self.unk148, current))
      if feq(tx, self.contentOffset.x) and zfEq(ty, current):
        break settle
    else:
      let pageWidth = float32(self.unk17c.width)
      let current = self.contentOffset.y
      tx = pageWidth * floor(self.contentOffset.x / pageWidth + 0.5'f32)
      let pageHeight = float32(self.unk17c.height)
      ty = pageHeight * floor(current / pageHeight + 0.5'f32)
    self.setContentOffsetWithAnimation(Vec3(x: tx, y: ty, z: 0), false)
  self.trackStartOffset = self.contentOffset
  self.trackStartTouch = Vec3(x: x, y: y, z: 0)
  self.trackLastTime = float32(a2)
  self.trackLastOffset = self.contentOffset
  self.unkfa = true
  self.unkf8 = false
  self.unk191 = false

proc stopDecelerationAnimation(self: ScrollingPane) {.impl: "scrollingpane_stopDecelerationAnimation".} =
  self.decelerating = false
  self.unk2bc = false

proc adjustContentSize(self: ScrollingPane) {.impl: "scrollingpane_adjustContentSize".} =
  var width = self.columns * self.unk78.width
  if width < self.bounds.width:
    width = self.bounds.width
  self.unk28c = width
  var height = self.rows * self.unk78.height
  if height < self.bounds.height:
    height = self.bounds.height
  self.unk290 = height
  self.unk144 = float32(self.unk17c.width - width)
  self.unk148 = float32(self.unk17c.height - height)
  self.unk14c = 0

proc snapContentOffsetToBounds(self: ScrollingPane, animated: bool) {.impl: "scrollingpane_snapContentOffsetToBounds".} =
  var x, y: float32
  if self.snapTarget(x, y):
    self.setContentOffsetWithAnimation(Vec3(x: x, y: y, z: 0), animated)

proc setContentOffset(self: ScrollingPane, x: float32, y: float32) {.impl: "scrollingpane_setContentOffset".} =
  self.setContentOffsetWithAnimation(Vec3(x: x, y: y, z: 0.0'f32), false)

proc setContentOffset(self: ScrollingPane, offset: Vec3) {.impl: "scrollingpane_setContentOffsetV2".} =
  self.setContentOffsetWithAnimation(offset, false)

proc startDecelerationAnimation(self: ScrollingPane, a0: bool) {.impl: "scrollingpane_startDecelerationAnimation".} =
  let offsetX = self.contentOffset.x
  let offsetY = self.contentOffset.y
  let lastX = self.trackLastOffset.x
  let lastY = self.trackLastOffset.y
  let rate = 1.0'f32 / ((float32(getTimeMs()) - self.trackLastTime) * cast[float32](0x3d888889'u32))
  let speedX = (offsetX - lastX) * rate
  let speedY = rate * (offsetY - lastY)
  self.velocityX = speedX
  self.velocityY = speedY
  self.unk120 = 0
  let minX = self.unk144
  self.unk124 = minX
  let minY = self.unk148
  self.unk128 = minY
  self.unk12c = self.unk14c
  self.unk130 = Vec3.ZERO.x
  self.unk134 = Vec3.ZERO.y
  self.unk138 = Vec3.ZERO.z
  let paging = self.unkfb
  if not paging:
    self.unk13c = cast[float32](0x3cf5c28f'u32)
    self.unk140 = cast[float32](0x3da3d70a'u32)
  else:
    let fromX = self.snapshot.x
    let pageWidth = float32(self.unk17c.width)
    let pageStartX = floor(fromX / pageWidth) * pageWidth
    self.unk124 = if pageStartX <= minX: self.unk144 else: pageStartX
    let fromY = self.snapshot.y
    let pageHeight = float32(self.unk17c.height)
    let pageStartY = floor(fromY / pageHeight) * pageHeight
    self.unk128 = if pageStartY <= minY: self.unk148 else: pageStartY
    let pageEndX = pageWidth * ceil(fromX / pageWidth)
    self.unk130 = if not (pageEndX >= 0): pageEndX else: 0'f32
    let pageEndY = pageHeight * ceil(fromY / pageHeight)
    self.unk134 = if not (pageEndY >= 0): pageEndY else: 0'f32
    self.unk140 = cast[float32](0x3da3d70a'u32)
    self.unk13c = cast[float32](0x3e199999'u32)
  let threshold = if paging: cast[float32](0x3faaaaab'u32) else: cast[float32](0x3eaaaaab'u32)
  if threshold < absf(speedX) or a0 or threshold < absf(speedY):
    self.decelerating = true
    self.unk2bc = true
    self.unk18c = getTimeMs()
    self.willBeginDecelerating()

proc hideScrollIndicators(self: ScrollingPane) {.impl: "scrollingpane_hideScrollIndicators".} =
  self.verticalScrollBar.unk18 = 0
  self.horizontalScrollBar.unk18 = 0

proc touchesCancelled(self: ScrollingPane, x: float32, y: float32, a2: int32) {.impl: "scrollingpane_touchesCancelled".} =
  self.touchesEnded(x, y, a2)

proc setContentOffsetWithAnimation(self: ScrollingPane, offset: Vec3, animated: bool) {.impl: "scrollingpane_setContentOffsetWithAnimation".} =
  self.contentOffset = offset
  self.unk48 = -offset.x
  self.unk4c = -offset.y
  if animated or (self.flags and 0x200) == 0:
    return
  if (self.flags and 1) == 0:
    var length: float32
    let position = indicator(self.unk17c.width, self.unk28c, -6.0'f32 + float32(self.unk17c.width), offset.x, true, length)
    self.horizontalScrollBar.unk0 = float32(self.bounds.x) + position
    self.horizontalScrollBar.unk8 = length
  if (self.flags and 2) == 0:
    var length: float32
    let position = indicator(self.unk17c.height, self.unk290, -6.0'f32 + float32(self.unk17c.height), offset.y, true, length)
    self.verticalScrollBar.unk4 = float32(self.bounds.y) + position
    self.verticalScrollBar.unkc = length

proc updateHorizontalScrollIndicator(self: ScrollingPane) {.impl: "scrollingpane_updateHorizontalScrollIndicator".} =
  let inset = if (self.flags and 1) != 0 or (self.flags and 0x200) == 0: 1.0'f32 else: 6.0'f32
  var length: float32
  let position = indicator(self.unk17c.width, self.unk28c, float32(self.unk17c.width) - inset, self.contentOffset.x, false, length)
  self.horizontalScrollBar.unk0 = float32(self.bounds.x) + position
  self.horizontalScrollBar.unk8 = length

proc updateVerticalScrollIndicator(self: ScrollingPane) {.impl: "scrollingpane_updateVerticalScrollIndicator".} =
  let inset = if (self.flags and 2) != 0 or (self.flags and 0x200) == 0: 1.0'f32 else: 6.0'f32
  var length: float32
  let position = indicator(self.unk17c.height, self.unk290, float32(self.unk17c.height) - inset, self.contentOffset.y, false, length)
  self.verticalScrollBar.unk4 = float32(self.bounds.y) + position
  self.verticalScrollBar.unkc = length

proc onNavigate(self: ScrollingPane, item: int32) {.impl: "scrollingpane_onNavigate".} =
  if item < self.columns:
    self.setContentOffsetWithAnimation(Vec3.ZERO, false)
  if (self.flags and 0x20) == 0:
    self.selectedItemId = item
  else:
    self.selection[item] = true
  self.dirty = true

proc onSelect(self: ScrollingPane, item: int32, selected: bool): bool {.impl: "scrollingpane_onSelectV2".} =
  selected

proc thereAreMoreItemsToDisplay(self: ScrollingPane): bool {.impl: "scrollingpane_thereAreMoreItemsToDisplay".} =
  self.bounds.height < self.rows * self.unk78.height

proc addFlag(self: ScrollingPane, flag: int32) {.impl: "scrollingpane_addFlag".} =
  self.flags = self.flags or flag

proc translate(self: ScrollingPane, x: float32, y: float32) {.impl: "scrollingpane_translate".} =
  self.bounds.x = self.bounds.x + ftoi(x)
  self.bounds.y = self.bounds.y + ftoi(y)
  self.unk88.x0 = self.unk88.x0 + x
  self.unk88.x1 = self.unk88.x1 + x
  self.unk88.y0 = self.unk88.y0 + y
  self.unk88.y1 = self.unk88.y1 + y
  self.unk98.x0 = self.unk98.x0 + x
  self.unk98.x1 = self.unk98.x1 + x
  self.unk98.y0 = self.unk98.y0 + y
  self.unk98.y1 = self.unk98.y1 + y
  self.horizontalScrollBar.unk0 = self.horizontalScrollBar.unk0 + x
  self.horizontalScrollBar.unk4 = self.horizontalScrollBar.unk4 + y
  self.verticalScrollBar.unk0 = x + self.verticalScrollBar.unk0
  self.verticalScrollBar.unk4 = y + self.verticalScrollBar.unk4

proc queryHoldTime(self: ScrollingPane, item: ptr int32, time: ptr int32): bool {.impl: "scrollingpane_queryHoldTime".} =
  item[] = -1
  time[] = -1
  if not self.unkf8 and -1 < self.holdTime:
    var px = (self.unk2c0 - float32(self.bounds.x)) + self.unk48
    var py = (self.unk2c4 - float32(self.bounds.y)) + self.unk4c
    if (self.flags and 4) != 0:
      px = float32(fmodD(float64(px), float64(float32(self.columns * self.unk78.width))))
    let cellHeight = self.unk78.height
    if (self.flags and 8) != 0:
      py = float32(fmodD(float64(py), float64(float32(self.rows * cellHeight))))
    let found = ftoi(py / float32(cellHeight)) * self.columns + ftoi(px / float32(self.unk78.width))
    if found == self.unk1a8:
      item[] = found
      time[] = getTimeMs() - self.holdTime
      return true
    if self.unk1a8 == -1:
      item[] = self.unk1d8
      time[] = getTimeMs() - self.holdTime
      self.holdTime = -1
      return true
    self.holdTime = -1
  false

proc resetHoldTime(self: ScrollingPane) {.impl: "scrollingpane_resetHoldTime".} =
  self.holdTime = -1

proc updateScrollBoxSize(self: ScrollingPane, scale: float32) {.impl: "scrollingpane_updateScrollBoxSize".} =
  self.verticalScrollBar.scale = scale

proc updateScrollBarScale(self: ScrollingPane, a0: int32, a1: int32, a2: int32, a3: int32) {.impl: "scrollingpane_updateScrollBarScale".} =
  let rowsNeeded = ceil(float32(a0) / float32(a2))
  let scale = minss(maxss(float32(a3) / float32(ftoi(rowsNeeded) *% a1), 0.1'f32), 1.0'f32)
  self.verticalScrollBar.scale = scale

proc getContentOffset(self: ScrollingPane): var Vec3 {.impl: "scrollingpane_getContentOffset".} =
  self.contentOffset

proc getVerticleScrollBar(self: ScrollingPane): var ScrollBar {.impl: "scrollingpane_getVerticleScrollBar".} =
  self.verticalScrollBar

proc refreshPane(self: ScrollingPane) {.impl: "scrollingpane_refreshPane".} =
  self.dirty = true

proc setNumItems(self: ScrollingPane, count: int32) {.impl: "scrollingpane_setNumItems".} =
  self.numItems = count
  self.recalculateRows(count)

proc getColumns(self: ScrollingPane): int32 {.impl: "scrollingpane_getColumns".} =
  self.columns

proc getRows(self: ScrollingPane): int32 {.impl: "scrollingpane_getRows".} =
  self.rows

proc getNumItems(self: ScrollingPane): int32 {.impl: "scrollingpane_getNumItems".} =
  self.numItems

proc shouldRenderSelected(self: ScrollingPane): bool {.impl: "scrollingpane_shouldRenderSelected".} =
  self.renderSelected

proc setRenderSelected(self: ScrollingPane, value: bool) {.impl: "scrollingpane_setRenderSelected".} =
  self.renderSelected = value

proc getSelectedItemId(self: ScrollingPane): int32 {.impl: "scrollingpane_getSelectedItemId".} =
  self.selectedItemId

proc getAdditionalScrollBarWidth(T: typedesc[ScrollingPane]): int32 {.impl: "scrollingpane_getAdditionalScrollBarWidthV2".} =
  10

proc getAdditionalScrollBarWidth(T: typedesc[ScrollingPane], game: MinecraftGame): int32 {.impl: "scrollingpane_getAdditionalScrollBarWidthV3".} =
  if game == nil:
    return 0
  if game.getInput().getCurrentInputMode() != InputMode.mouse:
    if not game.getPrimaryClientInstance().getHoloInput().isVRMode():
      return 0
  10

proc thereAreMoreItemsToDisplay(T: typedesc[ScrollingPane], count: int32, columns: int32, rows: int32): bool {.impl: "scrollingpane_thereAreMoreItemsToDisplayV2".} =
  count < rows * columns

proc destruct(self: ScrollingPane) {.impl: "scrollingpane_destruct".} =
  self.horizontalScrollBar.destruct()
  self.verticalScrollBar.destruct()
  self.selection = @[]
  self.deltas = @[]
  GuiElement_destruct(self)

proc refreshItems(self: ScrollingPane) {.impl: "scrollingpane_refreshItems".} =
  discard
