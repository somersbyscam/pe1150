import game/achievements/goals

{.push raises: [].}

const
  achJavaViewW* = 224'f32
  achJavaViewH* = 155'f32
  achJavaWindowW* = 256'f32
  achJavaWindowH* = 202'f32
  achZoomMin* = 1.0'f32
  achZoomMax* = 2.0'f32
  achZoomStep* = 0.25'f32
  achHitSize* = 22'f32
  achFrameSize* = 26'f32
  achIconSize* = 16'f32
  achTileSize* = 16'f32
  achTapSlop* = 4'f32

type
  AchMap* = object

    x*, y*: float32
    zoom*: float32
    w*, h*: float32

  AchTile* = enum
    atSand, atDirt, atStone, atCoal, atIron, atDiamond, atRedstone, atBedrock

  AchArrow* = enum
    aaNone, aaRight, aaLeft, aaDown, aaUp

  AchLine* = object

    shown*: bool
    look*: int
    hx0*, hx1*, hy*: float32
    vx*, vy0*, vy1*: float32
    arrow*: AchArrow
    ax*, ay*: float32

  JavaRandom = object
    seed: int64

func achExtent*(): tuple[minX, maxX, minY, maxY: int32] =
  for a in achDefs:
    result.minX = min(result.minX, a.x)
    result.maxX = max(result.maxX, a.x)
    result.minY = min(result.minY, a.y)
    result.maxY = max(result.maxY, a.y)

func achBounds*(w, h: float32): tuple[minX, maxX, minY, maxY: float32] =
  let e = achExtent()
  let step = float32(achSlotSize)
  result.minX = float32(e.minX) * step - 112'f32 * w / achJavaViewW
  result.minY = float32(e.minY) * step - 112'f32 * h / achJavaViewH
  result.maxX = float32(e.maxX) * step - 77'f32 * w / achJavaViewW
  result.maxY = float32(e.maxY) * step - 77'f32 * h / achJavaViewH

func clampToBounds*(map: var AchMap) =
  let b = achBounds(map.w, map.h)
  if map.x < b.minX: map.x = b.minX
  if map.y < b.minY: map.y = b.minY
  if map.x >= b.maxX: map.x = b.maxX - 1'f32
  if map.y >= b.maxY: map.y = b.maxY - 1'f32

func initAchMap*(w, h: float32): AchMap =
  result.w = w
  result.h = h
  result.zoom = achZoomMin
  let first = achDefs[0]
  result.x = float32(first.x * achSlotSize) - 82'f32 * w / achJavaViewW
  result.y = float32(first.y * achSlotSize) - 70'f32 * h / achJavaViewH
  clampToBounds(result)

func resize*(map: var AchMap, w, h: float32) =
  if map.w == w and map.h == h:
    return
  map.x += (map.w - w) * 0.5'f32 * map.zoom
  map.y += (map.h - h) * 0.5'f32 * map.zoom
  map.w = w
  map.h = h
  clampToBounds(map)

func drag*(map: var AchMap, dx, dy: float32) =
  map.x -= dx * map.zoom
  map.y -= dy * map.zoom
  clampToBounds(map)

func zoomAt*(map: var AchMap, zoom, px, py: float32) =
  let target = max(achZoomMin, min(achZoomMax, zoom))
  if target == map.zoom:
    return
  map.x -= (target - map.zoom) * px
  map.y -= (target - map.zoom) * py
  map.zoom = target
  clampToBounds(map)

func wheel*(map: var AchMap, notches: int) =
  if notches == 0:
    return
  let target = map.zoom + (if notches < 0: achZoomStep else: -achZoomStep)
  zoomAt(map, target, achJavaWindowW * 0.5'f32 * map.w / achJavaViewW, achJavaWindowH * 0.5'f32 * map.h / achJavaViewH)

func floorInt(value: float32): int32 =
  let whole = int32(value)
  if value < float32(whole): whole - 1 else: whole

func originX*(map: AchMap): float32 =
  float32(floorInt(map.x))

func originY*(map: AchMap): float32 =
  float32(floorInt(map.y))

func nodeX*(map: AchMap, index: int): float32 =
  float32(achDefs[index].x * achSlotSize) - map.originX

func nodeY*(map: AchMap, index: int): float32 =
  float32(achDefs[index].y * achSlotSize) - map.originY

func nodeInView*(map: AchMap, index: int): bool =
  let x = map.nodeX(index)
  let y = map.nodeY(index)
  x >= -24'f32 and y >= -24'f32 and x <= map.w * map.zoom and y <= map.h * map.zoom

func nodeDrawn*(map: AchMap, unlocked: openArray[bool], index: int): bool =
  achLook(unlocked, index) != alHidden and map.nodeInView(index)

func nodeAt*(map: AchMap, unlocked: openArray[bool], px, py: float32): int =
  result = -1
  if px < 0'f32 or py < 0'f32 or px >= map.w or py >= map.h:
    return
  let tx = px * map.zoom
  let ty = py * map.zoom
  for i in 0 ..< achCount:
    if not map.nodeDrawn(unlocked, i):
      continue
    let x = map.nodeX(i)
    let y = map.nodeY(i)
    if tx >= x and tx <= x + achHitSize and ty >= y and ty <= y + achHitSize:
      result = i

func nodeLine*(map: AchMap, unlocked: openArray[bool], index: int): AchLine =
  let look = achLineLook(unlocked, index)
  if look < 0:
    return
  let parent = achDefs[index].parent
  let cx = map.nodeX(index) + 11'f32
  let cy = map.nodeY(index) + 11'f32
  let qx = map.nodeX(parent) + 11'f32
  let qy = map.nodeY(parent) + 11'f32
  result.shown = true
  result.look = look
  result.hx0 = min(cx, qx)
  result.hx1 = max(cx, qx) + 1'f32
  result.hy = cy
  result.vx = qx
  result.vy0 = min(cy, qy) + 1'f32
  result.vy1 = max(cy, qy)
  if cx > qx:
    result.arrow = aaRight
    result.ax = cx - 11'f32 - 7'f32
    result.ay = cy - 5'f32
  elif cx < qx:
    result.arrow = aaLeft
    result.ax = cx + 11'f32
    result.ay = cy - 5'f32
  elif cy > qy:
    result.arrow = aaDown
    result.ax = cx - 5'f32
    result.ay = cy - 11'f32 - 7'f32
  elif cy < qy:
    result.arrow = aaUp
    result.ax = cx - 5'f32
    result.ay = cy + 11'f32

func nodeBrightness*(look: AchLook): float32 =
  case look
  of alTaken: 0.75'f32
  of alAvailable: 1.0'f32
  of alNear: 0.3'f32
  of alThree: 0.2'f32
  of alFour: 0.1'f32
  of alHidden: 0.0'f32

func setSeed(r: var JavaRandom, seed: int64) =
  r.seed = (seed xor 0x5DEECE66D'i64) and ((1'i64 shl 48) - 1)

func next(r: var JavaRandom, bits: int): int32 =
  r.seed = cast[int64](cast[uint64](r.seed) * 0x5DEECE66D'u64 + 0xB'u64) and ((1'i64 shl 48) - 1)
  cast[int32](cast[uint32]((r.seed shr (48 - bits)) and 0xffffffff'i64))

func nextInt(r: var JavaRandom, bound: int32): int32 =
  if (bound and -bound) == bound:
    return int32((int64(bound) * int64(r.next(31))) shr 31)
  while true:
    let bits = r.next(31)
    let value = bits mod bound
    if cast[int32](cast[uint32](bits) - cast[uint32](value) + cast[uint32](bound - 1)) >= 0:
      return value

func achTileColumn*(map: AchMap): int32 =
  ashr(int32(map.originX) + 288, 4)

func achTileRow*(map: AchMap): int32 =
  ashr(int32(map.originY) + 288, 4)

func achTileShiftX*(map: AchMap): float32 =
  float32((int32(map.originX) + 288) and 15)

func achTileShiftY*(map: AchMap): float32 =
  float32((int32(map.originY) + 288) and 15)

func achTile*(column, row: int32): AchTile =
  if row <= 0:
    return atSand
  var random: JavaRandom
  random.setSeed(int64(column + row * 16))
  let depth = random.nextInt(1 + row) + row div 2
  if depth <= 37 and row != 35:
    if depth == 22:
      return if random.nextInt(2) == 0: atDiamond else: atRedstone
    if depth == 10:
      return atIron
    if depth == 8:
      return atCoal
    if depth > 4:
      return atStone
    if depth > 0:
      return atDirt
    return atSand
  atBedrock

func achTileBrightness*(row: int32): float32 =
  max(0'f32, min(1'f32, 0.6'f32 - float32(row) / 25'f32 * 0.3'f32))

{.pop.}
