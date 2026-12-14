import gamemath
import api
import gfx/level/gfxleveltypes

proc construct(self: var AmbientOcclusionCalculator, pos: BlockPos, blk: Block, cache: var BlockTessellatorCache) {.impl: "ambientocclusioncalculator_construct".} =
  self.tintSides = false
  self.seasons = false
  self.touchEdge = true
  self.cache = addr cache
  self.pos = pos
  self.blk = blk
  self.baseColor = Color.WHITE
  self.outLightTexturePositions = nil
  self.outColors = nil
  if not cache.region.getDimensionConst().hasCeiling():
    self.faceShading[1] = 1.0'f32
    self.faceShading[0] = 0.5'f32
  else:
    self.faceShading[1] = 0.7'f32
    self.faceShading[0] = 0.95'f32
  self.faceShading[2] = 0.8'f32
  self.faceShading[3] = 0.8'f32
  self.faceShading[4] = 0.6'f32
  self.faceShading[5] = 0.6'f32

proc setBaseColor(self: var AmbientOcclusionCalculator, color: Color) {.impl: "ambientocclusioncalculator_setBaseColor".} =
  self.baseColor = color

proc setOutputColors(self: var AmbientOcclusionCalculator, colors: ptr Color) {.impl: "ambientocclusioncalculator_setOutputColors".} =
  self.outColors = colors

proc setOutputLightTexturePositions(self: var AmbientOcclusionCalculator, positions: ptr BrightnessPair) {.impl: "ambientocclusioncalculator_setOutputLightTexturePositions".} =
  self.outLightTexturePositions = positions

proc setTintSides(self: var AmbientOcclusionCalculator, value: bool) {.impl: "ambientocclusioncalculator_setTintSides".} =
  self.tintSides = value

proc setSeasons(self: var AmbientOcclusionCalculator, value: bool) {.impl: "ambientocclusioncalculator_setSeasons".} =
  self.seasons = value

proc setTouchEdge(self: var AmbientOcclusionCalculator, value: bool) {.impl: "ambientocclusioncalculator_setTouchEdge".} =
  self.touchEdge = value

proc aoColor(self: AmbientOcclusionCalculator, p: float32, opaque: bool): Color =
  if not self.seasons:
    if not self.tintSides:
      Color(r: p, g: p, b: p, a: (if opaque: 1.0'f32 else: p))
    else:
      Color(r: p * self.baseColor.r, g: p * self.baseColor.g, b: p * self.baseColor.b, a: p * self.baseColor.a)
  else:
    Color(r: self.baseColor.r, g: self.baseColor.g, b: (if self.tintSides: 1.0'f32 else: 0.0'f32), a: p)

proc computeAOColor(self: AmbientOcclusionCalculator, shade: float32, a1: bool, gamma: float32): Color {.impl: "ambientocclusioncalculator_computeAOColor".} =
  self.aoColor(pow(shade, gamma), a1)

proc fixLight(l: BrightnessPair, center: BrightnessPair): tuple[sky, blk: uint32] =
  if l.sky.value == 0 and l.blk.value == 0:
    (uint32(center.sky.value), uint32(center.blk.value))
  else:
    (uint32(l.sky.value), uint32(l.blk.value))

proc calculate(self: var AmbientOcclusionCalculator, face: int8, a1: bool) {.impl: "ambientocclusioncalculator_calculate".} =
  let cache = self.cache
  let pos = self.pos
  var center: BrightnessPair
  if self.touchEdge and cache[].getBlock(pos).isSolid():
    center = cache[].getLightColor(pos.neighbor(face))
  else:
    center = cache[].getLightColor(pos)
  let faceShade = cache[].getBlock(pos.neighbor(face)).getShadeBrightness()
  var edges: array[4, BlockPos]
  var corners: array[4, BlockPos]
  let p = if self.touchEdge: pos.neighbor(face) else: pos
  case face
  of 0, 1:
    let xa = if face == 0: p.x -% 1 else: p.x +% 1
    let xb = if face == 0: p.x +% 1 else: p.x -% 1
    edges[0] = BlockPos(x: p.x, y: p.y, z: p.z -% 1)
    edges[1] = BlockPos(x: xa, y: p.y, z: p.z)
    edges[2] = BlockPos(x: p.x, y: p.y, z: p.z +% 1)
    edges[3] = BlockPos(x: xb, y: p.y, z: p.z)
    corners[0] = BlockPos(x: xa, y: p.y, z: p.z -% 1)
    corners[1] = BlockPos(x: xa, y: p.y, z: p.z +% 1)
    corners[2] = BlockPos(x: xb, y: p.y, z: p.z +% 1)
    corners[3] = BlockPos(x: xb, y: p.y, z: p.z -% 1)
  of 2, 3, 4, 5:
    var xa = p.x
    var xb = p.x
    var za = p.z
    var zb = p.z
    case face
    of 2:
      xa = p.x -% 1
      xb = p.x +% 1
    of 3:
      xa = p.x +% 1
      xb = p.x -% 1
    of 4:
      za = p.z +% 1
      zb = p.z -% 1
    else:
      za = p.z -% 1
      zb = p.z +% 1
    edges[0] = BlockPos(x: p.x, y: p.y +% 1, z: p.z)
    edges[1] = BlockPos(x: xa, y: p.y, z: za)
    edges[2] = BlockPos(x: p.x, y: p.y -% 1, z: p.z)
    edges[3] = BlockPos(x: xb, y: p.y, z: zb)
    corners[0] = BlockPos(x: xa, y: p.y +% 1, z: za)
    corners[1] = BlockPos(x: xa, y: p.y -% 1, z: za)
    corners[2] = BlockPos(x: xb, y: p.y -% 1, z: zb)
    corners[3] = BlockPos(x: xb, y: p.y +% 1, z: zb)
  else: discard
  var edgeLight: array[4, BrightnessPair]
  var edgeShade: array[4, float32]
  for i in 0 .. 3:
    edgeLight[i] = cache[].getLightColor(edges[i])
    edgeShade[i] = cache[].getBlock(edges[i]).getShadeBrightness()
  var cornerLight: array[4, BrightnessPair]
  var cornerShade: array[4, float32]
  for i in 0 .. 3:
    let n = (i + 1) and 3
    if cache[].getBlock(edges[i]).isSolid() and cache[].getBlock(edges[n]).isSolid():
      cornerLight[i] = edgeLight[n]
      cornerShade[i] = edgeShade[n]
    else:
      cornerShade[i] = cache[].getBlock(corners[i]).getShadeBrightness()
      cornerLight[i] = cache[].getLightColor(corners[i])
  var shades: array[4, float32]
  for i in 0 .. 3:
    let n = (i + 1) and 3
    shades[i] = (((edgeShade[i] + faceShade) + edgeShade[n]) + cornerShade[i]) * 0.25'f32
  let outLight = cast[ptr UncheckedArray[BrightnessPair]](self.outLightTexturePositions)
  let c = (uint32(center.sky.value), uint32(center.blk.value))
  for i in 0 .. 3:
    let n = (i + 1) and 3
    let a = fixLight(edgeLight[i], center)
    let b = fixLight(edgeLight[n], center)
    let d = fixLight(cornerLight[i], center)
    outLight[i] = BrightnessPair(sky: Brightness(value: uint8(((a.sky + c[0] + b.sky + d.sky) shr 2) and 0xff)),
                                 blk: Brightness(value: uint8(((a.blk + c[1] + d.blk + b.blk) shr 2) and 0xff)))
  let gamma = self.blk.unk24
  let above = cache[].getBlock(BlockPos(x: pos.x, y: pos.y +% 1, z: pos.z))
  var gammaAbove = gamma
  if int32(BlockGraphics.mBlocks[above.blockId.value].getBlockShape()) != -1:
    gammaAbove = above.unk24
  let outColors = cast[ptr UncheckedArray[Color]](self.outColors)
  for i in 0 .. 3:
    let scaled = shades[i] * self.faceShading[face]
    outColors[i] = self.aoColor(pow(scaled, gamma), a1)
    if zfEq(gammaAbove, gamma):
      outColors[4 + i] = outColors[i]
    else:
      outColors[4 + i] = self.aoColor(pow(scaled, gammaAbove), a1)

proc isSolidRender(self: var AmbientOcclusionCalculator, pos: BlockPos): bool {.impl: "ambientocclusioncalculator_isSolidRender".} =
  self.cache[].getBlock(pos).isSolid()

proc getShadeBrightness(self: var AmbientOcclusionCalculator, pos: BlockPos): float32 {.impl: "ambientocclusioncalculator_getShadeBrightness".} =
  self.cache[].getBlock(pos).getShadeBrightness()

proc notOccludedBy(self: var AmbientOcclusionCalculator, a: BlockPos, b: BlockPos): bool {.impl: "ambientocclusioncalculator_notOccludedBy".} =
  if self.cache[].getBlock(a).isSolid():
    not self.cache[].getBlock(b).isSolid()
  else:
    true

proc blend(self: var AmbientOcclusionCalculator, a: BrightnessPair, b: BrightnessPair, c: BrightnessPair, d: BrightnessPair): BrightnessPair {.impl: "ambientocclusioncalculator_blend".} =
  let fa = fixLight(a, d)
  let fb = fixLight(b, d)
  let fc = fixLight(c, d)
  BrightnessPair(sky: Brightness(value: uint8(((uint32(d.sky.value) + fc.sky + fb.sky + fa.sky) shr 2) and 0xff)),
                 blk: Brightness(value: uint8(((uint32(d.blk.value) + fc.blk + fb.blk + fa.blk) shr 2) and 0xff)))

proc getShadingForFace(self: var AmbientOcclusionCalculator, face: int8): float32 {.impl: "ambientocclusioncalculator_getShadingForFace".} =
  self.faceShading[face]

proc isTranslucent(self: var AmbientOcclusionCalculator, pos: BlockPos): bool {.impl: "ambientocclusioncalculator_isTranslucent".} =
  zfNe(self.cache[].getBlock(pos).getMaterial().getTranslucency(), 0.0'f32)
