import api
import game/worldgen/worldgentypes
import gamemath

staticinit 1283:

  new FoliageColor.GRASS_NOISE
  FoliageColor.GRASS_NOISE[] = initPerlinSimplexNoise(0x15cf0'u32, 5)

func fcX(v: float32): int32 {.inline.} =
  let i = ftoi((1.0'f32 - v) * 255.0'f32)
  var r: int32 = 0
  if i > -1: r = i
  if i < 0x100: r else: 0xff

func fcY(a, b: float32): int32 {.inline.} =
  let i = ftoi((1.0'f32 - a * b) * 255.0'f32)
  var r: int32 = 0
  if i > -1: r = i
  if i < 0x100: r else: 0xff

func fcLookup(tbl: seq[int32], temperature, downfall: float32): int32 =
  let idx = int((fcY(temperature, downfall) shl 8) or fcX(temperature))
  if idx < tbl.len: tbl[idx] else: 0

proc fcBlend(tl, tr, bl, br: Color, temperature, downfall: float32): uint32 =
  let ix = ftoi((1.0'f32 - temperature) * 255.0'f32)
  var cx: int32 = 0
  if ix > -1: cx = ix
  let iy = ftoi((1.0'f32 - temperature * downfall) * 255.0'f32)
  var cy: int32 = 0
  if iy > -1: cy = iy
  var fx = 0.99609375'f32
  if ix < 0x100: fx = float32(cx) * 0.00390625'f32
  let ax = 1.0'f32 - fx
  var fy = 0.99609375'f32
  if iy < 0x100: fy = float32(cy) * 0.00390625'f32
  let ay = 1.0'f32 - fy
  var c: Color
  c.r = (fx * br.r + ax * bl.r) * fy + (tr.r * fx + tl.r * ax) * ay
  c.g = (fx * br.g + ax * bl.g) * fy + (tr.g * fx + tl.g * ax) * ay
  c.b = (fx * br.b + ax * bl.b) * fy + (tr.b * fx + tl.b * ax) * ay
  c.a = (fx * br.a + ax * bl.a) * fy + (tr.a * fx + tl.a * ax) * ay
  cast[uint32](c.toARGB()) and 0xffffff'u32

proc index(T: typedesc[FoliageColor], temperature: float32, downfall: float32): uint32 {.impl: "foliagecolor_index".} =
  cast[uint32]((fcY(downfall, temperature) shl 8) or fcX(downfall))

proc getX(T: typedesc[FoliageColor], temperature: float32, downfall: float32): int32 {.impl: "foliagecolor_getX".} =
  fcX(downfall)

proc getY(T: typedesc[FoliageColor], temperature: float32, downfall: float32): int32 {.impl: "foliagecolor_getY".} =
  fcY(downfall, temperature)

proc getMapGrassColor(T: typedesc[FoliageColor], temperature: float32, downfall: float32): uint32 {.impl: "foliagecolor_getMapGrassColor".} =
  fcBlend(FoliageColor.GRASS_TOP_LEFT, FoliageColor.GRASS_TOP_RIGHT, FoliageColor.GRASS_BOTTOM_LEFT,
    FoliageColor.GRASS_BOTTOM_RIGHT, temperature, downfall)

proc getMapFoliageColor(T: typedesc[FoliageColor], temperature: float32, downfall: float32): uint32 {.impl: "foliagecolor_getMapFoliageColor".} =
  fcBlend(FoliageColor.FOLIAGE_TOP_LEFT, FoliageColor.FOLIAGE_TOP_RIGHT, FoliageColor.FOLIAGE_BOTTOM_LEFT,
    FoliageColor.FOLIAGE_BOTTOM_RIGHT, temperature, downfall)

proc getGrassColor(T: typedesc[FoliageColor], temperature: float32, downfall: float32): int32 {.impl: "foliagecolor_getGrassColor".} =
  fcLookup(FoliageColor.grassColors, temperature, downfall)

proc getFoliageColor(T: typedesc[FoliageColor], temperature: float32, downfall: float32): int32 {.impl: "foliagecolor_getFoliageColor".} =
  fcLookup(FoliageColor.foliageColors, temperature, downfall)

proc getEvergreenColor(T: typedesc[FoliageColor], temperature: float32, downfall: float32): int32 {.impl: "foliagecolor_getEvergreenColor".} =
  fcLookup(FoliageColor.foliageEvergreenColors, temperature, downfall)

proc getMapEvergreenColor(T: typedesc[FoliageColor], temperature: float32, downfall: float32): int32 {.impl: "foliagecolor_getMapEvergreenColor".} =
  0x619961

proc getBirchColor(T: typedesc[FoliageColor], temperature: float32, downfall: float32): int32 {.impl: "foliagecolor_getBirchColor".} =
  fcLookup(FoliageColor.foliageBirchColors, temperature, downfall)

proc getSwampFoliageColor(T: typedesc[FoliageColor], temperature: float32, downfall: float32): int32 {.impl: "foliagecolor_getSwampFoliageColor".} =
  fcLookup(FoliageColor.foliageSwampColors, temperature, downfall)

proc getSwampGrassColor(T: typedesc[FoliageColor], noise: float32): int32 {.impl: "foliagecolor_getSwampGrassColor".} =
  let i = ftoi(noise * 255.0'f32)
  var r: int32 = 0
  if i > -1: r = i
  var idx: int32 = 0xffff
  if i < 0x100: idx = r or 0xff00
  if int(idx) < FoliageColor.swampGrassColors.len: FoliageColor.swampGrassColors[idx] else: 0

proc getMapBirchColor(T: typedesc[FoliageColor], temperature: float32, downfall: float32): int32 {.impl: "foliagecolor_getMapBirchColor".} =
  0x80a755

proc getDefaultColor(T: typedesc[FoliageColor]): int32 {.impl: "foliagecolor_getDefaultColor".} =
  0x48b518

proc toRGB(T: typedesc[FoliageColor], color: int32): uint32 {.impl: "foliagecolor_toRGB".} =
  let c = cast[uint32](color)
  ((c shr 16) and 0xff) or (c and 0xff00) or ((c and 0xff) shl 16)

proc calculateMapGrassColorHelper(T: typedesc[FoliageColor], region: BlockSource, pos: BlockPos, offset: BlockPos, r: var int32, g: var int32, b: var int32) {.impl: "foliagecolor_calculateMapGrassColorHelper".} =
  let biome = region.getBiome(BlockPos(x: offset.x * 4 + pos.x, y: offset.y * 4 + pos.y, z: offset.z * 4 + pos.z))
  let c = cast[uint32](biome.getMapGrassColor(BlockPos(x: offset.x + pos.x, y: offset.y + pos.y, z: offset.z + pos.z)))
  r = r + cast[int32]((c shr 14) and 0x3fc)
  g = g + cast[int32]((c shr 6) and 0x3fc)
  b = b + cast[int32]((c and 0xff) * 4)

proc getGrassColor(T: typedesc[FoliageColor], region: BlockSource, pos: BlockPos): uint32 {.impl: "foliagecolor_getGrassColorV2".} =
  var r, g, b: int32
  for dz in -2'i32 .. 2:
    for dx in -2'i32 .. 2:
      let biome = region.getBiome(BlockPos(x: pos.x + dx * 4, y: pos.y, z: pos.z + dz * 4))
      let c = cast[uint32](biome.getGrassColor(BlockPos(x: pos.x + dx, y: pos.y, z: pos.z + dz)))
      r += cast[int32]((c shr 14) and 0x3fc)
      g += cast[int32](((c shr 8) and 0xff) * 4)
      b += cast[int32]((c and 0xff) * 4)
  var rr = r div 96
  if rr < 0: rr = 0
  var gg = g div 96
  if gg < 0: gg = 0
  var bb = b div 96
  if bb < 0: bb = 0
  let ob = if b < 0x6000: cast[uint32](bb) else: 0xff'u32
  let orr = if r < 0x6000: cast[uint32](rr shl 16) else: 0xff0000'u32
  let og = if g < 0x6000: cast[uint32](gg shl 8) else: 0xff00'u32
  orr or ob or og

proc getMapGrassColor(T: typedesc[FoliageColor], region: BlockSource, pos: BlockPos): uint32 {.impl: "foliagecolor_getMapGrassColorV2".} =
  var r, g, b: uint32
  const offs = [(-2'i32, -2'i32), (2'i32, -2'i32), (-2'i32, 2'i32), (2'i32, 2'i32), (0'i32, 0'i32)]
  for o in offs:
    let biome = region.getBiome(BlockPos(x: pos.x + o[0] * 4, y: pos.y, z: pos.z + o[1] * 4))
    let c = cast[uint32](biome.getMapGrassColor(BlockPos(x: pos.x + o[0], y: pos.y, z: pos.z + o[1])))
    r += (c shr 14) and 0x3fc
    g += ((c shr 8) and 0xff) * 4
    b += (c and 0xff) * 4
  let ob = if b < 0x1400: b div 0x14 else: 0xff'u32
  let orr = if r < 0x1400: (r div 0x14) shl 16 else: 0xff0000'u32
  let og = if g < 0x1400: (g div 0x14) shl 8 else: 0xff00'u32
  orr or ob or og

proc setPalette(T: typedesc[FoliageColor], texture: var MceTextureContainer, palette: var seq[int32]) {.impl: "foliagecolor_setPalette".} =
  var pixels: seq[int32]
  if not texture.isValid():
    discard ImageUtils.uncompress(texture, false)
  let img = texture.getImage(0)
  let data = cast[ptr UncheckedArray[uint8]](img[].get(0))
  let desc = img[].getImageDescription()
  let count = int(cast[uint32](desc.height * desc.width))
  template rgb(a, b, c: int): int32 =
    cast[int32]((uint32(data[b]) shl 8) or (uint32(data[a]) shl 16) or uint32(data[c]) or 0xff000000'u32)
  case int32(desc.format)
  of 0x1c:
    pixels.setLen(count)
    for i in 0 ..< count:
      pixels[i] = rgb(i * 4, i * 4 + 1, i * 4 + 2)
  of 0x57:
    pixels.setLen(count)
    for i in 0 ..< count:
      pixels[i] = rgb(i * 4 + 2, i * 4 + 1, i * 4)
  of 0x74:
    pixels.setLen(count)
    for i in 0 ..< count:
      pixels[i] = rgb(i * 3, i * 3 + 1, i * 3 + 2)
  else:
    discard
  if 0xffff < pixels.len:
    pixels.setLen(0x10000)
    palette.setLen(0x10000)
    for i in 0 ..< 0x10000:
      palette[i] = pixels[i]

proc setFoliageColorPalette(T: typedesc[FoliageColor], a0: var MceTextureContainer) {.impl: "foliagecolor_setFoliageColorPalette".} =
  FoliageColor.setPalette(a0, FoliageColor.foliageColors)

proc setFoliageBirchColorPalette(T: typedesc[FoliageColor], a0: var MceTextureContainer) {.impl: "foliagecolor_setFoliageBirchColorPalette".} =
  FoliageColor.setPalette(a0, FoliageColor.foliageBirchColors)

proc setFoliageEvergreenColorPalette(T: typedesc[FoliageColor], a0: var MceTextureContainer) {.impl: "foliagecolor_setFoliageEvergreenColorPalette".} =
  FoliageColor.setPalette(a0, FoliageColor.foliageEvergreenColors)

proc setFoliageSwampColorPalette(T: typedesc[FoliageColor], a0: var MceTextureContainer) {.impl: "foliagecolor_setFoliageSwampColorPalette".} =
  FoliageColor.setPalette(a0, FoliageColor.foliageSwampColors)

proc setSwampGrassColorPalette(T: typedesc[FoliageColor], a0: var MceTextureContainer) {.impl: "foliagecolor_setSwampGrassColorPalette".} =
  FoliageColor.setPalette(a0, FoliageColor.swampGrassColors)

proc setGrassColorPalette(T: typedesc[FoliageColor], a0: var MceTextureContainer) {.impl: "foliagecolor_setGrassColorPalette".} =
  FoliageColor.setPalette(a0, FoliageColor.grassColors)

proc buildGrassColor(T: typedesc[FoliageColor], pos: BlockPos, pos2: BlockPos, region: BlockSource, random: var Random) {.impl: "foliagecolor_buildGrassColor".} =
  var p = pos
  if p.x < pos2.x:
    while true:
      while p.z < pos2.z:
        let c = FoliageColor.getGrassColor(region, p)
        let n = FoliageColor.GRASS_NOISE[].getValue(initVec3(p))
        let fl = floor(n)
        let rnd = random.genrand_int32()
        let d = int32(rnd and 7) + ftoi(float32(ftoi(fl) - 0x1e) * 0.5'f32)
        let vb = cast[int32](c and 0xff) - 4 + d
        let vg = cast[int32]((c shr 8) and 0xff) - 4 + d
        let vr = cast[int32]((c shr 16) and 0xff) - 4 + d
        var ob = cast[uint32](max(vb, 0)) and 0xff
        if vb > 0xff: ob = 0xff
        var og = (cast[uint32](max(vg, 0)) and 0xff) shl 8
        if vg > 0xff: og = 0xff00
        var orr = (cast[uint32](max(vr, 0)) and 0xff) shl 16
        if vr > 0xff: orr = 0xff0000
        region.setGrassColor(cast[int32]((c and 0xff000000'u32) or orr or og or ob), p, 0)
        inc p.z
      inc p.x
      if pos2.x <= p.x: break
      p.z = pos.z
