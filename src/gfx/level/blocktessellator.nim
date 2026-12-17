import std/[tables, hashes]
import gamemath
import api
import gfx/level/gfxleveltypes

proc destruct(self: BlockTessellator) {.impl: "blocktessellator_destruct".} =
  for mesh in self.inWorldMeshes.mvalues:
    destruct(mesh)
  self.inWorldMeshes.clear()
  for mesh in self.blockMeshes.mvalues:
    destruct(mesh)
  self.blockMeshes.clear()
  self.guiMaterial.destruct()

proc construct(self: BlockTessellator, tessellator: Tessellator, region: BlockSource) {.impl: "blocktessellator_construct".} =
  self.renderingExtra = false
  self.unk1 = false
  self.region = region
  self.fixedTexture = initTextureUVCoordinateSet()
  self.useFixedTexture = false
  self.unk2d = true
  self.unk2e = true
  self.unk2f = false
  self.renderLayer = 0
  self.useForcedData = false
  self.forcedData = 0
  self.unk36 = false
  self.unk37 = true
  for i in 0 .. 3:
    self.unkb8[i] = BrightnessPair(sky: Brightness.MIN, blk: Brightness.MIN)
  self.guiMaterial = newMceMaterialPtr(MceRenderMaterialGroup.common, "ui_item")
  self.tessellator = tessellator
  self.currentShape = initAABB()
  self.cache.origin = BlockPos.ZERO
  self.cache.region = nil
  for i in 0 ..< self.cache.lightColors.len:
    self.cache.lightColors[i] = BrightnessPair(sky: Brightness.MIN, blk: Brightness.MIN)
  self.forceOpaque = false

proc setRegion(self: BlockTessellator, region: BlockSource) {.impl: "blocktessellator_setRegion".} =
  self.region = region

proc getRegion(self: BlockTessellator): BlockSource {.impl: "blocktessellator_getRegion".} =
  self.region

proc setForceOpaque(self: BlockTessellator, value: bool) {.impl: "blocktessellator_setForceOpaque".} =
  self.forceOpaque = value

proc setRenderLayer(self: BlockTessellator, layer: int32) {.impl: "blocktessellator_setRenderLayer".} =
  self.renderLayer = layer

const dragonEggBoxes: array[8, array[6, float32]] = [
  [0.375'f32, 0.9375, 0.375, 0.625, 1.0, 0.625],
  [0.3125'f32, 0.875, 0.3125, 0.6875, 0.9375, 0.6875],
  [0.3125'f32, 0.8125, 0.3125, 0.6875, 0.875, 0.6875],
  [0.1875'f32, 0.6875, 0.1875, 0.8125, 0.8125, 0.8125],
  [0.125'f32, 0.5, 0.125, 0.875, 0.6875, 0.875],
  [0.0625'f32, 0.1875, 0.0625, 0.9375, 0.5, 0.9375],
  [0.125'f32, 0.0625, 0.125, 0.875, 0.1875, 0.875],
  [0.1875'f32, 0.0, 0.1875, 0.8125, 0.0625, 0.8125]]

const endPortalUV: array[17, array[2, float32]] = [
  [0.0'f32, 0.0], [0.125'f32, 0.125], [0.375'f32, 0.125], [0.625'f32, 0.125], [0.875'f32, 0.125],
  [0.125'f32, 0.375], [0.375'f32, 0.375], [0.625'f32, 0.375], [0.875'f32, 0.375],
  [0.125'f32, 0.625], [0.375'f32, 0.625], [0.625'f32, 0.625], [0.875'f32, 0.625],
  [0.125'f32, 0.875], [0.375'f32, 0.875], [0.625'f32, 0.875], [0.875'f32, 0.875]]

proc sameTexture(a, b: TextureUVCoordinateSet): bool =
  zfEq(a.u0, b.u0) and zfEq(a.u1, b.u1) and zfEq(a.v0, b.v0) and zfEq(a.v1, b.v1) and a.sourceFile.path == b.sourceFile.path and
    int32(a.sourceFile.fileSystem) == int32(b.sourceFile.fileSystem)

proc colorOf(c: int32): Color =
  let u = cast[uint32](c)
  Color(r: float32((u shr 16) and 0xff) * 0.003921569'f32, g: float32((u shr 8) and 0xff) * 0.003921569'f32,
        b: float32(u and 0xff) * 0.003921569'f32, a: float32(u shr 24) * 0.003921569'f32)

proc lightTex1(self: BlockTessellator, light: BrightnessPair) =
  let uv = Vec2(x: float32(light.blk.value) * 0.0625'f32, y: float32(light.sky.value) * 0.0625'f32)
  if not self.useForcedData:
    self.tessellator.tex1(uv)

proc resetFlip(self: BlockTessellator) =
  for i in 0 .. 5:
    self.flipFace[i] = 0

const
  commandBlockFlip: array[3, array[4, int32]] = [[1'i32, 2, 2, 2], [2'i32, 1, 1, 1], [3'i32, 3, 3, 3]]
  terracottaFlip: array[8, array[6, int32]] = [
    [0'i32, 0, 0, 0, 0, 0], [0'i32, 0, 0, 0, 0, 0], [3'i32, 3, 1, 1, 3, 0], [0'i32, 0, 2, 2, 0, 3],
    [1'i32, 1, 0, 3, 2, 2], [2'i32, 2, 3, 0, 1, 1],
    [0'i32, 0, 0, 0, 1070858240, 0], [0'i32, 0, -1076625408, 0, -1076625408, 0]]

proc stateValue(state: BlockState, data: uint32): uint32 =
  (data shr ((1'u32 - state.numBits + state.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - state.numBits) and 0x1f))

proc setCommandBlockFlip(self: BlockTessellator, data: int32) =
  case data and 7
  of 0:
    for i in 0 .. 3:
      self.flipFace[2 + i] = commandBlockFlip[2][i]
  of 1:
    self.flipFace[1] = 1
    self.flipFace[0] = 2
  of 2:
    self.flipFace[5] = 2
    self.flipFace[4] = 2
  of 3:
    self.flipFace[1] = 3
    self.flipFace[0] = 3
    self.flipFace[5] = 1
    self.flipFace[4] = 1
  of 4:
    for i in 0 .. 3:
      self.flipFace[i] = commandBlockFlip[0][i]
  of 5:
    for i in 0 .. 3:
      self.flipFace[i] = commandBlockFlip[1][i]
  else: discard

proc tessellateBlockInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: int32): bool {.impl: "blocktessellator_tessellateBlockInWorld".} =
  let color = colorOf(blk.getColor(self.region, pos, uint8(data and 0xff)))
  let id = blk.blockId.value
  let smooth = self.unk37 and not self.useForcedData and Block.mLightEmission[id].value == 0 and
    Block.mTranslucency[id] < 0.9'f32
  if not self.unk2d:
    if smooth:
      return self.tessellateBlockInWorldWithAmbienceOcclusion(blk, pos, data, color, nil)
    return self.tessellateBlockInWorldFlat(blk, pos, data, color, nil)
  var occluder = initBlockOccluder(self.cache, blk, pos, self.currentShape, @(Facing.ALL_FACES), self.useForcedData)
  if smooth:
    return self.tessellateBlockInWorldWithAmbienceOcclusion(blk, pos, data, color, addr occluder)
  self.tessellateBlockInWorldFlat(blk, pos, data, color, addr occluder)

proc tessellateBlockInWorldWithAmbienceOcclusion(self: BlockTessellator, blk: Block, pos: BlockPos, data: int32, color: Color, occluder: ptr BlockOccluder): bool {.impl: "blocktessellator_tessellateBlockInWorldWithAmbienceOcclusion".} =
  self.unk36 = true
  let grass = Block.mGrass
  var ao = initAmbientOcclusionCalculator(pos, blk, self.cache)
  let translucent = ao.isTranslucent(pos)
  ao.setSeasons(blk.isSeasonTinted(self.region, pos))
  ao.setBaseColor(color)
  ao.setOutputColors(addr self.unk38[0])
  ao.setOutputLightTexturePositions(addr self.unkb8[0])
  let p = initVec3(pos)
  if occluder == nil or not occluder[].occludes(0):
    ao.setTintSides(grass != blk)
    ao.setTouchEdge(self.currentShape.min.y <= 0.0005'f32)
    ao.calculate(0, translucent)
    self.renderFaceDown(blk, p, self.getTexture(pos, blk, 0, data))
    result = true
  if occluder == nil or not occluder[].occludes(1):
    ao.setTintSides(true)
    ao.setTouchEdge(not (0.9995'f32 > self.currentShape.max.y))
    ao.calculate(1, translucent)
    self.renderFaceUp(blk, p, self.getTexture(pos, blk, 1, data))
    result = true
  if occluder == nil or not occluder[].occludes(2):
    ao.setTintSides(grass != blk)
    ao.setTouchEdge(self.currentShape.min.z <= 0.0005'f32)
    ao.calculate(2, translucent)
    self.renderNorth(blk, p, self.getTexture(pos, blk, 2, data))
    result = true
  if occluder == nil or not occluder[].occludes(3):
    ao.setTintSides(grass != blk)
    ao.setTouchEdge(not (0.9995'f32 > self.currentShape.max.z))
    ao.calculate(3, translucent)
    self.renderSouth(blk, p, self.getTexture(pos, blk, 3, data))
    result = true
  if occluder == nil or not occluder[].occludes(4):
    ao.setTintSides(grass != blk)
    ao.setTouchEdge(self.currentShape.min.x <= 0.0005'f32)
    ao.calculate(4, translucent)
    self.renderWest(blk, p, self.getTexture(pos, blk, 4, data))
    result = true
  if occluder == nil or not occluder[].occludes(5):
    ao.setTintSides(grass != blk)
    ao.setTouchEdge(not (0.9995'f32 > self.currentShape.max.x))
    ao.calculate(5, translucent)
    self.renderEast(blk, p, self.getTexture(pos, blk, 5, data))
    result = true
  self.unk36 = false
  self.resetFlip()

proc tessellateBlockInWorldFlat(self: BlockTessellator, blk: Block, pos: BlockPos, data: int32, color: Color, occluder: ptr BlockOccluder): bool {.impl: "blocktessellator_tessellateBlockInWorldFlat".} =
  self.unk36 = false
  let emissive = if Block.mLightEmission[blk.blockId.value].value != 0: 1 else: 0
  let gamma = blk.unk24
  let shadeDown = pow([0.5'f32, 0.875'f32][emissive], gamma)
  let shadeZ = pow([0.8'f32, 0.95'f32][emissive], gamma)
  let shadeX = pow([0.6'f32, 0.9'f32][emissive], gamma)
  let center = self.getLightColor(pos)
  let base = if Block.mGrass == blk: Color.WHITE else: color
  let p = initVec3(pos)
  template scaled(s: float32): Color =
    Color(r: s * base.r, g: s * base.g, b: s * base.b, a: s * base.a)
  if occluder == nil or not occluder[].occludes(0):
    let light = if self.currentShape.min.y <= 0.0'f32: self.getLightColor(BlockPos(x: pos.x, y: pos.y -% 1, z: pos.z)) else: center
    self.lightTex1(light)
    self.tessellator.color(scaled(shadeDown))
    self.renderFaceDown(blk, p, self.getTexture(pos, blk, 0, data))
    result = true
  if occluder == nil or not occluder[].occludes(1):
    let light = if not (1.0'f32 > self.currentShape.max.y): self.getLightColor(BlockPos(x: pos.x, y: pos.y +% 1, z: pos.z)) else: center
    self.lightTex1(light)
    self.tessellator.color(color)
    self.renderFaceUp(blk, p, self.getTexture(pos, blk, 1, data))
    result = true
  if occluder == nil or not occluder[].occludes(2):
    let light = if self.currentShape.min.z <= 0.0'f32: self.getLightColor(BlockPos(x: pos.x, y: pos.y, z: pos.z -% 1)) else: center
    self.lightTex1(light)
    self.tessellator.color(scaled(shadeZ))
    self.renderNorth(blk, p, self.getTexture(pos, blk, 2, data))
    result = true
  if occluder == nil or not occluder[].occludes(3):
    let light = if not (1.0'f32 > self.currentShape.max.z): self.getLightColor(BlockPos(x: pos.x, y: pos.y, z: pos.z +% 1)) else: center
    self.lightTex1(light)
    self.tessellator.color(scaled(shadeZ))
    self.renderSouth(blk, p, self.getTexture(pos, blk, 3, data))
    result = true
  if occluder == nil or not occluder[].occludes(4):
    let light = if self.currentShape.min.x <= 0.0'f32: self.getLightColor(BlockPos(x: pos.x -% 1, y: pos.y, z: pos.z)) else: center
    self.lightTex1(light)
    self.tessellator.color(scaled(shadeX))
    self.renderWest(blk, p, self.getTexture(pos, blk, 4, data))
    result = true
  if occluder == nil or not occluder[].occludes(5):
    let light = if not (1.0'f32 > self.currentShape.max.x): self.getLightColor(BlockPos(x: pos.x +% 1, y: pos.y, z: pos.z)) else: center
    self.lightTex1(light)
    self.tessellator.color(scaled(shadeX))
    self.renderEast(blk, p, self.getTexture(pos, blk, 5, data))
    result = true
  self.resetFlip()

proc getLightColor(self: BlockTessellator, pos: BlockPos): BrightnessPair {.impl: "blocktessellator_getLightColor".} =
  if not self.useForcedData:
    self.cache.getLightColor(pos)
  else:
    BrightnessPair(sky: Brightness.MAX, blk: Brightness.MAX)

proc tex1(self: BlockTessellator, uv: Vec2) {.impl: "blocktessellator_tex1".} =
  if not self.useForcedData:
    self.tessellator.tex1(uv)

type FaceUV = array[4, tuple[u, v: float32]]

proc pickFlip(self: BlockTessellator, blk: Block, pos: Vec3, face: int): int32 =
  let cell = initBlockPos(pos)
  if not self.useForcedData and BlockGraphics.mBlocks[blk.blockId.value].isTextureIsotropic(int8(face)) and
      self.flipFace[face] == 0:
    self.flipFace[face] = int32((cast[uint32](cell.randomSeed()) shr 24) and 3)
  self.flipFace[face]

proc cornerColor(self: BlockTessellator, a, b: float32, p, q, r, s: int): Color =
  let na = 1.0'f32 - a
  let nb = 1.0'f32 - b
  let cp = self.unk38[p]
  let cq = self.unk38[q]
  let cr = self.unk38[r]
  let cs = self.unk38[s]
  result.r = b * (a * cp.r + na * cq.r) + nb * (a * cr.r + na * cs.r)
  result.g = b * (a * cp.g + na * cq.g) + nb * (a * cr.g + na * cs.g)
  result.b = b * (a * cp.b + na * cq.b) + nb * (a * cr.b + na * cs.b)
  result.a = b * (a * cp.a + na * cq.a) + nb * (a * cr.a + na * cs.a)

proc smoothVertex(self: BlockTessellator, a, b: float32, p, q, r, s: int, pair: int, x, y, z, u, v: float32) =
  self.tessellator.color(self.cornerColor(a, b, p, q, r, s))
  let light = Vec2(x: float32(self.unkb8[pair].blk.value) * 0.0625'f32, y: float32(self.unkb8[pair].sky.value) * 0.0625'f32)
  if not self.useForcedData:
    self.tessellator.tex1(light)
  self.tessellator.vertexUV(x, y, z, u, v)

template faceUVTools(uv: TextureUVCoordinateSet) {.dirty.} =
  template W(t: float32): float32 = uv.offsetWidth(t, 0.0'f32)
  template H(t: float32): float32 = uv.offsetHeight(t, 0.0'f32)
  template IW(t: float32): float32 = uv.inverseOffsetWidth(t, 0.0'f32)
  template IH(t: float32): float32 = uv.inverseOffsetHeight(t, 0.0'f32)
  let x0 = self.currentShape.min.x
  let y0 = self.currentShape.min.y
  let z0 = self.currentShape.min.z
  let x1 = self.currentShape.max.x
  let y1 = self.currentShape.max.y
  let z1 = self.currentShape.max.z

template sidePrelude(a0, a1: float32) {.dirty.} =
  var uA = W(a0)
  var uB = W(a1)
  var vA = IH(y1)
  var vB = IH(y0)
  if self.unk2f:
    swap(uA, uB)
  if a0 < 0.0'f32 or not (1.0'f32 >= a1):
    uB = (uB - uA) + uv.u0
    uA = uv.u0
  if y0 < 0.0'f32 or not (1.0'f32 >= y1):
    vB = (vB - vA) + uv.v0
    vA = uv.v0

template flatPrelude() {.dirty.} =
  var uA = W(x0)
  var uB = W(x1)
  var vA = H(z0)
  var vB = H(z1)
  if x0 < 0.0'f32 or not (1.0'f32 >= x1):
    uB = (uB - uA) + uv.u0
    uA = uv.u0
  if z0 < 0.0'f32 or not (1.0'f32 >= z1):
    vB = (vB - vA) + uv.v0
    vA = uv.v0

proc renderFaceDown(self: BlockTessellator, blk: Block, pos: Vec3, uv: TextureUVCoordinateSet) {.impl: "blocktessellator_renderFaceDown".} =
  let uv {.cursor.} = if self.useFixedTexture: self.fixedTexture else: uv
  self.tessellator.quadFacing(0)
  faceUVTools(uv)
  flatPrelude()
  var q: FaceUV
  case self.pickFlip(blk, pos, 0)
  of 1: q = [(IW(z1), H(x0)), (IW(z0), H(x0)), (IW(z0), H(x1)), (IW(z1), H(x1))]
  of 2: q = [(W(z1), IH(x0)), (W(z0), IH(x0)), (W(z0), IH(x1)), (W(z1), IH(x1))]
  of 3: q = [(IW(x0), IH(z1)), (IW(x0), IH(z0)), (IW(x1), IH(z0)), (IW(x1), IH(z1))]
  else: q = [(uA, vB), (uA, vA), (uB, vA), (uB, vB)]
  let px0 = x0 + pos.x
  let py = y0 + pos.y
  let pz0 = z0 + pos.z
  let px1 = pos.x + x1
  let pz1 = pos.z + z1
  if self.unk1:
    self.tessellator.normal(Vec3(x: 0.0'f32, y: -1.0'f32, z: 0.0'f32))
  if not self.unk36:
    self.tessellator.vertexUV(px0, py, pz1, q[0].u, q[0].v)
    self.tessellator.vertexUV(px0, py, pz0, q[1].u, q[1].v)
    self.tessellator.vertexUV(px1, py, pz0, q[2].u, q[2].v)
    self.tessellator.vertexUV(px1, py, pz1, q[3].u, q[3].v)
  else:
    self.smoothVertex(x0, z1, 2, 1, 3, 0, 1, px0, py, pz1, q[0].u, q[0].v)
    self.smoothVertex(x0, z0, 2, 1, 3, 0, 0, px0, py, pz0, q[1].u, q[1].v)
    self.smoothVertex(x1, z0, 2, 1, 3, 0, 3, px1, py, pz0, q[2].u, q[2].v)
    self.smoothVertex(x1, z1, 2, 1, 3, 0, 2, px1, py, pz1, q[3].u, q[3].v)

proc getTexture(self: BlockTessellator, pos: BlockPos, blk: Block, face: int8, data: int32): lent TextureUVCoordinateSet {.impl: "blocktessellator_getTexture".} =
  template graphics: untyped = BlockGraphics.mBlocks[blk.blockId.value]
  let mapped = cast[int8](uint8(blk.getMappedFace(face, data) and 0xff))

  if not self.useForcedData:
    return graphics.getTexture(pos, mapped, blk.getVariant(data))
  return graphics.getTexture(face, blk.getVariant(int32(self.forcedData)), 0)

proc renderFaceUp(self: BlockTessellator, blk: Block, pos: Vec3, uv: TextureUVCoordinateSet) {.impl: "blocktessellator_renderFaceUp".} =
  let uv {.cursor.} = if self.useFixedTexture: self.fixedTexture else: uv
  self.tessellator.quadFacing(1)
  faceUVTools(uv)
  flatPrelude()
  var q: FaceUV
  case self.pickFlip(blk, pos, 1)
  of 1: q = [(W(z1), IH(x1)), (W(z0), IH(x1)), (W(z0), IH(x0)), (W(z1), IH(x0))]
  of 2: q = [(IW(z1), H(x1)), (IW(z0), H(x1)), (IW(z0), H(x0)), (IW(z1), H(x0))]
  of 3: q = [(IW(x1), IH(z1)), (IW(x1), IH(z0)), (IW(x0), IH(z0)), (IW(x0), IH(z1))]
  else: q = [(uB, vB), (uB, vA), (uA, vA), (uA, vB)]
  let px0 = x0 + pos.x
  let pz0 = z0 + pos.z
  let px1 = pos.x + x1
  let py = y1 + pos.y
  let pz1 = pos.z + z1
  if self.unk1:
    self.tessellator.normal(Vec3(x: 0.0'f32, y: 1.0'f32, z: 0.0'f32))
  if not self.unk36:
    self.tessellator.vertexUV(px1, py, pz1, q[0].u, q[0].v)
    self.tessellator.vertexUV(px1, py, pz0, q[1].u, q[1].v)
    self.tessellator.vertexUV(px0, py, pz0, q[2].u, q[2].v)
    self.tessellator.vertexUV(px0, py, pz1, q[3].u, q[3].v)
  else:
    self.smoothVertex(x1, z1, 1, 2, 0, 3, 1, px1, py, pz1, q[0].u, q[0].v)
    self.smoothVertex(x1, z0, 1, 2, 0, 3, 0, px1, py, pz0, q[1].u, q[1].v)
    self.smoothVertex(x0, z0, 1, 2, 0, 3, 3, px0, py, pz0, q[2].u, q[2].v)
    self.smoothVertex(x0, z1, 1, 2, 0, 3, 2, px0, py, pz1, q[3].u, q[3].v)

proc renderNorth(self: BlockTessellator, blk: Block, pos: Vec3, uv: TextureUVCoordinateSet) {.impl: "blocktessellator_renderNorth".} =
  let uv {.cursor.} = if self.useFixedTexture: self.fixedTexture else: uv
  self.tessellator.quadFacing(2)
  faceUVTools(uv)
  sidePrelude(x0, x1)
  var q: FaceUV
  case self.pickFlip(blk, pos, 2)
  of 1: q = [(IW(y0), H(x1)), (IW(y0), H(x0)), (IW(y1), H(x0)), (IW(y1), H(x1))]
  of 2: q = [(W(y0), IH(x1)), (W(y0), IH(x0)), (W(y1), IH(x0)), (W(y1), IH(x1))]
  of 3: q = [(IW(x1), H(y1)), (IW(x0), H(y1)), (IW(x0), H(y0)), (IW(x1), H(y0))]
  else: q = [(uB, vA), (uA, vA), (uA, vB), (uB, vB)]
  let px0 = x0 + pos.x
  let py0 = y0 + pos.y
  let pz = z0 + pos.z
  let px1 = pos.x + x1
  let py1 = pos.y + y1
  if self.unk1:
    self.tessellator.normal(Vec3(x: 0.0'f32, y: 0.0'f32, z: -1.0'f32))
  if not self.unk36:
    self.tessellator.vertexUV(px0, py1, pz, q[0].u, q[0].v)
    self.tessellator.vertexUV(px1, py1, pz, q[1].u, q[1].v)
    self.tessellator.vertexUV(px1, py0, pz, q[2].u, q[2].v)
    self.tessellator.vertexUV(px0, py0, pz, q[3].u, q[3].v)
  else:
    self.smoothVertex(x0, y1, 7, 4, 2, 1, 0, px0, py1, pz, q[0].u, q[0].v)
    self.smoothVertex(x1, y1, 7, 4, 2, 1, 3, px1, py1, pz, q[1].u, q[1].v)
    self.smoothVertex(x1, y0, 7, 4, 2, 1, 2, px1, py0, pz, q[2].u, q[2].v)
    self.smoothVertex(x0, y0, 7, 4, 2, 1, 1, px0, py0, pz, q[3].u, q[3].v)

proc renderSouth(self: BlockTessellator, blk: Block, pos: Vec3, uv: TextureUVCoordinateSet) {.impl: "blocktessellator_renderSouth".} =
  let uv {.cursor.} = if self.useFixedTexture: self.fixedTexture else: uv
  self.tessellator.quadFacing(3)
  faceUVTools(uv)
  sidePrelude(x0, x1)
  var q: FaceUV
  case self.pickFlip(blk, pos, 3)
  of 1: q = [(W(y0), IH(x0)), (W(y1), IH(x0)), (W(y1), IH(x1)), (W(y0), IH(x1))]
  of 2: q = [(IW(y0), H(x0)), (IW(y1), H(x0)), (IW(y1), H(x1)), (IW(y0), H(x1))]
  of 3: q = [(IW(x0), H(y1)), (IW(x0), H(y0)), (IW(x1), H(y0)), (IW(x1), H(y1))]
  else: q = [(uA, vA), (uA, vB), (uB, vB), (uB, vA)]
  let px0 = x0 + pos.x
  let py0 = y0 + pos.y
  let px1 = pos.x + x1
  let py1 = pos.y + y1
  let pz = z1 + pos.z
  if self.unk1:
    self.tessellator.normal(Vec3(x: 0.0'f32, y: 0.0'f32, z: 1.0'f32))
  if not self.unk36:
    self.tessellator.vertexUV(px0, py1, pz, q[0].u, q[0].v)
    self.tessellator.vertexUV(px0, py0, pz, q[1].u, q[1].v)
    self.tessellator.vertexUV(px1, py0, pz, q[2].u, q[2].v)
    self.tessellator.vertexUV(px1, py1, pz, q[3].u, q[3].v)
  else:
    self.smoothVertex(x0, y1, 4, 7, 1, 2, 3, px0, py1, pz, q[0].u, q[0].v)
    self.smoothVertex(x0, y0, 4, 7, 1, 2, 2, px0, py0, pz, q[1].u, q[1].v)
    self.smoothVertex(x1, y0, 4, 7, 1, 2, 1, px1, py0, pz, q[2].u, q[2].v)
    self.smoothVertex(x1, y1, 4, 7, 1, 2, 0, px1, py1, pz, q[3].u, q[3].v)

proc renderWest(self: BlockTessellator, blk: Block, pos: Vec3, uv: TextureUVCoordinateSet) {.impl: "blocktessellator_renderWest".} =
  let uv {.cursor.} = if self.useFixedTexture: self.fixedTexture else: uv
  self.tessellator.quadFacing(4)
  faceUVTools(uv)
  sidePrelude(z0, z1)
  var q: FaceUV
  case self.pickFlip(blk, pos, 4)
  of 1: q = [(W(y0), IH(z1)), (W(y0), IH(z0)), (W(y1), IH(z0)), (W(y1), IH(z1))]
  of 2: q = [(IW(y0), H(z1)), (IW(y0), H(z0)), (IW(y1), H(z0)), (IW(y1), H(z1))]
  of 3: q = [(IW(z1), H(y1)), (IW(z0), H(y1)), (IW(z0), H(y0)), (IW(z1), H(y0))]
  else: q = [(uB, vA), (uA, vA), (uA, vB), (uB, vB)]
  let px = x0 + pos.x
  let py0 = y0 + pos.y
  let pz0 = z0 + pos.z
  let py1 = pos.y + y1
  let pz1 = pos.z + z1
  if self.unk1:
    self.tessellator.normal(Vec3(x: -1.0'f32, y: 0.0'f32, z: 0.0'f32))
  if not self.unk36:
    self.tessellator.vertexUV(px, py1, pz1, q[0].u, q[0].v)
    self.tessellator.vertexUV(px, py1, pz0, q[1].u, q[1].v)
    self.tessellator.vertexUV(px, py0, pz0, q[2].u, q[2].v)
    self.tessellator.vertexUV(px, py0, pz1, q[3].u, q[3].v)
  else:
    self.smoothVertex(z1, y1, 4, 7, 1, 2, 0, px, py1, pz1, q[0].u, q[0].v)
    self.smoothVertex(z0, y1, 4, 7, 1, 2, 3, px, py1, pz0, q[1].u, q[1].v)
    self.smoothVertex(z0, y0, 4, 7, 1, 2, 2, px, py0, pz0, q[2].u, q[2].v)
    self.smoothVertex(z1, y0, 4, 7, 1, 2, 1, px, py0, pz1, q[3].u, q[3].v)

proc renderEast(self: BlockTessellator, blk: Block, pos: Vec3, uv: TextureUVCoordinateSet) {.impl: "blocktessellator_renderEast".} =
  let uv {.cursor.} = if self.useFixedTexture: self.fixedTexture else: uv
  self.tessellator.quadFacing(5)
  faceUVTools(uv)
  sidePrelude(z0, z1)
  var q: FaceUV
  case self.pickFlip(blk, pos, 5)
  of 1: q = [(IW(y1), H(z0)), (IW(y1), H(z1)), (IW(y0), H(z1)), (IW(y0), H(z0))]
  of 2: q = [(W(y1), IH(z0)), (W(y1), IH(z1)), (W(y0), IH(z1)), (W(y0), IH(z0))]
  of 3: q = [(IW(z0), H(y0)), (IW(z1), H(y0)), (IW(z1), H(y1)), (IW(z0), H(y1))]
  else: q = [(uA, vB), (uB, vB), (uB, vA), (uA, vA)]
  let py0 = y0 + pos.y
  let pz0 = z0 + pos.z
  let px = x1 + pos.x
  let py1 = pos.y + y1
  let pz1 = pos.z + z1
  if self.unk1:
    self.tessellator.normal(Vec3(x: 1.0'f32, y: 0.0'f32, z: 0.0'f32))
  if not self.unk36:
    self.tessellator.vertexUV(px, py0, pz1, q[0].u, q[0].v)
    self.tessellator.vertexUV(px, py0, pz0, q[1].u, q[1].v)
    self.tessellator.vertexUV(px, py1, pz0, q[2].u, q[2].v)
    self.tessellator.vertexUV(px, py1, pz1, q[3].u, q[3].v)
  else:
    self.smoothVertex(z1, y0, 7, 4, 2, 1, 2, px, py0, pz1, q[0].u, q[0].v)
    self.smoothVertex(z0, y0, 7, 4, 2, 1, 1, px, py0, pz0, q[1].u, q[1].v)
    self.smoothVertex(z0, y1, 7, 4, 2, 1, 0, px, py1, pz0, q[2].u, q[2].v)
    self.smoothVertex(z1, y1, 7, 4, 2, 1, 3, px, py1, pz1, q[3].u, q[3].v)

proc tessellateInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: uint8, uv: TextureUVCoordinateSet) {.impl: "blocktessellator_tessellateInWorld".} =
  self.useFixedTexture = true
  self.fixedTexture = uv
  discard self.tessellateInWorld(blk, pos, data, false)
  self.useFixedTexture = false

proc tessellateInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: uint8, a3: bool): bool {.impl: "blocktessellator_tessellateInWorldV2".} =
  var data = data
  if not self.unk2e:
    self.currentShape = blk.getVisualShape(data, self.currentShape, false)
  else:
    self.currentShape = blk.getVisualShape(self.region, pos, self.currentShape, false)
    data = blk.calcVariant(self.region, pos, data)
  self.lightTex1(self.getLightColor(pos))
  let graphics = BlockGraphics.mBlocks[blk.blockId.value]
  let d = int32(data)
  case int32(graphics.getBlockShape())
  of 0, 0x43:
    result = self.tessellateBlockInWorld(blk, pos, d)
  of 1:
    let p = self.preparePolyCross(pos, blk)
    if not self.useFixedTexture:
      self.tessellateCrossTexture(graphics.getTexture(pos, 0, blk.getVariant(d)), p, a3, blk, 0.0'f32)
    else:
      self.tessellateCrossTexture(self.fixedTexture, p, a3, blk, 0.0'f32)
    result = true
  of 2:
    discard self.tessellateTorchInWorld(blk, pos, data)
    result = true
  of 3:
    discard self.tessellateFireInWorld(blk, pos)
    result = true
  of 4:
    result = self.tessellateLiquidInWorld(LiquidBlock(blk), pos, 0)
  of 5:
    discard self.tessellateDustInWorld(blk, pos, data)
    result = true
  of 6:
    discard self.tessellateRowInWorld(blk, pos, data)
    result = true
  of 7:
    result = self.tessellateDoorInWorld(blk, pos, d)
  of 8:
    discard self.tessellateLadderInWorld(blk, pos, data)
    result = true
  of 9:
    discard self.tessellateRailInWorld(BaseRailBlock(blk), pos, d)
    result = true
  of 10:
    discard self.tessellateStairsInWorld(StairBlock(blk), pos, d)
    result = true
  of 0xb:
    discard self.tessellateFenceInWorld(FenceBlock(blk), pos, d)
    result = true
  of 0xc:
    discard self.tessellateLeverInWorld(blk, pos, d)
    result = true
  of 0xd:
    discard self.tessellateCactusInWorld(blk, pos, d)
    result = true
  of 0xe:
    result = self.tessellateBedInWorld(blk, pos, data)
  of 0xf:
    if data == 1:
      self.flipFace[1] = 1
    elif data == 3:
      self.flipFace[1] = 2
    elif data == 2:
      self.flipFace[1] = 3
    discard self.tessellateBlockInWorld(blk, pos, d)
    result = true
  of 0x12:
    discard self.tessellateThinFenceInWorld(ThinFenceBlock(blk), pos, data)
    result = true
  of 0x13:
    discard self.tessellateStemInWorld(StemBlock(blk), pos)
    result = true
  of 0x14:
    discard self.tessellateVineInWorld(blk, pos, data)
    result = true
  of 0x15:
    discard self.tessellateFenceGateInWorld(FenceGateBlock(blk), pos, data)
    result = true
  of 0x17:
    discard self.tessellateLilypadInWorld(blk, pos)
    result = true
  of 0x19:
    discard self.tessellateBrewingStandInWorld(BrewingStandBlock(blk), pos, d)
    result = true
  of 0x1a:
    discard self.tessellateEndPortalFrameInWorld(EndPortalFrameBlock(blk), pos, data)
    result = true
  of 0x1c:
    discard self.tessellateCocoaInWorld(CocoaBlock(blk), pos, data)
    result = true
  of 0x1f:
    result = self.tessellateTreeInWorld(blk, pos, data)
  of 0x20:
    discard self.tessellateWallInWorld(WallBlock(blk), pos, d)
    result = true
  of 0x28:
    result = self.tessellateDoublePlantInWorld(DoublePlantBlock(blk), pos, data, false, a3)
  of 0x2a:
    discard self.tessellateFlowerPotInWorld(FlowerPotBlock(blk), pos, d)
    result = true
  of 0x2b:
    self.tessellator.color(blk.getColor(d))
    discard self.tessellateAnvilInWorld(AnvilBlock(blk), pos, d, false)
    result = true
  of 0x2c:
    discard self.tessellateDragonEgg(blk, pos, d, false)
    result = true
  of 0x30:
    self.currentShape.set(Vec3(x: 0.3125'f32, y: 0.3125'f32, z: 0.3125'f32), Vec3(x: 0.6875'f32, y: 0.6875'f32, z: 0.6875'f32))
    discard self.tessellateBlockInWorld(blk, pos, d)
    result = true
  of 0x41:
    let p = self.preparePolyCross(pos, blk)
    self.tessellateCrossPolyTexture(graphics.getTexture(pos, 0, blk.getVariant(d)), p, a3, blk)
    result = true
  of 0x42:
    result = self.tessellateDoublePlantInWorld(DoublePlantBlock(blk), pos, data, true, a3)
  of 0x44:
    result = self.tessellateTopSnowInWorld(blk, pos, data)
  of 0x45:
    discard self.tessellateTripwireInWorld(blk, pos, d)
    result = true
  of 0x46:
    discard self.tessellateTripwireHookInWorld(blk, pos, d)
    result = true
  of 0x47:
    discard self.tessellateCauldronInWorld(blk, pos, data)
    result = true
  of 0x48:
    discard self.tessellateRepeaterInWorld(blk, pos, d)
    result = true
  of 0x49:
    discard self.tessellateComparatorInWorld(blk, pos, d)
    result = true
  of 0x4a:
    discard self.tessellateHopperInWorld(blk, pos, d)
    result = true
  of 0x4b:
    result = self.tessellateSlimeBlockInWorld(blk, pos, d)
  of 0x4c:
    discard self.tessellatePistonInWorld(blk, pos, d)
    result = true
  of 0x4d:
    discard self.tessellateBeaconInWorld(blk, pos, d)
    result = true
  of 0x4e:
    discard self.tessellateChorusPlantInWorld(ChorusPlantBlock(blk), pos, d)
    result = true
  of 0x4f:
    let dim = 0.125'f32
    let far = 1.0'f32 - dim
    self.currentShape.set(Vec3(x: 0.0'f32, y: dim, z: dim), Vec3(x: 1.0'f32, y: far, z: far))
    discard self.tessellateBlockInWorld(blk, pos, d)
    self.currentShape.set(Vec3(x: dim, y: 0.0'f32, z: dim), Vec3(x: far, y: 1.0'f32, z: far))
    discard self.tessellateBlockInWorld(blk, pos, d)
    self.currentShape.set(Vec3(x: dim, y: dim, z: 0.0'f32), Vec3(x: far, y: far, z: 1.0'f32))
    discard self.tessellateBlockInWorld(blk, pos, d)
    result = true
  of 0x50:
    discard self.tessellateEndPortalInWorld(blk, pos, d)
    result = true
  of 0x51:
    discard self.tessellateEndRodInWorld(blk, pos, data)
    result = true
  of 0x52:
    discard self.tessellateEndGatewayInWorld(blk, pos, d)
    result = true
  of 0x54:
    result = self.tessellateFacingBlockInWorld(blk, pos, d)
  of 0x55:
    discard self.tessellateCommandBlockInWorld(blk, pos, d)
    result = true
  of 0x56:
    result = self.tessellateTerracottaInWorld(blk, pos, d)
  else:
    result = false
  if not self.renderingExtra and blk.canHaveExtraData() and self.renderLayer != 3:
    let extra = self.region.getExtraData(pos)
    if extra != 0:
      let extraBlock = Block.mBlocks[extra and 0xff]
      if extraBlock != nil and int32(extraBlock.getRenderLayer()) == self.renderLayer:
        self.renderingExtra = true
        discard self.tessellateInWorld(extraBlock, pos, uint8(extra shr 8), false)
        self.renderingExtra = false

proc tessellateTopSnowInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: uint8): bool {.impl: "blocktessellator_tessellateTopSnowInWorld".} =
  if self.renderLayer == 3:
    return self.tessellateBlockInWorld(blk, pos, int32(data))
  let full = TopSnowBlock.dataIDToRecoverableFullBlock(self.region, pos, data)
  if full.id.value == 0:
    return false
  let inner = Block.mBlocks[full.id.value]
  if self.renderLayer == int32(inner.getRenderLayer()):
    self.tessellateInWorld(inner, pos, full.data, false)
  else:
    false

proc addColor(a, b: Color): Color =
  Color(r: a.r + b.r, g: a.g + b.g, b: a.b + b.b, a: a.a + b.a)

proc gather3x3(cells: array[9, Color]): array[4, Color] =
  const picks = [[4, 0, 1, 3], [5, 1, 2, 4], [7, 3, 4, 6], [8, 4, 5, 7]]
  for i in 0 .. 3:
    let s = addColor(addColor(addColor(cells[picks[i][0]], cells[picks[i][1]]), cells[picks[i][2]]), cells[picks[i][3]])
    result[i] = Color(r: s.r * 0.25'f32, g: s.g * 0.25'f32, b: s.b * 0.25'f32, a: s.a * 0.25'f32)

const liquidInset = 0.001'f32

func packedInset(cell: float32): float32 =
  if cell >= 8'f32: 1'f32 / 128'f32
  elif cell >= 4'f32: 1'f32 / 256'f32
  elif cell >= 2'f32: 1'f32 / 512'f32
  else: liquidInset

proc waterInset(self: BlockTessellator, pos: BlockPos, face: int8, cell: float32): float32 =
  if cell >= 2'f32 and cell < 16'f32:
    let neighbor = self.cache.getBlock(pos.neighbor(face))
    if neighbor of TransparentBlock or neighbor of HalfTransparentBlock or
        neighbor of IceBlock or neighbor of FrostedIceBlock:
      return packedInset(cell)
  liquidInset

proc tessellateLiquidInWorld(self: BlockTessellator, blk: LiquidBlock, pos: BlockPos, data: uint8): bool {.impl: "blocktessellator_tessellateLiquidInWorld".} =
  let occluder = initBlockOccluder(self.cache, blk, pos, self.currentShape, @(Facing.ALL_FACES), self.useForcedData)
  let material = blk.getMaterial()
  var h0 = self.getWaterHeight(pos, material)
  var h1 = self.getWaterHeight(BlockPos(x: pos.x, y: pos.y, z: pos.z +% 1), material)
  var h2 = self.getWaterHeight(BlockPos(x: pos.x +% 1, y: pos.y, z: pos.z +% 1), material)
  var h3 = self.getWaterHeight(BlockPos(x: pos.x +% 1, y: pos.y, z: pos.z), material)
  let anyLow = not (h3 >= 0.85'f32) or not (h2 >= 0.85'f32) or not (h1 >= 0.85'f32) or not (h0 >= 0.85'f32)
  if not occluder.anyVisible() and not anyLow:
    return false
  let emissive = if Block.mLightEmission[blk.blockId.value].value != 0: 1 else: 0
  var corners = [Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE]
  if blk.getMaterial().isType(MaterialType(5)):
    var cells: array[9, Color]
    var same = true
    var prev: Biome = nil
    for dx in -1'i32 .. 1:
      let b0 = self.region.getBiome(BlockPos(x: pos.x +% dx, y: pos.y, z: pos.z -% 1))
      cells[(dx + 1) * 3] = b0.waterColor
      let b1 = self.region.getBiome(BlockPos(x: pos.x +% dx, y: pos.y, z: pos.z))
      cells[(dx + 1) * 3 + 1] = b1.waterColor
      let b2 = self.region.getBiome(BlockPos(x: pos.x +% dx, y: pos.y, z: pos.z +% 1))
      var t = if prev == nil or b0 == prev: same else: false
      t = if b1 == b0: t else: false
      same = if b2 == b1: t else: false
      prev = b2
      cells[(dx + 1) * 3 + 2] = b2.waterColor
    if same:
      let alpha = self.findDepth(pos, cells[4].a)
      for i in 0 .. 8:
        cells[i].a = alpha
    else:
      for dx in -1'i32 .. 1:
        for dz in -1'i32 .. 1:
          let i = (dx + 1) * 3 + (dz + 1)
          cells[i].a = self.findDepth(BlockPos(x: pos.x +% dx, y: pos.y, z: pos.z +% dz), cells[i].a)
    corners = gather3x3(cells)
  let graphics = BlockGraphics.mBlocks[blk.blockId.value]
  let t = self.tessellator
  let packedWater = not self.useForcedData and material.isType(MaterialType(5)) and
    not t.vertexFormat.halfFloatsDisabled() and MceRenderDevice.instance[].checkFeatureSupport(MceRenderFeature(8))
  var topInset = liquidInset
  if packedWater and (h0 == 1 or h1 == 1 or h2 == 1 or h3 == 1):
    topInset = self.waterInset(pos, 1, float32(pos.y) + t.offset.y)
  template height(h: float32): float32 =
    float32(pos.y) + (if h == 1'f32 - liquidInset: 1'f32 - topInset else: h)
  if anyLow or not occluder.occludes(1):
    var uv = graphics.getTexture(pos, 1, 0)
    let angle = LiquidBlock.getSlopeAngle(self.region, pos, material)
    if -999.0'f32 < angle:
      uv = graphics.getTexture(pos, 2, 0)
    var u0, v0, u1, v1, u2, v2, u3, v3: float32
    if -999.0'f32 <= angle:
      let s = Math.mSin[ftoi(angle * Math.mSinScale) and 0xffff] * 0.5'f32
      let c = 0.5'f32 * Math.mSin[ftoi(angle * Math.mSinScale + 16384.0'f32) and 0xffff]
      var a = 1.0'f32 - c
      let b = a - s
      u0 = uv.offsetWidth(b, 0.0'f32)
      a = a + s
      v0 = uv.offsetHeight(a, 0.0'f32)
      u1 = uv.offsetWidth(a, 0.0'f32)
      var d = c + 1.0'f32
      a = d + s
      v1 = uv.offsetHeight(a, 0.0'f32)
      u2 = uv.offsetWidth(a, 0.0'f32)
      d = d - s
      v2 = uv.offsetHeight(d, 0.0'f32)
      u3 = uv.offsetWidth(d, 0.0'f32)
      v3 = uv.offsetHeight(b, 0.0'f32)
    else:
      u0 = uv.u0
      v0 = uv.v0
      v1 = uv.v1
      u2 = uv.u1
      u1 = uv.u0
      u3 = uv.u1
      v2 = uv.v1
      v3 = uv.v0
    let centerLight = self.getLightColorForWater(pos, BrightnessPair(sky: Brightness(value: 11), blk: Brightness(value: 11)))
    var lights: array[4, Vec2]
    if not self.unk37:
      let l = self.getLightColorForWater(BlockPos(x: pos.x, y: pos.y +% 1, z: pos.z), centerLight)
      let v = Vec2(x: float32(l.blk.value) * 0.0625'f32, y: float32(l.sky.value) * 0.0625'f32)
      lights = [v, v, v, v]
    else:
      var grid: array[9, Vec2]
      for dx in -1'i32 .. 1:
        for dz in -1'i32 .. 1:
          let l = self.getLightColorForWater(BlockPos(x: pos.x +% dx, y: pos.y +% 1, z: pos.z +% dz), centerLight)
          grid[(dx + 1) * 3 + (dz + 1)] = Vec2(x: float32(l.blk.value) * 0.0625'f32, y: float32(l.sky.value) * 0.0625'f32)
      const picks = [[1, 0, 4, 3], [2, 1, 5, 4], [7, 3, 4, 6], [8, 4, 5, 7]]
      for i in 0 .. 3:
        let q = picks[i]
        lights[i] = Vec2(x: (grid[q[0]].x + grid[q[1]].x + grid[q[2]].x + grid[q[3]].x) * 0.25'f32,
                         y: (grid[q[0]].y + grid[q[1]].y + grid[q[2]].y + grid[q[3]].y) * 0.25'f32)
    if not self.useForcedData:
      t.tex1(lights[0])
    t.color(corners[0])
    h0 -= liquidInset
    t.vertexUV(float32(pos.x), height(h0), float32(pos.z), u0, v0)
    if not self.useForcedData:
      t.tex1(lights[1])
    t.color(corners[1])
    h1 -= liquidInset
    t.vertexUV(float32(pos.x), height(h1), float32(pos.z) + 1.0'f32, u1, v1)
    if not self.useForcedData:
      t.tex1(lights[3])
    t.color(corners[3])
    h2 -= liquidInset
    t.vertexUV(float32(pos.x) + 1.0'f32, height(h2), float32(pos.z) + 1.0'f32, u2, v2)
    if not self.useForcedData:
      t.tex1(lights[2])
    t.color(corners[2])
    h3 -= liquidInset
    t.vertexUV(float32(pos.x) + 1.0'f32, height(h3), float32(pos.z), u3, v3)
    result = true
  let sideShade = [0.6'f32, 0.9'f32][emissive]
  if not occluder.occludes(0):
    self.lightTex1(self.getLightColor(BlockPos(x: pos.x, y: pos.y -% 1, z: pos.z)))
    let shade = [0.5'f32, 0.875'f32][emissive]
    t.color(Color(r: shade * corners[0].r, g: shade * corners[0].g, b: shade * corners[0].b, a: shade * corners[0].a))
    self.renderFaceDown(blk, initVec3(pos), graphics.getTexture(pos, 0, 0))
    result = true
  for face in 2'i8 .. 5'i8:
    let uv = graphics.getTexture(pos, face, 0)
    if occluder.occludes(face):
      continue
    var xa, za, xb, zb, ha, hb: float32
    var inset = liquidInset
    if packedWater:
      let cell = if face < 4: float32(pos.z) + t.offset.z else: float32(pos.x) + t.offset.x
      inset = self.waterInset(pos, face, cell)
    case face
    of 2:
      za = float32(pos.z) + inset
      ha = h0
      hb = h3
      xa = float32(pos.x)
      xb = float32(pos.x +% 1)
      zb = za
    of 3:
      za = float32(pos.z +% 1) - inset
      ha = h2
      hb = h1
      xa = float32(pos.x +% 1)
      xb = float32(pos.x)
      zb = za
    of 4:
      xa = float32(pos.x) + inset
      ha = h1
      hb = h0
      za = float32(pos.z +% 1)
      zb = float32(pos.z)
      xb = xa
    else:
      xa = float32(pos.x +% 1) - inset
      ha = h3
      hb = h2
      za = float32(pos.z)
      zb = float32(pos.z +% 1)
      xb = xa
    let va = uv.offsetHeight(1.0'f32 - ha, 0.0'f32)
    let vb = uv.offsetHeight(1.0'f32 - hb, 0.0'f32)
    let vBottom = uv.offsetHeight(1.0'f32, 0.0'f32)
    self.lightTex1(self.getLightColor(pos.neighbor(face)))
    t.color(Color(r: corners[0].r * sideShade, g: corners[0].g * sideShade, b: corners[0].b * sideShade, a: corners[0].a * sideShade))
    t.vertexUV(xa, height(ha), za, uv.u0, va)
    t.vertexUV(xb, height(hb), zb, uv.u1, vb)
    t.vertexUV(xb, float32(pos.y), zb, uv.u1, vBottom)
    t.vertexUV(xa, float32(pos.y), za, uv.u0, vBottom)
    result = true

proc tessellateCactusInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: int32): bool {.impl: "blocktessellator_tessellateCactusInWorld".} =
  let col = colorOf(blk.getColor(data))
  let occluder = initBlockOccluder(self.cache, blk, pos, self.currentShape, @[0'i8, 1'i8], self.useForcedData)
  let center = self.getLightColor(pos)
  let t = self.tessellator
  let p = initVec3(pos)
  template shaded(s: Color): Color =
    Color(r: s.r * col.r, g: s.g * col.g, b: s.b * col.b, a: s.a * col.a)
  if not occluder.occludes(0):
    self.lightTex1(self.getLightColor(BlockPos(x: pos.x, y: pos.y -% 1, z: pos.z)))
    t.color(shaded(Color.SHADE_DOWN))
    self.renderFaceDown(blk, p, self.getTexture(pos, blk, 0, data))
  if not occluder.occludes(1):
    let light = if not (1.0'f32 > self.currentShape.max.y): self.getLightColor(BlockPos(x: pos.x, y: pos.y +% 1, z: pos.z)) else: center
    self.lightTex1(light)
    t.color(shaded(Color.SHADE_UP))
    self.renderFaceUp(blk, p, self.getTexture(pos, blk, 1, data))
  self.lightTex1(center)
  t.color(shaded(Color.SHADE_NORTH_SOUTH))
  t.addOffset(0.0'f32, 0.0'f32, 0.0625'f32)
  self.renderNorth(blk, p, self.getTexture(pos, blk, 2, data))
  t.addOffset(0.0'f32, 0.0'f32, -0.0625'f32)
  t.addOffset(0.0'f32, 0.0'f32, -0.0625'f32)
  self.renderSouth(blk, p, self.getTexture(pos, blk, 3, data))
  t.addOffset(0.0'f32, 0.0'f32, 0.0625'f32)
  t.color(shaded(Color.SHADE_WEST_EAST))
  t.addOffset(0.0625'f32, 0.0'f32, 0.0'f32)
  self.renderWest(blk, p, self.getTexture(pos, blk, 4, data))
  t.addOffset(-0.0625'f32, 0.0'f32, 0.0'f32)
  t.addOffset(-0.0625'f32, 0.0'f32, 0.0'f32)
  self.renderEast(blk, p, self.getTexture(pos, blk, 5, data))
  t.addOffset(0.0625'f32, 0.0'f32, 0.0'f32)
  true

proc tessellateCrossInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: uint8, a3: bool): bool {.impl: "blocktessellator_tessellateCrossInWorld".} =
  let p = self.preparePolyCross(pos, blk)
  if not self.useFixedTexture:
    self.tessellateCrossTexture(BlockGraphics.mBlocks[blk.blockId.value].getTexture(pos, 0, blk.getVariant(int32(data))), p, a3, blk, 0.0'f32)
  else:
    self.tessellateCrossTexture(self.fixedTexture, p, a3, blk, 0.0'f32)
  true

proc tessellateCrossPolyInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: uint8, a3: bool): bool {.impl: "blocktessellator_tessellateCrossPolyInWorld".} =
  let p = self.preparePolyCross(pos, blk)
  self.tessellateCrossPolyTexture(BlockGraphics.mBlocks[blk.blockId.value].getTexture(pos, 0, blk.getVariant(int32(data))), p, a3, blk)
  true

proc tessellateDoublePlantInWorld(self: BlockTessellator, blk: DoublePlantBlock, pos: BlockPos, data: uint8, a3: bool, a4: bool): bool {.impl: "blocktessellator_tessellateDoublePlantInWorld".} =
  let graphics = BlockGraphics.mBlocks[blk.blockId.value]
  var color = colorOf(blk.getColor(self.region, pos, data))
  if blk.isSeasonTinted(self.region, pos):
    color.b = 1.0'f32
  color.a = 1.0'f32
  self.tessellator.color(color)
  self.lightTex1(self.getLightColor(pos))
  let upper = Block.mDoublePlant.getBlockState(BlockStateBlockStates(0xb)).getBool(data)
  let plantType = DoublePlantBlock(Block.mDoublePlant).getType(self.region, pos)
  let uv = graphics.getTexture(pos, int8(ord(upper)), plantType)
  var p: Vec3
  var seed = 0'i32
  if not upper:
    p = blk.randomlyModifyPosition(pos, seed)
  else:
    let below = BlockPos(x: pos.x, y: pos.y -% 1, z: pos.z)
    if self.region.getBlock(below).blockId.value != blk.blockId.value:
      return false
    p = blk.randomlyModifyPosition(below, seed)
    p.y = p.y + 1.0'f32
  if a3:
    self.tessellateCrossPolyTexture(uv, p, a4, blk)
  else:
    self.tessellateCrossTexture(uv, p, a4, blk, 0.0'f32)
  if upper and plantType == 0:
    let index = ftoi(float32(seed) * 0.8'f32 * Math.mSinScale + 16384.0'f32) and 0xffff
    let turn = Math.mSin[index] * 0.1'f32 * Math.PI
    let front = graphics.getTexture(pos, 2, 0)
    let back = graphics.getTexture(pos, 2, 1)
    BlockTextureTessellator.render(self.tessellator, Vec3(x: p.x + -0.05'f32, y: p.y, z: p.z + -0.5'f32), front, true, 0,
      90.0'f32 + turn, Vec3(x: 0.3'f32, y: 0.0'f32, z: 0.0'f32), false, false, 0.0'f32, false)
    BlockTextureTessellator.render(self.tessellator, Vec3(x: p.x + -0.065'f32, y: p.y, z: p.z + 0.5'f32), back, true, 0,
      turn + 270.0'f32, Vec3(x: 0.3'f32, y: 0.0'f32, z: 0.0'f32), false, false, 0.0'f32, false)
  true

proc tessellateStemInWorld(self: BlockTessellator, blk: StemBlock, pos: BlockPos): bool {.impl: "blocktessellator_tessellateStemInWorld".} =
  var color = colorOf(blk.getColor(self.region, pos, self.region.getData(pos)))
  if blk.isSeasonTinted(self.region, pos):
    color.b = 1.0'f32
  color.a = 1.0'f32
  self.tessellator.color(color)
  self.lightTex1(self.getLightColor(pos))
  var stem, side: TextureUVCoordinateSet
  if not self.useFixedTexture:
    let graphics = BlockGraphics.mBlocks[blk.blockId.value]
    stem = graphics.getTexture(pos, 0, 0)
    if not self.useFixedTexture:
      side = graphics.getTexture(pos, 0, 1)
    else:
      side = self.fixedTexture
  else:
    stem = self.fixedTexture
    side = self.fixedTexture
  let dir = blk.getConnectDir(self.region, pos)
  if dir < 0:
    self.tessellateStemTexture(stem, self.currentShape.max.y, float32(pos.x), float32(pos.y) + -0.0625'f32, float32(pos.z))
  else:
    self.tessellateStemTexture(stem, 0.5'f32, float32(pos.x), float32(pos.y) + -0.0625'f32, float32(pos.z))
    self.tessellateStemDirTexture(side, dir, self.currentShape.max.y,
      Vec3(x: float32(pos.x), y: float32(pos.y) + -0.0625'f32, z: float32(pos.z)))
  true

proc tessellateRowInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: uint8): bool {.impl: "blocktessellator_tessellateRowInWorld".} =
  self.lightTex1(self.getLightColor(pos))
  self.tessellator.color(Color.WHITE)
  let uv = if not self.useFixedTexture: BlockGraphics.mBlocks[blk.blockId.value].getTexture(pos, 0, blk.getVariant(int32(data)))
           else: self.fixedTexture
  self.tessellateRowTexture(uv, float32(pos.x), float32(pos.y) + -0.0625'f32, float32(pos.z))
  true

proc tessellateTorchInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: uint8): bool {.impl: "blocktessellator_tessellateTorchInWorld".} =
  self.lightTex1(self.getLightColor(pos))
  self.tessellator.color(Color.WHITE)
  let p = initVec3(pos)
  case data
  of 1:
    self.tessellateTorch(blk, Vec3(x: p.x + -0.099999994'f32, y: p.y + 0.2'f32, z: p.z), -0.4'f32, 0.0'f32)
  of 2:
    self.tessellateTorch(blk, Vec3(x: p.x + 0.099999994'f32, y: p.y + 0.2'f32, z: p.z), 0.4'f32, 0.0'f32)
  of 3:
    self.tessellateTorch(blk, Vec3(x: p.x, y: p.y + 0.2'f32, z: p.z + -0.099999994'f32), 0.0'f32, -0.4'f32)
  of 4:
    self.tessellateTorch(blk, Vec3(x: p.x, y: p.y + 0.2'f32, z: p.z + 0.099999994'f32), 0.0'f32, 0.4'f32)
  else:
    self.tessellateTorch(blk, p, 0.0'f32, 0.0'f32)
  true

proc tessellateFireInWorld(self: BlockTessellator, blk: Block, pos: BlockPos): bool {.impl: "blocktessellator_tessellateFireInWorld".} =
  let graphics = BlockGraphics.mBlocks[blk.blockId.value]
  let tex1 = graphics.getTexture(pos, 1, 0)
  let tex0 = graphics.getTexture(pos, 0, 0)
  var uA = tex1.u0
  var vA = tex1.v0
  var uB = tex1.u1
  var vB = tex1.v1
  let t = self.tessellator
  t.color(Color.WHITE)
  if not self.useForcedData:
    self.lightTex1(self.cache.getLightColor(pos))
  let fire = FireBlock(Block.mFire)
  let region = self.region
  let below = BlockPos(x: pos.x, y: pos.y -% 1, z: pos.z)
  let x = float32(pos.x)
  let z = float32(pos.z)
  if not region.isSolidBlockingBlock(below) and not fire.canBurn(region, below):
    if ((pos.y +% pos.x +% pos.z) and 1) != 0:
      uA = tex0.u0
      vA = tex0.v0
      uB = tex0.u1
      vB = tex0.v1
    var uC = uB
    if (((pos.z div 2) +% (pos.y div 2) +% (pos.x div 2)) and 1) != 0:
      uC = uA
      uA = uB
    let yHi = float32(pos.y) + 1.4625'f32
    let yLo = float32(pos.y) + 0.0625'f32
    if fire.canBurn(region, BlockPos(x: pos.x -% 1, y: pos.y, z: pos.z)):
      t.vertexUV(x + 0.2'f32, yHi, z + 1.0'f32, uC, vA)
      t.vertexUV(x, yLo, z + 1.0'f32, uC, vB)
      t.vertexUV(x, yLo, z, uA, vB)
      t.vertexUV(x + 0.2'f32, yHi, z, uA, vA)
      t.vertexUV(x + 0.2'f32, yHi, z, uA, vA)
      t.vertexUV(x, yLo, z, uA, vB)
      t.vertexUV(x, yLo, z + 1.0'f32, uC, vB)
      t.vertexUV(x + 0.2'f32, yHi, z + 1.0'f32, uC, vA)
    if fire.canBurn(region, BlockPos(x: pos.x +% 1, y: pos.y, z: pos.z)):
      t.vertexUV(x + 0.8'f32, yHi, z, uA, vA)
      t.vertexUV(x + 1.0'f32, yLo, z, uA, vB)
      t.vertexUV(x + 1.0'f32, yLo, z + 1.0'f32, uC, vB)
      t.vertexUV(x + 0.8'f32, yHi, z + 1.0'f32, uC, vA)
      t.vertexUV(x + 0.8'f32, yHi, z + 1.0'f32, uC, vA)
      t.vertexUV(x + 1.0'f32, yLo, z + 1.0'f32, uC, vB)
      t.vertexUV(x + 1.0'f32, yLo, z, uA, vB)
      t.vertexUV(x + 0.8'f32, yHi, z, uA, vA)
    if fire.canBurn(region, BlockPos(x: pos.x, y: pos.y, z: pos.z -% 1)):
      t.vertexUV(x, yHi, z + 0.2'f32, uC, vA)
      t.vertexUV(x, yLo, z, uC, vB)
      t.vertexUV(x + 1.0'f32, yLo, z, uA, vB)
      t.vertexUV(x + 1.0'f32, yHi, z + 0.2'f32, uA, vA)
      t.vertexUV(x + 1.0'f32, yHi, z + 0.2'f32, uA, vA)
      t.vertexUV(x + 1.0'f32, yLo, z, uA, vB)
      t.vertexUV(x, yLo, z, uC, vB)
      t.vertexUV(x, yHi, z + 0.2'f32, uC, vA)
    if fire.canBurn(region, BlockPos(x: pos.x, y: pos.y, z: pos.z +% 1)):
      t.vertexUV(x + 1.0'f32, yHi, z + 0.8'f32, uA, vA)
      t.vertexUV(x + 1.0'f32, yLo, z + 1.0'f32, uA, vB)
      t.vertexUV(x, yLo, z + 1.0'f32, uC, vB)
      t.vertexUV(x, yHi, z + 0.8'f32, uC, vA)
      t.vertexUV(x, yHi, z + 0.8'f32, uC, vA)
      t.vertexUV(x, yLo, z + 1.0'f32, uC, vB)
      t.vertexUV(x + 1.0'f32, yLo, z + 1.0'f32, uA, vB)
      t.vertexUV(x + 1.0'f32, yHi, z + 0.8'f32, uA, vA)
    if not fire.canBurn(region, BlockPos(x: pos.x, y: pos.y +% 1, z: pos.z)):
      return true
    let top = float32(pos.y +% 1)
    let low = top + -0.2'f32
    if ((pos.x +% 1 +% pos.y +% pos.z) and 1) == 0:
      let x1 = x + 1.0'f32
      t.vertexUV(x, low, z, tex1.u1, tex1.v0)
      t.vertexUV(x1, top, z, tex1.u1, tex1.v1)
      t.vertexUV(x1, top, z + 1.0'f32, tex1.u0, tex1.v1)
      t.vertexUV(x, top + -0.2'f32, z + 1.0'f32, tex1.u0, tex1.v0)
      t.vertexUV(x1, top + -0.2'f32, z + 1.0'f32, tex0.u1, tex0.v0)
      t.vertexUV(x, top, z + 1.0'f32, tex0.u1, tex0.v1)
      t.vertexUV(x, top, z, tex0.u0, tex0.v1)
      t.vertexUV(x1, top + -0.2'f32, z, tex0.u0, tex0.v0)
    else:
      let z1 = z + 1.0'f32
      t.vertexUV(x, low, z1, tex1.u1, tex1.v0)
      t.vertexUV(x, top, z, tex1.u1, tex1.v1)
      t.vertexUV(x + 1.0'f32, top, z, tex1.u0, tex1.v1)
      t.vertexUV(x + 1.0'f32, top + -0.2'f32, z1, tex1.u0, tex1.v0)
      t.vertexUV(x + 1.0'f32, top + -0.2'f32, z, tex0.u1, tex0.v0)
      t.vertexUV(x + 1.0'f32, top, z1, tex0.u1, tex0.v1)
      t.vertexUV(x, top, z1, tex0.u0, tex0.v1)
      t.vertexUV(x, top + -0.2'f32, z, tex0.u0, tex0.v0)
  else:
    let y = float32(pos.y)
    let yTop = float32(pos.y) + 1.4'f32
    let xa = x + 0.7'f32
    let xb = x + 0.3'f32
    let za = 0.7'f32 + z
    let zb = 0.3'f32 + z
    let xc = x + 0.19999999'f32
    let xd = x + 0.8'f32
    let zc = 0.19999999'f32 + z
    let zd = 0.8'f32 + z
    t.vertexUV(xc, yTop, z + 1.0'f32, uB, vA)
    t.vertexUV(xa, y, z + 1.0'f32, uB, vB)
    t.vertexUV(xa, y, z, uA, vB)
    t.vertexUV(xc, yTop, z, uA, vA)
    t.vertexUV(xd, yTop, z, uB, vA)
    t.vertexUV(xb, y, z, uB, vB)
    t.vertexUV(xb, y, z + 1.0'f32, uA, vB)
    t.vertexUV(xd, yTop, z + 1.0'f32, uA, vA)
    t.vertexUV(x + 1.0'f32, yTop, zd, tex0.u1, tex0.v0)
    t.vertexUV(x + 1.0'f32, y, zb, tex0.u1, tex0.v1)
    t.vertexUV(x, y, zb, tex0.u0, tex0.v1)
    t.vertexUV(x, yTop, zd, tex0.u0, tex0.v0)
    t.vertexUV(x, yTop, zc, tex0.u1, tex0.v0)
    t.vertexUV(x, y, za, tex0.u1, tex0.v1)
    t.vertexUV(x + 1.0'f32, y, za, tex0.u0, tex0.v1)
    t.vertexUV(x + 1.0'f32, yTop, zc, tex0.u0, tex0.v0)
    let xe = x + 0.099999994'f32
    let xg = x + 0.9'f32
    let ze = 0.099999994'f32 + z
    let zg = 0.9'f32 + z
    t.vertexUV(xe, yTop, z, tex0.u0, tex0.v0)
    t.vertexUV(x, y, z, tex0.u0, tex0.v1)
    t.vertexUV(x, y, z + 1.0'f32, tex0.u1, tex0.v1)
    t.vertexUV(xe, yTop, z + 1.0'f32, tex0.u1, tex0.v0)
    t.vertexUV(xg, yTop, z + 1.0'f32, tex0.u0, tex0.v0)
    t.vertexUV(x + 1.0'f32, y, z + 1.0'f32, tex0.u0, tex0.v1)
    t.vertexUV(x + 1.0'f32, y, z, tex0.u1, tex0.v1)
    t.vertexUV(xg, yTop, z, tex0.u1, tex0.v0)
    t.vertexUV(x, yTop, zg, tex1.u0, tex1.v0)
    t.vertexUV(x, y, z + 1.0'f32, tex1.u0, tex1.v1)
    t.vertexUV(x + 1.0'f32, y, z + 1.0'f32, tex1.u1, tex1.v1)
    t.vertexUV(x + 1.0'f32, yTop, zg, tex1.u1, tex1.v0)
    t.vertexUV(x + 1.0'f32, yTop, ze, tex1.u0, tex1.v0)
    t.vertexUV(x + 1.0'f32, y, z, tex1.u0, tex1.v1)
    t.vertexUV(x, y, z, tex1.u1, tex1.v1)
    t.vertexUV(x, yTop, ze, tex1.u1, tex1.v0)
  true

proc tessellateLadderInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: uint8): bool {.impl: "blocktessellator_tessellateLadderInWorld".} =
  let uv = if not self.useFixedTexture: BlockGraphics.mBlocks[blk.blockId.value].getTexture(pos, 0, 0)
           else: self.fixedTexture
  self.lightTex1(self.getLightColor(pos))
  let t = self.tessellator
  t.color(Color.WHITE)
  let u0 = uv.u0
  let v0 = uv.v0
  let u1 = uv.u1
  let v1 = uv.v1
  case data
  of 2:
    t.vertexUV(float32(pos.x +% 1), float32(pos.y +% 1), float32(pos.z +% 1) + -0.05'f32, u0, v0)
    t.vertexUV(float32(pos.x +% 1), float32(pos.y), float32(pos.z +% 1) + -0.05'f32, u0, v1)
    t.vertexUV(float32(pos.x), float32(pos.y), float32(pos.z +% 1) + -0.05'f32, u1, v1)
    t.vertexUV(float32(pos.x), float32(pos.y +% 1), float32(pos.z +% 1) + -0.05'f32, u1, v0)
  of 3:
    t.vertexUV(float32(pos.x +% 1), float32(pos.y), float32(pos.z) + 0.05'f32, u1, v1)
    t.vertexUV(float32(pos.x +% 1), float32(pos.y +% 1), float32(pos.z) + 0.05'f32, u1, v0)
    t.vertexUV(float32(pos.x), float32(pos.y +% 1), float32(pos.z) + 0.05'f32, u0, v0)
    t.vertexUV(float32(pos.x), float32(pos.y), float32(pos.z) + 0.05'f32, u0, v1)
  of 4:
    t.vertexUV(float32(pos.x +% 1) + -0.05'f32, float32(pos.y), float32(pos.z +% 1), u1, v1)
    t.vertexUV(float32(pos.x +% 1) + -0.05'f32, float32(pos.y +% 1), float32(pos.z +% 1), u1, v0)
    t.vertexUV(float32(pos.x +% 1) + -0.05'f32, float32(pos.y +% 1), float32(pos.z), u0, v0)
    t.vertexUV(float32(pos.x +% 1) + -0.05'f32, float32(pos.y), float32(pos.z), u0, v1)
  of 5:
    t.vertexUV(float32(pos.x) + 0.05'f32, float32(pos.y +% 1), float32(pos.z +% 1), u0, v0)
    t.vertexUV(float32(pos.x) + 0.05'f32, float32(pos.y), float32(pos.z +% 1), u0, v1)
    t.vertexUV(float32(pos.x) + 0.05'f32, float32(pos.y), float32(pos.z), u1, v1)
    t.vertexUV(float32(pos.x) + 0.05'f32, float32(pos.y +% 1), float32(pos.z), u1, v0)
  else: discard
  true

proc tessellateDoorInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: int32): bool {.impl: "blocktessellator_tessellateDoorInWorld".} =
  let center = self.getLightColor(pos)
  let door = Block.mWoodenDoor
  let upper = door.getBlockState(BlockStateBlockStates(0xb)).getBool(uint8(data and 0xff))
  var lowerData, upperData: uint8
  DoorBlock(blk).getDoorData(self.region, pos, lowerData, upperData)
  let open = door.getBlockState(BlockStateBlockStates(0x1a)).getBool(lowerData)
  let hinge = door.getBlockState(BlockStateBlockStates(10)).getBool(upperData)
  var dir = stateValue(door.getBlockState(BlockStateBlockStates(0xc)), uint32(lowerData))
  if open:
    if not hinge:
      dir = dir + 1
    else:
      dir = dir - 1
  var m = cast[int32](dir) mod 4
  if m < 0:
    m = m + 4
  if m == 2:
    self.flipFace[1] = 2
    self.flipFace[0] = 1
  elif m == 1:
    self.flipFace[1] = 3
    self.flipFace[0] = 3
  elif m == 0:
    self.flipFace[1] = 1
    self.flipFace[0] = 2
  let occluder = initBlockOccluder(self.cache, blk, pos, self.currentShape,
    @(Facing.ALL_EXCEPT[if upper: 0 else: 1]), self.useForcedData)
  if self.useFixedTexture:
    self.currentShape = self.currentShape.grow(Vec3(x: 0.001'f32, y: 0.0'f32, z: 0.001'f32))
  let t = self.tessellator
  let p = initVec3(pos)
  let sideFace = int8(ord(upper) + 1)
  template sideTexture(face: int8): TextureUVCoordinateSet =
    var uv = if not self.useFixedTexture: self.getTexture(pos, blk, sideFace, int32(lowerData)) else: self.fixedTexture
    if DoorBlock(door).shouldFlipTexture(self.region, pos, face):
      uv = uv.getFlippedHorizontal()
    uv
  if not occluder.occludes(0):
    let light = if self.currentShape.min.y <= 0.0'f32: self.getLightColor(BlockPos(x: pos.x, y: pos.y -% 1, z: pos.z)) else: center
    self.lightTex1(light)
    t.color(Color.SHADE_DOWN)
    self.renderFaceDown(blk, p, self.getTexture(pos, blk, 1, data))
    result = true
  if not occluder.occludes(1):
    let light = if not (1.0'f32 > self.currentShape.max.y): self.getLightColor(BlockPos(x: pos.x, y: pos.y +% 1, z: pos.z)) else: center
    self.lightTex1(light)
    t.color(Color.SHADE_UP)
    self.renderFaceUp(blk, p, self.getTexture(pos, blk, 1, data))
    result = true
  if not occluder.occludes(2):
    let light = if self.currentShape.min.z <= 0.0'f32: self.getLightColor(BlockPos(x: pos.x, y: pos.y, z: pos.z -% 1)) else: center
    self.lightTex1(light)
    t.color(Color.SHADE_NORTH_SOUTH)
    let uv = sideTexture(2)
    self.renderNorth(blk, p, uv)
    result = true
  if not occluder.occludes(3):
    let light = if not (1.0'f32 > self.currentShape.max.z): self.getLightColor(BlockPos(x: pos.x, y: pos.y, z: pos.z +% 1)) else: center
    self.lightTex1(light)
    t.color(Color.SHADE_NORTH_SOUTH)
    let uv = sideTexture(3)
    self.renderSouth(blk, p, uv)
    result = true
  if not occluder.occludes(4):
    let light = if self.currentShape.min.x <= 0.0'f32: self.getLightColor(BlockPos(x: pos.x -% 1, y: pos.y, z: pos.z)) else: center
    self.lightTex1(light)
    t.color(Color.SHADE_WEST_EAST)
    let uv = sideTexture(4)
    self.renderWest(blk, p, uv)
    result = true
  if not occluder.occludes(5):
    let light = if not (1.0'f32 > self.currentShape.max.x): self.getLightColor(BlockPos(x: pos.x +% 1, y: pos.y, z: pos.z)) else: center
    self.lightTex1(light)
    t.color(Color.SHADE_WEST_EAST)
    let uv = sideTexture(5)
    self.renderEast(blk, p, uv)
    result = true
  self.resetFlip()

proc tessellateRailInWorld(self: BlockTessellator, blk: BaseRailBlock, pos: BlockPos, data: int32): bool {.impl: "blocktessellator_tessellateRailInWorld".} =
  let p = initVec3(pos)
  var uv = BlockGraphics.mBlocks[blk.blockId.value].getTexture(pos, cast[int8](uint8(blk.getVariant(data) and 0xff)), 0)
  if self.useFixedTexture:
    uv = self.fixedTexture
  var data = data
  if blk.isUsesDataBit():
    data = int32(stateValue(Block.mBlocks[blk.blockId.value].getBlockState(BlockStateBlockStates(0x20)), uint32(data and 0xff)))
  self.lightTex1(self.getLightColor(pos))
  let t = self.tessellator
  t.color(Color.SHADE_UP)
  let x1 = p.x + 1.0'f32
  let z1 = 1.0'f32 + p.z
  var ya = 0.0625'f32 + p.y
  var yb = ya
  var v1, v2, v3, v4: tuple[x, z: float32]
  var slopes = true
  if cast[uint32](data - 1) < 3 or data == 7:
    v1 = (x1, z1)
    v2 = (p.x, z1)
    v3 = (p.x, p.z)
    v4 = (x1, p.z)
  elif data == 8:
    v1 = (p.x, z1)
    v2 = (p.x, p.z)
    v3 = (x1, p.z)
    v4 = (x1, z1)
    slopes = false
  elif data == 9:
    v1 = (p.x, p.z)
    v2 = (x1, p.z)
    v3 = (x1, z1)
    v4 = (p.x, z1)
  else:
    v1 = (x1, p.z)
    v2 = (x1, z1)
    v3 = (p.x, z1)
    v4 = (p.x, p.z)
  if slopes:
    case data
    of 2, 4: yb = p.y + 1.0625'f32
    of 3, 5: ya = p.y + 1.0625'f32
    else: discard
  t.vertexUV(v1.x, yb, v1.z, uv.u1, uv.v0)
  t.vertexUV(v2.x, ya, v2.z, uv.u1, uv.v1)
  t.vertexUV(v3.x, ya, v3.z, uv.u0, uv.v1)
  t.vertexUV(v4.x, yb, v4.z, uv.u0, uv.v0)
  t.vertexUV(v4.x, yb, v4.z, uv.u0, uv.v0)
  t.vertexUV(v3.x, ya, v3.z, uv.u0, uv.v1)
  t.vertexUV(v2.x, ya, v2.z, uv.u1, uv.v1)
  t.vertexUV(v1.x, yb, v1.z, uv.u1, uv.v0)
  true

proc tessellateStairsInWorld(self: BlockTessellator, blk: StairBlock, pos: BlockPos, data: int32): bool {.impl: "blocktessellator_tessellateStairsInWorld".} =
  blk.setBaseShape(self.region, pos, self.currentShape, true)
  discard self.tessellateBlockInWorld(blk, pos, data)
  let hasStep = blk.setStepShape(self.region, pos, self.currentShape, true)
  discard self.tessellateBlockInWorld(blk, pos, data)
  if hasStep:
    if blk.setInnerPieceShape(self.region, pos, self.currentShape, true):
      discard self.tessellateBlockInWorld(blk, pos, data)
  true

proc tessellateFenceInWorld(self: BlockTessellator, blk: FenceBlock, pos: BlockPos, data: int32): bool {.impl: "blocktessellator_tessellateFenceInWorld".} =
  self.currentShape.set(0.375'f32, 0.0'f32, 0.375'f32, 0.625'f32, 0.9999'f32, 0.625'f32)
  discard self.tessellateBlockInWorld(blk, pos, data)
  let west = blk.connectsTo(self.region, pos, BlockPos(x: pos.x -% 1, y: pos.y, z: pos.z))
  let east = blk.connectsTo(self.region, pos, BlockPos(x: pos.x +% 1, y: pos.y, z: pos.z))
  let north = blk.connectsTo(self.region, pos, BlockPos(x: pos.x, y: pos.y, z: pos.z -% 1))
  let south = blk.connectsTo(self.region, pos, BlockPos(x: pos.x, y: pos.y, z: pos.z +% 1))
  let x0 = if west: 0.0'f32 else: 0.4375'f32
  let x1 = if east: 1.0'f32 else: 0.5625'f32
  let z0 = if north: 0.0'f32 else: 0.4375'f32
  let z1 = if south: 1.0'f32 else: 0.5625'f32
  let alongZ = north or south
  let uv = BlockGraphics.mBlocks[blk.blockId.value].getTexture(pos, 3, data)
  let alongX = west or east or not alongZ
  let p = initVec3(pos)
  for y in [(0.75'f32, 0.9375'f32), (0.375'f32, 0.5625'f32)]:
    if alongX:
      self.currentShape.set(x0, y[0], 0.4375'f32, x1, y[1], 0.5625'f32)
      self.renderFaceUp(blk, p, uv)
      self.renderFaceDown(blk, p, uv)
      self.unk2f = true
      self.renderNorth(blk, p, uv)
      self.unk2f = false
      self.renderSouth(blk, p, uv)
    if alongZ:
      self.currentShape.set(0.4375'f32, y[0], z0, 0.5625'f32, y[1], z1)
      self.renderFaceUp(blk, p, uv)
      self.renderFaceDown(blk, p, uv)
      self.unk2f = true
      self.renderEast(blk, p, uv)
      self.unk2f = false
      self.renderWest(blk, p, uv)
  true

proc tessellateFenceGateInWorld(self: BlockTessellator, blk: FenceGateBlock, pos: BlockPos, data: uint8): bool {.impl: "blocktessellator_tessellateFenceGateInWorld".} =
  let gate = Block.mFenceGateOak
  let open = gate.getBlockState(BlockStateBlockStates(0x1a)).getBool(data)
  let dir = stateValue(gate.getBlockState(BlockStateBlockStates(0xc)), uint32(data))
  let inWall = gate.getBlockState(BlockStateBlockStates(0x14)).getBool(data)
  let offset = Vec3(x: 0.0'f32, y: (if inWall: -0.1875'f32 else: 0.0'f32), z: 0.0'f32)
  self.tessellator.addOffset(offset)
  let alongZ = (dir or 2) == 3
  template box(x0, y0, z0, x1, y1, z1: float32) =
    self.currentShape.set(x0, y0, z0, x1, y1, z1)
    discard self.tessellateBlockInWorld(blk, pos, int32(data))
  if alongZ:
    box(0.4375'f32, 0.3125'f32, 0.0'f32, 0.5625'f32, 0.9999'f32, 0.125'f32)
    box(0.4375'f32, 0.3125'f32, 0.875'f32, 0.5625'f32, 0.9999'f32, 1.0'f32)
  else:
    box(0.0'f32, 0.3125'f32, 0.4375'f32, 0.125'f32, 0.9999'f32, 0.5625'f32)
    box(0.875'f32, 0.3125'f32, 0.4375'f32, 1.0'f32, 0.9999'f32, 0.5625'f32)
  if not open:
    if alongZ:
      box(0.4375'f32, 0.375'f32, 0.375'f32, 0.5625'f32, 0.9375'f32, 0.5'f32)
      box(0.4375'f32, 0.375'f32, 0.5'f32, 0.5625'f32, 0.9375'f32, 0.625'f32)
      box(0.4375'f32, 0.375'f32, 0.625'f32, 0.5625'f32, 0.5625'f32, 0.875'f32)
      box(0.4375'f32, 0.75'f32, 0.625'f32, 0.5625'f32, 0.9375'f32, 0.875'f32)
      box(0.4375'f32, 0.375'f32, 0.125'f32, 0.5625'f32, 0.5625'f32, 0.375'f32)
      box(0.4375'f32, 0.75'f32, 0.125'f32, 0.5625'f32, 0.9375'f32, 0.375'f32)
    else:
      box(0.375'f32, 0.375'f32, 0.4375'f32, 0.5'f32, 0.9375'f32, 0.5625'f32)
      box(0.5'f32, 0.375'f32, 0.4375'f32, 0.625'f32, 0.9375'f32, 0.5625'f32)
      box(0.625'f32, 0.375'f32, 0.4375'f32, 0.875'f32, 0.5625'f32, 0.5625'f32)
      box(0.625'f32, 0.75'f32, 0.4375'f32, 0.875'f32, 0.9375'f32, 0.5625'f32)
      box(0.125'f32, 0.375'f32, 0.4375'f32, 0.375'f32, 0.5625'f32, 0.5625'f32)
      box(0.125'f32, 0.75'f32, 0.4375'f32, 0.375'f32, 0.9375'f32, 0.5625'f32)
  else:
    case dir
    of 0:
      box(0.0'f32, 0.375'f32, 0.8125'f32, 0.125'f32, 0.9375'f32, 0.9375'f32)
      box(0.875'f32, 0.375'f32, 0.8125'f32, 1.0'f32, 0.9375'f32, 0.9375'f32)
      box(0.0'f32, 0.375'f32, 0.5625'f32, 0.125'f32, 0.5625'f32, 0.8125'f32)
      box(0.875'f32, 0.375'f32, 0.5625'f32, 1.0'f32, 0.5625'f32, 0.8125'f32)
      box(0.0'f32, 0.75'f32, 0.5625'f32, 0.125'f32, 0.9375'f32, 0.8125'f32)
      box(0.875'f32, 0.75'f32, 0.5625'f32, 1.0'f32, 0.9375'f32, 0.8125'f32)
    of 1:
      box(0.0625'f32, 0.375'f32, 0.0'f32, 0.1875'f32, 0.9375'f32, 0.125'f32)
      box(0.0625'f32, 0.375'f32, 0.875'f32, 0.1875'f32, 0.9375'f32, 1.0'f32)
      box(0.1875'f32, 0.375'f32, 0.0'f32, 0.4375'f32, 0.5625'f32, 0.125'f32)
      box(0.1875'f32, 0.375'f32, 0.875'f32, 0.4375'f32, 0.5625'f32, 1.0'f32)
      box(0.1875'f32, 0.75'f32, 0.0'f32, 0.4375'f32, 0.9375'f32, 0.125'f32)
      box(0.1875'f32, 0.75'f32, 0.875'f32, 0.4375'f32, 0.9375'f32, 1.0'f32)
    of 2:
      box(0.0'f32, 0.375'f32, 0.0625'f32, 0.125'f32, 0.9375'f32, 0.1875'f32)
      box(0.875'f32, 0.375'f32, 0.0625'f32, 1.0'f32, 0.9375'f32, 0.1875'f32)
      box(0.0'f32, 0.375'f32, 0.1875'f32, 0.125'f32, 0.5625'f32, 0.4375'f32)
      box(0.875'f32, 0.375'f32, 0.1875'f32, 1.0'f32, 0.5625'f32, 0.4375'f32)
      box(0.0'f32, 0.75'f32, 0.1875'f32, 0.125'f32, 0.9375'f32, 0.4375'f32)
      box(0.875'f32, 0.75'f32, 0.1875'f32, 1.0'f32, 0.9375'f32, 0.4375'f32)
    of 3:
      box(0.8125'f32, 0.375'f32, 0.0'f32, 0.9375'f32, 0.9375'f32, 0.125'f32)
      box(0.8125'f32, 0.375'f32, 0.875'f32, 0.9375'f32, 0.9375'f32, 1.0'f32)
      box(0.5625'f32, 0.375'f32, 0.0'f32, 0.8125'f32, 0.5625'f32, 0.125'f32)
      box(0.5625'f32, 0.375'f32, 0.875'f32, 0.8125'f32, 0.5625'f32, 1.0'f32)
      box(0.5625'f32, 0.75'f32, 0.0'f32, 0.8125'f32, 0.9375'f32, 0.125'f32)
      box(0.5625'f32, 0.75'f32, 0.875'f32, 0.8125'f32, 0.9375'f32, 1.0'f32)
    else: discard
  self.tessellator.addOffset(Vec3(x: -offset.x, y: -offset.y, z: -offset.z))
  true

proc tessellateWallInWorld(self: BlockTessellator, blk: WallBlock, pos: BlockPos, data: int32): bool {.impl: "blocktessellator_tessellateWallInWorld".} =
  let wallWidth = WallBlock.WALL_WIDTH
  let wallHeight = WallBlock.WALL_HEIGHT
  let postWidth = WallBlock.POST_WIDTH
  let postHeight = WallBlock.POST_HEIGHT
  let west = blk.connectsTo(self.region, pos, BlockPos(x: pos.x -% 1, y: pos.y, z: pos.z))
  let east = blk.connectsTo(self.region, pos, BlockPos(x: pos.x +% 1, y: pos.y, z: pos.z))
  let north = blk.connectsTo(self.region, pos, BlockPos(x: pos.x, y: pos.y, z: pos.z -% 1))
  let south = blk.connectsTo(self.region, pos, BlockPos(x: pos.x, y: pos.y, z: pos.z +% 1))
  let straightZ = north and south and not (west or east)
  let aboveEmpty = self.region.isEmptyBlock(BlockPos(x: pos.x, y: pos.y +% 1, z: pos.z))
  var x0, z0, x1, y1, z1: float32
  if ((not (north or south) and west and east) or straightZ) and aboveEmpty:
    z0 = 0.5'f32 - wallWidth
    if not straightZ:
      y1 = wallHeight
      z1 = wallWidth + 0.5'f32
      x1 = 1.0'f32
      x0 = 0.0'f32
    else:
      x1 = wallWidth + 0.5'f32
      y1 = wallHeight
      z1 = 1.0'f32
      x0 = z0
      z0 = 0.0'f32
  else:
    discard initBlockOccluder(self.cache, blk, pos, self.currentShape, @[1'i8, 0'i8], self.useForcedData)
    let lo = 0.5'f32 - postWidth
    let hi = postWidth + 0.5'f32
    self.currentShape.set(lo, 0.0'f32, lo, hi, postHeight, hi)
    discard self.tessellateBlockInWorld(blk, pos, data)
    discard initBlockOccluder(self.cache, blk, pos, self.currentShape, @[], self.useForcedData)
    if west:
      self.currentShape.set(0.0'f32, 0.0'f32, 0.5'f32 - wallWidth, lo, wallHeight, wallWidth + 0.5'f32)
      discard self.tessellateBlockInWorld(blk, pos, data)
    if east:
      self.currentShape.set(hi, 0.0'f32, 0.5'f32 - wallWidth, 1.0'f32, wallHeight, wallWidth + 0.5'f32)
      discard self.tessellateBlockInWorld(blk, pos, data)
    if north:
      self.currentShape.set(0.5'f32 - wallWidth, 0.0'f32, 0.0'f32, wallWidth + 0.5'f32, wallHeight, lo)
      discard self.tessellateBlockInWorld(blk, pos, data)
    if not south:
      return true
    x0 = 0.5'f32 - wallWidth
    x1 = wallWidth + 0.5'f32
    y1 = wallHeight
    z1 = 1.0'f32
    z0 = hi
  self.currentShape.set(x0, 0.0'f32, z0, x1, y1, z1)
  discard self.tessellateBlockInWorld(blk, pos, data)
  true

proc tessellateThinFenceInWorld(self: BlockTessellator, blk: ThinFenceBlock, pos: BlockPos, data: uint8): bool {.impl: "blocktessellator_tessellateThinFenceInWorld".} =
  self.lightTex1(self.getLightColor(pos))
  let t = self.tessellator
  t.color(colorOf(blk.getColor(self.region, pos)))
  var main, edge: TextureUVCoordinateSet
  if not self.useFixedTexture:
    let graphics = BlockGraphics.mBlocks[blk.blockId.value]
    main = graphics.getTexture(pos, 0, blk.getVariant(int32(data)))
    edge = graphics.getTexture(pos, 5, 0)
  else:
    main = self.fixedTexture
    edge = self.fixedTexture
  let u0 = main.u0
  let um = main.offsetWidth(0.49'f32, 0.0'f32)
  let v0 = main.v0
  let u1 = main.u1
  let v1 = main.v1
  let eu0 = edge.offsetWidth(0.4375'f32, 0.0'f32)
  let eu1 = edge.offsetWidth(0.561875'f32, 0.0'f32)
  let ev0 = edge.v0
  let evm = edge.offsetHeight(0.5'f32, 0.0'f32)
  let ev1 = edge.v1
  let region = self.region
  let north = blk.attachsTo(int32(region.getBlockID(BlockPos(x: pos.x, y: pos.y, z: pos.z -% 1)).value))
  let south = blk.attachsTo(int32(region.getBlockID(BlockPos(x: pos.x, y: pos.y, z: pos.z +% 1)).value))
  let west = blk.attachsTo(int32(region.getBlockID(BlockPos(x: pos.x -% 1, y: pos.y, z: pos.z)).value))
  let east = blk.attachsTo(int32(region.getBlockID(BlockPos(x: pos.x +% 1, y: pos.y, z: pos.z)).value))
  let occluder = initBlockOccluder(self.cache, blk, pos, self.currentShape, @[1'i8, 0'i8], self.useForcedData)
  let x0 = float32(pos.x)
  let xm = x0 + 0.5'f32
  let x1 = x0 + 1.0'f32
  let y = float32(pos.y)
  let yb = 0.001'f32 + y
  let yt = 0.99900007'f32 + y
  let z0 = float32(pos.z)
  let zm = 0.5'f32 + z0
  let za = z0 + 0.4375'f32
  let zb = z0 + 0.5625'f32
  let maxH = int32(region.maxHeight)
  template quad(ax, ay, az, au, av, bx, by, bz, bu, bv, cx, cy, cz, cu, cv, dx, dy, dz, du, dv: float32) =
    t.vertexUV(ax, ay, az, au, av)
    t.vertexUV(bx, by, bz, bu, bv)
    t.vertexUV(cx, cy, cz, cu, cv)
    t.vertexUV(dx, dy, dz, du, dv)
  if (west and east) or (not west and not east and not north and not south):
    quad(x0, yt, zm, u0, v0, x0, yb, zm, u0, v1, x1, yb, zm, u1, v1, x1, yt, zm, u1, v0)
    if not occluder.occludes(1):
      let yy = 1.00900006'f32 + y
      quad(x0, yy, zb, eu1, ev1, x1, yy, zb, eu1, ev0, x1, yy, za, eu0, ev0, x0, yy, za, eu0, ev1)
    else:
      if pos.y < maxH -% 1 and region.isEmptyBlock(pos.x -% 1, pos.y +% 1, pos.z):
        let yy = 1.00900006'f32 + y
        quad(x0, yy, zb, eu1, evm, xm, yy, zb, eu1, ev1, xm, yy, za, eu0, ev1, x0, yy, za, eu0, evm)
      if pos.y < maxH -% 1 and region.isEmptyBlock(pos.x +% 1, pos.y +% 1, pos.z):
        let yy = 1.00900006'f32 + y
        quad(xm, yy, zb, eu1, ev0, x1, yy, zb, eu1, evm, x1, yy, za, eu0, evm, xm, yy, za, eu0, ev0)
    if not occluder.occludes(0):
      let yy = y + -0.009'f32
      quad(x0, yy, zb, eu1, ev1, x1, yy, zb, eu1, ev0, x1, yy, za, eu0, ev0, x0, yy, za, eu0, ev1)
    elif 1 < pos.y:
      if region.isEmptyBlock(pos.x -% 1, pos.y -% 1, pos.z):
        let yy = -0.009'f32 + y
        quad(x0, yy, zb, eu1, evm, xm, yy, zb, eu1, ev1, xm, yy, za, eu0, ev1, x0, yy, za, eu0, evm)
      if 1 < pos.y and region.isEmptyBlock(pos.x +% 1, pos.y -% 1, pos.z):
        let yy = y + -0.009'f32
        quad(xm, yy, zb, eu1, ev0, x1, yy, zb, eu1, evm, x1, yy, za, eu0, evm, xm, yy, za, eu0, ev0)
  elif west and not east:
    quad(x0, yt, zm, u0, v0, x0, yb, zm, u0, v1, xm, yb, zm, um, v1, xm, yt, zm, um, v0)
    if not north and not south:
      quad(xm, yt, zb, eu0, ev0, xm, yb, zb, eu0, ev1, xm, yb, za, eu1, ev1, xm, yt, za, eu1, ev0)
    if not occluder.occludes(1) or (pos.y < maxH -% 1 and region.isEmptyBlock(pos.x -% 1, pos.y +% 1, pos.z)):
      let yy = 1.00900006'f32 + y
      quad(x0, yy, zb, eu1, evm, xm, yy, zb, eu1, ev1, xm, yy, za, eu0, ev1, x0, yy, za, eu0, evm)
    if not occluder.occludes(0) or (1 < pos.y and region.isEmptyBlock(pos.x -% 1, pos.y -% 1, pos.z)):
      let yy = y + -0.009'f32
      quad(x0, yy, zb, eu1, evm, xm, yy, zb, eu1, ev1, xm, yy, za, eu0, ev1, x0, yy, za, eu0, evm)
  elif east and not west:
    quad(xm, yt, zm, um, v0, xm, yb, zm, um, v1, x1, yb, zm, u1, v1, x1, yt, zm, u1, v0)
    if not north and not south:
      quad(xm, yt, za, eu0, ev0, xm, yb, za, eu0, ev1, xm, yb, zb, eu1, ev1, xm, yt, zb, eu1, ev0)
    if not occluder.occludes(1) or (pos.y < maxH -% 1 and region.isEmptyBlock(pos.x +% 1, pos.y +% 1, pos.z)):
      let yy = 1.00900006'f32 + y
      quad(xm, yy, zb, eu1, ev0, x1, yy, zb, eu1, evm, x1, yy, za, eu0, evm, xm, yy, za, eu0, ev0)
    if not occluder.occludes(0) or (1 < pos.y and region.isEmptyBlock(pos.x +% 1, pos.y -% 1, pos.z)):
      let yy = y + -0.009'f32
      quad(xm, yy, zb, eu1, ev0, x1, yy, zb, eu1, evm, x1, yy, za, eu0, evm, xm, yy, za, eu0, ev0)
  let z1 = 1.0'f32 + z0
  let xa = 0.4375'f32 + x0
  let xb = 0.5625'f32 + x0
  if (not north or not south) and (north or west or east or south):
    if south or not north:
      if north or not south:
        return true
      quad(xm, yt, zm, um, v0, xm, yb, zm, um, v1, xm, yb, z1, u1, v1, xm, yt, z1, u1, v0)
      if not west and not east:
        quad(xb, yt, zm, eu0, ev0, xb, yb, zm, eu0, ev1, xa, yb, zm, eu1, ev1, xa, yt, zm, eu1, ev0)
      if not occluder.occludes(1) or (pos.y < maxH -% 1 and region.isEmptyBlock(pos.x, pos.y +% 1, pos.z +% 1)):
        quad(xa, yt, zm, eu0, evm, xa, yt, z1, eu0, ev1, xb, yt, z1, eu1, ev1, xb, yt, zm, eu1, evm)
      if occluder.occludes(0):
        if pos.y < 2:
          return true
        if not region.isEmptyBlock(pos.x, pos.y -% 1, pos.z +% 1):
          return true
      quad(xa, yb, zm, eu0, evm, xa, yb, z1, eu0, ev1, xb, yb, z1, eu1, ev1, xb, yb, zm, eu1, evm)
      return true
    quad(xm, yt, z0, u0, v0, xm, yb, z0, u0, v1, xm, yb, zm, um, v1, xm, yt, zm, um, v0)
    if not west and not east:
      quad(xa, yt, zm, eu0, ev0, xa, yb, zm, eu0, ev1, xb, yb, zm, eu1, ev1, xb, yt, zm, eu1, ev0)
    if not occluder.occludes(1) or (pos.y < maxH -% 1 and region.isEmptyBlock(pos.x, pos.y +% 1, pos.z -% 1)):
      quad(xa, yt, z0, eu1, ev0, xa, yt, zm, eu1, evm, xb, yt, zm, eu0, evm, xb, yt, z0, eu0, ev0)
    if occluder.occludes(0):
      if pos.y < 2:
        return true
      if not region.isEmptyBlock(pos.x, pos.y -% 1, pos.z -% 1):
        return true
    quad(xa, yb, z0, eu1, ev0, xa, yb, zm, eu1, evm, xb, yb, zm, eu0, evm, xb, yb, z0, eu0, ev0)
    return true
  quad(xm, yt, z1, u0, v0, xm, yb, z1, u0, v1, xm, yb, z0, u1, v1, xm, yt, z0, u1, v0)
  if not occluder.occludes(1):
    quad(xb, yt, z1, eu1, ev1, xb, yt, z0, eu1, ev0, xa, yt, z0, eu0, ev0, xa, yt, z1, eu0, ev1)
  else:
    if pos.y < maxH -% 1 and region.isEmptyBlock(pos.x, pos.y +% 1, pos.z -% 1):
      quad(xa, yt, z0, eu1, ev0, xa, yt, zm, eu1, evm, xb, yt, zm, eu0, evm, xb, yt, z0, eu0, ev0)
    if pos.y < maxH -% 1 and region.isEmptyBlock(pos.x, pos.y +% 1, pos.z +% 1):
      quad(xa, yt, zm, eu0, evm, xa, yt, z1, eu0, ev1, xb, yt, z1, eu1, ev1, xb, yt, zm, eu1, evm)
  if not occluder.occludes(0):
    quad(xb, yb, z1, eu1, ev1, xb, yb, z0, eu1, ev0, xa, yb, z0, eu0, ev0, xa, yb, z1, eu0, ev1)
  elif 1 < pos.y:
    if region.isEmptyBlock(pos.x, pos.y -% 1, pos.z -% 1):
      quad(xa, yb, z0, eu1, ev0, xa, yb, zm, eu1, evm, xb, yb, zm, eu0, evm, xb, yb, z0, eu0, ev0)
    if 1 < pos.y and region.isEmptyBlock(pos.x, pos.y -% 1, pos.z +% 1):
      quad(xa, yb, zm, eu0, evm, xa, yb, z1, eu0, ev1, xb, yb, z1, eu1, ev1, xb, yb, zm, eu1, evm)
  true

proc tessellateTreeInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: uint8): bool {.impl: "blocktessellator_tessellateTreeInWorld".} =
  let v = stateValue(Block.mQuartzBlock.getBlockState(BlockStateBlockStates(0xc)), uint32(data))
  if v == 2:
    self.flipFace[5] = 1
    self.flipFace[4] = 1
  elif v == 1:
    self.flipFace[0] = 1
    self.flipFace[1] = 1
    self.flipFace[2] = 1
    self.flipFace[3] = 1
  self.tessellateBlockInWorld(blk, pos, int32(data))

proc pixelWidth(tex: TextureUVCoordinateSet): int32 =
  let w = float32(tex.texWidth)
  var hi, lo: float32
  if not (tex.u1 > tex.u0):
    hi = round(tex.u0 * w)
    lo = round(tex.u1 * w)
  else:
    hi = round(tex.u1 * w)
    lo = round(tex.u0 * w)
  (ftoi(hi) -% ftoi(lo)) and 0xffff

proc tessellateBedInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: uint8): bool {.impl: "blocktessellator_tessellateBedInWorld".} =
  if not self.useFixedTexture:
    return false
  let state = Block.mBed.getBlockState(BlockStateBlockStates(0xc))
  let aux = int32(data)
  let head = BedBlock.isHeadPiece(aux)
  let center = self.getLightColor(pos)
  self.lightTex1(center)
  let t = self.tessellator
  t.color(Color.SHADE_DOWN)
  let px = float32(pos.x)
  let py = float32(pos.y)
  let pz = float32(pos.z)
  var tex = if not self.useFixedTexture: self.getTexture(pos, blk, 0, aux) else: self.fixedTexture
  let dir = stateValue(state, uint32(data))
  block:
    let x0 = self.currentShape.min.x + px
    let x1 = px + self.currentShape.max.x
    let y = self.currentShape.min.y + 0.1875'f32 + py
    let z0 = self.currentShape.min.z + pz
    let z1 = pz + self.currentShape.max.z
    t.vertexUV(x0, y, z1, tex.u0, tex.v1)
    t.vertexUV(x0, y, z0, tex.u0, tex.v0)
    t.vertexUV(x1, y, z0, tex.u1, tex.v0)
    t.vertexUV(x1, y, z1, tex.u1, tex.v1)
  t.color(Color.SHADE_UP)
  tex = if not self.useFixedTexture: self.getTexture(pos, blk, 1, aux) else: self.fixedTexture
  block:
    let u0 = tex.u0
    let v0 = tex.v0
    let u1 = tex.u1
    let v1 = tex.v1
    var q: array[4, tuple[u, v: float32]]
    case dir
    of 0: q = [(u1, v1), (u0, v1), (u0, v0), (u1, v0)]
    of 2: q = [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]
    of 3: q = [(u1, v0), (u1, v1), (u0, v1), (u0, v0)]
    else: q = [(u0, v1), (u0, v0), (u1, v0), (u1, v1)]
    let x0 = self.currentShape.min.x + px
    let x1 = px + self.currentShape.max.x
    let y = py + self.currentShape.max.y
    let z0 = self.currentShape.min.z + pz
    let z1 = pz + self.currentShape.max.z
    t.vertexUV(x1, y, z1, q[0].u, q[0].v)
    t.vertexUV(x1, y, z0, q[1].u, q[1].v)
    t.vertexUV(x0, y, z0, q[2].u, q[2].v)
    t.vertexUV(x0, y, z1, q[3].u, q[3].v)
  var occlusionDir = dir
  if head:
    occlusionDir = uint32(cast[uint8](Direction.DIRECTION_OPPOSITE[dir]))
  var footFace = 4'i32
  if dir < 4:
    footFace = [5'i32, 3, 4, 2][dir]
  if not self.useFixedTexture:
    var occluder = initBlockOccluder(self.cache, blk, pos, self.currentShape,
      Facing.ALL_EXCEPT_AXIS_Y[Direction.DIRECTION_FACING[occlusionDir]], self.useForcedData)
    let width = pixelWidth(tex)
    if not occluder.occludes(2):
      let light = if self.currentShape.min.z <= 0.0'f32: self.getLightColor(BlockPos(x: pos.x, y: pos.y, z: pos.z -% 1)) else: center
      self.lightTex1(light)
      t.color(Color.SHADE_NORTH_SOUTH)
      BlockTextureTessellator.render(t, Vec3(x: px, y: py, z: pz + -0.5'f32), self.getTexture(pos, blk, 2, aux), true, width,
        (if footFace == 2: 180.0'f32 else: 0.0'f32), Vec3.ZERO, false, false, 0.0'f32, false)
    if not occluder.occludes(3):
      let light = if not (1.0'f32 > self.currentShape.max.z): self.getLightColor(BlockPos(x: pos.x, y: pos.y, z: pos.z +% 1)) else: center
      self.lightTex1(light)
      t.color(Color.SHADE_NORTH_SOUTH)
      BlockTextureTessellator.render(t, Vec3(x: px, y: py, z: pz + 0.5'f32), self.getTexture(pos, blk, 3, aux), true, width,
        (if footFace != 3: 180.0'f32 else: 0.0'f32), Vec3.ZERO, false, false, 0.0'f32, false)
    if not occluder.occludes(4):
      let light = if self.currentShape.min.x <= 0.0'f32: self.getLightColor(BlockPos(x: pos.x -% 1, y: pos.y, z: pos.z)) else: center
      self.lightTex1(light)
      t.color(Color.SHADE_WEST_EAST)
      BlockTextureTessellator.render(t, Vec3(x: px + -0.5'f32, y: py, z: pz), self.getTexture(pos, blk, 4, aux), true, width,
        (if footFace == 4: 270.0'f32 else: 90.0'f32), Vec3.ZERO, false, false, 0.0'f32, false)
    if not occluder.occludes(5):
      let light = if not (1.0'f32 > self.currentShape.max.x): self.getLightColor(BlockPos(x: pos.x +% 1, y: pos.y, z: pos.z)) else: center
      self.lightTex1(light)
      t.color(Color.SHADE_WEST_EAST)
      BlockTextureTessellator.render(t, Vec3(x: px + 0.5'f32, y: py, z: pz), self.getTexture(pos, blk, 5, aux), true, width,
        (if footFace == 5: 90.0'f32 else: 270.0'f32), Vec3.ZERO, false, false, 0.0'f32, false)
  self.unk2f = false
  true

proc tessellateDiodeInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: int32): bool {.impl: "blocktessellator_tessellateDiodeInWorld".} =
  if data == 1:
    self.flipFace[1] = 1
  elif data == 3:
    self.flipFace[1] = 2
  elif data == 2:
    self.flipFace[1] = 3
  discard self.tessellateBlockInWorld(blk, pos, data)
  true

proc tessellateVineInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: uint8): bool {.impl: "blocktessellator_tessellateVineInWorld".} =
  var tex = BlockGraphics.mBlocks[blk.blockId.value].getTexture(pos, 0, 0)
  if self.useFixedTexture:
    tex = self.fixedTexture
  let bits = uint32(data)
  let t = self.tessellator
  t.color(colorOf(blk.getColor(self.region, pos, data)))
  if not self.useForcedData:
    self.lightTex1(self.cache.getLightColor(pos))
  let u0 = tex.u0
  let v0 = tex.v0
  let u1 = tex.u1
  let v1 = tex.v1
  let x = float32(pos.x)
  let y = float32(pos.y)
  let z = float32(pos.z)
  if (VineBlock.VINE_WEST and bits) != 0:
    let px = x + 0.05'f32
    t.vertexUV(px, y + 1.0'f32, z + 1.0'f32, u0, v0)
    t.vertexUV(px, y, z + 1.0'f32, u0, v1)
    t.vertexUV(px, y, z, u1, v1)
    t.vertexUV(px, y + 1.0'f32, z, u1, v0)
    t.vertexUV(px, y + 1.0'f32, z, u1, v0)
    t.vertexUV(px, y, z, u1, v1)
    t.vertexUV(px, y, z + 1.0'f32, u0, v1)
    t.vertexUV(px, y + 1.0'f32, z + 1.0'f32, u0, v0)
  if (VineBlock.VINE_EAST and bits) != 0:
    let px = x + 0.95'f32
    t.vertexUV(px, y, z + 1.0'f32, u1, v1)
    t.vertexUV(px, y + 1.0'f32, z + 1.0'f32, u1, v0)
    t.vertexUV(px, y + 1.0'f32, z, u0, v0)
    t.vertexUV(px, y, z, u0, v1)
    t.vertexUV(px, y, z, u0, v1)
    t.vertexUV(px, y + 1.0'f32, z, u0, v0)
    t.vertexUV(px, y + 1.0'f32, z + 1.0'f32, u1, v0)
    t.vertexUV(px, y, z + 1.0'f32, u1, v1)
  if (VineBlock.VINE_NORTH and bits) != 0:
    let pz = z + 0.05'f32
    t.vertexUV(x + 1.0'f32, y, pz, u1, v1)
    t.vertexUV(x + 1.0'f32, y + 1.0'f32, pz, u1, v0)
    t.vertexUV(x, y + 1.0'f32, pz, u0, v0)
    t.vertexUV(x, y, pz, u0, v1)
    t.vertexUV(x, y, pz, u0, v1)
    t.vertexUV(x, y + 1.0'f32, pz, u0, v0)
    t.vertexUV(x + 1.0'f32, y + 1.0'f32, pz, u1, v0)
    t.vertexUV(x + 1.0'f32, y, pz, u1, v1)
  if (VineBlock.VINE_SOUTH and bits) != 0:
    let pz = z + 0.95'f32
    t.vertexUV(x + 1.0'f32, y + 1.0'f32, pz, u0, v0)
    t.vertexUV(x + 1.0'f32, y, pz, u0, v1)
    t.vertexUV(x, y, pz, u1, v1)
    t.vertexUV(x, y + 1.0'f32, pz, u1, v0)
    t.vertexUV(x, y + 1.0'f32, pz, u1, v0)
    t.vertexUV(x, y, pz, u1, v1)
    t.vertexUV(x + 1.0'f32, y, pz, u0, v1)
    t.vertexUV(x + 1.0'f32, y + 1.0'f32, pz, u0, v0)
  let above = self.region.getBlockID(BlockPos(x: pos.x, y: pos.y +% 1, z: pos.z))
  if Block.mSolid[above.value]:
    let py = float32(pos.y +% 1) + -0.05'f32
    t.vertexUV(x + 1.0'f32, py, z, u0, v0)
    t.vertexUV(x + 1.0'f32, py, z + 1.0'f32, u0, v1)
    t.vertexUV(x, py, z + 1.0'f32, u1, v1)
    t.vertexUV(x, py, z, u1, v0)
  true

proc tessellateCocoaInWorld(self: BlockTessellator, blk: CocoaBlock, pos: BlockPos, data: uint8): bool {.impl: "blocktessellator_tessellateCocoaInWorld".} =
  let t = self.tessellator
  t.color(Color.WHITE)
  if not self.useForcedData:
    self.lightTex1(self.cache.getLightColor(pos))
  let state = Block.mCocoa.getBlockState(BlockStateBlockStates(0xc))
  let age = int32(CocoaBlock.getAge(int32(data)))
  let base = BlockGraphics.mBlocks[blk.blockId.value].getTexture(pos, 0, age)
  let tex = if not self.useFixedTexture: base else: self.fixedTexture
  let dir = stateValue(state, uint32(data))
  template pixelWidth(): float32 =
    block:
      let width = float32(tex.texWidth)
      var hi, lo: float32
      if not (tex.u1 > tex.u0):
        hi = round(tex.u0 * width)
        lo = round(tex.u1 * width)
      else:
        hi = round(tex.u1 * width)
        lo = round(tex.u0 * width)
      float32((ftoi(hi) -% ftoi(lo)) and 0xffff)
  let size = pixelWidth()
  let unit = 0.0625'f32 * size
  var pod = age *% 2 +% 4
  let across = 0.9375'f32 * size
  let podF = float32(pod)
  let quarter = 0.25'f32 * size
  let tall = float32(age *% 2 +% 5)
  let uL = tex.offsetWidthPixel(across - podF, 0.0'f32) + 0.0002'f32
  let uR = tex.offsetWidthPixel(across, 0.0'f32) + -0.0002'f32
  let vT = 0.0002'f32 + tex.offsetHeightPixel(quarter, 0.0'f32)
  let vBottom = -0.0002'f32 + tex.offsetHeightPixel(quarter + tall, 0.0'f32)
  var ox = 0.0'f32
  var oz = 0.0'f32
  case dir
  of 0:
    ox = 8.0'f32 - float32(pod div 2)
    oz = 15.0'f32 - podF
  of 1:
    oz = 8.0'f32 - float32(pod div 2)
    ox = 1.0'f32
  of 2:
    oz = 1.0'f32
    ox = 8.0'f32 - float32(pod div 2)
  of 3:
    oz = 8.0'f32 - float32(pod div 2)
    ox = 15.0'f32 - podF
  else:
    discard
  let x0 = ox * 0.0625'f32 + float32(pos.x)
  let x1 = (ox + podF) * 0.0625'f32 + float32(pos.x)
  let y0 = (12.0'f32 - tall) * 0.0625'f32 + float32(pos.y)
  let z0 = oz * 0.0625'f32 + float32(pos.z)
  let z1 = (oz + podF) * 0.0625'f32 + float32(pos.z)
  let y1 = float32(pos.y) + 0.75'f32
  t.vertexUV(x0, y0, z0, uL, vBottom)
  t.vertexUV(x0, y0, z1, uR, vBottom)
  t.vertexUV(x0, y1, z1, uR, vT)
  t.vertexUV(x0, y1, z0, uL, vT)
  t.vertexUV(x1, y0, z1, uL, vBottom)
  t.vertexUV(x1, y0, z0, uR, vBottom)
  t.vertexUV(x1, y1, z0, uR, vT)
  t.vertexUV(x1, y1, z1, uL, vT)
  t.vertexUV(x1, y0, z0, uL, vBottom)
  t.vertexUV(x0, y0, z0, uR, vBottom)
  t.vertexUV(x0, y1, z0, uR, vT)
  t.vertexUV(x1, y1, z0, uL, vT)
  t.vertexUV(x0, y0, z1, uL, vBottom)
  t.vertexUV(x1, y0, z1, uR, vBottom)
  t.vertexUV(x1, y1, z1, uR, vT)
  t.vertexUV(x0, y1, z1, uL, vT)
  if 1 < age:
    pod = age *% 2 +% 3
  let u0 = tex.u0
  let uCap = tex.offsetWidthPixel(float32(pod), 0.0'f32)
  let v0 = tex.v0
  let vCap = tex.offsetHeightPixel(float32(pod), 0.0'f32)
  t.vertexUV(x0, y1, z1, u0, vCap)
  t.vertexUV(x1, y1, z1, uCap, vCap)
  t.vertexUV(x1, y1, z0, uCap, v0)
  t.vertexUV(x0, y1, z0, u0, v0)
  t.vertexUV(x0, y0, z0, u0, v0)
  t.vertexUV(x1, y0, z0, uCap, v0)
  t.vertexUV(x1, y0, z1, uCap, vCap)
  t.vertexUV(x0, y0, z1, u0, vCap)
  let side = ftoi(unit) shl 2
  let stem = base.subTexture(size * 0.75'f32, 0.0'f32, side, side)
  case dir
  of 0:
    BlockTextureTessellator.render(t, Vec3(x: float32(pos.x), y: float32(pos.y), z: float32(pos.z) + 0.25'f32), stem, true, 0,
      90.0'f32, Vec3.ZERO, false, false, pixelWidth(), false)
  of 1:
    BlockTextureTessellator.render(t, Vec3(x: float32(pos.x) + -0.25'f32, y: float32(pos.y), z: float32(pos.z)), stem, true, 0,
      0.0'f32, Vec3.ZERO, false, false, pixelWidth(), false)
  of 2:
    BlockTextureTessellator.render(t, Vec3(x: float32(pos.x), y: float32(pos.y), z: float32(pos.z) + -0.25'f32), stem, true, 0,
      270.0'f32, Vec3.ZERO, false, false, pixelWidth(), false)
  of 3:
    BlockTextureTessellator.render(t, Vec3(x: float32(pos.x) + 0.25'f32, y: float32(pos.y), z: float32(pos.z)), stem, true, 0,
      180.0'f32, Vec3.ZERO, false, false, pixelWidth(), false)
  else:
    discard
  true

proc tessellateLilypadInWorld(self: BlockTessellator, blk: Block, pos: BlockPos): bool {.impl: "blocktessellator_tessellateLilypadInWorld".} =
  let uv = if not self.useFixedTexture: BlockGraphics.mBlocks[blk.blockId.value].getTexture(pos, 1, 0)
           else: self.fixedTexture
  let seed = cast[uint32](pos.randomSeed()) shr 16
  var a = float32(cast[int32](1'u32 - (seed and 2))) * 0.5'f32
  var b = float32(cast[int32](1'u32 - ((seed + 1) and 2))) * 0.5'f32
  let light = self.getLightColor(pos)
  var cx = float32(pos.x) + 0.5'f32
  var cz = float32(pos.z) + 0.5'f32
  a = float32(seed and 1) * a
  b = float32((seed and 1) xor 1) * b
  self.lightTex1(light)
  let color = colorOf(blk.getColor(self.region, pos))
  let t = self.tessellator
  t.color(color)
  let t1 = a + cx
  let x1 = t1 - b
  let t2 = a + cz
  let z1 = t2 + b
  t.vertexUV(x1, float32(pos.y) + 0.015625'f32, z1, uv.u0, uv.v0)
  let x2 = t1 + b
  cz = cz - a
  let z2 = cz + b
  t.vertexUV(x2, float32(pos.y) + 0.015625'f32, z2, uv.u1, uv.v0)
  cx = cx - a
  let x3 = cx + b
  let z3 = cz - b
  t.vertexUV(x3, float32(pos.y) + 0.015625'f32, z3, uv.u1, uv.v1)
  let x4 = cx - b
  let z4 = t2 - b
  t.vertexUV(x4, float32(pos.y) + 0.015625'f32, z4, uv.u0, uv.v1)
  t.color(Color(r: color.r * 0.0625'f32, g: color.g * 0.0625'f32, b: color.b * 0.0625'f32, a: color.a * 0.0625'f32))
  t.vertexUV(x4, float32(pos.y) + 0.005625'f32, z4, uv.u0, uv.v1)
  t.vertexUV(x3, float32(pos.y) + 0.005625'f32, z3, uv.u1, uv.v1)
  t.vertexUV(x2, float32(pos.y) + 0.005625'f32, z2, uv.u1, uv.v0)
  t.vertexUV(x1, float32(pos.y) + 0.005625'f32, z1, uv.u0, uv.v0)
  true

proc tessellateBrewingStandInWorld(self: BlockTessellator, blk: BrewingStandBlock, pos: BlockPos, data: int32): bool {.impl: "blocktessellator_tessellateBrewingStandInWorld".} =
  self.currentShape.set(0.4375'f32, 0.0'f32, 0.4375'f32, 0.5625'f32, 0.875'f32, 0.5625'f32)
  discard self.tessellateBlockInWorld(blk, pos, data)
  let graphics = BlockGraphics.mBlocks[blk.blockId.value]
  let wasFixed = self.useFixedTexture
  if not wasFixed:
    self.fixedTexture = graphics.getTexture(pos, 0, 0)
  self.useFixedTexture = true
  self.currentShape.set(0.5625'f32, 0.0'f32, 0.3125'f32, 0.9375'f32, 0.125'f32, 0.6875'f32)
  discard self.tessellateBlockInWorld(blk, pos, data)
  self.currentShape.set(0.125'f32, 0.0'f32, 0.0625'f32, 0.5'f32, 0.125'f32, 0.4375'f32)
  discard self.tessellateBlockInWorld(blk, pos, data)
  self.currentShape.set(0.125'f32, 0.0'f32, 0.5625'f32, 0.5'f32, 0.125'f32, 0.9375'f32)
  discard self.tessellateBlockInWorld(blk, pos, data)
  self.useFixedTexture = wasFixed
  let arm = if not wasFixed: graphics.getTexture(pos, 1, 0) else: self.fixedTexture
  let t = self.tessellator
  let v0 = arm.v0
  let v1 = arm.v1
  for i in 0'i32 .. 2:
    let angle = (float32(i) * 0.666666687'f32 + 0.5'f32) * Math.PI
    let uMid = arm.offsetWidth(0.5'f32, 0.0'f32)
    let uEnd = if ((cast[uint32](data) shr (uint32(i) and 0x1f)) and 1) == 0: arm.u1 else: arm.u0
    let cx = float32(pos.x) + 0.5'f32
    let ex = sin(angle) * 0.5'f32 + cx
    let cz = float32(pos.z) + 0.5'f32
    let ez = cos(angle) * 0.5'f32 + cz
    t.vertexUV(cx, float32(pos.y) + 1.0'f32, cz, uMid, v0)
    t.vertexUV(cx, float32(pos.y), cz, uMid, v1)
    t.vertexUV(ex, float32(pos.y), ez, uEnd, v1)
    t.vertexUV(ex, float32(pos.y) + 1.0'f32, ez, uEnd, v0)
    t.vertexUV(ex, float32(pos.y) + 1.0'f32, ez, uEnd, v0)
    t.vertexUV(ex, float32(pos.y), ez, uEnd, v1)
    t.vertexUV(cx, float32(pos.y), cz, uMid, v1)
    t.vertexUV(cx, float32(pos.y) + 1.0'f32, cz, uMid, v0)
  true

proc tessellateEndPortalFrameInWorld(self: BlockTessellator, blk: EndPortalFrameBlock, pos: BlockPos, data: uint8): bool {.impl: "blocktessellator_tessellateEndPortalFrameInWorld".} =
  let v = stateValue(Block.mEndPortalFrame.getBlockState(BlockStateBlockStates(0xc)), uint32(data))
  if v == 3:
    self.flipFace[1] = 1
  elif v == 1:
    self.flipFace[1] = 2
  elif v == 0:
    self.flipFace[1] = 3
  if not EndPortalFrameBlock.hasEye(int32(data)):
    self.currentShape.set(0.0'f32, 0.0'f32, 0.0'f32, 1.0'f32, 0.8125'f32, 1.0'f32)
    discard self.tessellateBlockInWorld(blk, pos, int32(data))
  else:
    let saved = self.flipFace[1]
    self.currentShape.set(0.0'f32, 0.0'f32, 0.0'f32, 1.0'f32, 0.8125'f32, 1.0'f32)
    discard self.tessellateBlockInWorld(blk, pos, int32(data))
    self.flipFace[1] = saved
    self.useFixedTexture = true
    self.fixedTexture = BlockGraphics.mBlocks[blk.blockId.value].getCarriedTexture(1, 0, 0)
    self.currentShape.set(0.25'f32, 0.8125'f32, 0.25'f32, 0.75'f32, 1.0'f32, 0.75'f32)
    discard self.tessellateBlockInWorld(blk, pos, int32(data))
    self.useFixedTexture = false
  self.flipFace[1] = 0
  true

proc tessellateFlowerPotInWorld(self: BlockTessellator, blk: FlowerPotBlock, pos: BlockPos, data: int32): bool {.impl: "blocktessellator_tessellateFlowerPotInWorld".} =
  discard self.tessellateBlockInWorld(blk, pos, data)
  self.currentShape.set(Vec3(x: 0.3125'f32, y: 0.0'f32, z: 0.3125'f32), Vec3(x: 0.6875'f32, y: 0.375'f32, z: 0.6875'f32))
  let p = Vec3(x: float32(pos.x), y: float32(pos.y) + -0.12599999'f32, z: float32(pos.z))
  self.renderFaceUp(blk, p, self.getTexture(pos, Block.mDirt, 1, data))
  let entity = self.region.getBlockEntity(pos)
  if entity != nil and int32(entity.getType()) == 7:
    let pot = FlowerPotBlockEntity(entity)
    let plant = pot.getPlantItem()
    if plant != nil:
      let graphics = BlockGraphics.mBlocks[plant.blockId.value]
      let itemData = pot.getItemData()
      let shape = cast[uint32](int32(graphics.getBlockShape()))
      let t = self.tessellator
      if self.region == nil:
        t.color(Color.WHITE)
      else:
        t.color(plant.getColor(self.region, pos, uint8(itemData and 0xff)))
      self.lightTex1(self.getLightColor(pos))
      t.addOffset(0.0'f32, 0.25'f32, 0.0'f32)
      if (shape or 0x40) == 0x41:
        if not self.useFixedTexture:
          self.tessellateCrossTexture(graphics.getTexture(pos, 0, plant.getVariant(itemData)), initVec3(pos), false, blk, 0.0'f32)
        else:
          self.tessellateCrossTexture(self.fixedTexture, initVec3(pos), false, blk, 0.0'f32)
      elif shape == 0xd:
        self.currentShape.set(0.375'f32, 0.0'f32, 0.375'f32, 0.625'f32, 0.75'f32, 0.625'f32)
        discard self.tessellateBlockInWorld(plant, pos, data)
        self.currentShape.set(0.0'f32, 0.0'f32, 0.0'f32, 1.0'f32, 1.0'f32, 1.0'f32)
      t.addOffset(-0.0'f32, -0.25'f32, -0.0'f32)
  true

proc tessellateAnvilInWorld(self: BlockTessellator, blk: AnvilBlock, pos: BlockPos, data: int32): bool {.impl: "blocktessellator_tessellateAnvilInWorld".} =
  self.tessellator.color(blk.getColor(data))
  discard self.tessellateAnvilInWorld(blk, pos, data, false)
  true

proc tessellateStructureVoidInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: int32, a3: bool): bool {.impl: "blocktessellator_tessellateStructureVoidInWorld".} =
  self.currentShape.set(Vec3(x: 0.3125'f32, y: 0.3125'f32, z: 0.3125'f32), Vec3(x: 0.6875'f32, y: 0.6875'f32, z: 0.6875'f32))
  if a3:
    self.renderAllFaces(blk, pos, data)
  else:
    discard self.tessellateBlockInWorld(blk, pos, data)
  true

const leverPoints: array[8, array[3, float32]] = [
  [-0.0625'f32, 0.0, -0.0625], [0.0625'f32, 0.0, -0.0625], [0.0625'f32, 0.0, 0.0625], [-0.0625'f32, 0.0, 0.0625],
  [-0.0625'f32, 0.625, -0.0625], [0.0625'f32, 0.625, -0.0625], [0.0625'f32, 0.625, 0.0625],
  [-0.0625'f32, 0.625, 0.0625]]

proc tessellateLeverInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: int32): bool {.impl: "blocktessellator_tessellateLeverInWorld".} =
  let face = data and 7
  let wasFixed = self.useFixedTexture
  if not wasFixed:
    self.useFixedTexture = true
    self.fixedTexture = self.getTexture(pos, Block.mCobblestoneWall, 1, 0)
  case face
  of 0: self.currentShape.set(0.25'f32, 0.8125'f32, 0.3125'f32, 0.75'f32, 1.0'f32, 0.6875'f32)
  of 1: self.currentShape.set(0.0'f32, 0.25'f32, 0.3125'f32, 0.1875'f32, 0.75'f32, 0.6875'f32)
  of 2: self.currentShape.set(0.8125'f32, 0.25'f32, 0.3125'f32, 1.0'f32, 0.75'f32, 0.6875'f32)
  of 3: self.currentShape.set(0.3125'f32, 0.25'f32, 0.0'f32, 0.6875'f32, 0.75'f32, 0.1875'f32)
  of 4: self.currentShape.set(0.3125'f32, 0.25'f32, 0.8125'f32, 0.6875'f32, 0.75'f32, 1.0'f32)
  of 6: self.currentShape.set(0.25'f32, 0.0'f32, 0.3125'f32, 0.75'f32, 0.1875'f32, 0.6875'f32)
  of 7: self.currentShape.set(0.3125'f32, 0.8125'f32, 0.25'f32, 0.6875'f32, 1.0'f32, 0.75'f32)
  else: self.currentShape.set(0.3125'f32, 0.0'f32, 0.25'f32, 0.6875'f32, 0.1875'f32, 0.75'f32)
  discard self.tessellateBlockInWorld(blk, pos, data)
  if not wasFixed:
    self.useFixedTexture = false
  self.lightTex1(self.getLightColor(pos))
  let t = self.tessellator
  t.color(1.0'f32, 1.0'f32, 1.0'f32, 1.0'f32)
  let tex = if not self.useFixedTexture: BlockGraphics.mBlocks[blk.blockId.value].getTexture(pos, 0, 0) else: self.fixedTexture
  let width = float32(pixelWidth(tex))
  var u0 = tex.u0
  var u1 = tex.u1
  var v0 = tex.v0
  var v1 = tex.v1
  var p = leverPoints
  let pi = Math.PI
  let halfPi = pi * 0.5'f32
  let cx = float32(pos.x) + 0.5'f32
  let cy = float32(pos.y) + 0.5'f32
  let cz = float32(pos.z) + 0.5'f32
  let offAngle = cast[float32](0xbe638e39'u32) * pi
  let wallAngle = -0.5'f32 * pi
  let floorY = 0.125'f32 + float32(pos.y)
  let ceilY = float32(pos.y) + 0.875'f32
  let onAngle = cast[float32](0x3e638e39'u32) * pi
  for i in 0 .. 7:
    var z: float32
    var c, s: float32
    if (data and 8) == 0:
      z = p[i][2] + 0.0625'f32
      p[i][2] = z
      c = cos(offAngle)
      s = sin(offAngle)
    else:
      z = p[i][2] + -0.0625'f32
      p[i][2] = z
      c = cos(onAngle)
      s = sin(onAngle)
    var y = z * s + p[i][1] * c
    z = z * c - p[i][1] * s
    p[i][1] = y
    p[i][2] = z
    if face == 0 or face == 7:
      let c2 = cos(pi)
      let s2 = sin(pi)
      let x = p[i][0]
      let nx = y * s2 + x * c2
      y = y * c2 - x * s2
      p[i][0] = nx
      p[i][1] = y
    if face == 6 or face == 0:
      let c3 = cos(halfPi)
      let s3 = sin(halfPi)
      let x = p[i][0]
      let nx = z * s3 + x * c3
      z = z * c3 - x * s3
      p[i][0] = nx
      p[i][2] = z
    if cast[uint32](face -% 1) > 3:
      p[i][0] = p[i][0] + cx
      p[i][1] = y + (if face == 7 or face == 0: ceilY else: floorY)
      p[i][2] = z + cz
    else:
      y = y + -0.375'f32
      let c4 = cos(halfPi)
      let s4 = sin(halfPi)
      let ny = z * s4 + c4 * y
      z = z * c4 - y * s4
      y = ny
      p[i][1] = y
      p[i][2] = z
      case face
      of 1:
        let c5 = cos(wallAngle)
        let s5 = sin(wallAngle)
        let x = p[i][0]
        let nx = s5 * z + x * c5
        z = c5 * z - x * s5
        p[i][0] = nx
        p[i][2] = z
      of 2:
        let x = p[i][0]
        let nx = s4 * z + x * c4
        z = c4 * z - x * s4
        p[i][0] = nx
        p[i][2] = z
      of 3:
        let c5 = cos(pi)
        let s5 = sin(pi)
        let x = p[i][0]
        let nx = s5 * z + x * c5
        z = c5 * z - x * s5
        p[i][0] = nx
        p[i][2] = z
      else: discard
      p[i][0] = p[i][0] + cx
      p[i][1] = y + cy
      p[i][2] = z + cz
  const quads: array[6, array[4, int]] = [[0, 1, 2, 3], [7, 6, 5, 4], [1, 0, 4, 5], [2, 1, 5, 6], [3, 2, 6, 7], [0, 3, 7, 4]]
  for i in 0 .. 5:
    if i == 0:
      u0 = tex.offsetWidthPixel(0.4375'f32 * width, 0.0'f32)
      v0 = tex.offsetHeightPixel(0.375'f32 * width, 0.0'f32)
      u1 = tex.offsetWidthPixel(0.5625'f32 * width, 0.0'f32)
      v1 = tex.offsetHeightPixel(width * 0.5'f32, 0.0'f32)
    elif i == 2:
      u0 = tex.offsetWidthPixel(0.4375'f32 * width, 0.0'f32)
      v0 = tex.offsetHeightPixel(0.375'f32 * width, 0.0'f32)
      u1 = tex.offsetWidthPixel(0.5625'f32 * width, 0.0'f32)
      v1 = tex.v1
    let q = quads[i]
    let vB = v1 + -0.0001'f32
    t.vertexUV(p[q[0]][0], p[q[0]][1], p[q[0]][2], u0 + 0.0001'f32, vB)
    let uB = u1 + -0.0001'f32
    t.vertexUV(p[q[1]][0], p[q[1]][1], p[q[1]][2], uB, vB)
    t.vertexUV(p[q[2]][0], p[q[2]][1], p[q[2]][2], uB, v0)
    t.vertexUV(p[q[3]][0], p[q[3]][1], p[q[3]][2], u0 + 0.0001'f32, v0)
  true

proc dustConnects(region: BlockSource, side: BlockPos, direction: int32): bool =
  if RedStoneWireBlock.shouldConnectTo(region, side, direction):
    return true
  if region.isSolidBlockingBlock(side):
    return false
  let below = BlockPos(x: side.x, y: side.y -% 1, z: side.z)
  if not RedStoneWireBlock.shouldConnectTo(region, below, 0xff):
    return false
  region.getBlockID(below).value == Block.mRedStoneDust.blockId.value

proc dustClimbs(region: BlockSource, blk: Block, side: BlockPos): bool =
  let above = BlockPos(x: side.x, y: side.y +% 1, z: side.z)
  if not blk.canSurvive(region, above):
    return false
  if not RedStoneWireBlock.shouldConnectTo(region, above, 0xff):
    return false
  region.getBlockID(above).value == Block.mRedStoneDust.blockId.value

proc tessellateDustInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: uint8): bool {.impl: "blocktessellator_tessellateDustInWorld".} =
  let graphics = BlockGraphics.mBlocks[blk.blockId.value]
  let cross = graphics.getTexture(pos, 1, 0)
  let line = graphics.getTexture(pos, 0, 0)
  self.lightTex1(self.getLightColor(pos))
  let rgb = cast[uint32](blk.getColor(int32(data)))
  let r = float32((rgb shr 16) and 0xff) * 0.003921569'f32
  let g = float32((rgb shr 8) and 0xff) * 0.003921569'f32
  let b = float32(rgb and 0xff) * 0.003921569'f32
  let t = self.tessellator
  t.color(r, g, b, 1.0'f32)
  let region = self.region
  let west = BlockPos(x: pos.x -% 1, y: pos.y, z: pos.z)
  let east = BlockPos(x: pos.x +% 1, y: pos.y, z: pos.z)
  let south = BlockPos(x: pos.x, y: pos.y, z: pos.z +% 1)
  let north = BlockPos(x: pos.x, y: pos.y, z: pos.z -% 1)
  let up = BlockPos(x: pos.x, y: pos.y +% 1, z: pos.z)
  var w = dustConnects(region, west, 1)
  var e = dustConnects(region, east, 3)
  var s = dustConnects(region, south, 0)
  var n = dustConnects(region, north, 2)
  if not region.isSolidBlockingBlock(up):
    if dustClimbs(region, blk, west): w = true
    if dustClimbs(region, blk, east): e = true
    if dustClimbs(region, blk, north): n = true
    if dustClimbs(region, blk, south): s = true
  var x0 = float32(pos.x)
  var x1 = float32(pos.x +% 1)
  var z0 = float32(pos.z)
  var z1 = float32(pos.z +% 1)
  let xA = x0 + 0.375'f32
  let xB = x1 + -0.375'f32
  let zA = 0.375'f32 + z0
  let zB = -0.375'f32 + z1
  let y = float32(pos.y)
  let vOff = line.offsetHeight(0.375'f32, 0.0'f32)
  let vInv = line.inverseOffsetHeight(0.375'f32, 0.0'f32)
  var mode: int32
  if n or s:
    mode = if w or e: 0 else: 2
  else:
    mode = if w or e: 1 else: 0
  let yFlat = 0.015625'f32 + y
  if mode == 0:
    var u0 = cross.u0
    var v0 = cross.v0
    var u1 = cross.u1
    var v1 = cross.v1
    let px = float32(pixelWidth(cross) shr 4)
    let inset = 5.0'f32 * px
    let pixels = (pixelWidth(cross) shr 4) *% 6
    let sub = cross.subTexture(inset, inset, pixels, pixels)
    if s or n or w or e:
      let d = inset / (px * 16.0'f32)
      if not w:
        x0 = x0 + d
        u0 = sub.u0
      if not e:
        x1 = x1 - d
        u1 = sub.u1
      if not n:
        z0 = z0 + d
        v0 = sub.v0
      if not s:
        z1 = z1 - d
        v1 = sub.v1
    t.vertexUV(x1, yFlat, z1, u1, v1)
    t.vertexUV(x1, yFlat, z0, u1, v0)
    t.vertexUV(x0, yFlat, z0, u0, v0)
    t.vertexUV(x0, yFlat, z1, u0, v1)
  elif mode == 1:
    t.vertexUV(x1, yFlat, zB, line.u1, vInv)
    t.vertexUV(x1, yFlat, zA, line.u1, vOff)
    t.vertexUV(x0, yFlat, zA, line.u0, vOff)
    t.vertexUV(x0, yFlat, zB, line.u0, vInv)
  else:
    t.vertexUV(xB, yFlat, z1, line.u1, vInv)
    t.vertexUV(xB, yFlat, z0, line.u0, vInv)
    t.vertexUV(xA, yFlat, z0, line.u0, vOff)
    t.vertexUV(xA, yFlat, z1, line.u1, vOff)
  if region.isConsideredSolidBlock(up):
    return true
  if region.getBlockID(up).value == Block.mPiston.blockId.value:
    return true
  if region.getBlockID(up).value == Block.mStickyPiston.blockId.value:
    return true
  let yTop = cast[float32](0x3f82cccd'u32) + y
  if region.isConsideredSolidBlock(west) and
      region.getBlockID(BlockPos(x: west.x, y: west.y +% 1, z: west.z)).value == Block.mRedStoneDust.blockId.value:
    t.color(r, g, b, 1.0'f32)
    x0 = x0 + 0.015625'f32
    t.vertexUV(x0, yTop, zB, line.u1, vOff)
    t.vertexUV(x0, y, zB, line.u0, vOff)
    t.vertexUV(x0, y, zA, line.u0, vInv)
    t.vertexUV(x0, yTop, zA, line.u1, vInv)
  if region.isConsideredSolidBlock(east) and
      region.getBlockID(BlockPos(x: east.x, y: east.y +% 1, z: east.z)).value == Block.mRedStoneDust.blockId.value:
    t.color(r, g, b, 1.0'f32)
    x1 = x1 + -0.015625'f32
    t.vertexUV(x1, y, zB, line.u0, vInv)
    t.vertexUV(x1, yTop, zB, line.u1, vInv)
    t.vertexUV(x1, yTop, zA, line.u1, vOff)
    t.vertexUV(x1, y, zA, line.u0, vOff)
  if region.isConsideredSolidBlock(north) and
      region.getBlockID(BlockPos(x: north.x, y: north.y +% 1, z: north.z)).value == Block.mRedStoneDust.blockId.value:
    t.color(r, g, b, 1.0'f32)
    z0 = z0 + 0.015625'f32
    t.vertexUV(xB, y, z0, line.u0, vInv)
    t.vertexUV(xB, yTop, z0, line.u1, vInv)
    t.vertexUV(xA, yTop, z0, line.u1, vOff)
    t.vertexUV(xA, y, z0, line.u0, vOff)
  if region.isConsideredSolidBlock(south) and
      region.getBlockID(BlockPos(x: south.x, y: south.y +% 1, z: south.z)).value == Block.mRedStoneDust.blockId.value:
    t.color(r, g, b, 1.0'f32)
    z1 = z1 + -0.015625'f32
    t.vertexUV(xB, yTop, z1, line.u1, vOff)
    t.vertexUV(xB, y, z1, line.u0, vOff)
    t.vertexUV(xA, y, z1, line.u0, vInv)
    t.vertexUV(xA, yTop, z1, line.u1, vInv)
  true

const
  hookStickPoints: array[8, array[3, float32]] = [
    [-0.046875'f32, 0.0, -0.046875], [0.046875'f32, 0.0, -0.046875], [0.046875'f32, 0.0, 0.046875],
    [-0.046875'f32, 0.0, 0.046875], [-0.046875'f32, 0.3125, -0.046875], [0.046875'f32, 0.3125, -0.046875],
    [0.046875'f32, 0.3125, 0.046875], [-0.046875'f32, 0.3125, 0.046875]]
  hookRingPoints: array[8, array[3, float32]] = [
    [-0.09375'f32, 0.0, -0.09375], [0.09375'f32, 0.0, -0.09375], [0.09375'f32, 0.0, 0.09375],
    [-0.09375'f32, 0.0, 0.09375], [-0.09375'f32, 0.03125, -0.09375], [0.09375'f32, 0.03125, -0.09375],
    [0.09375'f32, 0.03125, 0.09375], [-0.09375'f32, 0.03125, 0.09375]]
  hookQuads: array[6, array[4, int]] = [[0, 1, 2, 3], [7, 6, 5, 4], [1, 0, 4, 5], [2, 1, 5, 6], [3, 2, 6, 7], [0, 3, 7, 4]]

proc tessellateTripwireHookInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: int32): bool {.impl: "blocktessellator_tessellateTripwireHookInWorld".} =
  let hook = Block.mTripwireHook
  let dir = stateValue(hook.getBlockState(BlockStateBlockStates(0xc)), uint32(data and 0xff))
  let attached = hook.getBlockState(BlockStateBlockStates(2)).getBool(uint8(data and 0xff))
  let powered = hook.getBlockState(BlockStateBlockStates(0x1e)).getBool(uint8(data and 0xff))
  let graphics = BlockGraphics.mBlocks[blk.blockId.value]
  self.useFixedTexture = true
  self.fixedTexture = graphics.getTexture(pos, 0, 0)
  let shapeY0 = cast[float32](0x3d4cccd0'u32)
  let shapeY1 = cast[float32](0x3f0ccccd'u32)
  case dir
  of 2: self.currentShape.set(0.375'f32, shapeY0, 0.875'f32, 0.625'f32, shapeY1, 1.0'f32)
  of 3: self.currentShape.set(0.0'f32, shapeY0, 0.375'f32, 0.125'f32, shapeY1, 0.625'f32)
  of 1: self.currentShape.set(0.875'f32, shapeY0, 0.375'f32, 1.0'f32, shapeY1, 0.625'f32)
  of 0: self.currentShape.set(0.375'f32, shapeY0, 0.0'f32, 0.625'f32, shapeY1, 0.125'f32)
  else: discard
  discard self.tessellateBlockInWorld(blk, pos, data)
  self.useFixedTexture = false
  self.fixedTexture = initTextureUVCoordinateSet()
  self.lightTex1(self.getLightColor(pos))
  let t = self.tessellator
  t.color(1.0'f32, 1.0'f32, 1.0'f32, 1.0'f32)
  let tex = if not self.useFixedTexture: graphics.getTexture(pos, 1, 0) else: self.fixedTexture
  var u0 = tex.u0
  var v0 = tex.v0
  var u1 = tex.u1
  var v1 = tex.v1
  let width = float32(pixelWidth(tex))
  let pi = Math.PI
  let poweredAngle = cast[float32](0x3e2aaaab'u32) * pi
  let halfPi = pi * 0.5'f32
  let cHalf = cos(halfPi)
  let sHalf = sin(halfPi)
  let offX = float32(pos.x) + 0.5'f32
  let offY = float32(pos.y) + 0.3125'f32
  let offZ = float32(pos.z) + 0.5'f32
  let negHalfPi = -0.5'f32 * pi
  let attachedAngle = cast[float32](0x3ce38e39'u32) * pi
  let idleAngle = cast[float32](0xbe638e39'u32) * pi
  var p = hookStickPoints
  for i in 0 .. 7:
    var z = p[i][2] + 0.0625'f32
    p[i][2] = z
    var y: float32
    if powered:
      let c = cos(poweredAngle)
      let s = sin(poweredAngle)
      let y0 = p[i][1]
      y = z * s + y0 * c
      z = z * c - y0 * s
      y = y + -0.4375'f32
    elif attached:
      let c = cos(attachedAngle)
      let s = sin(attachedAngle)
      let y0 = p[i][1]
      y = z * s + y0 * c
      z = z * c - y0 * s
      y = y + -0.4375'f32
    else:
      let c = cos(idleAngle)
      let s = sin(idleAngle)
      let y0 = p[i][1]
      y = z * s + y0 * c
      z = z * c - y0 * s
      y = y + -0.375'f32
    let y2 = z * sHalf + y * cHalf
    z = z * cHalf - y * sHalf
    y = y2
    case dir
    of 2: discard
    of 3:
      let c = cos(negHalfPi)
      let s = sin(negHalfPi)
      let x = p[i][0]
      p[i][0] = z * s + x * c
      z = z * c - x * s
    of 1:
      let x = p[i][0]
      p[i][0] = z * sHalf + x * cHalf
      z = z * cHalf - x * sHalf
    of 0:
      let c = cos(pi)
      let s = sin(pi)
      let x = p[i][0]
      p[i][0] = z * s + x * c
      z = z * c - x * s
    else: discard
    p[i][0] = p[i][0] + offX
    p[i][1] = y + offY
    p[i][2] = z + offZ
  let w4375 = 0.4375'f32 * width
  let w5625 = 0.5625'f32 * width
  let w6875 = 0.6875'f32 * width
  for i in 0 .. 5:
    if i == 0:
      u0 = tex.offsetWidthPixel(w4375, 0.0'f32)
      v0 = tex.offsetHeightPixel(w5625, 0.0'f32)
      u1 = tex.offsetWidthPixel(w5625, 0.0'f32)
      v1 = tex.offsetHeightPixel(w6875, 0.0'f32)
    elif i == 2:
      u0 = tex.offsetWidthPixel(w4375, 0.0'f32)
      v0 = tex.offsetHeightPixel(w5625, 0.0'f32)
      u1 = tex.offsetWidthPixel(w5625, 0.0'f32)
      v1 = tex.offsetHeightPixel(width, 0.0'f32)
    let q = hookQuads[i]
    t.vertexUV(p[q[0]][0], p[q[0]][1], p[q[0]][2], u0, v1)
    t.vertexUV(p[q[1]][0], p[q[1]][1], p[q[1]][2], u1, v1)
    t.vertexUV(p[q[2]][0], p[q[2]][1], p[q[2]][2], u1, v0)
    t.vertexUV(p[q[3]][0], p[q[3]][1], p[q[3]][2], u0, v0)
  p = hookRingPoints
  let ringAttachedAngle = cast[float32](0x3d638e39'u32) * pi
  let ringIdleAngle = cast[float32](0x3e8e38e4'u32) * pi
  for i in 0 .. 7:
    let z0 = p[i][2]
    var z = z0 + 0.21875'f32
    p[i][2] = z
    var y: float32
    if powered:
      y = p[i][1] + -0.09375'f32
      z = z0 + cast[float32](0x3d666668'u32)
    elif attached:
      let yy = p[i][1] + 0.015625'f32
      let zz = z0 + 0.046875'f32
      let c = cos(ringAttachedAngle)
      let s = sin(ringAttachedAngle)
      y = zz * s + yy * c
      z = zz * c - yy * s
    else:
      let c = cos(ringIdleAngle)
      let s = sin(ringIdleAngle)
      let y0 = p[i][1]
      y = z * s + y0 * c
      z = z * c - y0 * s
    case dir
    of 2: discard
    of 3:
      let c = cos(negHalfPi)
      let s = sin(negHalfPi)
      let x = p[i][0]
      p[i][0] = z * s + x * c
      z = z * c - x * s
    of 1:
      let x = p[i][0]
      p[i][0] = z * sHalf + x * cHalf
      z = z * cHalf - x * sHalf
    of 0:
      let c = cos(pi)
      let s = sin(pi)
      let x = p[i][0]
      p[i][0] = z * s + x * c
      z = z * c - x * s
    else: discard
    p[i][0] = p[i][0] + offX
    p[i][1] = y + offY
    p[i][2] = z + offZ
  let w3125 = 0.3125'f32 * width
  let w1875 = 0.1875'f32 * width
  for i in 0 .. 5:
    if i == 0:
      u0 = tex.offsetWidthPixel(w3125, 0.0'f32)
      v0 = tex.offsetHeightPixel(w1875, 0.0'f32)
      u1 = tex.offsetWidthPixel(w6875, 0.0'f32)
      v1 = tex.offsetHeightPixel(w5625, 0.0'f32)
    elif i == 2:
      u0 = tex.offsetWidthPixel(w3125, 0.0'f32)
      v0 = tex.offsetHeightPixel(w1875, 0.0'f32)
      u1 = tex.offsetWidthPixel(w6875, 0.0'f32)
      v1 = tex.offsetHeightPixel(w3125, 0.0'f32)
    let q = hookQuads[i]
    t.vertexUV(p[q[0]][0], p[q[0]][1], p[q[0]][2], u0, v1)
    t.vertexUV(p[q[1]][0], p[q[1]][1], p[q[1]][2], u1, v1)
    t.vertexUV(p[q[2]][0], p[q[2]][1], p[q[2]][2], u1, v0)
    t.vertexUV(p[q[3]][0], p[q[3]][1], p[q[3]][2], u0, v0)
  if not attached:
    return true
  let wire = if not self.useFixedTexture: graphics.getTexture(pos, 3, 0) else: self.fixedTexture
  let hookY = p[0][1]
  let wu0 = wire.u0
  let vA = wire.offsetHeightPixel(0.125'f32 * width, 0.0'f32)
  let wu1 = wire.u1
  let vB = wire.offsetHeightPixel(width * 0.25'f32, 0.0'f32)
  let x = float32(pos.x)
  let yS = float32(pos.y) + 0.21875'f32
  let z = float32(pos.z)
  const
    a = 0.484375'f32
    b = 0.515625'f32
  case dir
  of 2:
    t.vertexUV(x + a, yS, z + 0.25'f32, wu0, vA)
    t.vertexUV(x + b, yS, z + 0.25'f32, wu0, vB)
    t.vertexUV(x + b, yS, z, wu1, vB)
    t.vertexUV(x + a, yS, z, wu1, vA)
    t.vertexUV(x + a, hookY, z + 0.5'f32, wu0, vA)
    t.vertexUV(x + b, hookY, z + 0.5'f32, wu0, vB)
    t.vertexUV(x + b, yS, z + 0.25'f32, wu1, vB)
    t.vertexUV(x + a, yS, z + 0.25'f32, wu1, vA)
  of 0:
    t.vertexUV(x + a, yS, z + 0.75'f32, wu0, vA)
    t.vertexUV(x + b, yS, z + 0.75'f32, wu0, vB)
    t.vertexUV(x + b, hookY, z + 0.5'f32, wu1, vB)
    t.vertexUV(x + a, hookY, z + 0.5'f32, wu1, vA)
    t.vertexUV(x + a, yS, z + 1.0'f32, wu0, vA)
    t.vertexUV(x + b, yS, z + 1.0'f32, wu0, vB)
    t.vertexUV(x + b, yS, z + 0.75'f32, wu1, vB)
    t.vertexUV(x + a, yS, z + 0.75'f32, wu1, vA)
  of 1:
    t.vertexUV(x, yS, z + b, wu0, vB)
    t.vertexUV(x + 0.25'f32, yS, z + b, wu1, vB)
    t.vertexUV(x + 0.25'f32, yS, z + a, wu1, vA)
    t.vertexUV(x, yS, z + a, wu0, vA)
    t.vertexUV(x + 0.25'f32, yS, z + b, wu0, vB)
    t.vertexUV(x + 0.5'f32, hookY, z + b, wu1, vB)
    t.vertexUV(x + 0.5'f32, hookY, z + a, wu1, vA)
    t.vertexUV(x + 0.25'f32, yS, z + a, wu0, vA)
  else:
    t.vertexUV(x + 0.5'f32, hookY, z + b, wu0, vB)
    t.vertexUV(x + 0.75'f32, yS, z + b, wu1, vB)
    t.vertexUV(x + 0.75'f32, yS, z + a, wu1, vA)
    t.vertexUV(x + 0.5'f32, hookY, z + a, wu0, vA)
    t.vertexUV(x + 0.75'f32, yS, z + b, wu0, vB)
    t.vertexUV(x + 1.0'f32, yS, z + b, wu1, vB)
    t.vertexUV(x + 1.0'f32, yS, z + a, wu1, vA)
    t.vertexUV(x + 0.75'f32, yS, z + a, wu0, vA)
  true

proc tessellateTripwireInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: int32): bool {.impl: "blocktessellator_tessellateTripwireInWorld".} =
  let tex = if not self.useFixedTexture: BlockGraphics.mBlocks[blk.blockId.value].getTexture(pos, 1, 0) else: self.fixedTexture
  let attached = Block.mTripwire.getBlockState(BlockStateBlockStates(2)).getBool(uint8(data and 0xff))
  if not self.useForcedData:
    self.lightTex1(self.cache.getLightColor(pos))
  let t = self.tessellator
  t.color(1.0'f32, 1.0'f32, 1.0'f32, 1.0'f32)
  let u0 = tex.u0
  var u1 = tex.u1
  let width = float32(tex.texWidth)
  var hi, lo: float32
  if not (u1 > u0):
    hi = round(width * u0)
    lo = round(u1 * width)
  else:
    hi = round(u1 * width)
    lo = round(width * u0)
  var size = float32((ftoi(hi) -% ftoi(lo)) and 0xffff)
  var first = 0.125'f32 * size
  if not attached:
    size = first
    first = 0.0'f32
  else:
    size = size * 0.25'f32
  let vA = tex.offsetHeightPixel(first, 0.0'f32)
  u1 = tex.u1
  let vB = tex.offsetHeightPixel(size, 0.0'f32)
  let west = TripWireBlock.shouldConnectTo(self.region, pos, data, 1)
  let east = TripWireBlock.shouldConnectTo(self.region, pos, data, 3)
  let north = TripWireBlock.shouldConnectTo(self.region, pos, data, 2)
  var south = TripWireBlock.shouldConnectTo(self.region, pos, data, 0)
  let any = north or south or east or west
  if not any:
    south = true
  let northOrNone = (not any) or north
  let x = float32(pos.x)
  let y = float32(pos.y) + 0.21875'f32
  let z = float32(pos.z)
  template stripZ(zHi, zLo: float32) =
    t.vertexUV(x + 0.484375'f32, y, zHi, u0, vA)
    t.vertexUV(x + 0.515625'f32, y, zHi, u0, vB)
    t.vertexUV(x + 0.515625'f32, y, zLo, u1, vB)
    t.vertexUV(x + 0.484375'f32, y, zLo, u1, vA)
    t.vertexUV(x + 0.484375'f32, y, zLo, u1, vA)
    t.vertexUV(x + 0.515625'f32, y, zLo, u1, vB)
    t.vertexUV(x + 0.515625'f32, y, zHi, u0, vB)
    t.vertexUV(x + 0.484375'f32, y, zHi, u0, vA)
  template stripX(xLo, xHi: float32) =
    t.vertexUV(xLo, y, z + 0.515625'f32, u0, vB)
    t.vertexUV(xHi, y, z + 0.515625'f32, u1, vB)
    t.vertexUV(xHi, y, z + 0.484375'f32, u1, vA)
    t.vertexUV(xLo, y, z + 0.484375'f32, u0, vA)
    t.vertexUV(xLo, y, z + 0.484375'f32, u0, vA)
    t.vertexUV(xHi, y, z + 0.484375'f32, u1, vA)
    t.vertexUV(xHi, y, z + 0.515625'f32, u1, vB)
    t.vertexUV(xLo, y, z + 0.515625'f32, u0, vB)
  if northOrNone:
    stripZ(z + 0.25'f32, z)
    stripZ(z + 0.5'f32, z + 0.25'f32)
  elif south and not east and not west:
    stripZ(z + 0.5'f32, z + 0.25'f32)
  if south or (not (any and not north) and not east and not west):
    stripZ(z + 0.75'f32, z + 0.5'f32)
    if south:
      stripZ(z + 1.0'f32, z + 0.75'f32)
  var middle = true
  if not west:
    if (not east) or northOrNone or south:
      middle = false
  else:
    stripX(x, x + 0.25'f32)
  if middle:
    stripX(x + 0.25'f32, x + 0.5'f32)
  if east or (not (northOrNone or not west) and not south):
    stripX(x + 0.5'f32, x + 0.75'f32)
    if east:
      stripX(x + 0.75'f32, x + 1.0'f32)
  true

proc tessellateRepeaterInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: int32): bool {.impl: "blocktessellator_tessellateRepeaterInWorld".} =
  const delayOffsets = [-0.0625'f32, 0.0625'f32, 0.1875'f32, 0.3125'f32]
  let repeater = Block.mPoweredRepeater
  let dirState = repeater.getBlockState(BlockStateBlockStates(0xc))
  let delayState = repeater.getBlockState(BlockStateBlockStates(0x22))
  self.lightTex1(self.getLightColor(pos))
  let dir = stateValue(dirState, uint32(data and 0xff))
  self.tessellator.color(1.0'f32, 1.0'f32, 1.0'f32, 1.0'f32)
  let locked = DiodeBlock(blk).isLocked(self.region, pos, data)
  var dx = 0.0'f32
  var dz = 0.0'f32
  var ax = 0.0'f32
  var az = 0.0'f32
  if dir <= 3:
    let offs = delayOffsets[stateValue(delayState, uint32(data and 0xff)) and 3]
    case dir
    of 0:
      dz = offs
      az = -0.3125'f32
    of 1:
      dx = -offs
      ax = 0.3125'f32
    of 2:
      dz = -offs
      az = 0.3125'f32
    else:
      dx = offs
      ax = -0.3125'f32
  if not locked:
    self.tessellateTorch(blk, Vec3(x: float32(pos.x) + dx, y: float32(pos.y) + -0.1875'f32, z: float32(pos.z) + dz), 0.0'f32, 0.0'f32)
  else:
    self.fixedTexture = self.getTexture(pos, Block.mBedrock, 1, data)
    self.useFixedTexture = true
    var x0, z0, x1, z1: float32
    if (dir or 2) == 3:
      z1 = 0.875'f32
      x0 = 0.4375'f32
      x1 = 0.5625'f32
      z0 = 0.125'f32
    else:
      z1 = 0.5625'f32
      x0 = 0.125'f32
      x1 = 0.875'f32
      z0 = 0.4375'f32
    let saved = self.currentShape
    self.currentShape.set(x0 + dx, 0.125'f32, z0 + dz, x1 + dx, 0.25'f32, z1 + dz)
    discard self.tessellateBlockInWorld(blk, pos, data)
    self.currentShape.set(saved)
    self.fixedTexture = initTextureUVCoordinateSet()
    self.useFixedTexture = false
  self.lightTex1(self.getLightColor(pos))
  self.tessellator.color(1.0'f32, 1.0'f32, 1.0'f32, 1.0'f32)
  self.tessellateTorch(blk, Vec3(x: float32(pos.x) + ax, y: float32(pos.y) + -0.1875'f32, z: float32(pos.z) + az), 0.0'f32, 0.0'f32)
  if dir == 1:
    self.flipFace[1] = 1
  elif dir == 3:
    self.flipFace[1] = 2
  elif dir == 2:
    self.flipFace[1] = 3
  discard self.tessellateBlockInWorld(blk, pos, int32(dir))
  true

proc tessellateComparatorInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: int32): bool {.impl: "blocktessellator_tessellateComparatorInWorld".} =
  self.lightTex1(self.getLightColor(pos))
  self.tessellator.color(1.0'f32, 1.0'f32, 1.0'f32, 1.0'f32)
  let dirState = Block.mPoweredComparator.getBlockState(BlockStateBlockStates(0xc))
  let graphics = BlockGraphics.mBlocks[blk.blockId.value]
  var tex: TextureUVCoordinateSet
  var lift: float64
  if not ComparatorBlock(blk).isSubtractMode(self.region, pos):
    tex = graphics.getTexture(pos, 0, 0)
    lift = -0.375
  else:
    tex = graphics.getTexture(pos, 0, 1)
    lift = -0.3125
  let dir = stateValue(dirState, uint32(data and 0xff))
  var ox = 0.0
  var oz = 0.0
  var sa = 0.0
  var sb = 0.0
  if dir < 4:
    ox = [0.0, 0.3125, 0.0, -0.3125][dir]
    oz = [-0.3125, 0.0, 0.3125, 0.0][dir]
    sa = [0.0, -1.0, 0.0, 1.0][dir]
    sb = [1.0, 0.0, -1.0, 0.0][dir]
  let da = sa * 0.25
  let db = 0.25 * sb
  self.tessellateTorch(blk, Vec3(x: float32(sb * 0.1875) + float32(da) + float32(pos.x), y: float32(pos.y) + -0.1875'f32,
    z: float32(0.1875 * sa) + float32(pos.z) + float32(db)), 0.0'f32, 0.0'f32)
  self.tessellateTorch(blk, Vec3(x: float32(sb * -0.1875) + float32(da) + float32(pos.x), y: float32(pos.y) + -0.1875'f32,
    z: float32(db) + float32(sa * -0.1875) + float32(pos.z)), 0.0'f32, 0.0'f32)
  self.fixedTexture = tex
  self.useFixedTexture = true
  self.tessellateTorch(blk, Vec3(x: float32(float64(pos.x) + ox), y: float32(float64(pos.y) + lift),
    z: float32(float64(pos.z) + oz)), 0.0'f32, 0.0'f32)
  self.fixedTexture = initTextureUVCoordinateSet()
  self.useFixedTexture = false
  if dir == 1:
    self.flipFace[1] = 1
  elif dir == 3:
    self.flipFace[1] = 2
  elif dir == 2:
    self.flipFace[1] = 3
  discard self.tessellateBlockInWorld(blk, pos, int32(dir))
  true

proc tessellateCauldronInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: uint8): bool {.impl: "blocktessellator_tessellateCauldronInWorld".} =
  let graphics = BlockGraphics.mBlocks[blk.blockId.value]
  let t = self.tessellator
  let p = initVec3(pos)
  if self.renderLayer == 3:
    let side = graphics.getTexture(pos, 2, 0)
    let top = graphics.getTexture(pos, 1, 0)
    let bottom = graphics.getTexture(pos, 0, 0)
    let inner = graphics.getTexture(pos, 3, 0)
    let flipped = side.getFlippedHorizontal()
    if not self.useForcedData:
      self.lightTex1(self.cache.getLightColor(pos))
    t.color(1.0'f32, 1.0'f32, 1.0'f32, 1.0'f32)
    self.currentShape.set(Vec3(x: 0.125'f32, y: 0.1875'f32, z: 0.125'f32), Vec3(x: 0.875'f32, y: 0.25'f32, z: 0.875'f32))
    self.renderFaceUp(blk, p, inner)
    self.currentShape.set(Vec3(x: 0.0'f32, y: 0.1875'f32, z: 0.0'f32), Vec3(x: 1.0'f32, y: 0.25'f32, z: 1.0'f32))
    self.renderFaceDown(blk, p, inner)
    self.currentShape.set(Vec3(x: 0.0'f32, y: 0.1875'f32, z: 0.0'f32), Vec3(x: 1.0'f32, y: 1.0'f32, z: 1.0'f32))
    self.renderNorth(blk, p, side)
    self.renderSouth(blk, p, side)
    self.renderEast(blk, p, side)
    self.renderWest(blk, p, side)
    self.currentShape.set(Vec3(x: 0.0'f32, y: 0.1875'f32, z: 0.0'f32), Vec3(x: 1.0'f32, y: 1.0'f32, z: 0.125'f32))
    self.renderFaceUp(blk, p, top)
    self.renderSouth(blk, p, side)
    self.currentShape.set(Vec3(x: 0.875'f32, y: 0.1875'f32, z: 0.0'f32), Vec3(x: 1.0'f32, y: 1.0'f32, z: 1.0'f32))
    self.renderFaceUp(blk, p, top)
    self.renderWest(blk, p, side)
    self.currentShape.set(Vec3(x: 0.0'f32, y: 0.1875'f32, z: 0.875'f32), Vec3(x: 1.0'f32, y: 1.0'f32, z: 1.0'f32))
    self.renderFaceUp(blk, p, top)
    self.renderNorth(blk, p, side)
    self.currentShape.set(Vec3(x: 0.0'f32, y: 0.1875'f32, z: 0.0'f32), Vec3(x: 0.125'f32, y: 1.0'f32, z: 1.0'f32))
    self.renderFaceUp(blk, p, top)
    self.renderEast(blk, p, side)
    self.currentShape.set(Vec3(x: 0.0'f32, y: 0.0'f32, z: 0.0'f32), Vec3(x: 0.25'f32, y: 0.1875'f32, z: 0.25'f32))
    self.unk2f = true
    self.renderNorth(blk, p, flipped)
    self.unk2f = false
    self.renderWest(blk, p, side)
    self.currentShape.set(Vec3(x: 0.0'f32, y: 0.0'f32, z: 0.0'f32), Vec3(x: 0.125'f32, y: 0.1875'f32, z: 0.25'f32))
    self.renderSouth(blk, p, side)
    self.renderEast(blk, p, side)
    self.renderFaceDown(blk, p, bottom)
    self.currentShape.set(Vec3(x: 0.125'f32, y: 0.0'f32, z: 0.0'f32), Vec3(x: 0.25'f32, y: 0.1875'f32, z: 0.125'f32))
    self.renderEast(blk, p, side)
    self.renderSouth(blk, p, side)
    self.renderFaceDown(blk, p, bottom)
    self.currentShape.set(Vec3(x: 0.75'f32, y: 0.0'f32, z: 0.0'f32), Vec3(x: 1.0'f32, y: 0.1875'f32, z: 0.25'f32))
    self.unk2f = true
    self.renderNorth(blk, p, flipped)
    self.renderEast(blk, p, flipped)
    self.unk2f = false
    self.currentShape.set(Vec3(x: 0.75'f32, y: 0.0'f32, z: 0.0'f32), Vec3(x: 1.0'f32, y: 0.1875'f32, z: 0.125'f32))
    self.renderWest(blk, p, side)
    self.renderSouth(blk, p, side)
    self.renderFaceDown(blk, p, bottom)
    self.currentShape.set(Vec3(x: 0.875'f32, y: 0.0'f32, z: 0.125'f32), Vec3(x: 1.0'f32, y: 0.1875'f32, z: 0.25'f32))
    self.renderSouth(blk, p, side)
    self.renderWest(blk, p, side)
    self.renderFaceDown(blk, p, bottom)
    self.currentShape.set(Vec3(x: 0.75'f32, y: 0.0'f32, z: 0.75'f32), Vec3(x: 1.0'f32, y: 0.1875'f32, z: 1.0'f32))
    self.renderSouth(blk, p, side)
    self.unk2f = true
    self.renderEast(blk, p, flipped)
    self.unk2f = false
    self.currentShape.set(Vec3(x: 0.875'f32, y: 0.0'f32, z: 0.75'f32), Vec3(x: 1.0'f32, y: 0.1875'f32, z: 1.0'f32))
    self.renderNorth(blk, p, side)
    self.renderWest(blk, p, side)
    self.renderFaceDown(blk, p, bottom)
    self.currentShape.set(Vec3(x: 0.75'f32, y: 0.0'f32, z: 0.875'f32), Vec3(x: 0.875'f32, y: 0.1875'f32, z: 1.0'f32))
    self.renderWest(blk, p, side)
    self.renderNorth(blk, p, side)
    self.renderFaceDown(blk, p, bottom)
    self.currentShape.set(Vec3(x: 0.0'f32, y: 0.0'f32, z: 0.75'f32), Vec3(x: 0.25'f32, y: 0.1875'f32, z: 1.0'f32))
    self.renderSouth(blk, p, side)
    self.renderWest(blk, p, side)
    self.currentShape.set(Vec3(x: 0.0'f32, y: 0.0'f32, z: 0.75'f32), Vec3(x: 0.125'f32, y: 0.1875'f32, z: 1.0'f32))
    self.renderEast(blk, p, side)
    self.renderNorth(blk, p, side)
    self.renderFaceDown(blk, p, bottom)
    self.currentShape.set(Vec3(x: 0.125'f32, y: 0.0'f32, z: 0.875'f32), Vec3(x: 0.25'f32, y: 0.1875'f32, z: 1.0'f32))
    self.renderNorth(blk, p, side)
    self.renderEast(blk, p, side)
    self.renderFaceDown(blk, p, bottom)
  if data == 0:
    return true
  var layer = 1'i32
  var face = 5'i8
  let entity = if self.region != nil: self.region.getBlockEntity(pos) else: nil
  if self.region == nil or entity == nil or not entity.isType(BlockEntityType(0x10)):
    t.color(CauldronBlockEntity.WATER_COLOR)
  else:
    let cauldron = CauldronBlockEntity(entity)
    if cauldron.potionId < 0:
      if not cauldron.unkb4:
        t.color(CauldronBlockEntity.WATER_COLOR)
      else:
        t.color(cauldron.getCustomColor())
        layer = 3
        face = 4
    else:
      t.color(cauldron.getPotionColor())
      layer = 3
      face = 4
  if layer == self.renderLayer:
    let tex = graphics.getTexture(pos, face, 0)
    let level = int32(CauldronBlock.getWaterLevel(data))
    let y = float32(level) * 0.125'f32 + 0.1875'f32
    self.currentShape.set(Vec3(x: 0.125'f32, y: y, z: 0.125'f32), Vec3(x: 0.875'f32, y: y, z: 0.875'f32))
    self.renderFaceUp(blk, p, tex)
  true

proc tessellateHopperInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: int32): bool {.impl: "blocktessellator_tessellateHopperInWorld".} =
  self.lightTex1(self.getLightColor(pos))
  let c = cast[uint32](blk.getColor(data))
  self.tessellator.color(float32((c shr 16) and 0xff) * 0.003921569'f32, float32((c shr 8) and 0xff) * 0.003921569'f32,
    float32(c and 0xff) * 0.003921569'f32, 1.0'f32)
  discard self.tessellateHopperInWorld(blk, pos, data, false)
  true

proc tessellateSlimeBlockInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: int32): bool {.impl: "blocktessellator_tessellateSlimeBlockInWorld".} =
  if self.renderLayer == 1:
    self.currentShape.set(Vec3.ZERO, Vec3.ONE)
  else:
    if self.renderLayer != 3:
      return true
    self.currentShape.set(Vec3(x: 0.1875'f32, y: 0.1875'f32, z: 0.1875'f32),
      Vec3(x: Vec3.ONE.x + -0.1875'f32, y: Vec3.ONE.y + -0.1875'f32, z: -0.1875'f32 + Vec3.ONE.z))
  discard self.tessellateBlockInWorld(blk, pos, data)
  true

proc tessellatePistonInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: int32): bool {.impl: "blocktessellator_tessellatePistonInWorld".} =
  case data and 7
  of 0:
    for i in 2 .. 5:
      self.flipFace[i] = 3
    self.currentShape.set(0.0'f32, 0.25'f32, 0.0'f32, 1.0'f32, 1.0'f32, 1.0'f32)
  of 1:
    self.currentShape.set(0.0'f32, 0.0'f32, 0.0'f32, 1.0'f32, 0.75'f32, 1.0'f32)
  of 2:
    self.flipFace[1] = 3
    self.flipFace[0] = 3
    self.flipFace[5] = 2
    self.flipFace[4] = 1
    self.currentShape.set(0.0'f32, 0.0'f32, 0.0'f32, 1.0'f32, 1.0'f32, 0.75'f32)
  of 3:
    self.flipFace[5] = 1
    self.flipFace[4] = 2
    self.currentShape.set(0.0'f32, 0.0'f32, 0.25'f32, 1.0'f32, 1.0'f32, 1.0'f32)
  of 4:
    self.flipFace[0] = 2
    self.flipFace[1] = 1
    self.flipFace[2] = 2
    self.flipFace[3] = 1
    self.currentShape.set(0.0'f32, 0.0'f32, 0.0'f32, 0.75'f32, 1.0'f32, 1.0'f32)
  of 5:
    self.flipFace[0] = 1
    self.flipFace[1] = 2
    self.flipFace[2] = 1
    self.flipFace[3] = 2
    self.currentShape.set(0.25'f32, 0.0'f32, 0.0'f32, 1.0'f32, 1.0'f32, 1.0'f32)
  else: discard
  discard self.tessellateBlockInWorld(blk, pos, data)
  self.useFixedTexture = false
  true

proc tessellateBeaconInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: int32): bool {.impl: "blocktessellator_tessellateBeaconInWorld".} =
  if self.renderLayer == 9:
    let variant = blk.getVariant(data)
    let top = self.getTexture(pos, blk, 1, variant)
    var bottom = self.getTexture(pos, blk, 0, variant)
    var side = self.getTexture(pos, blk, 2, variant)
    if sameTexture(bottom, top) and sameTexture(top, side):
      bottom = self.getTexture(pos, Block.mObsidian, 1, variant)
      side = self.getTexture(pos, Block.mGlass, 1, variant)
    self.tessellator.color(1.0'f32, 1.0'f32, 1.0'f32, 1.0'f32)
    let p = initVec3(pos)
    self.currentShape.set(Vec3(x: 0.125'f32, y: 0.00625'f32, z: 0.125'f32), Vec3(x: 0.875'f32, y: 0.1875'f32, z: 0.875'f32))
    self.renderFaceDown(blk, p, bottom)
    self.renderFaceUp(blk, p, bottom)
    self.renderNorth(blk, p, bottom)
    self.renderSouth(blk, p, bottom)
    self.renderWest(blk, p, bottom)
    self.renderEast(blk, p, bottom)
    self.currentShape.set(Vec3(x: 0.1875'f32, y: 0.1875'f32, z: 0.1875'f32), Vec3(x: 0.8125'f32, y: 0.875'f32, z: 0.8125'f32))
    self.renderFaceDown(blk, p, top)
    self.renderFaceUp(blk, p, top)
    self.renderNorth(blk, p, top)
    self.renderSouth(blk, p, top)
    self.renderWest(blk, p, top)
    self.renderEast(blk, p, top)
    self.currentShape.set(Vec3.ZERO, Vec3.ONE)
    self.renderFaceDown(blk, p, side)
    self.renderFaceUp(blk, p, side)
    self.renderNorth(blk, p, side)
    self.renderSouth(blk, p, side)
    self.renderWest(blk, p, side)
    self.renderEast(blk, p, side)
  true

proc tessellateChorusPlantInWorld(self: BlockTessellator, blk: ChorusPlantBlock, pos: BlockPos, data: int32): bool {.impl: "blocktessellator_tessellateChorusPlantInWorld".} =
  let region = self.region
  let up = blk.connectsTo(region, pos, BlockPos(x: pos.x, y: pos.y +% 1, z: pos.z))
  let down = blk.connectsTo(region, pos, BlockPos(x: pos.x, y: pos.y -% 1, z: pos.z))
  let north = blk.connectsTo(region, pos, BlockPos(x: pos.x, y: pos.y, z: pos.z -% 1))
  let east = blk.connectsTo(region, pos, BlockPos(x: pos.x +% 1, y: pos.y, z: pos.z))
  let south = blk.connectsTo(region, pos, BlockPos(x: pos.x, y: pos.y, z: pos.z +% 1))
  let west = blk.connectsTo(region, pos, BlockPos(x: pos.x -% 1, y: pos.y, z: pos.z))
  var r = (pos.y +% pos.x +% pos.z) mod 4
  if not (0 < r):
    r = -r
  template box(x0, y0, z0, x1, y1, z1: float32) =
    self.currentShape.set(Vec3(x: x0, y: y0, z: z0), Vec3(x: x1, y: y1, z: z1))
    discard self.tessellateBlockInWorld(blk, pos, data)
  var b2, b1: bool
  if not north:
    if r == 3 or r == 1:
      box(0.25'f32, 0.25'f32, 0.1875'f32, 0.75'f32, 0.75'f32, 0.25'f32)
      b2 = false
    else:
      b2 = true
      if r == 2:
        box(0.3125'f32, 0.3125'f32, 0.125'f32, 0.6875'f32, 0.6875'f32, 0.25'f32)
  else:
    box(0.25'f32, 0.25'f32, 0.0'f32, 0.75'f32, 0.75'f32, 0.25'f32)
    b2 = false
  if not east:
    if r == 2 or r == 0:
      box(0.75'f32, 0.25'f32, 0.25'f32, 0.8125'f32, 0.75'f32, 0.75'f32)
      b1 = b2
    elif r == 1:
      b1 = true
      box(0.75'f32, 0.3125'f32, 0.3125'f32, 0.875'f32, 0.6875'f32, 0.6875'f32)
    else:
      b1 = true
  else:
    box(0.75'f32, 0.25'f32, 0.25'f32, 1.0'f32, 0.75'f32, 0.75'f32)
    b1 = b2
  if not south:
    b2 = true
    if r == 0:
      box(0.3125'f32, 0.3125'f32, 0.75'f32, 0.6875'f32, 0.6875'f32, 0.875'f32)
    elif r == 3 or r == 1:
      box(0.25'f32, 0.25'f32, 0.75'f32, 0.75'f32, 0.75'f32, 0.8125'f32)
      b2 = b1
  else:
    box(0.25'f32, 0.25'f32, 0.75'f32, 0.75'f32, 0.75'f32, 1.0'f32)
    b2 = b1
  if not west:
    if r == 0 or r == 2:
      box(0.1875'f32, 0.25'f32, 0.25'f32, 0.25'f32, 0.75'f32, 0.75'f32)
      b1 = b2
    else:
      b1 = true
      if r == 3:
        box(0.125'f32, 0.3125'f32, 0.3125'f32, 0.25'f32, 0.6875'f32, 0.6875'f32)
  else:
    box(0.0'f32, 0.25'f32, 0.25'f32, 0.25'f32, 0.75'f32, 0.75'f32)
    b1 = b2
  if not up:
    if cast[uint32](r - 1) < 2:
      box(0.25'f32, 0.75'f32, 0.25'f32, 0.75'f32, 0.8125'f32, 0.75'f32)
    elif r == 3:
      b1 = true
      box(0.3125'f32, 0.75'f32, 0.3125'f32, 0.6875'f32, 0.875'f32, 0.6875'f32)
    else:
      b1 = true
  else:
    box(0.25'f32, 0.75'f32, 0.25'f32, 0.75'f32, 1.0'f32, 0.75'f32)
  var center = true
  if not down:
    if r == 2 or r == 0:
      box(0.25'f32, 0.1875'f32, 0.25'f32, 0.75'f32, 0.25'f32, 0.75'f32)
      center = b1
    elif r == 1:
      box(0.3125'f32, 0.125'f32, 0.3125'f32, 0.6875'f32, 0.25'f32, 0.6875'f32)
  else:
    box(0.25'f32, 0.0'f32, 0.25'f32, 0.75'f32, 0.25'f32, 0.75'f32)
    center = b1
  if center:
    box(0.25'f32, 0.25'f32, 0.25'f32, 0.75'f32, 0.75'f32, 0.75'f32)
  true

proc tessellateChorusFlowerInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: int32, a3: bool): bool {.impl: "blocktessellator_tessellateChorusFlowerInWorld".} =
  let dim = 0.125'f32
  let far = 1.0'f32 - dim
  self.currentShape.set(Vec3(x: 0.0'f32, y: dim, z: dim), Vec3(x: 1.0'f32, y: far, z: far))
  if a3:
    self.renderAllFaces(blk, initBlockPos(Vec3.ZERO), data)
    self.currentShape.set(Vec3(x: dim, y: 0.0'f32, z: dim), Vec3(x: far, y: 1.0'f32, z: far))
    self.renderAllFaces(blk, initBlockPos(Vec3.ZERO), data)
    self.currentShape.set(Vec3(x: dim, y: dim, z: 0.0'f32), Vec3(x: far, y: far, z: 1.0'f32))
    self.renderAllFaces(blk, initBlockPos(Vec3.ZERO), data)
  else:
    discard self.tessellateBlockInWorld(blk, pos, data)
    self.currentShape.set(Vec3(x: dim, y: 0.0'f32, z: dim), Vec3(x: far, y: 1.0'f32, z: far))
    discard self.tessellateBlockInWorld(blk, pos, data)
    self.currentShape.set(Vec3(x: dim, y: dim, z: 0.0'f32), Vec3(x: far, y: far, z: 1.0'f32))
    discard self.tessellateBlockInWorld(blk, pos, data)
  true

proc tessellateDragonEgg(self: BlockTessellator, blk: Block, pos: BlockPos, data: int32, a3: bool): bool {.impl: "blocktessellator_tessellateDragonEgg".} =
  for i in 0 .. 7:
    let b = dragonEggBoxes[i]
    self.currentShape.set(initAABB(Vec3(x: b[0], y: b[1], z: b[2]), Vec3(x: b[3], y: b[4], z: b[5])))
    if a3:
      self.renderAllFaces(blk, pos, data)
    else:
      discard self.tessellateBlockInWorld(blk, pos, data)
  true

proc tessellateEndPortalInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: int32): bool {.impl: "blocktessellator_tessellateEndPortalInWorld".} =
  let t = self.tessellator
  if not t.forceTessellateIntercept():
    for k in 0 .. 8:
      let layer = 8 - k
      let alpha = if layer != 8: float32(layer) * 0.125'f32 else: 1.0'f32
      let uv = Vec2(x: endPortalUV[k * 2][0], y: endPortalUV[k * 2][1])
      let color = Color(r: 0.5'f32, g: 1.0'f32, b: 0.5'f32, a: alpha)
      t.tex(uv)
      t.color(color)
      t.vertex(float32(pos.x), float32(pos.y) + 0.75'f32, float32(pos.z))
      t.tex(uv)
      t.color(color)
      t.vertex(float32(pos.x), float32(pos.y) + 0.75'f32, float32(pos.z) + 1.0'f32)
      t.tex(uv)
      t.color(color)
      t.vertex(float32(pos.x) + 1.0'f32, float32(pos.y) + 0.75'f32, float32(pos.z) + 1.0'f32)
      t.tex(uv)
      t.color(color)
      t.vertex(float32(pos.x) + 1.0'f32, float32(pos.y) + 0.75'f32, float32(pos.z))
  else:
    var zi = pos.z mod 3
    if zi < 0:
      zi = zi + 3
    var xi = pos.x mod 3
    if xi < 0:
      xi = xi + 3
    let u0 = float32(xi) * 0.333333343'f32
    let v0 = float32(zi) * 0.333333343'f32
    let u1 = float32(xi + 1) * 0.333333343'f32
    let v1 = float32(zi + 1) * 0.333333343'f32
    t.tex(u0, v0)
    t.vertex(float32(pos.x), float32(pos.y) + 0.75'f32, float32(pos.z))
    t.tex(u0, v1)
    t.vertex(float32(pos.x), float32(pos.y) + 0.75'f32, float32(pos.z) + 1.0'f32)
    t.tex(u1, v1)
    t.vertex(float32(pos.x) + 1.0'f32, float32(pos.y) + 0.75'f32, float32(pos.z) + 1.0'f32)
    t.tex(u1, v0)
    t.vertex(float32(pos.x) + 1.0'f32, float32(pos.y) + 0.75'f32, float32(pos.z))
  true

proc tessellateEndRodInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: uint8): bool {.impl: "blocktessellator_tessellateEndRodInWorld".} =
  if self.renderLayer == 3:
    let uv = BlockGraphics.mBlocks[blk.blockId.value].getTexture(pos, 0, 0)
    self.tessellator.color(1.0'f32, 1.0'f32, 1.0'f32, 1.0'f32)
    case data
    of 0: self.tessellateEndRodDown(pos, uv)
    of 1: self.tessellateEndRodUp(pos, uv)
    of 2: self.tessellateEndRodNorth(pos, uv)
    of 3: self.tessellateEndRodSouth(pos, uv)
    of 4: self.tessellateEndRodWest(pos, uv)
    of 5: self.tessellateEndRodEast(pos, uv)
    else: discard
  true

proc vadd(a, b: Vec3): Vec3 =
  Vec3(x: a.x + b.x, y: a.y + b.y, z: a.z + b.z)

proc tessellateEndGatewayInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: int32): bool {.impl: "blocktessellator_tessellateEndGatewayInWorld".} =
  let t = self.tessellator
  let ux = Vec3.UNIT_X
  let uy = Vec3.UNIT_Y
  let uz = Vec3.UNIT_Z
  var i = 0x10'i32
  var k = 0
  while true:
    var alpha = 1.0'f32
    if i != 0x10:
      alpha = float32(i) * 0.0625'f32
    t.tex(Vec2(x: endPortalUV[k][0], y: endPortalUV[k][1]))
    let p = initVec3(pos)
    t.color(Color(r: 0.5'f32, g: 1.0'f32, b: 0.5'f32, a: alpha))
    t.vertex(vadd(uy, p))
    t.vertex(vadd(vadd(uy, p), uz))
    t.vertex(vadd(vadd(vadd(uy, p), uz), ux))
    t.vertex(vadd(vadd(uy, p), ux))
    t.color(Color(r: 0.5'f32, g: 0.0'f32, b: 0.5'f32, a: alpha))
    t.vertex(p)
    t.vertex(vadd(ux, p))
    t.vertex(vadd(vadd(uz, p), ux))
    t.vertex(vadd(uz, p))
    t.color(Color(r: 0.0'f32, g: 0.5'f32, b: 0.5'f32, a: alpha))
    t.vertex(p)
    t.vertex(vadd(uz, p))
    t.vertex(vadd(vadd(uz, p), uy))
    t.vertex(vadd(uy, p))
    t.color(Color(r: 1.0'f32, g: 0.5'f32, b: 0.5'f32, a: alpha))
    t.vertex(vadd(ux, p))
    t.vertex(vadd(vadd(ux, p), uy))
    t.vertex(vadd(vadd(vadd(ux, p), uz), uy))
    t.vertex(vadd(vadd(ux, p), uz))
    t.color(Color(r: 0.5'f32, g: 0.5'f32, b: 0.0'f32, a: alpha))
    t.vertex(p)
    t.vertex(vadd(uy, p))
    t.vertex(vadd(vadd(ux, p), uy))
    t.vertex(vadd(ux, p))
    t.color(Color(r: 0.5'f32, g: 0.5'f32, b: 1.0'f32, a: alpha))
    t.vertex(vadd(uz, p))
    t.vertex(vadd(vadd(uz, p), ux))
    t.vertex(vadd(vadd(vadd(uz, p), ux), uy))
    t.vertex(vadd(vadd(uz, p), uy))
    i = i -% 1
    k = k + 1
    if i == -1:
      break
  true

proc tessellateFacingBlockInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: int32): bool {.impl: "blocktessellator_tessellateFacingBlockInWorld".} =
  FaceDirectionalBlock(blk).setFaceFlipping(data, addr self.flipFace[0])
  self.tessellateBlockInWorld(blk, pos, data)

proc tessellateCommandBlockInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: int32): bool {.impl: "blocktessellator_tessellateCommandBlockInWorld".} =
  self.setCommandBlockFlip(data)
  discard self.tessellateBlockInWorld(blk, pos, data)
  self.useFixedTexture = false
  true

proc tessellateTerracottaInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: int32): bool {.impl: "blocktessellator_tessellateTerracottaInWorld".} =
  let v = stateValue(blk.getBlockState(BlockStateBlockStates(0xf)), uint32(data and 0xff))
  self.flipFace = terracottaFlip[v]
  self.tessellateBlockInWorld(blk, pos, data)

proc tessellateExtraDataInWorld(self: BlockTessellator, blk: Block, pos: BlockPos): bool {.impl: "blocktessellator_tessellateExtraDataInWorld".} =
  if self.renderLayer == 3:
    return false
  let extra = self.region.getExtraData(pos)
  if extra == 0:
    return false
  let extraBlock = Block.mBlocks[extra and 0xff]
  if extraBlock == nil:
    return false
  if int32(extraBlock.getRenderLayer()) != self.renderLayer:
    return false
  self.renderingExtra = true
  result = self.tessellateInWorld(extraBlock, pos, uint8(extra shr 8), false)
  self.renderingExtra = false

proc tessellateAnvilInWorld(self: BlockTessellator, blk: AnvilBlock, pos: BlockPos): bool {.impl: "blocktessellator_tessellateAnvilInWorldV2".} =
  let data = int32(self.region.getData(pos))
  self.tessellator.color(blk.getColor(data))
  discard self.tessellateAnvilInWorld(blk, pos, data, false)
  true

proc tessellateAnvilInWorld(self: BlockTessellator, blk: AnvilBlock, pos: BlockPos, data: int32, a3: bool): bool {.impl: "blocktessellator_tessellateAnvilInWorldV3".} =
  self.tessellator.color(blk.getColor(data))
  var flips: array[6, int32]
  var swap = false
  case data and 3
  of 0:
    flips[5] = 2
    flips[4] = 1
    flips[1] = 3
    flips[0] = 3
  of 1:
    flips[0] = 1
    flips[1] = 2
    flips[2] = 1
    flips[3] = 2
    swap = true
  of 3:
    flips[0] = 2
    flips[1] = 1
    flips[2] = 2
    flips[3] = 1
    swap = true
  else:
    flips[5] = 1
    flips[4] = 2
  var y = self.tessellateAnvilPiece(blk, pos, AnvilPart(0), 0.0'f32, 0.75'f32, 0.25'f32, 0.75'f32, swap, a3,
    AnvilBlock.getDataForSide(data), addr flips[0], 6)
  y = self.tessellateAnvilPiece(blk, pos, AnvilPart(1), y, 0.5'f32, 0.0625'f32, 0.625'f32, swap, a3,
    AnvilBlock.getDataForSide(data), addr flips[0], 6)
  y = self.tessellateAnvilPiece(blk, pos, AnvilPart(2), y, 0.25'f32, 0.3125'f32, 0.5'f32, swap, a3,
    AnvilBlock.getDataForSide(data), addr flips[0], 6)
  discard self.tessellateAnvilPiece(blk, pos, AnvilPart(3), y, 0.625'f32, cast[float32](0x3ebff2e5'u32), 1.0'f32, swap, a3,
    data, addr flips[0], 6)
  self.currentShape.set(0.0'f32, 0.0'f32, 0.0'f32, 1.0'f32, 1.0'f32, 1.0'f32)
  true

proc tessellateAnvilPiece(self: BlockTessellator, blk: AnvilBlock, pos: BlockPos, a2: AnvilPart, a3: float32, a4: float32, a5: float32, a6: float32, a7: bool, a8: bool, a9: int32, a10: ptr int32, a11: int32): float32 {.impl: "blocktessellator_tessellateAnvilPiece".} =
  var sx = a6
  var sz = a4
  if not a7:
    sx = a4
    sz = a6
  let src = cast[ptr UncheckedArray[int32]](a10)
  for i in 0 ..< int(a11):
    self.flipFace[i] = src[i]
  self.currentShape.set(0.5'f32 - sx * 0.5'f32, a3, 0.5'f32 - sz * 0.5'f32, sx * 0.5'f32 + 0.5'f32, a5 + a3,
    sz * 0.5'f32 + 0.5'f32)
  let graphics = BlockGraphics.mBlocks[blk.blockId.value]
  let variant = blk.getVariant(a9)
  if not a8:
    self.forcedData = uint8(a9 and 0xff)
    if int32(a2) == 0 and not self.useFixedTexture:
      self.useFixedTexture = true
      self.fixedTexture = graphics.getTexture(0, 0, 0)
      discard self.tessellateBlockInWorld(blk, pos, a9)
      self.useFixedTexture = false
    else:
      discard self.tessellateBlockInWorld(blk, pos, a9)
  else:
    self.renderFaceDown(blk, initVec3(pos), graphics.getTexture(0, variant, 0))
    self.renderFaceUp(blk, initVec3(pos), graphics.getTexture(int8(ord(int32(a2) != 0)), variant, 0))
    self.renderNorth(blk, initVec3(pos), graphics.getTexture(2, variant, 0))
    self.renderSouth(blk, initVec3(pos), graphics.getTexture(3, variant, 0))
    self.renderWest(blk, initVec3(pos), graphics.getTexture(4, variant, 0))
    self.renderEast(blk, initVec3(pos), graphics.getTexture(5, variant, 0))
  a5 + a3

proc tessellateTorch(self: BlockTessellator, a0: Block, a1: Vec3, a2: float32, a3: float32) {.impl: "blocktessellator_tessellateTorch".} =
  let t = self.tessellator
  var x = a1.x
  let y = a1.y
  var z = a1.z
  let uv = if not self.useFixedTexture: BlockGraphics.mBlocks[a0.blockId.value].getTexture(initBlockPos(a1), 0, a0.getVariant(0))
           else: self.fixedTexture
  let ul = uv.offsetWidth(0.4375'f32, 0.0'f32) + 0.0001'f32
  let ur = uv.offsetWidth(0.5625'f32, 0.0'f32) + -0.0001'f32
  var vTop = uv.offsetHeight(0.375'f32, 0.0'f32) + 0.0001'f32
  var vBot = uv.v1
  let w6 = uv.offsetWidth(0.375'f32, 0.0'f32)
  let w7 = uv.offsetWidth(0.625'f32, 0.0'f32)
  let h8 = uv.offsetHeight(0.3125'f32, 0.0'f32)
  let h9 = uv.offsetHeight(0.125'f32, vTop)
  x = x + 0.5'f32
  z = z + 0.5'f32
  let isTorch = a0.isType(Block.mTorch)
  var tx = a2 * 0.381250024'f32 + x
  let txa = tx + -0.0625'f32
  let ty = y + 0.618749976'f32
  var tz = 0.381250024'f32 * a3 + z
  let tza = tz + -0.0625'f32
  t.vertexUV(txa, ty, tza, ul, vTop)
  tz = tz + 0.0625'f32
  t.vertexUV(txa, ty, tz, ul, h9 + -0.0001'f32)
  tx = tx + 0.0625'f32
  t.vertexUV(tx, ty, tz, ur, h9 + -0.0001'f32)
  t.vertexUV(tx, ty, tza, ur, vTop)
  if not isTorch:
    vTop = 0.0001'f32 + h8
  var topH = 0.618749976'f32
  var ub = ur
  var spread = 0.0'f32
  var ua = ul
  if not isTorch:
    topH = 0.681249976'f32
    ub = w7 + -0.0001'f32
    spread = 0.0625'f32
    ua = w6 + 0.0001'f32
  vBot = vBot + -0.0001'f32
  let dx = a2 * 0.618749976'f32
  let dz = 0.618749976'f32 * a3
  let k = if isTorch: 0.382851541'f32 else: 0.328602523'f32
  z = z + a3 * k
  x = x + a2 * k
  var xl = x + -0.0625'f32
  var xr = x + 0.0625'f32
  let zl = -0.0625'f32 + z
  let zr = z + 0.0625'f32
  let bxr = xr + dx
  let bzr = zr + dz
  t.vertexUV(bxr, y, bzr, ul, vBot)
  let bxl = xl + dx
  t.vertexUV(bxl, y, bzr, ul, vBot)
  let bzl = zl + dz
  t.vertexUV(bxl, y, bzl, ur, vBot)
  t.vertexUV(bxr, y, bzl, ur, vBot)
  let yt = topH + y
  let zls = zl - spread
  t.vertexUV(xl, yt, zls, ua, vTop)
  t.vertexUV(bxl, y, zls + dz, ua, vBot)
  let zrs = zr + spread
  t.vertexUV(bxl, y, dz + zrs, ub, vBot)
  t.vertexUV(xl, yt, zrs, ub, vTop)
  t.vertexUV(xr, yt, zrs, ua, vTop)
  t.vertexUV(bxr, y, dz + zrs, ua, vBot)
  t.vertexUV(bxr, y, zls + dz, ub, vBot)
  t.vertexUV(xr, yt, zls, ub, vTop)
  xl = xl - spread
  t.vertexUV(xl, yt, zr, ua, vTop)
  t.vertexUV(xl + dx, y, bzr, ua, vBot)
  xr = xr + spread
  t.vertexUV(dx + xr, y, bzr, ub, vBot)
  t.vertexUV(xr, yt, zr, ub, vTop)
  t.vertexUV(xr, yt, zl, ua, vTop)
  t.vertexUV(dx + xr, y, bzl, ua, vBot)
  t.vertexUV(xl + dx, y, bzl, ub, vBot)
  t.vertexUV(xl, yt, zl, ub, vTop)

proc tessellateCrossTexture(self: BlockTessellator, uv: TextureUVCoordinateSet, pos: Vec3, a2: bool, blk: Block, a4: float32) {.impl: "blocktessellator_tessellateCrossTexture".} =
  let off = if a2: 0.0001'f32 else: 0.0'f32
  var y = pos.y
  if Block.mTallgrass == blk:
    let bp = initBlockPos(pos)
    y = float32((bp.y *% 0xef88b +% bp.x *% 0x88f9fa +% bp.z) and 3) * -0.0625'f32 + y
  let xa = pos.x + 0.13999999'f32
  let xb = pos.x + 0.86'f32
  let za = 0.13999999'f32 + pos.z
  let zb = pos.z + 0.86'f32
  let t = self.tessellator
  if self.unk1:
    t.normal(Vec3(x: 0.70710677'f32, y: 0.0'f32, z: 0.70710677'f32))
  let xa1 = xa + off
  t.vertexUV(xa1, y + 1.0'f32, za, uv.u0, uv.v0)
  t.vertexUV(xa1, y, za, uv.u0, uv.v1)
  let xb1 = xb + off
  t.vertexUV(xb1, y, zb, uv.u1, uv.v1)
  t.vertexUV(xb1, y + 1.0'f32, zb, uv.u1, uv.v0)
  if self.unk1:
    t.normal(Vec3(x: -0.70710677'f32, y: 0.0'f32, z: 0.70710677'f32))
  t.vertexUV(xa1, y + 1.0'f32, zb, uv.u0, uv.v0)
  t.vertexUV(xa1, y, zb, uv.u0, uv.v1)
  t.vertexUV(xb1, y, za, uv.u1, uv.v1)
  t.vertexUV(xb1, y + 1.0'f32, za, uv.u1, uv.v0)
  if self.unk1:
    t.normal(Vec3(x: -0.70710677'f32, y: 0.0'f32, z: -0.70710677'f32))
  if a2:
    if self.unk1:
      t.normal(Vec3(x: -0.70710677'f32, y: -0.0'f32, z: -0.70710677'f32))
    let xb2 = xb - off
    t.vertexUV(xb2, y + 1.0'f32, zb, uv.u0, uv.v0)
    t.vertexUV(xb2, y, zb, uv.u0, uv.v1)
    let xa2 = xa - off
    t.vertexUV(xa2, y, za, uv.u1, uv.v1)
    t.vertexUV(xa2, y + 1.0'f32, za, uv.u1, uv.v0)
    if self.unk1:
      t.normal(Vec3(x: 0.70710677'f32, y: -0.0'f32, z: -0.70710677'f32))
    t.vertexUV(xb2, y + 1.0'f32, za, uv.u0, uv.v0)
    t.vertexUV(xb2, y, za, uv.u0, uv.v1)
    t.vertexUV(xa2, y, zb, uv.u1, uv.v1)
    t.vertexUV(xa2, 1.0'f32 + y, zb, uv.u1, uv.v0)

proc getBlockColor(self: BlockTessellator, pos: BlockPos, blk: Block): Color {.impl: "blocktessellator_getBlockColor".} =
  let data = self.region.getData(pos)
  result = colorOf(blk.getColor(self.region, pos, data))
  if blk.isSeasonTinted(self.region, pos):
    result.b = 1.0'f32

proc getBlockColor(self: BlockTessellator, pos: BlockPos, blk: Block, data: uint8): Color {.impl: "blocktessellator_getBlockColorV2".} =
  result = colorOf(blk.getColor(self.region, pos, data))
  if blk.isSeasonTinted(self.region, pos):
    result.b = 1.0'f32

proc preparePolyCross(self: BlockTessellator, pos: BlockPos, blk: Block): Vec3 {.impl: "blocktessellator_preparePolyCross".} =
  let data = self.region.getData(pos)
  var color = colorOf(blk.getColor(self.region, pos, data))
  if blk.isSeasonTinted(self.region, pos):
    color.b = 1.0'f32
  color.a = 1.0'f32
  self.tessellator.color(color)
  self.lightTex1(self.getLightColor(pos))
  if Block.mTallgrass == blk or Block.mYellowFlower == blk or Block.mRedFlower == blk:
    blk.randomlyModifyPosition(pos)
  else:
    initVec3(pos)

proc tessellateCrossPolyTexture(self: BlockTessellator, uv: TextureUVCoordinateSet, pos: Vec3, a2: bool, blk: Block) {.impl: "blocktessellator_tessellateCrossPolyTexture".} =
  for angle in [45.0'f32, 135.0'f32]:
    let width = float32(uv.texWidth)
    var hi, lo: float32
    if not (uv.u1 > uv.u0):
      hi = round(uv.u0 * width)
      lo = round(uv.u1 * width)
    else:
      hi = round(uv.u1 * width)
      lo = round(uv.u0 * width)
    BlockTextureTessellator.render(self.tessellator, pos, uv, true, (ftoi(hi) -% ftoi(lo)) and 0xffff, angle,
      Vec3.ZERO, a2, self.unk1, 0.0'f32, false)

proc tessellateStemTexture(self: BlockTessellator, a0: TextureUVCoordinateSet, a1: float32, a2: float32, a3: float32, a4: float32) {.impl: "blocktessellator_tessellateStemTexture".} =
  let t = self.tessellator
  let u1 = a0.u1
  let u0 = a0.u0
  let v0 = a0.v0
  let v1 = a0.offsetHeight(a1, 0.0'f32) + -0.0001'f32
  let xa = a2 + 0.0500000119'f32
  let xb = a2 + 0.95'f32
  let za = 0.0500000119'f32 + a4
  let zb = a4 + 0.95'f32
  let yt = a1 + a3
  t.vertexUV(xa, yt, za, u0, v0)
  t.vertexUV(xa, a3, za, u0, v1)
  t.vertexUV(xb, a3, zb, u1, v1)
  t.vertexUV(xb, yt, zb, u1, v0)
  t.vertexUV(xb, yt, zb, u1, v0)
  t.vertexUV(xb, a3, zb, u1, v1)
  t.vertexUV(xa, a3, za, u0, v1)
  t.vertexUV(xa, yt, za, u0, v0)
  t.vertexUV(xa, yt, zb, u0, v0)
  t.vertexUV(xa, a3, zb, u0, v1)
  t.vertexUV(xb, a3, za, u1, v1)
  t.vertexUV(xb, yt, za, u1, v0)
  t.vertexUV(xb, yt, za, u1, v0)
  t.vertexUV(xb, a3, za, u1, v1)
  t.vertexUV(xa, a3, zb, u0, v1)
  t.vertexUV(xa, yt, zb, u0, v0)

proc tessellateStemDirTexture(self: BlockTessellator, a0: TextureUVCoordinateSet, a1: int32, a2: float32, a3: Vec3) {.impl: "blocktessellator_tessellateStemDirTexture".} =
  let t = self.tessellator
  var ua = a0.u0
  var ub = a0.u1
  let v0 = a0.v0
  let v1 = a0.v1
  var x = a3.x
  let z = a3.z
  if ((a1 + 1) div 2) mod 2 == 1:
    ua = a0.u1
    ub = a0.u0
  if a1 < 2:
    let xb = 1.0'f32 + x
    let zz = z + 0.5'f32
    t.vertexUV(x, a3.y + a2, zz, ua, v0)
    t.vertexUV(x, a3.y, zz, ua, v1)
    t.vertexUV(xb, a3.y, zz, ub, v1)
    t.vertexUV(xb, a3.y + a2, zz, ub, v0)
    t.vertexUV(xb, a3.y + a2, zz, ub, v0)
    t.vertexUV(xb, a3.y, zz, ub, v1)
    t.vertexUV(x, a3.y, zz, ua, v1)
    t.vertexUV(x, a2 + a3.y, zz, ua, v0)
  else:
    x = x + 0.5'f32
    let zb = 1.0'f32 + z
    t.vertexUV(x, a3.y + a2, zb, ua, v0)
    t.vertexUV(x, a3.y, zb, ua, v1)
    t.vertexUV(x, a3.y, z, ub, v1)
    t.vertexUV(x, a3.y + a2, z, ub, v0)
    t.vertexUV(x, a3.y + a2, z, ub, v0)
    t.vertexUV(x, a3.y, z, ub, v1)
    t.vertexUV(x, a3.y, zb, ua, v1)
    t.vertexUV(x, a2 + a3.y, zb, ua, v0)

proc findDepth(self: BlockTessellator, pos: BlockPos, height: float32): float32 {.impl: "blocktessellator_findDepth".} =
  var p = pos
  var depth = 0.0'f32
  if p.y > 0:
    while true:
      let material = self.region.getBlock(p).getMaterial()
      if material.isType(MaterialType(0)):
        depth = depth + 1.0'f32
      elif not material.isType(MaterialType(5)):
        break
      let y = p.y
      p.y = y -% 1
      if depth > 20.0'f32:
        break
      if not (y > 1):
        break
  let v = depth * 0.05'f32 + height
  if v < 1.0'f32: v else: 1.0'f32

proc getLightColorForWater(self: BlockTessellator, pos: BlockPos, fallback: BrightnessPair): BrightnessPair {.impl: "blocktessellator_getLightColorForWater".} =
  if Block.mTranslucency[self.cache.getBlock(pos).blockId.value] <= 0.5'f32:
    fallback
  else:
    self.getLightColor(pos)

proc getWaterHeight(self: BlockTessellator, pos: BlockPos, material: Material): float32 {.impl: "blocktessellator_getWaterHeight".} =
  var sum = 0.0'f32
  var count = 0'i32
  for i in 0'i32 .. 3:
    let p = BlockPos(x: pos.x -% (i and 1), y: pos.y, z: pos.z -% ((i shr 1) and 1))
    if self.region.getMaterial(BlockPos(x: p.x, y: p.y +% 1, z: p.z)).equals(material):
      return 1.0'f32
    let m = self.region.getMaterial(p)
    if not m.equals(material):
      if not m.isSolid():
        sum = sum + 1.0'f32
        count = count +% 1
    else:
      let data = int32(self.getData(p))
      if cast[uint8](uint8(data) - 1) > 6:
        sum = sum + LiquidBlock.getHeightFromData(data) * 10.0'f32
        count = count +% 10
      sum = sum + LiquidBlock.getHeightFromData(data)
      count = count +% 1
  1.0'f32 - sum / float32(count)

proc getData(self: BlockTessellator, pos: BlockPos): uint8 {.impl: "blocktessellator_getData".} =
  if not self.useForcedData:
    self.region.getData(pos)
  else:
    self.forcedData

proc tessellateRowTexture(self: BlockTessellator, a0: TextureUVCoordinateSet, a1: float32, a2: float32, a3: float32) {.impl: "blocktessellator_tessellateRowTexture".} =
  let t = self.tessellator
  let xa = a1 + 0.25'f32
  let xb = a1 + 0.75'f32
  let z1 = a3 + 1.0'f32
  let y1 = a2 + 1.0'f32
  let u1 = a0.u1
  let u0 = a0.u0
  let v0 = a0.v0
  let v1 = a0.v1
  t.vertexUV(xa, y1, a3, u0, v0)
  t.vertexUV(xa, a2, a3, u0, v1)
  t.vertexUV(xa, a2, z1, u1, v1)
  t.vertexUV(xa, y1, z1, u1, v0)
  t.vertexUV(xb, y1, z1, u0, v0)
  t.vertexUV(xb, a2, z1, u0, v1)
  t.vertexUV(xb, a2, a3, u1, v1)
  t.vertexUV(xb, y1, a3, u1, v0)
  let x1 = 1.0'f32 + a1
  let za = 0.25'f32 + a3
  let zb = a3 + 0.75'f32
  t.vertexUV(a1, y1, za, u0, v0)
  t.vertexUV(a1, a2, za, u0, v1)
  t.vertexUV(x1, a2, za, u1, v1)
  t.vertexUV(x1, y1, za, u1, v0)
  t.vertexUV(x1, y1, zb, u0, v0)
  t.vertexUV(x1, a2, zb, u0, v1)
  t.vertexUV(a1, a2, zb, u1, v1)
  t.vertexUV(a1, y1, zb, u1, v0)

proc clearFlipFace(self: BlockTessellator) {.impl: "blocktessellator_clearFlipFace".} =
  for i in 0 .. 5:
    self.flipFace[i] = 0

proc randomizeFaceDirection(self: BlockTessellator, blk: Block, face: int8, pos: BlockPos) {.impl: "blocktessellator_randomizeFaceDirection".} =
  if not self.useForcedData:
    if BlockGraphics.mBlocks[blk.blockId.value].isTextureIsotropic(face) and self.flipFace[face] == 0:
      self.flipFace[face] = int32((cast[uint32](pos.randomSeed()) shr 24) and 3)

proc renderAll(self: BlockTessellator, blk: Block, pos: Vec3, uv: TextureUVCoordinateSet) {.impl: "blocktessellator_renderAll".} =
  self.renderFaceDown(blk, pos, uv)
  self.renderFaceUp(blk, pos, uv)
  self.renderNorth(blk, pos, uv)
  self.renderSouth(blk, pos, uv)
  self.renderWest(blk, pos, uv)
  self.renderEast(blk, pos, uv)

proc appendTessellatedBlock(self: BlockTessellator, fullBlock: FullBlock) {.impl: "blocktessellator_appendTessellatedBlock".} =
  let blk = Block.mBlocks[fullBlock.id.value]
  let graphics = BlockGraphics.mBlocks[fullBlock.id.value]
  for i in 0 .. 5:
    self.flipFace[i] = 0
  self.unk1 = true
  self.unk36 = false
  let shape = int32(BlockGraphics.mBlocks[blk.blockId.value].getBlockShape())
  self.currentShape = blk.getVisualShape(fullBlock.data, self.currentShape, false)
  let variant = blk.getVariant(int32(fullBlock.data))
  let t = self.tessellator
  template carriedCube() =
    self.renderFaceDown(blk, Vec3.ZERO, graphics.getCarriedTexture(0, variant, 0))
    self.renderFaceUp(blk, Vec3.ZERO, graphics.getCarriedTexture(1, variant, 0))
    self.renderNorth(blk, Vec3.ZERO, graphics.getCarriedTexture(2, variant, 0))
    self.renderSouth(blk, Vec3.ZERO, graphics.getCarriedTexture(3, variant, 0))
    self.renderWest(blk, Vec3.ZERO, graphics.getCarriedTexture(4, variant, 0))
    self.renderEast(blk, Vec3.ZERO, graphics.getCarriedTexture(5, variant, 0))
  template plainCube(tex: TextureUVCoordinateSet) =
    self.renderFaceDown(blk, Vec3.ZERO, tex)
    self.renderFaceUp(blk, Vec3.ZERO, tex)
    self.renderNorth(blk, Vec3.ZERO, tex)
    self.renderSouth(blk, Vec3.ZERO, tex)
    self.renderWest(blk, Vec3.ZERO, tex)
    self.renderEast(blk, Vec3.ZERO, tex)
  template centerOffset() =
    var centered = self.currentShape
    centered.centerAt(Vec3.ZERO)
    t.setOffset(centered.min)
  template fixedOr(tex: TextureUVCoordinateSet): TextureUVCoordinateSet =
    (if not self.useFixedTexture: tex else: self.fixedTexture)
  var restore = false
  block body:
    if blk.isType(Block.mWoodButton) or blk.isType(Block.mStoneButton):
      t.begin(0x18)
      carriedCube()
      t.setOffset(Vec3.ZERO)
      break body
    case shape
    of 0, 0x1f, 0x43, 0x4c, 0x54:
      centerOffset()
      t.begin(0x18)
      carriedCube()
      t.setOffset(Vec3.ZERO)
    of 1:
      t.begin(8)
      self.tessellateCrossTexture(fixedOr(graphics.getTexture(0, variant, 0)), Vec3(x: -0.5'f32, y: -0.5'f32, z: -0.5'f32),
        true, blk, 0.0'f32)
    of 6:
      t.begin(0)
      t.normal(0.0'f32, -1.0'f32, 0.0'f32)
      self.tessellateRowTexture(fixedOr(graphics.getTexture(0, variant, 0)), -0.5'f32, -0.5'f32, -0.5'f32)
    of 10:
      t.addOffset(-0.5'f32, -0.5'f32, -0.5'f32)
      t.begin(0x30)
      for i in 0 .. 1:
        if i == 0:
          self.currentShape.set(0.0'f32, 0.0'f32, 0.0'f32, 1.0'f32, 1.0'f32, 0.5'f32)
        else:
          self.currentShape.set(0.0'f32, 0.0'f32, 0.5'f32, 1.0'f32, 0.5'f32, 1.0'f32)
        self.renderFaceDown(blk, Vec3.ZERO, graphics.getTexture(0, 0, 0))
        self.renderFaceUp(blk, Vec3.ZERO, graphics.getTexture(1, 0, 0))
        self.renderNorth(blk, Vec3.ZERO, graphics.getTexture(2, 0, 0))
        self.renderSouth(blk, Vec3.ZERO, graphics.getTexture(3, 0, 0))
        self.renderWest(blk, Vec3.ZERO, graphics.getTexture(4, 0, 0))
        self.renderEast(blk, Vec3.ZERO, graphics.getTexture(5, 0, 0))
      restore = true
    of 0xb:
      t.addOffset(-0.5'f32, -0.5'f32, -0.5'f32)
      let saved = t.getOffset()
      t.begin(0x60)
      let side = graphics.getTexture(3, variant, 0)
      let flipped = side.getFlippedVertically()
      template shifted(v: Vec3) =
        self.currentShape.move(v)
        t.addOffset(Vec3(x: -v.x, y: -v.y, z: -v.z))
      template post(z0, z1, dz: float32) =
        self.currentShape.set(0.375'f32, 0.0'f32, z0, 0.625'f32, 1.0'f32, z1)
        self.renderSouth(blk, Vec3.ZERO, graphics.getTexture(3, variant, 0))
        self.renderNorth(blk, Vec3.ZERO, graphics.getTexture(2, variant, 0))
        shifted(Vec3(x: 0.0'f32, y: 0.0'f32, z: dz))
        self.renderFaceDown(blk, Vec3.ZERO, graphics.getTexture(0, variant, 0))
        self.renderFaceUp(blk, Vec3.ZERO, graphics.getTexture(1, variant, 0))
        self.renderWest(blk, Vec3.ZERO, graphics.getTexture(4, variant, 0))
        self.renderEast(blk, Vec3.ZERO, graphics.getTexture(5, variant, 0))
        t.setOffset(saved)
      template bar(y0, z0, y1, z1, dz: float32, north: bool) =
        self.currentShape.set(0.4375'f32, y0, z0, 0.5625'f32, y1, z1)
        shifted(Vec3(x: 0.0'f32, y: 0.125'f32, z: dz))
        self.renderFaceDown(blk, Vec3.ZERO, graphics.getTexture(0, variant, 0))
        self.renderFaceUp(blk, Vec3.ZERO, graphics.getTexture(1, variant, 0))
        if north:
          self.renderNorth(blk, Vec3.ZERO, graphics.getTexture(2, variant, 0))
        else:
          self.renderSouth(blk, Vec3.ZERO, graphics.getTexture(2, variant, 0))
        self.renderWest(blk, Vec3.ZERO, side)
        self.renderEast(blk, Vec3.ZERO, flipped)
      post(0.0'f32, 0.25'f32, 0.375'f32)
      post(0.75'f32, 1.0'f32, -0.375'f32)
      self.flipFace[5] = 3
      bar(0.8125'f32, -0.125'f32, 0.9375'f32, 0.5'f32, 0.375'f32, true)
      t.setOffset(saved)
      bar(0.8125'f32, 0.5'f32, 0.9375'f32, 1.125'f32, -0.375'f32, false)
      t.setOffset(saved)
      bar(0.3125'f32, -0.125'f32, 0.4375'f32, 0.5'f32, 0.375'f32, true)
      t.setOffset(saved)
      bar(0.3125'f32, 0.5'f32, 0.4375'f32, 1.125'f32, -0.375'f32, false)
      t.setOffset(0.0'f32, 0.0'f32, 0.0'f32)
      self.flipFace[5] = 0
    of 0xd:
      t.setOffset(-0.5'f32, -0.5'f32, -0.5'f32)
      t.begin(0x18)
      self.renderFaceDown(blk, Vec3.ZERO, graphics.getTexture(0, 0, 0))
      self.renderFaceUp(blk, Vec3.ZERO, graphics.getTexture(1, 0, 0))
      t.addOffset(0.0'f32, 0.0'f32, 0.0625'f32)
      self.renderNorth(blk, Vec3.ZERO, graphics.getTexture(2, 0, 0))
      t.addOffset(0.0'f32, 0.0'f32, -0.0625'f32)
      t.addOffset(0.0'f32, 0.0'f32, -0.0625'f32)
      self.renderSouth(blk, Vec3.ZERO, graphics.getTexture(3, 0, 0))
      t.addOffset(0.0'f32, 0.0'f32, 0.0625'f32)
      t.addOffset(0.0625'f32, 0.0'f32, 0.0'f32)
      self.renderWest(blk, Vec3.ZERO, graphics.getTexture(4, 0, 0))
      t.addOffset(-0.0625'f32, 0.0'f32, 0.0'f32)
      t.addOffset(-0.0625'f32, 0.0'f32, 0.0'f32)
      self.renderEast(blk, Vec3.ZERO, graphics.getTexture(5, 0, 0))
      t.addOffset(0.0625'f32, 0.0'f32, 0.0'f32)
      t.setOffset(0.0'f32, 0.0'f32, 0.0'f32)
    of 0x13:
      t.begin(8)
      self.tessellateStemTexture(fixedOr(graphics.getTexture(0, 0, 0)), self.currentShape.max.y, -0.5'f32, -0.5'f32,
        -0.5'f32)
    of 0x15:
      t.addOffset(-0.5'f32, -0.5'f32, -0.5'f32)
      t.begin(0x48)
      for i in 0 .. 2:
        if i == 0:
          self.currentShape.set(0.4375'f32, 0.3'f32, 0.0'f32, 0.5625'f32, 1.0'f32, 0.125'f32)
        elif i == 1:
          self.currentShape.set(0.4375'f32, 0.3'f32, 0.875'f32, 0.5625'f32, 1.0'f32, 1.0'f32)
        else:
          self.currentShape.set(0.4375'f32, 0.5'f32, 0.125'f32, 0.5625'f32, 0.9375'f32, 0.875'f32)
        self.renderFaceUp(blk, Vec3.ZERO, graphics.getTexture(1, 0, 0))
        self.renderFaceDown(blk, Vec3.ZERO, graphics.getTexture(0, 0, 0))
        self.renderNorth(blk, Vec3.ZERO, graphics.getTexture(2, 0, 0))
        self.renderSouth(blk, Vec3.ZERO, graphics.getTexture(3, 0, 0))
        self.renderWest(blk, Vec3.ZERO, graphics.getTexture(4, 0, 0))
        self.renderEast(blk, Vec3.ZERO, graphics.getTexture(5, 0, 0))
      restore = true
    of 0x1a:
      self.useForcedData = true
      self.forcedData = fullBlock.data
      let hasEye = EndPortalFrameBlock.hasEye(int32(fullBlock.data))
      t.setOffset(-0.5'f32, -0.5'f32, -0.5'f32)
      t.begin(McePrimitiveMode(1), if hasEye: 0x30 else: 0x18)
      discard self.tessellateEndPortalFrameInWorld(EndPortalFrameBlock(blk), BlockPos.ZERO, fullBlock.data)
      self.useForcedData = false
      t.setOffset(Vec3.ZERO)
    of 0x20:
      t.begin(0x60)
      let postWidth = WallBlock.POST_WIDTH
      let wallWidth = WallBlock.WALL_WIDTH
      let postHeight = WallBlock.POST_HEIGHT
      let wallHeight = WallBlock.WALL_HEIGHT
      for i in 0 .. 3:
        var x0 = 0.5'f32 - wallWidth
        var x1 = wallWidth + 0.5'f32
        var height = wallHeight
        var z0, z1: float32
        if i == 2:
          z1 = 0.5'f32
          z0 = postWidth
        elif i == 1:
          z0 = 0.5'f32
          z1 = 1.0'f32 - postWidth
        else:
          if i == 0:
            z0 = 1.0'f32 - postWidth
            z1 = postWidth + 1.0'f32
          else:
            z0 = -postWidth
            z1 = postWidth
          x0 = 0.5'f32 - postWidth
          x1 = postWidth + 0.5'f32
          height = postHeight
        self.currentShape.set(x0, 0.0'f32, z0, x1, height, z1)
        self.renderAllFaces(blk, initBlockPos(Vec3.ZERO), variant)
    of 0x2b:
      t.begin(0)
      self.useForcedData = true
      t.addOffset(-0.5'f32, -0.5'f32, -0.5'f32)
      discard self.tessellateAnvilInWorld(AnvilBlock(blk), BlockPos.ZERO, int32(fullBlock.data), true)
      t.addOffset(0.5'f32, 0.5'f32, 0.5'f32)
      self.useForcedData = false
    of 0x30:
      t.begin(0)
      self.useForcedData = true
      t.addOffset(-0.5'f32, -0.5'f32, -0.5'f32)
      discard self.tessellateStructureVoidInWorld(blk, BlockPos.ZERO, int32(fullBlock.data), true)
      t.addOffset(0.5'f32, 0.5'f32, 0.5'f32)
      t.resetScale()
      self.useForcedData = false
    of 0x41:
      let tex = graphics.getTexture(0, variant, 0)
      let info = BlockTextureTessellator.getTessellatedTexturesInfo(tex.sourceFile)
      t.begin(int32(info.len) *% 8)
      self.tessellateCrossPolyTexture(tex, Vec3(x: -0.5'f32, y: -0.5'f32, z: -0.5'f32), true, blk)
    of 0x44:
      t.setOffset(-0.5'f32, -0.5'f32, -0.5'f32)
      t.begin(0x18)
      carriedCube()
      t.setOffset(Vec3.ZERO)
    of 0x4a:
      t.begin(0)
      t.addOffset(-0.5'f32, -0.5'f32, -0.5'f32)
      discard self.tessellateHopperInWorld(blk, BlockPos.ZERO, 0, true)
      restore = true
    of 0x4b:
      centerOffset()
      let saved = self.currentShape
      self.currentShape.set(Vec3(x: 0.1875'f32, y: 0.1875'f32, z: 0.1875'f32),
        Vec3(x: Vec3.ONE.x + -0.1875'f32, y: Vec3.ONE.y + -0.1875'f32, z: -0.1875'f32 + Vec3.ONE.z))
      t.color(1.0'f32, 1.0'f32, 1.0'f32, 1.0'f32)
      t.begin(0x30)
      carriedCube()
      self.currentShape = saved
      t.color(1.0'f32, 1.0'f32, 1.0'f32, 0.25'f32)
      carriedCube()
      t.setOffset(Vec3.ZERO)
    of 0x4d:
      t.addOffset(-0.5'f32, -0.5'f32, -0.5'f32)
      let core = graphics.getTexture(1, variant, 0)
      var base = graphics.getTexture(0, variant, 0)
      var glass = graphics.getTexture(2, variant, 0)
      if sameTexture(base, core) and sameTexture(core, glass):
        base = BlockGraphics.mBlocks[Block.mObsidian.blockId.value].getTexture(1, variant, 0)
        glass = BlockGraphics.mBlocks[Block.mGlass.blockId.value].getTexture(1, variant, 0)
      t.color(1.0'f32, 1.0'f32, 1.0'f32, 1.0'f32)
      self.currentShape.set(Vec3(x: 0.125'f32, y: 0.00625'f32, z: 0.125'f32), Vec3(x: 0.875'f32, y: 0.1875'f32, z: 0.875'f32))
      plainCube(base)
      self.currentShape.set(Vec3(x: 0.1875'f32, y: 0.1875'f32, z: 0.1875'f32),
        Vec3(x: 0.8125'f32, y: 0.875'f32, z: 0.8125'f32))
      plainCube(core)
      self.currentShape.set(Vec3.ZERO, Vec3.ONE)
      plainCube(glass)
      restore = true
    of 0x4e, 0x4f:
      t.addOffset(-0.5'f32, -0.5'f32, -0.5'f32)
      discard self.tessellateChorusFlowerInWorld(blk, initBlockPos(Vec3.ZERO), variant, true)
      restore = true
    of 0x51:
      t.addOffset(-0.5'f32, -0.5'f32, -0.5'f32)
      self.tessellateEndRodAppended(blk, graphics)
      restore = true
    of 0x2c:
      t.addOffset(-0.5'f32, -0.5'f32, -0.5'f32)
      discard self.tessellateDragonEgg(blk, BlockPos.ZERO, 0, true)
      restore = true
    of 0x55:
      t.setOffset(-0.5'f32, -0.5'f32, -0.5'f32)
      let facing = if fullBlock.data == 1: 4'i32 elif fullBlock.data == 2: 2'i32 else: 3'i32
      case facing
      of 2:
        self.flipFace[5] = 2
        self.flipFace[4] = 2
      of 3:
        self.flipFace[1] = 3
        self.flipFace[0] = 3
        self.flipFace[5] = 1
        self.flipFace[4] = 1
      else:
        self.flipFace[0] = 1
        self.flipFace[1] = 2
        self.flipFace[2] = 2
        self.flipFace[3] = 2
      t.begin(0x18)
      template mapped(face: int8): TextureUVCoordinateSet =
        BlockGraphics.mBlocks[blk.blockId.value].getTexture(cast[int8](blk.getMappedFace(face, facing)),
          blk.getVariant(facing), 0)
      self.renderFaceDown(blk, Vec3.ZERO, mapped(0))
      self.renderFaceUp(blk, Vec3.ZERO, mapped(1))
      self.renderNorth(blk, Vec3.ZERO, mapped(2))
      self.renderSouth(blk, Vec3.ZERO, mapped(3))
      self.renderWest(blk, Vec3.ZERO, mapped(4))
      self.renderEast(blk, Vec3.ZERO, mapped(5))
      for i in 0 .. 5:
        self.flipFace[i] = 0
      t.setOffset(Vec3.ZERO)
    of 0x56:
      self.flipFace[0] = 2
      self.flipFace[1] = 2
      self.flipFace[2] = 3
      self.flipFace[3] = 0
      self.flipFace[4] = 1
      self.flipFace[5] = 1
      centerOffset()
      t.begin(0x18)
      carriedCube()
      t.setOffset(Vec3.ZERO)
    else:
      discard
  if restore:
    t.addOffset(0.5'f32, 0.5'f32, 0.5'f32)
  self.unk1 = false

proc renderAllFaces(self: BlockTessellator, blk: Block, pos: BlockPos, data: int32) {.impl: "blocktessellator_renderAllFaces".} =
  let graphics = BlockGraphics.mBlocks[blk.blockId.value]
  self.renderFaceUp(blk, initVec3(pos), graphics.getTexture(1, data, 0))
  self.renderFaceDown(blk, initVec3(pos), graphics.getTexture(0, data, 0))
  self.renderNorth(blk, initVec3(pos), graphics.getTexture(2, data, 0))
  self.renderSouth(blk, initVec3(pos), graphics.getTexture(3, data, 0))
  self.renderWest(blk, initVec3(pos), graphics.getTexture(4, data, 0))
  self.renderEast(blk, initVec3(pos), graphics.getTexture(5, data, 0))

proc tessellateHopperInWorld(self: BlockTessellator, blk: Block, pos: BlockPos, data: int32, a3: bool): bool {.impl: "blocktessellator_tessellateHopperInWorldV2".} =
  let graphics = BlockGraphics.mBlocks[blk.blockId.value]
  let variant = blk.getVariant(data)
  let side = graphics.getTexture(2, 0, 0)
  let inner = graphics.getTexture(0, 0, 0)
  let p = if a3: Vec3.ZERO else: initVec3(pos)
  self.currentShape.set(0.0'f32, 0.625'f32, 0.12375'f32, 1.0'f32, 1.0'f32, 0.87625'f32)
  self.renderEast(blk, Vec3(x: p.x + -0.87625'f32, y: p.y, z: p.z), side)
  self.renderWest(blk, Vec3(x: p.x + 0.87625'f32, y: p.y, z: p.z), side)
  self.currentShape.set(0.12375'f32, 0.625'f32, 0.0'f32, 0.87625'f32, 1.0'f32, 1.0'f32)
  self.renderSouth(blk, Vec3(x: p.x, y: p.y, z: -0.87625'f32 + p.z), side)
  self.renderNorth(blk, Vec3(x: p.x, y: p.y, z: 0.87625'f32 + p.z), side)
  self.currentShape.set(0.12375'f32, 0.625'f32, 0.12375'f32, 0.87625'f32, 1.0'f32, 0.87625'f32)
  self.renderFaceUp(blk, Vec3(x: p.x, y: p.y + -0.374'f32, z: p.z), inner)
  self.currentShape.set(0.0'f32, 0.625'f32, 0.0'f32, 1.0'f32, 1.0'f32, 1.0'f32)
  if a3:
    self.renderFaceDown(blk, Vec3.ZERO, graphics.getTexture(0, variant, 0))
    self.renderFaceUp(blk, Vec3.ZERO, graphics.getTexture(1, variant, 0))
    self.renderNorth(blk, Vec3.ZERO, graphics.getTexture(2, variant, 0))
    self.renderSouth(blk, Vec3.ZERO, graphics.getTexture(3, variant, 0))
    self.renderWest(blk, Vec3.ZERO, graphics.getTexture(4, variant, 0))
    self.renderEast(blk, Vec3.ZERO, graphics.getTexture(5, variant, 0))
  else:
    discard self.tessellateBlockInWorld(blk, pos, data)
  self.fixedTexture = side
  self.currentShape.set(0.25'f32, 0.25'f32, 0.25'f32, 0.75'f32, 0.622'f32, 0.75'f32)
  if a3:
    self.renderEast(blk, Vec3.ZERO, side)
    self.renderWest(blk, Vec3.ZERO, side)
    self.renderSouth(blk, Vec3.ZERO, side)
    self.renderNorth(blk, Vec3.ZERO, side)
    self.renderFaceUp(blk, Vec3.ZERO, side)
    self.renderFaceDown(blk, Vec3.ZERO, side)
  else:
    discard self.tessellateBlockInWorld(blk, pos, data)
    self.fixedTexture = side
    var spout = true
    case int32(HopperBlock.getAttachedFace(data))
    of 0: self.currentShape.set(0.375'f32, 0.0'f32, 0.375'f32, 0.625'f32, 0.25'f32, 0.625'f32)
    of 2: self.currentShape.set(0.375'f32, 0.25'f32, 0.0'f32, 0.625'f32, 0.5'f32, 0.25'f32)
    of 3: self.currentShape.set(0.375'f32, 0.25'f32, 0.75'f32, 0.625'f32, 0.5'f32, 1.0'f32)
    of 4: self.currentShape.set(0.0'f32, 0.25'f32, 0.375'f32, 0.25'f32, 0.5'f32, 0.625'f32)
    of 5: self.currentShape.set(0.75'f32, 0.25'f32, 0.375'f32, 1.0'f32, 0.5'f32, 0.625'f32)
    else: spout = false
    if spout:
      discard self.tessellateBlockInWorld(blk, pos, data)
  self.fixedTexture = initTextureUVCoordinateSet()
  true

proc endRodItem(self: BlockTessellator, blk: Block, graphics: BlockGraphics) =
  let tex = graphics.getTexture(0, 0, 0)
  let origin = initVec3(BlockPos.ZERO)
  self.currentShape.set(Vec3(x: 0.375'f32, y: 0.0'f32, z: 0.375'f32), Vec3(x: 0.625'f32, y: 0.0625'f32, z: 0.625'f32))
  self.renderFaceWithUVs(blk, origin, tex, 0.125'f32, 0.125'f32, 0.375'f32, 0.375'f32, 1)
  self.renderFaceWithUVs(blk, origin, tex, 0.375'f32, 0.375'f32, 0.125'f32, 0.125'f32, 0)
  self.renderFaceWithUVs(blk, origin, tex, 0.125'f32, 0.375'f32, 0.375'f32, 0.4375'f32, 2)
  self.renderFaceWithUVs(blk, origin, tex, 0.125'f32, 0.375'f32, 0.375'f32, 0.4375'f32, 3)
  self.renderFaceWithUVs(blk, origin, tex, 0.125'f32, 0.375'f32, 0.375'f32, 0.4375'f32, 4)
  self.renderFaceWithUVs(blk, origin, tex, 0.125'f32, 0.375'f32, 0.375'f32, 0.4375'f32, 5)
  self.currentShape.set(Vec3(x: 0.4375'f32, y: 0.0625'f32, z: 0.4375'f32), Vec3(x: 0.5625'f32, y: 1.0'f32, z: 0.5625'f32))
  self.renderFaceWithUVs(blk, origin, tex, 0.125'f32, 0.0'f32, 0.25'f32, 0.125'f32, 1)
  self.renderFaceWithUVs(blk, origin, tex, 0.25'f32, 0.125'f32, 0.125'f32, 0.0'f32, 0)
  self.renderFaceWithUVs(blk, origin, tex, 0.0'f32, 0.0'f32, 0.125'f32, 0.9375'f32, 2)
  self.renderFaceWithUVs(blk, origin, tex, 0.0'f32, 0.0'f32, 0.125'f32, 0.9375'f32, 3)
  self.renderFaceWithUVs(blk, origin, tex, 0.0'f32, 0.0'f32, 0.125'f32, 0.9375'f32, 4)
  self.renderFaceWithUVs(blk, origin, tex, 0.0'f32, 0.0'f32, 0.125'f32, 0.9375'f32, 5)

proc tessellateEndRodAppended(self: BlockTessellator, blk: Block, graphics: BlockGraphics) {.impl: "blocktessellator_tessellateEndRodAppended".} =
  let tex = graphics.getTexture(0, 0, 0)
  discard tex
  self.tessellator.color(1.0'f32, 1.0'f32, 1.0'f32, 1.0'f32)
  self.endRodItem(blk, graphics)

proc rotateCommandBlockFaces(self: BlockTessellator, data: int32): bool {.impl: "blocktessellator_rotateCommandBlockFaces".} =
  self.setCommandBlockFlip(data)
  true

proc getMappedTexture(self: BlockTessellator, blk: Block, face: int8, data: int32): TextureUVCoordinateSet {.impl: "blocktessellator_getMappedTexture".} =
  let graphics = BlockGraphics.mBlocks[blk.blockId.value]
  let mapped = cast[int8](uint8(blk.getMappedFace(face, data) and 0xff))
  graphics.getTexture(mapped, blk.getVariant(data), 0)

proc getMeshForBlockInWorld(self: BlockTessellator, fullBlock: FullBlock, pos: var BlockPos, layer: BlockRenderLayer, owner: pointer): ptr MceMesh {.impl: "blocktessellator_getMeshForBlockInWorld".} =
  let key = (uint16(fullBlock.id.value) or (uint16(fullBlock.data) shl 8), int32(layer), pos.x, pos.y, pos.z, cast[int](owner))
  if key in self.inWorldMeshes:
    return addr self.inWorldMeshes.mgetOrPut(key, MceMesh())
  if self.inWorldMeshes.len == 200:
    for mesh in self.inWorldMeshes.mvalues:
      destruct(mesh)
    self.inWorldMeshes.clear()
  self.unk1 = true
  self.unk2d = true
  self.unk2e = false
  let blk = Block.mBlocks[fullBlock.id.value]
  self.currentShape = blk.getVisualShape(fullBlock.data, self.currentShape, false)
  let color = colorOf(blk.getColor(self.region, pos))
  self.cache.reset(self.region, pos)
  self.renderLayer = int32(layer)
  let t = self.tessellator
  t.begin(0)
  t.voidBeginAndEndCalls(true)
  t.color(color)
  if self.unk2d:
    discard self.tessellateInWorld(blk, pos, fullBlock.data, false)
  self.unk2d = false
  self.unk1 = false
  self.unk2e = true
  let mesh = addr self.inWorldMeshes.mgetOrPut(key, MceMesh())
  t.voidBeginAndEndCalls(false)
  mesh[] = t.`end`(nil, false)
  mesh

proc resetCache(self: BlockTessellator, pos: BlockPos, region: BlockSource) {.impl: "blocktessellator_resetCache".} =
  self.cache.reset(region, pos)

proc getMeshForBlock(self: BlockTessellator, fullBlock: FullBlock): ptr MceMesh {.impl: "blocktessellator_getMeshForBlock".} =
  let key = uint32(fullBlock.data and 0xf) or (uint32(fullBlock.id.value) shl 8)
  if key in self.blockMeshes:
    return addr self.blockMeshes.mgetOrPut(key, MceMesh())
  let t = self.tessellator
  t.begin(0)
  t.voidBeginAndEndCalls(true)
  self.appendTessellatedBlock(fullBlock)
  let mesh = addr self.blockMeshes.mgetOrPut(key, MceMesh())
  t.voidBeginAndEndCalls(false)
  mesh[] = t.`end`(nil, false)
  mesh

proc canRender(T: typedesc[BlockTessellator], shape: BlockShape): bool {.impl: "blocktessellator_canRender".} =
  let s = cast[uint32](int32(shape))
  (s - 0x53 < 4) or s == 0x30 or s == 0x51 or s == 0x2c or (s or 1) == 0x4f or (s - 0x4b < 2) or s == 0x1a or
    s == 0x1f or s == 0x16 or s == 0x20 or s == 0x15 or (s or 1) == 0xb or s == 0xd or (s - 0x43 < 2) or s == 0 or
    s == 0x4d or s == 0x2b

proc renderGuiBlock(self: BlockTessellator, fullBlock: FullBlock, texture: MceTexturePtr, a2: float32, a3: float32) {.impl: "blocktessellator_renderGuiBlock".} =
  self.useForcedData = true
  let savedAO = self.unk37
  self.unk37 = false
  self.forcedData = fullBlock.data
  let blk = Block.mBlocks[fullBlock.id.value]
  let graphics = BlockGraphics.mBlocks[fullBlock.id.value]
  let savedNormals = self.unk1
  self.unk1 = false
  self.currentShape = blk.getVisualShape(fullBlock.data, self.currentShape, false)
  let shape = int32(BlockGraphics.mBlocks[fullBlock.id.value].getBlockShape())
  let variant = blk.getVariant(int32(fullBlock.data))
  let emissive = Block.mLightEmission[blk.blockId.value].value != 0
  var shadeZ = if emissive: 1.0'f32 else: 0.5'f32
  var shadeX = if emissive: 1.0'f32 else: 0.73'f32
  for i in 0 .. 5:
    self.flipFace[i] = 0
  let t = self.tessellator
  template gray(v, alpha: float32) =
    t.color(v, v, v, alpha)
  template shadedBox(v: int32, upFirst: bool) =
    gray(a2, a3)
    if upFirst:
      self.renderFaceUp(blk, Vec3.ZERO, graphics.getTexture(1, v, 0))
      self.renderFaceDown(blk, Vec3.ZERO, graphics.getTexture(0, v, 0))
    else:
      self.renderFaceDown(blk, Vec3.ZERO, graphics.getTexture(0, v, 0))
      self.renderFaceUp(blk, Vec3.ZERO, graphics.getTexture(1, v, 0))
    gray(shadeZ, a3)
    self.renderNorth(blk, Vec3.ZERO, graphics.getTexture(2, v, 0))
    self.renderSouth(blk, Vec3.ZERO, graphics.getTexture(3, v, 0))
    gray(shadeX, a3)
    self.renderWest(blk, Vec3.ZERO, graphics.getTexture(4, v, 0))
    self.renderEast(blk, Vec3.ZERO, graphics.getTexture(5, v, 0))
  template carriedCorner(alpha: float32) =
    gray(a2, alpha)
    self.renderFaceUp(blk, Vec3.ZERO, graphics.getCarriedTexture(1, variant, 0))
    gray(shadeZ, alpha)
    self.renderSouth(blk, Vec3.ZERO, graphics.getCarriedTexture(3, variant, 0))
    gray(shadeX, alpha)
    self.renderWest(blk, Vec3.ZERO, graphics.getCarriedTexture(4, variant, 0))
  var draw = true
  case shape
  of 0, 0x16, 0x1f, 0x43, 0x44, 0x4c, 0x53, 0x54:
    let r = Color.WHITE.r * a2
    let g = Color.WHITE.g * a2
    let b = a2 * Color.WHITE.b
    t.begin(McePrimitiveMode(1), 0x18)
    t.color(r, g, b, a3)
    self.renderFaceUp(blk, Vec3.ZERO, graphics.getCarriedTexture(1, variant, 0))
    t.color(r * shadeZ, g * shadeZ, shadeZ * b, a3)
    self.renderSouth(blk, Vec3.ZERO, graphics.getCarriedTexture(3, variant, 0))
    t.color(r * shadeX, g * shadeX, b * shadeX, a3)
    self.renderWest(blk, Vec3.ZERO, graphics.getCarriedTexture(4, variant, 0))
  of 1:
    t.begin(8)
    gray(a2, a3)
    let tex = if not self.useFixedTexture: graphics.getTexture(0, variant, 0) else: self.fixedTexture
    self.tessellateCrossTexture(tex, Vec3(x: -0.5'f32, y: -0.5'f32, z: -0.5'f32), true, blk, 0.0'f32)
  of 10:
    t.begin(0x30)
    shadeZ = shadeZ * a2
    shadeX = shadeX * a2
    for i in 0 .. 1:
      if i == 0:
        self.currentShape.set(0.0'f32, 0.0'f32, 0.0'f32, 1.0'f32, 1.0'f32, 0.5'f32)
      else:
        self.currentShape.set(0.0'f32, 0.0'f32, 0.5'f32, 1.0'f32, 0.5'f32, 1.0'f32)
      shadedBox(0, false)
  of 0xb:
    t.begin(0x60)
    shadeZ = shadeZ * a2
    shadeX = shadeX * a2
    for i in 0 .. 5:
      case i
      of 0: self.currentShape.set(0.375'f32, 0.0'f32, 0.0'f32, 0.625'f32, 1.0'f32, 0.25'f32)
      of 1: self.currentShape.set(0.375'f32, 0.0'f32, 0.75'f32, 0.625'f32, 1.0'f32, 1.0'f32)
      of 2: self.currentShape.set(0.4375'f32, 0.8125'f32, -0.125'f32, 0.5625'f32, 0.9375'f32, 0.5'f32)
      of 3: self.currentShape.set(0.4375'f32, 0.3125'f32, -0.125'f32, 0.5625'f32, 0.4375'f32, 0.5'f32)
      of 4: self.currentShape.set(0.4375'f32, 0.8125'f32, 0.5'f32, 0.5625'f32, 0.9375'f32, 1.125'f32)
      else: self.currentShape.set(0.4375'f32, 0.3125'f32, 0.5'f32, 0.5625'f32, 0.4375'f32, 1.125'f32)
      shadedBox(variant, false)
  of 0xd:
    t.begin(0x18)
    self.currentShape.min = Vec3(x: 0.0625'f32, y: 0.0'f32, z: 0.0625'f32)
    self.currentShape.max = Vec3(x: 0.9375'f32, y: 1.0'f32, z: 0.9375'f32)
    gray(a2, a3)
    self.renderFaceUp(blk, Vec3.ZERO, graphics.getTexture(1, 0, 0))
    shadeZ = shadeZ * a2
    gray(shadeZ, a3)
    self.renderSouth(blk, Vec3.ZERO, graphics.getTexture(3, 0, 0))
    shadeX = shadeX * a2
    gray(shadeX, a3)
    self.renderWest(blk, Vec3.ZERO, graphics.getTexture(4, 0, 0))
  of 0x15:
    t.begin(0x48)
    shadeZ = shadeZ * a2
    shadeX = shadeX * a2
    for i in 0 .. 2:
      if i == 0:
        self.currentShape.set(0.4375'f32, 0.3'f32, 0.0'f32, 0.5625'f32, 1.0'f32, 0.125'f32)
      elif i == 1:
        self.currentShape.set(0.4375'f32, 0.3'f32, 0.875'f32, 0.5625'f32, 1.0'f32, 1.0'f32)
      else:
        self.currentShape.set(0.4375'f32, 0.5'f32, 0.0'f32, 0.5625'f32, 0.9375'f32, 1.0'f32)
      shadedBox(0, true)
  of 0x1a:
    t.begin(McePrimitiveMode(1), if EndPortalFrameBlock.hasEye(int32(fullBlock.data)): 0x30 else: 0x18)
    discard self.tessellateEndPortalFrameInWorld(EndPortalFrameBlock(blk), BlockPos.ZERO, fullBlock.data)
  of 0x20:
    t.begin(0x60)
    let postWidth = WallBlock.POST_WIDTH
    let wallWidth = WallBlock.WALL_WIDTH
    let wallHeight = WallBlock.WALL_HEIGHT
    let postHeight = WallBlock.POST_HEIGHT
    shadeZ = shadeZ * a2
    shadeX = shadeX * a2
    for i in 0 .. 3:
      var z0 = 0.5'f32 - wallWidth
      var z1 = wallWidth + 0.5'f32
      var height = wallHeight
      var x0, x1: float32
      case i
      of 1:
        x0 = 0.5'f32
        x1 = 1.0'f32 - postWidth
      of 2:
        x1 = 0.5'f32
        x0 = postWidth
      else:
        if i == 0:
          x0 = 1.0'f32 - postWidth
          x1 = postWidth + 1.0'f32
        else:
          x0 = -postWidth
          x1 = postWidth
        z0 = 0.5'f32 - postWidth
        height = postHeight
        z1 = postWidth + 0.5'f32
      self.currentShape.set(x0, 0.0'f32, z0, x1, height, z1)
      shadedBox(variant, true)
  of 0x2b:
    t.begin(0x60)
    let state = Block.mAnvil.getBlockState(BlockStateBlockStates(8))
    let data = (uint32(fullBlock.data) shl (((state.endBit + 1) - state.numBits) and 0x1f)) and 0xff
    discard self.tessellateAnvilInWorld(AnvilBlock(blk), BlockPos.ZERO, int32(data), false)
  of 0x4b:
    let saved = self.currentShape
    self.currentShape.set(Vec3(x: 0.1875'f32, y: 0.1875'f32, z: 0.1875'f32),
      Vec3(x: Vec3.ONE.x + -0.1875'f32, y: Vec3.ONE.y + -0.1875'f32, z: -0.1875'f32 + Vec3.ONE.z))
    t.begin(McePrimitiveMode(1), 0x18)
    gray(a2, a3)
    self.renderFaceUp(blk, Vec3.ZERO, graphics.getCarriedTexture(1, variant, 0))
    shadeZ = shadeZ * a2
    gray(shadeZ, a3)
    self.renderSouth(blk, Vec3.ZERO, graphics.getCarriedTexture(3, variant, 0))
    shadeX = shadeX * a2
    gray(shadeX, a3)
    self.renderWest(blk, Vec3.ZERO, graphics.getCarriedTexture(4, variant, 0))
    Tessellator.instance.draw(self.guiMaterial, texture)
    self.currentShape = saved
    t.begin(McePrimitiveMode(1), 0x18)
    carriedCorner(a3 * 0.25'f32)
  of 0x4d:
    t.begin(McePrimitiveMode(1), 0x48)
    self.tessellateBeacon(blk, a2, Vec3.ZERO)
    t.draw(self.guiMaterial, texture)
    draw = false
  of 0x56:
    self.flipFace[3] = 0
    self.flipFace[4] = 1
    self.flipFace[1] = 2
    t.begin(McePrimitiveMode(1), 0x18)
    shadeZ = shadeZ * a2
    shadeX = shadeX * a2
    carriedCorner(a3)
    Tessellator.instance.draw(self.guiMaterial, texture)
    self.flipFace[3] = 0
    self.flipFace[4] = 0
    self.flipFace[1] = 0
    draw = false
  of 0x4e, 0x4f:
    t.begin(0x60)
    shadeZ = shadeZ * a2
    shadeX = shadeX * a2
    let dim = 0.125'f32
    let hi = dim + 1.0'f32
    let lo = 1.0'f32 - dim
    for i in 0 .. 3:
      var x0 = dim
      var y0 = dim
      var z0 = dim
      var x1 = lo
      var y1 = lo
      var z1 = lo
      case i
      of 0:
        z1 = 1.0'f32
        y1 = 1.0'f32
        x1 = 1.0'f32
        z0 = 0.0'f32
        y0 = 0.0'f32
        x0 = 0.0'f32
      of 1:
        y0 = 1.0'f32
        y1 = hi
      of 2:
        x0 = -dim
        x1 = 0.0'f32
      else:
        z0 = 1.0'f32
        z1 = hi
      self.currentShape.set(x0, y0, z0, x1, y1, z1)
      shadedBox(0, false)
  of 0x2c:
    t.begin(McePrimitiveMode(1), 0xc0)
    discard self.tessellateDragonEgg(blk, BlockPos.ZERO, int32(fullBlock.data), false)
  of 0x30:
    t.scale3d(2.0'f32, 2.0'f32, 2.0'f32)
    t.addOffset(-6.0'f32, 4.0'f32, 0.0'f32)
    self.currentShape.set(Vec3(x: 0.3125'f32, y: 0.3125'f32, z: 0.3125'f32), Vec3(x: 0.6875'f32, y: 0.6875'f32, z: 0.6875'f32))
    discard self.tessellateBlockInWorld(blk, BlockPos.ZERO, int32(fullBlock.data))
    Tessellator.instance.draw(self.guiMaterial, texture)
    t.resetScale()
    t.addOffset(6.0'f32, -4.0'f32, 0.0'f32)
    draw = false
  of 0x51:
    t.begin(McePrimitiveMode(1), 0x30)
    gray(a2, a3)
    self.tessellateEndRodGui(blk, graphics)
  of 0x55:
    self.flipFace[1] = 3
    self.flipFace[0] = 3
    self.flipFace[5] = 1
    self.flipFace[4] = 1
    t.begin(0x18)
    gray(a2, a3)
    template mapped(face: int8): TextureUVCoordinateSet =
      BlockGraphics.mBlocks[blk.blockId.value].getTexture(cast[int8](blk.getMappedFace(face, 3)), blk.getVariant(3), 0)
    self.renderFaceUp(blk, Vec3.ZERO, mapped(1))
    shadeZ = shadeZ * a2
    gray(shadeZ, a3)
    self.renderSouth(blk, Vec3.ZERO, mapped(3))
    shadeX = shadeX * a2
    gray(shadeX, a3)
    self.renderWest(blk, Vec3.ZERO, mapped(4))
    for i in 0 .. 5:
      self.flipFace[i] = 0
  else:
    draw = false
  if draw:
    Tessellator.instance.draw(self.guiMaterial, texture)
  self.unk1 = savedNormals
  self.useForcedData = false
  self.unk37 = savedAO

proc tessellateBeacon(self: BlockTessellator, a0: Block, a1: float32, a2: Vec3) {.impl: "blocktessellator_tessellateBeacon".} =
  let graphics = BlockGraphics.mBlocks[a0.blockId.value]
  let top = graphics.getTexture(1, 0, 0)
  var bottom = graphics.getTexture(0, 0, 0)
  var side = graphics.getTexture(2, 0, 0)
  if sameTexture(bottom, top) and sameTexture(top, side):
    bottom = BlockGraphics.mBlocks[Block.mObsidian.blockId.value].getTexture(1, 0, 0)
    side = BlockGraphics.mBlocks[Block.mGlass.blockId.value].getTexture(1, 0, 0)
  let t = self.tessellator
  t.addOffset(a2)
  t.color(a1, a1, a1, 1.0'f32)
  self.currentShape.set(Vec3(x: 0.125'f32, y: 0.00625'f32, z: 0.125'f32), Vec3(x: 0.875'f32, y: 0.1875'f32, z: 0.875'f32))
  self.renderFaceUp(a0, Vec3.ZERO, bottom)
  self.renderSouth(a0, Vec3.ZERO, bottom)
  self.renderWest(a0, Vec3.ZERO, bottom)
  self.currentShape.set(Vec3(x: 0.1875'f32, y: 0.1875'f32, z: 0.1875'f32), Vec3(x: 0.8125'f32, y: 0.875'f32, z: 0.8125'f32))
  self.renderFaceUp(a0, Vec3.ZERO, top)
  self.renderSouth(a0, Vec3.ZERO, top)
  self.renderWest(a0, Vec3.ZERO, top)
  self.currentShape.set(Vec3.ZERO, Vec3.ONE)
  self.renderFaceUp(a0, Vec3.ZERO, side)
  self.renderSouth(a0, Vec3.ZERO, side)
  self.renderWest(a0, Vec3.ZERO, side)

proc tessellateEndRodGui(self: BlockTessellator, blk: Block, graphics: BlockGraphics) {.impl: "blocktessellator_tessellateEndRodGui".} =
  self.endRodItem(blk, graphics)

proc clearBlockCache(self: BlockTessellator) {.impl: "blocktessellator_clearBlockCache".} =
  for mesh in self.blockMeshes.mvalues:
    destruct(mesh)
  self.blockMeshes.clear()

proc resetCacheToAir(self: BlockTessellator, pos: BlockPos, region: BlockSource) {.impl: "blocktessellator_resetCacheToAir".} =
  self.cache.resetToAir(region, pos)

proc updateCache(self: BlockTessellator, blk: Block, pos: BlockPos) {.impl: "blocktessellator_updateCache".} =
  self.cache.setBlockAtPosition(blk, pos)

proc getTessellator(self: BlockTessellator): Tessellator {.impl: "blocktessellator_getTessellator".} =
  self.tessellator

proc setShapeAndTessellate(self: BlockTessellator, min: Vec3, max: Vec3, blk: Block, pos: BlockPos, data: int32) {.impl: "blocktessellator_setShapeAndTessellate".} =
  self.currentShape.set(min, max)
  discard self.tessellateBlockInWorld(blk, pos, data)

proc tessellateEndRodUp(self: BlockTessellator, pos: BlockPos, uv: TextureUVCoordinateSet) {.impl: "blocktessellator_tessellateEndRodUp".} =
  let t = self.tessellator
  self.currentShape.set(Vec3(x: 0.375'f32, y: 0.0'f32, z: 0.375'f32), Vec3(x: 0.625'f32, y: 0.0625'f32, z: 0.625'f32))
  block:
    let p = initVec3(pos)
    let x0 = self.currentShape.min.x + p.x
    let y0 = self.currentShape.min.y + p.y
    let z0 = self.currentShape.min.z + p.z
    let x1 = self.currentShape.max.x + p.x
    let y1 = self.currentShape.max.y + p.y
    let z1 = self.currentShape.max.z + p.z
    let w1 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h2 = uv.offsetHeight(0.125'f32, 0.0'f32)
    let w3 = uv.offsetWidth(0.375'f32, 0.0'f32)
    let h4 = uv.offsetHeight(0.125'f32, 0.0'f32)
    let w5 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h6 = uv.offsetHeight(0.375'f32, 0.0'f32)
    let w7 = uv.offsetWidth(0.375'f32, 0.0'f32)
    let h8 = uv.offsetHeight(0.375'f32, 0.0'f32)
    t.vertexUV(x1, y1, z1, w7, h8)
    t.vertexUV(x1, y1, z0, w3, h4)
    t.vertexUV(x0, y1, z0, w1, h2)
    t.vertexUV(x0, y1, z1, w5, h6)
    t.vertexUV(x0, y0, z1, w5, h6)
    t.vertexUV(x0, y0, z0, w1, h2)
    t.vertexUV(x1, y0, z0, w3, h4)
    t.vertexUV(x1, y0, z1, w7, h8)
    let w9 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h10 = uv.offsetHeight(0.375'f32, 0.0'f32)
    let w11 = uv.offsetWidth(0.375'f32, 0.0'f32)
    let h12 = uv.offsetHeight(0.375'f32, 0.0'f32)
    let w13 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h14 = uv.offsetHeight(0.4375'f32, 0.0'f32)
    let w15 = uv.offsetWidth(0.375'f32, 0.0'f32)
    let h16 = uv.offsetHeight(0.4375'f32, 0.0'f32)
    t.vertexUV(x0, y1, z0, w11, h12)
    t.vertexUV(x1, y1, z0, w9, h10)
    t.vertexUV(x1, y0, z0, w13, h14)
    t.vertexUV(x0, y0, z0, w15, h16)
    t.vertexUV(x0, y1, z1, w9, h10)
    t.vertexUV(x0, y0, z1, w13, h14)
    t.vertexUV(x1, y0, z1, w15, h16)
    t.vertexUV(x1, y1, z1, w11, h12)
    t.vertexUV(x0, y1, z1, w11, h12)
    t.vertexUV(x0, y1, z0, w9, h10)
    t.vertexUV(x0, y0, z0, w13, h14)
    t.vertexUV(x0, y0, z1, w15, h16)
    t.vertexUV(x1, y0, z1, w13, h14)
    t.vertexUV(x1, y0, z0, w15, h16)
    t.vertexUV(x1, y1, z0, w11, h12)
    t.vertexUV(x1, y1, z1, w9, h10)
  self.currentShape.set(Vec3(x: 0.4375'f32, y: 0.0625'f32, z: 0.4375'f32), Vec3(x: 0.5625'f32, y: 1.0'f32, z: 0.5625'f32))
  block:
    let p = initVec3(pos)
    let x0 = self.currentShape.min.x + p.x
    let y0 = self.currentShape.min.y + p.y
    let z0 = self.currentShape.min.z + p.z
    let x1 = self.currentShape.max.x + p.x
    let y1 = self.currentShape.max.y + p.y
    let z1 = self.currentShape.max.z + p.z
    let w17 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h18 = uv.offsetHeight(0.0'f32, 0.0'f32)
    let w19 = uv.offsetWidth(0.25'f32, 0.0'f32)
    let h20 = uv.offsetHeight(0.0'f32, 0.0'f32)
    let w21 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h22 = uv.offsetHeight(0.125'f32, 0.0'f32)
    let w23 = uv.offsetWidth(0.25'f32, 0.0'f32)
    let h24 = uv.offsetHeight(0.125'f32, 0.0'f32)
    t.vertexUV(x1, y1, z1, w23, h24)
    t.vertexUV(x1, y1, z0, w19, h20)
    t.vertexUV(x0, y1, z0, w17, h18)
    t.vertexUV(x0, y1, z1, w21, h22)
    t.vertexUV(x0, y0, z1, w21, h22)
    t.vertexUV(x0, y0, z0, w17, h18)
    t.vertexUV(x1, y0, z0, w19, h20)
    t.vertexUV(x1, y0, z1, w23, h24)
    let w25 = uv.offsetWidth(0.0'f32, 0.0'f32)
    let h26 = uv.offsetHeight(0.0'f32, 0.0'f32)
    let w27 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h28 = uv.offsetHeight(0.0'f32, 0.0'f32)
    let w29 = uv.offsetWidth(0.0'f32, 0.0'f32)
    let h30 = uv.offsetHeight(0.9375'f32, 0.0'f32)
    let w31 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h32 = uv.offsetHeight(0.9375'f32, 0.0'f32)
    t.vertexUV(x0, y1, z0, w27, h28)
    t.vertexUV(x1, y1, z0, w25, h26)
    t.vertexUV(x1, y0, z0, w29, h30)
    t.vertexUV(x0, y0, z0, w31, h32)
    t.vertexUV(x0, y1, z1, w25, h26)
    t.vertexUV(x0, y0, z1, w29, h30)
    t.vertexUV(x1, y0, z1, w31, h32)
    t.vertexUV(x1, y1, z1, w27, h28)
    t.vertexUV(x0, y1, z1, w27, h28)
    t.vertexUV(x0, y1, z0, w25, h26)
    t.vertexUV(x0, y0, z0, w29, h30)
    t.vertexUV(x0, y0, z1, w31, h32)
    t.vertexUV(x1, y0, z1, w29, h30)
    t.vertexUV(x1, y0, z0, w31, h32)
    t.vertexUV(x1, y1, z0, w27, h28)
    t.vertexUV(x1, y1, z1, w25, h26)

proc tessellateEndRodDown(self: BlockTessellator, pos: BlockPos, uv: TextureUVCoordinateSet) {.impl: "blocktessellator_tessellateEndRodDown".} =
  let t = self.tessellator
  self.currentShape.set(Vec3(x: 0.4375'f32, y: 0.0'f32, z: 0.4375'f32), Vec3(x: 0.5625'f32, y: 0.9375'f32, z: 0.5625'f32))
  block:
    let p = initVec3(pos)
    let x0 = self.currentShape.min.x + p.x
    let y0 = self.currentShape.min.y + p.y
    let z0 = self.currentShape.min.z + p.z
    let x1 = self.currentShape.max.x + p.x
    let y1 = self.currentShape.max.y + p.y
    let z1 = self.currentShape.max.z + p.z
    let w1 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h2 = uv.offsetHeight(0.0'f32, 0.0'f32)
    let w3 = uv.offsetWidth(0.25'f32, 0.0'f32)
    let h4 = uv.offsetHeight(0.0'f32, 0.0'f32)
    let w5 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h6 = uv.offsetHeight(0.125'f32, 0.0'f32)
    let w7 = uv.offsetWidth(0.25'f32, 0.0'f32)
    let h8 = uv.offsetHeight(0.125'f32, 0.0'f32)
    t.vertexUV(x1, y1, z1, w7, h8)
    t.vertexUV(x1, y1, z0, w3, h4)
    t.vertexUV(x0, y1, z0, w1, h2)
    t.vertexUV(x0, y1, z1, w5, h6)
    t.vertexUV(x0, y0, z1, w5, h6)
    t.vertexUV(x0, y0, z0, w1, h2)
    t.vertexUV(x1, y0, z0, w3, h4)
    t.vertexUV(x1, y0, z1, w7, h8)
    let w9 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h10 = uv.offsetHeight(0.9375'f32, 0.0'f32)
    let w11 = uv.offsetWidth(0.0'f32, 0.0'f32)
    let h12 = uv.offsetHeight(0.9375'f32, 0.0'f32)
    let w13 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h14 = uv.offsetHeight(0.0'f32, 0.0'f32)
    let w15 = uv.offsetWidth(0.0'f32, 0.0'f32)
    let h16 = uv.offsetHeight(0.0'f32, 0.0'f32)
    t.vertexUV(x0, y1, z0, w11, h12)
    t.vertexUV(x1, y1, z0, w9, h10)
    t.vertexUV(x1, y0, z0, w13, h14)
    t.vertexUV(x0, y0, z0, w15, h16)
    t.vertexUV(x0, y1, z1, w9, h10)
    t.vertexUV(x0, y0, z1, w13, h14)
    t.vertexUV(x1, y0, z1, w15, h16)
    t.vertexUV(x1, y1, z1, w11, h12)
    t.vertexUV(x0, y1, z1, w11, h12)
    t.vertexUV(x0, y1, z0, w9, h10)
    t.vertexUV(x0, y0, z0, w13, h14)
    t.vertexUV(x0, y0, z1, w15, h16)
    t.vertexUV(x1, y0, z1, w13, h14)
    t.vertexUV(x1, y0, z0, w15, h16)
    t.vertexUV(x1, y1, z0, w11, h12)
    t.vertexUV(x1, y1, z1, w9, h10)
  self.currentShape.set(Vec3(x: 0.375'f32, y: 0.9375'f32, z: 0.375'f32), Vec3(x: 0.625'f32, y: 1.0'f32, z: 0.625'f32))
  block:
    let p = initVec3(pos)
    let x0 = self.currentShape.min.x + p.x
    let y0 = self.currentShape.min.y + p.y
    let z0 = self.currentShape.min.z + p.z
    let x1 = self.currentShape.max.x + p.x
    let y1 = self.currentShape.max.y + p.y
    let z1 = self.currentShape.max.z + p.z
    let w17 = uv.offsetWidth(0.375'f32, 0.0'f32)
    let h18 = uv.offsetHeight(0.375'f32, 0.0'f32)
    let w19 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h20 = uv.offsetHeight(0.375'f32, 0.0'f32)
    let w21 = uv.offsetWidth(0.375'f32, 0.0'f32)
    let h22 = uv.offsetHeight(0.125'f32, 0.0'f32)
    let w23 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h24 = uv.offsetHeight(0.125'f32, 0.0'f32)
    t.vertexUV(x1, y1, z1, w23, h24)
    t.vertexUV(x1, y1, z0, w19, h20)
    t.vertexUV(x0, y1, z0, w17, h18)
    t.vertexUV(x0, y1, z1, w21, h22)
    t.vertexUV(x0, y0, z1, w21, h22)
    t.vertexUV(x0, y0, z0, w17, h18)
    t.vertexUV(x1, y0, z0, w19, h20)
    t.vertexUV(x1, y0, z1, w23, h24)
    let w25 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h26 = uv.offsetHeight(0.375'f32, 0.0'f32)
    let w27 = uv.offsetWidth(0.375'f32, 0.0'f32)
    let h28 = uv.offsetHeight(0.375'f32, 0.0'f32)
    let w29 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h30 = uv.offsetHeight(0.4375'f32, 0.0'f32)
    let w31 = uv.offsetWidth(0.375'f32, 0.0'f32)
    let h32 = uv.offsetHeight(0.4375'f32, 0.0'f32)
    t.vertexUV(x0, y1, z0, w27, h28)
    t.vertexUV(x1, y1, z0, w25, h26)
    t.vertexUV(x1, y0, z0, w29, h30)
    t.vertexUV(x0, y0, z0, w31, h32)
    t.vertexUV(x0, y1, z1, w25, h26)
    t.vertexUV(x0, y0, z1, w29, h30)
    t.vertexUV(x1, y0, z1, w31, h32)
    t.vertexUV(x1, y1, z1, w27, h28)
    t.vertexUV(x0, y1, z1, w27, h28)
    t.vertexUV(x0, y1, z0, w25, h26)
    t.vertexUV(x0, y0, z0, w29, h30)
    t.vertexUV(x0, y0, z1, w31, h32)
    t.vertexUV(x1, y0, z1, w29, h30)
    t.vertexUV(x1, y0, z0, w31, h32)
    t.vertexUV(x1, y1, z0, w27, h28)
    t.vertexUV(x1, y1, z1, w25, h26)

proc tessellateEndRodNorth(self: BlockTessellator, pos: BlockPos, uv: TextureUVCoordinateSet) {.impl: "blocktessellator_tessellateEndRodNorth".} =
  let t = self.tessellator
  self.currentShape.set(Vec3(x: 0.4375'f32, y: 0.4375'f32, z: 0.0625'f32), Vec3(x: 0.5625'f32, y: 0.5625'f32, z: 1.0'f32))
  block:
    let p = initVec3(pos)
    let x0 = self.currentShape.min.x + p.x
    let y0 = self.currentShape.min.y + p.y
    let z0 = self.currentShape.min.z + p.z
    let x1 = self.currentShape.max.x + p.x
    let y1 = self.currentShape.max.y + p.y
    let z1 = self.currentShape.max.z + p.z
    let w1 = uv.offsetWidth(0.0'f32, 0.0'f32)
    let h2 = uv.offsetHeight(0.0'f32, 0.0'f32)
    let w3 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h4 = uv.offsetHeight(0.0'f32, 0.0'f32)
    let w5 = uv.offsetWidth(0.0'f32, 0.0'f32)
    let h6 = uv.offsetHeight(0.9375'f32, 0.0'f32)
    let w7 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h8 = uv.offsetHeight(0.9375'f32, 0.0'f32)
    t.vertexUV(x1, y1, z1, w1, h2)
    t.vertexUV(x1, y1, z0, w5, h6)
    t.vertexUV(x0, y1, z0, w7, h8)
    t.vertexUV(x0, y1, z1, w3, h4)
    t.vertexUV(x0, y0, z1, w3, h4)
    t.vertexUV(x0, y0, z0, w7, h8)
    t.vertexUV(x1, y0, z0, w5, h6)
    t.vertexUV(x1, y0, z1, w1, h2)
    let w9 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h10 = uv.offsetHeight(0.0'f32, 0.0'f32)
    let w11 = uv.offsetWidth(0.25'f32, 0.0'f32)
    let h12 = uv.offsetHeight(0.0'f32, 0.0'f32)
    let w13 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h14 = uv.offsetHeight(0.125'f32, 0.0'f32)
    let w15 = uv.offsetWidth(0.25'f32, 0.0'f32)
    let h16 = uv.offsetHeight(0.125'f32, 0.0'f32)
    t.vertexUV(x0, y1, z0, w15, h16)
    t.vertexUV(x1, y1, z0, w11, h12)
    t.vertexUV(x1, y0, z0, w9, h10)
    t.vertexUV(x0, y0, z0, w13, h14)
    t.vertexUV(x0, y1, z1, w13, h14)
    t.vertexUV(x0, y0, z1, w9, h10)
    t.vertexUV(x1, y0, z1, w11, h12)
    t.vertexUV(x1, y1, z1, w15, h16)
    let w17 = uv.offsetWidth(0.0'f32, 0.0'f32)
    let h18 = uv.offsetHeight(0.9375'f32, 0.0'f32)
    let w19 = uv.offsetWidth(0.0'f32, 0.0'f32)
    let h20 = uv.offsetHeight(0.0'f32, 0.0'f32)
    let w21 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h22 = uv.offsetHeight(0.9375'f32, 0.0'f32)
    let w23 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h24 = uv.offsetHeight(0.0'f32, 0.0'f32)
    t.vertexUV(x0, y1, z1, w19, h20)
    t.vertexUV(x0, y1, z0, w17, h18)
    t.vertexUV(x0, y0, z0, w21, h22)
    t.vertexUV(x0, y0, z1, w23, h24)
    t.vertexUV(x1, y0, z1, w23, h24)
    t.vertexUV(x1, y0, z0, w21, h22)
    t.vertexUV(x1, y1, z0, w17, h18)
    t.vertexUV(x1, y1, z1, w19, h20)
  self.currentShape.set(Vec3(x: 0.375'f32, y: 0.375'f32, z: 0.0'f32), Vec3(x: 0.625'f32, y: 0.625'f32, z: 0.0625'f32))
  block:
    let p = initVec3(pos)
    let x0 = self.currentShape.min.x + p.x
    let y0 = self.currentShape.min.y + p.y
    let z0 = self.currentShape.min.z + p.z
    let x1 = self.currentShape.max.x + p.x
    let y1 = self.currentShape.max.y + p.y
    let z1 = self.currentShape.max.z + p.z
    let w25 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h26 = uv.offsetHeight(0.375'f32, 0.0'f32)
    let w27 = uv.offsetWidth(0.375'f32, 0.0'f32)
    let h28 = uv.offsetHeight(0.375'f32, 0.0'f32)
    let w29 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h30 = uv.offsetHeight(0.4375'f32, 0.0'f32)
    let w31 = uv.offsetWidth(0.375'f32, 0.0'f32)
    let h32 = uv.offsetHeight(0.4375'f32, 0.0'f32)
    t.vertexUV(x1, y1, z1, w25, h26)
    t.vertexUV(x1, y1, z0, w29, h30)
    t.vertexUV(x0, y1, z0, w31, h32)
    t.vertexUV(x0, y1, z1, w27, h28)
    t.vertexUV(x0, y0, z1, w27, h28)
    t.vertexUV(x0, y0, z0, w31, h32)
    t.vertexUV(x1, y0, z0, w29, h30)
    t.vertexUV(x1, y0, z1, w25, h26)
    let w33 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h34 = uv.offsetHeight(0.125'f32, 0.0'f32)
    let w35 = uv.offsetWidth(0.375'f32, 0.0'f32)
    let h36 = uv.offsetHeight(0.125'f32, 0.0'f32)
    let w37 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h38 = uv.offsetHeight(0.375'f32, 0.0'f32)
    let w39 = uv.offsetWidth(0.375'f32, 0.0'f32)
    let h40 = uv.offsetHeight(0.375'f32, 0.0'f32)
    t.vertexUV(x0, y1, z0, w39, h40)
    t.vertexUV(x1, y1, z0, w35, h36)
    t.vertexUV(x1, y0, z0, w33, h34)
    t.vertexUV(x0, y0, z0, w37, h38)
    t.vertexUV(x0, y1, z1, w37, h38)
    t.vertexUV(x0, y0, z1, w33, h34)
    t.vertexUV(x1, y0, z1, w35, h36)
    t.vertexUV(x1, y1, z1, w39, h40)
    let w41 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h42 = uv.offsetHeight(0.4375'f32, 0.0'f32)
    let w43 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h44 = uv.offsetHeight(0.375'f32, 0.0'f32)
    let w45 = uv.offsetWidth(0.375'f32, 0.0'f32)
    let h46 = uv.offsetHeight(0.4375'f32, 0.0'f32)
    let w47 = uv.offsetWidth(0.375'f32, 0.0'f32)
    let h48 = uv.offsetHeight(0.375'f32, 0.0'f32)
    t.vertexUV(x0, y1, z1, w43, h44)
    t.vertexUV(x0, y1, z0, w41, h42)
    t.vertexUV(x0, y0, z0, w45, h46)
    t.vertexUV(x0, y0, z1, w47, h48)
    t.vertexUV(x1, y0, z1, w47, h48)
    t.vertexUV(x1, y0, z0, w45, h46)
    t.vertexUV(x1, y1, z0, w41, h42)
    t.vertexUV(x1, y1, z1, w43, h44)

proc tessellateEndRodSouth(self: BlockTessellator, pos: BlockPos, uv: TextureUVCoordinateSet) {.impl: "blocktessellator_tessellateEndRodSouth".} =
  let t = self.tessellator
  self.currentShape.set(Vec3(x: 0.375'f32, y: 0.375'f32, z: 0.9375'f32), Vec3(x: 0.625'f32, y: 0.625'f32, z: 1.0'f32))
  block:
    let p = initVec3(pos)
    let x0 = self.currentShape.min.x + p.x
    let y0 = self.currentShape.min.y + p.y
    let z0 = self.currentShape.min.z + p.z
    let x1 = self.currentShape.max.x + p.x
    let y1 = self.currentShape.max.y + p.y
    let z1 = self.currentShape.max.z + p.z
    let w1 = uv.offsetWidth(0.375'f32, 0.0'f32)
    let h2 = uv.offsetHeight(0.4375'f32, 0.0'f32)
    let w3 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h4 = uv.offsetHeight(0.4375'f32, 0.0'f32)
    let w5 = uv.offsetWidth(0.375'f32, 0.0'f32)
    let h6 = uv.offsetHeight(0.375'f32, 0.0'f32)
    let w7 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h8 = uv.offsetHeight(0.375'f32, 0.0'f32)
    t.vertexUV(x1, y1, z1, w1, h2)
    t.vertexUV(x1, y1, z0, w5, h6)
    t.vertexUV(x0, y1, z0, w7, h8)
    t.vertexUV(x0, y1, z1, w3, h4)
    t.vertexUV(x0, y0, z1, w3, h4)
    t.vertexUV(x0, y0, z0, w7, h8)
    t.vertexUV(x1, y0, z0, w5, h6)
    t.vertexUV(x1, y0, z1, w1, h2)
    let w9 = uv.offsetWidth(0.375'f32, 0.0'f32)
    let h10 = uv.offsetHeight(0.375'f32, 0.0'f32)
    let w11 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h12 = uv.offsetHeight(0.375'f32, 0.0'f32)
    let w13 = uv.offsetWidth(0.375'f32, 0.0'f32)
    let h14 = uv.offsetHeight(0.125'f32, 0.0'f32)
    let w15 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h16 = uv.offsetHeight(0.125'f32, 0.0'f32)
    t.vertexUV(x0, y1, z0, w15, h16)
    t.vertexUV(x1, y1, z0, w11, h12)
    t.vertexUV(x1, y0, z0, w9, h10)
    t.vertexUV(x0, y0, z0, w13, h14)
    t.vertexUV(x0, y1, z1, w13, h14)
    t.vertexUV(x0, y0, z1, w9, h10)
    t.vertexUV(x1, y0, z1, w11, h12)
    t.vertexUV(x1, y1, z1, w15, h16)
    let w17 = uv.offsetWidth(0.375'f32, 0.0'f32)
    let h18 = uv.offsetHeight(0.375'f32, 0.0'f32)
    let w19 = uv.offsetWidth(0.375'f32, 0.0'f32)
    let h20 = uv.offsetHeight(0.4375'f32, 0.0'f32)
    let w21 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h22 = uv.offsetHeight(0.375'f32, 0.0'f32)
    let w23 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h24 = uv.offsetHeight(0.4375'f32, 0.0'f32)
    t.vertexUV(x0, y1, z1, w19, h20)
    t.vertexUV(x0, y1, z0, w17, h18)
    t.vertexUV(x0, y0, z0, w21, h22)
    t.vertexUV(x0, y0, z1, w23, h24)
    t.vertexUV(x1, y0, z1, w23, h24)
    t.vertexUV(x1, y0, z0, w21, h22)
    t.vertexUV(x1, y1, z0, w17, h18)
    t.vertexUV(x1, y1, z1, w19, h20)
  self.currentShape.set(Vec3(x: 0.4375'f32, y: 0.4375'f32, z: 0.0'f32), Vec3(x: 0.5625'f32, y: 0.5625'f32, z: 0.9375'f32))
  block:
    let p = initVec3(pos)
    let x0 = self.currentShape.min.x + p.x
    let y0 = self.currentShape.min.y + p.y
    let z0 = self.currentShape.min.z + p.z
    let x1 = self.currentShape.max.x + p.x
    let y1 = self.currentShape.max.y + p.y
    let z1 = self.currentShape.max.z + p.z
    let w25 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h26 = uv.offsetHeight(0.9375'f32, 0.0'f32)
    let w27 = uv.offsetWidth(0.0'f32, 0.0'f32)
    let h28 = uv.offsetHeight(0.9375'f32, 0.0'f32)
    let w29 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h30 = uv.offsetHeight(0.0'f32, 0.0'f32)
    let w31 = uv.offsetWidth(0.0'f32, 0.0'f32)
    let h32 = uv.offsetHeight(0.0'f32, 0.0'f32)
    t.vertexUV(x1, y1, z1, w25, h26)
    t.vertexUV(x1, y1, z0, w29, h30)
    t.vertexUV(x0, y1, z0, w31, h32)
    t.vertexUV(x0, y1, z1, w27, h28)
    t.vertexUV(x0, y0, z1, w27, h28)
    t.vertexUV(x0, y0, z0, w31, h32)
    t.vertexUV(x1, y0, z0, w29, h30)
    t.vertexUV(x1, y0, z1, w25, h26)
    let w33 = uv.offsetWidth(0.25'f32, 0.0'f32)
    let h34 = uv.offsetHeight(0.125'f32, 0.0'f32)
    let w35 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h36 = uv.offsetHeight(0.125'f32, 0.0'f32)
    let w37 = uv.offsetWidth(0.25'f32, 0.0'f32)
    let h38 = uv.offsetHeight(0.0'f32, 0.0'f32)
    let w39 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h40 = uv.offsetHeight(0.0'f32, 0.0'f32)
    t.vertexUV(x0, y1, z0, w39, h40)
    t.vertexUV(x1, y1, z0, w35, h36)
    t.vertexUV(x1, y0, z0, w33, h34)
    t.vertexUV(x0, y0, z0, w37, h38)
    t.vertexUV(x0, y1, z1, w37, h38)
    t.vertexUV(x0, y0, z1, w33, h34)
    t.vertexUV(x1, y0, z1, w35, h36)
    t.vertexUV(x1, y1, z1, w39, h40)
    let w41 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h42 = uv.offsetHeight(0.0'f32, 0.0'f32)
    let w43 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h44 = uv.offsetHeight(0.9375'f32, 0.0'f32)
    let w45 = uv.offsetWidth(0.0'f32, 0.0'f32)
    let h46 = uv.offsetHeight(0.0'f32, 0.0'f32)
    let w47 = uv.offsetWidth(0.0'f32, 0.0'f32)
    let h48 = uv.offsetHeight(0.9375'f32, 0.0'f32)
    t.vertexUV(x0, y1, z1, w43, h44)
    t.vertexUV(x0, y1, z0, w41, h42)
    t.vertexUV(x0, y0, z0, w45, h46)
    t.vertexUV(x0, y0, z1, w47, h48)
    t.vertexUV(x1, y0, z1, w47, h48)
    t.vertexUV(x1, y0, z0, w45, h46)
    t.vertexUV(x1, y1, z0, w41, h42)
    t.vertexUV(x1, y1, z1, w43, h44)

proc tessellateEndRodWest(self: BlockTessellator, pos: BlockPos, uv: TextureUVCoordinateSet) {.impl: "blocktessellator_tessellateEndRodWest".} =
  let t = self.tessellator
  self.currentShape.set(Vec3(x: 0.0'f32, y: 0.375'f32, z: 0.375'f32), Vec3(x: 0.0625'f32, y: 0.625'f32, z: 0.625'f32))
  block:
    let p = initVec3(pos)
    let x0 = self.currentShape.min.x + p.x
    let y0 = self.currentShape.min.y + p.y
    let z0 = self.currentShape.min.z + p.z
    let x1 = self.currentShape.max.x + p.x
    let y1 = self.currentShape.max.y + p.y
    let z1 = self.currentShape.max.z + p.z
    let w1 = uv.offsetWidth(0.375'f32, 0.0'f32)
    let h2 = uv.offsetHeight(0.375'f32, 0.0'f32)
    let w3 = uv.offsetWidth(0.375'f32, 0.0'f32)
    let h4 = uv.offsetHeight(0.4375'f32, 0.0'f32)
    let w5 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h6 = uv.offsetHeight(0.375'f32, 0.0'f32)
    let w7 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h8 = uv.offsetHeight(0.4375'f32, 0.0'f32)
    t.vertexUV(x1, y1, z1, w7, h8)
    t.vertexUV(x1, y1, z0, w5, h6)
    t.vertexUV(x0, y1, z0, w1, h2)
    t.vertexUV(x0, y1, z1, w3, h4)
    t.vertexUV(x0, y0, z1, w3, h4)
    t.vertexUV(x0, y0, z0, w1, h2)
    t.vertexUV(x1, y0, z0, w5, h6)
    t.vertexUV(x1, y0, z1, w7, h8)
    let w9 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h10 = uv.offsetHeight(0.125'f32, 0.0'f32)
    let w11 = uv.offsetWidth(0.375'f32, 0.0'f32)
    let h12 = uv.offsetHeight(0.125'f32, 0.0'f32)
    let w13 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h14 = uv.offsetHeight(0.375'f32, 0.0'f32)
    let w15 = uv.offsetWidth(0.375'f32, 0.0'f32)
    let h16 = uv.offsetHeight(0.375'f32, 0.0'f32)
    t.vertexUV(x0, y1, z1, w13, h14)
    t.vertexUV(x0, y1, z0, w9, h10)
    t.vertexUV(x0, y0, z0, w11, h12)
    t.vertexUV(x0, y0, z1, w15, h16)
    t.vertexUV(x1, y0, z1, w15, h16)
    t.vertexUV(x1, y0, z0, w11, h12)
    t.vertexUV(x1, y1, z0, w9, h10)
    t.vertexUV(x1, y1, z1, w13, h14)
    let w17 = uv.offsetWidth(0.375'f32, 0.0'f32)
    let h18 = uv.offsetHeight(0.375'f32, 0.0'f32)
    let w19 = uv.offsetWidth(0.375'f32, 0.0'f32)
    let h20 = uv.offsetHeight(0.4375'f32, 0.0'f32)
    let w21 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h22 = uv.offsetHeight(0.375'f32, 0.0'f32)
    let w23 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h24 = uv.offsetHeight(0.4375'f32, 0.0'f32)
    t.vertexUV(x0, y1, z0, w19, h20)
    t.vertexUV(x1, y1, z0, w17, h18)
    t.vertexUV(x1, y0, z0, w21, h22)
    t.vertexUV(x0, y0, z0, w23, h24)
    t.vertexUV(x0, y1, z1, w17, h18)
    t.vertexUV(x0, y0, z1, w21, h22)
    t.vertexUV(x1, y0, z1, w23, h24)
    t.vertexUV(x1, y1, z1, w19, h20)
  self.currentShape.set(Vec3(x: 0.0625'f32, y: 0.4375'f32, z: 0.4375'f32), Vec3(x: 1.0'f32, y: 0.5625'f32, z: 0.5625'f32))
  block:
    let p = initVec3(pos)
    let x0 = self.currentShape.min.x + p.x
    let y0 = self.currentShape.min.y + p.y
    let z0 = self.currentShape.min.z + p.z
    let x1 = self.currentShape.max.x + p.x
    let y1 = self.currentShape.max.y + p.y
    let z1 = self.currentShape.max.z + p.z
    let w25 = uv.offsetWidth(0.0'f32, 0.0'f32)
    let h26 = uv.offsetHeight(0.0'f32, 0.0'f32)
    let w27 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h28 = uv.offsetHeight(0.0'f32, 0.0'f32)
    let w29 = uv.offsetWidth(0.0'f32, 0.0'f32)
    let h30 = uv.offsetHeight(0.9375'f32, 0.0'f32)
    let w31 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h32 = uv.offsetHeight(0.9375'f32, 0.0'f32)
    t.vertexUV(x1, y1, z1, w31, h32)
    t.vertexUV(x1, y1, z0, w29, h30)
    t.vertexUV(x0, y1, z0, w25, h26)
    t.vertexUV(x0, y1, z1, w27, h28)
    t.vertexUV(x0, y0, z1, w27, h28)
    t.vertexUV(x0, y0, z0, w25, h26)
    t.vertexUV(x1, y0, z0, w29, h30)
    t.vertexUV(x1, y0, z1, w31, h32)
    let w33 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h34 = uv.offsetHeight(0.0'f32, 0.0'f32)
    let w35 = uv.offsetWidth(0.25'f32, 0.0'f32)
    let h36 = uv.offsetHeight(0.0'f32, 0.0'f32)
    let w37 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h38 = uv.offsetHeight(0.125'f32, 0.0'f32)
    let w39 = uv.offsetWidth(0.25'f32, 0.0'f32)
    let h40 = uv.offsetHeight(0.125'f32, 0.0'f32)
    t.vertexUV(x1, y0, z1, w37, h38)
    t.vertexUV(x1, y0, z0, w33, h34)
    t.vertexUV(x1, y1, z0, w35, h36)
    t.vertexUV(x1, y1, z1, w39, h40)
    t.vertexUV(x0, y1, z1, w39, h40)
    t.vertexUV(x0, y1, z0, w35, h36)
    t.vertexUV(x0, y0, z0, w33, h34)
    t.vertexUV(x0, y0, z1, w37, h38)
    let w41 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h42 = uv.offsetHeight(0.0'f32, 0.0'f32)
    let w43 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h44 = uv.offsetHeight(0.9375'f32, 0.0'f32)
    let w45 = uv.offsetWidth(0.0'f32, 0.0'f32)
    let h46 = uv.offsetHeight(0.0'f32, 0.0'f32)
    let w47 = uv.offsetWidth(0.0'f32, 0.0'f32)
    let h48 = uv.offsetHeight(0.9375'f32, 0.0'f32)
    t.vertexUV(x0, y1, z0, w43, h44)
    t.vertexUV(x1, y1, z0, w41, h42)
    t.vertexUV(x1, y0, z0, w45, h46)
    t.vertexUV(x0, y0, z0, w47, h48)
    t.vertexUV(x0, y1, z1, w41, h42)
    t.vertexUV(x0, y0, z1, w45, h46)
    t.vertexUV(x1, y0, z1, w47, h48)
    t.vertexUV(x1, y1, z1, w43, h44)

proc tessellateEndRodEast(self: BlockTessellator, pos: BlockPos, uv: TextureUVCoordinateSet) {.impl: "blocktessellator_tessellateEndRodEast".} =
  let t = self.tessellator
  self.currentShape.set(Vec3(x: 0.0'f32, y: 0.4375'f32, z: 0.4375'f32), Vec3(x: 0.9375'f32, y: 0.5625'f32, z: 0.5625'f32))
  block:
    let p = initVec3(pos)
    let x0 = self.currentShape.min.x + p.x
    let y0 = self.currentShape.min.y + p.y
    let z0 = self.currentShape.min.z + p.z
    let x1 = self.currentShape.max.x + p.x
    let y1 = self.currentShape.max.y + p.y
    let z1 = self.currentShape.max.z + p.z
    let w1 = uv.offsetWidth(0.0'f32, 0.0'f32)
    let h2 = uv.offsetHeight(0.0'f32, 0.0'f32)
    let w3 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h4 = uv.offsetHeight(0.0'f32, 0.0'f32)
    let w5 = uv.offsetWidth(0.0'f32, 0.0'f32)
    let h6 = uv.offsetHeight(0.9375'f32, 0.0'f32)
    let w7 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h8 = uv.offsetHeight(0.9375'f32, 0.0'f32)
    t.vertexUV(x1, y1, z1, w3, h4)
    t.vertexUV(x1, y1, z0, w1, h2)
    t.vertexUV(x0, y1, z0, w5, h6)
    t.vertexUV(x0, y1, z1, w7, h8)
    t.vertexUV(x0, y0, z1, w7, h8)
    t.vertexUV(x0, y0, z0, w5, h6)
    t.vertexUV(x1, y0, z0, w1, h2)
    t.vertexUV(x1, y0, z1, w3, h4)
    let w9 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h10 = uv.offsetHeight(0.0'f32, 0.0'f32)
    let w11 = uv.offsetWidth(0.25'f32, 0.0'f32)
    let h12 = uv.offsetHeight(0.0'f32, 0.0'f32)
    let w13 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h14 = uv.offsetHeight(0.125'f32, 0.0'f32)
    let w15 = uv.offsetWidth(0.25'f32, 0.0'f32)
    let h16 = uv.offsetHeight(0.125'f32, 0.0'f32)
    t.vertexUV(x1, y0, z1, w15, h16)
    t.vertexUV(x1, y0, z0, w11, h12)
    t.vertexUV(x1, y1, z0, w9, h10)
    t.vertexUV(x1, y1, z1, w13, h14)
    t.vertexUV(x0, y1, z1, w13, h14)
    t.vertexUV(x0, y1, z0, w9, h10)
    t.vertexUV(x0, y0, z0, w11, h12)
    t.vertexUV(x0, y0, z1, w15, h16)
    let w17 = uv.offsetWidth(0.0'f32, 0.0'f32)
    let h18 = uv.offsetHeight(0.9375'f32, 0.0'f32)
    let w19 = uv.offsetWidth(0.0'f32, 0.0'f32)
    let h20 = uv.offsetHeight(0.0'f32, 0.0'f32)
    let w21 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h22 = uv.offsetHeight(0.9375'f32, 0.0'f32)
    let w23 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h24 = uv.offsetHeight(0.0'f32, 0.0'f32)
    t.vertexUV(x0, y1, z0, w19, h20)
    t.vertexUV(x1, y1, z0, w17, h18)
    t.vertexUV(x1, y0, z0, w21, h22)
    t.vertexUV(x0, y0, z0, w23, h24)
    t.vertexUV(x0, y1, z1, w17, h18)
    t.vertexUV(x0, y0, z1, w21, h22)
    t.vertexUV(x1, y0, z1, w23, h24)
    t.vertexUV(x1, y1, z1, w19, h20)
  self.currentShape.set(Vec3(x: 0.9375'f32, y: 0.375'f32, z: 0.375'f32), Vec3(x: 1.0'f32, y: 0.625'f32, z: 0.625'f32))
  block:
    let p = initVec3(pos)
    let x0 = self.currentShape.min.x + p.x
    let y0 = self.currentShape.min.y + p.y
    let z0 = self.currentShape.min.z + p.z
    let x1 = self.currentShape.max.x + p.x
    let y1 = self.currentShape.max.y + p.y
    let z1 = self.currentShape.max.z + p.z
    let w25 = uv.offsetWidth(0.375'f32, 0.0'f32)
    let h26 = uv.offsetHeight(0.375'f32, 0.0'f32)
    let w27 = uv.offsetWidth(0.375'f32, 0.0'f32)
    let h28 = uv.offsetHeight(0.4375'f32, 0.0'f32)
    let w29 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h30 = uv.offsetHeight(0.375'f32, 0.0'f32)
    let w31 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h32 = uv.offsetHeight(0.4375'f32, 0.0'f32)
    t.vertexUV(x1, y1, z1, w27, h28)
    t.vertexUV(x1, y1, z0, w25, h26)
    t.vertexUV(x0, y1, z0, w29, h30)
    t.vertexUV(x0, y1, z1, w31, h32)
    t.vertexUV(x0, y0, z1, w31, h32)
    t.vertexUV(x0, y0, z0, w29, h30)
    t.vertexUV(x1, y0, z0, w25, h26)
    t.vertexUV(x1, y0, z1, w27, h28)
    let w33 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h34 = uv.offsetHeight(0.125'f32, 0.0'f32)
    let w35 = uv.offsetWidth(0.375'f32, 0.0'f32)
    let h36 = uv.offsetHeight(0.125'f32, 0.0'f32)
    let w37 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h38 = uv.offsetHeight(0.375'f32, 0.0'f32)
    let w39 = uv.offsetWidth(0.375'f32, 0.0'f32)
    let h40 = uv.offsetHeight(0.375'f32, 0.0'f32)
    t.vertexUV(x0, y1, z1, w39, h40)
    t.vertexUV(x0, y1, z0, w35, h36)
    t.vertexUV(x0, y0, z0, w33, h34)
    t.vertexUV(x0, y0, z1, w37, h38)
    t.vertexUV(x1, y0, z1, w37, h38)
    t.vertexUV(x1, y0, z0, w33, h34)
    t.vertexUV(x1, y1, z0, w35, h36)
    t.vertexUV(x1, y1, z1, w39, h40)
    let w41 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h42 = uv.offsetHeight(0.4375'f32, 0.0'f32)
    let w43 = uv.offsetWidth(0.125'f32, 0.0'f32)
    let h44 = uv.offsetHeight(0.375'f32, 0.0'f32)
    let w45 = uv.offsetWidth(0.375'f32, 0.0'f32)
    let h46 = uv.offsetHeight(0.4375'f32, 0.0'f32)
    let w47 = uv.offsetWidth(0.375'f32, 0.0'f32)
    let h48 = uv.offsetHeight(0.375'f32, 0.0'f32)
    t.vertexUV(x0, y1, z0, w43, h44)
    t.vertexUV(x1, y1, z0, w41, h42)
    t.vertexUV(x1, y0, z0, w45, h46)
    t.vertexUV(x0, y0, z0, w47, h48)
    t.vertexUV(x0, y1, z1, w41, h42)
    t.vertexUV(x0, y0, z1, w45, h46)
    t.vertexUV(x1, y0, z1, w47, h48)
    t.vertexUV(x1, y1, z1, w43, h44)

proc offsetUVs(self: BlockTessellator, a0: TextureUVCoordinateSet, a1: ptr Vec2, a2: ptr Vec2, a3: ptr Vec2, a4: ptr Vec2) {.impl: "blocktessellator_offsetUVs".} =
  a1.x = a0.offsetWidth(a1.x, 0.0'f32)
  a1.y = a0.offsetHeight(a1.y, 0.0'f32)
  if a2 != nil:
    a2.x = a0.offsetWidth(a2.x, 0.0'f32)
    a2.y = a0.offsetHeight(a2.y, 0.0'f32)
  if a3 != nil:
    a3.x = a0.offsetWidth(a3.x, 0.0'f32)
    a3.y = a0.offsetHeight(a3.y, 0.0'f32)
  if a4 != nil:
    a4.x = a0.offsetWidth(a4.x, 0.0'f32)
    a4.y = a0.offsetHeight(a4.y, 0.0'f32)

proc renderVerticesAndUVs(self: BlockTessellator, a0: TextureUVCoordinateSet, a1: Vec3, a2: Vec3, a3: var Vec2, a4: var Vec2, a5: var Vec2, a6: var Vec2, a7: int32) {.impl: "blocktessellator_renderVerticesAndUVs".} =
  let t = self.tessellator
  case a7
  of 0:
    t.vertexUV(a1.x, a1.y, a2.z, a3.x, a3.y)
    t.vertexUV(a1.x, a1.y, a1.z, a4.x, a4.y)
    t.vertexUV(a2.x, a1.y, a1.z, a5.x, a5.y)
    t.vertexUV(a2.x, a1.y, a2.z, a6.x, a6.y)
  of 1:
    t.vertexUV(a2.x, a2.y, a2.z, a3.x, a3.y)
    t.vertexUV(a2.x, a2.y, a1.z, a4.x, a4.y)
    t.vertexUV(a1.x, a2.y, a1.z, a5.x, a5.y)
    t.vertexUV(a1.x, a2.y, a2.z, a6.x, a6.y)
  of 2:
    t.vertexUV(a1.x, a2.y, a1.z, a3.x, a3.y)
    t.vertexUV(a2.x, a2.y, a1.z, a4.x, a4.y)
    t.vertexUV(a2.x, a1.y, a1.z, a5.x, a5.y)
    t.vertexUV(a1.x, a1.y, a1.z, a6.x, a6.y)
  of 3:
    t.vertexUV(a1.x, a2.y, a2.z, a3.x, a3.y)
    t.vertexUV(a1.x, a1.y, a2.z, a4.x, a4.y)
    t.vertexUV(a2.x, a1.y, a2.z, a5.x, a5.y)
    t.vertexUV(a2.x, a2.y, a2.z, a6.x, a6.y)
  of 4:
    t.vertexUV(a1.x, a2.y, a2.z, a3.x, a3.y)
    t.vertexUV(a1.x, a2.y, a1.z, a4.x, a4.y)
    t.vertexUV(a1.x, a1.y, a1.z, a5.x, a5.y)
    t.vertexUV(a1.x, a1.y, a2.z, a6.x, a6.y)
  of 5:
    t.vertexUV(a2.x, a1.y, a2.z, a3.x, a3.y)
    t.vertexUV(a2.x, a1.y, a1.z, a4.x, a4.y)
    t.vertexUV(a2.x, a2.y, a1.z, a5.x, a5.y)
    t.vertexUV(a2.x, a2.y, a2.z, a6.x, a6.y)
  else: discard

proc renderFaceWithUVs(self: BlockTessellator, blk: Block, pos: Vec3, uv: TextureUVCoordinateSet, a3: float32, a4: float32, a5: float32, a6: float32, a7: int32) {.impl: "blocktessellator_renderFaceWithUVs".} =
  var sub = uv
  sub.u0 = uv.offsetWidth(a3, 0.0'f32)
  sub.v0 = uv.offsetHeight(a4, 0.0'f32)
  sub.u1 = uv.offsetWidth(a5, 0.0'f32)
  sub.v1 = uv.offsetHeight(a6, 0.0'f32)
  case a7
  of 0: self.renderFaceDown(blk, pos, sub)
  of 1: self.renderFaceUp(blk, pos, sub)
  of 2: self.renderNorth(blk, pos, sub)
  of 3: self.renderSouth(blk, pos, sub)
  of 4: self.renderWest(blk, pos, sub)
  of 5: self.renderEast(blk, pos, sub)
  else: discard

proc blend(T: typedesc[BlockTessellator], a0: int32, a1: int32, a2: int32, a3: int32): int32 {.impl: "blocktessellator_blend".} =
  0

proc isTranslucent(T: typedesc[BlockTessellator], a0: Block): bool {.impl: "blocktessellator_isTranslucent".} =
  false

proc isSolidRender(T: typedesc[BlockTessellator], a0: Block): bool {.impl: "blocktessellator_isSolidRender".} =
  false

proc occlusion(self: BlockTessellator, pos: BlockPos): float32 {.impl: "blocktessellator_occlusion".} =
  let id = self.region.getBlockID(pos).value
  let translucency = Block.mTranslucency[id]
  if translucency != 0.0'f32:
    if Block.mLightEmission[id].value != 0: 1.0'f32 else: translucency
  else:
    1.0'f32

proc getLightEmission(self: BlockTessellator, blk: Block): Brightness {.impl: "blocktessellator_getLightEmission".} =
  Block.getLightEmission(blk.blockId)
