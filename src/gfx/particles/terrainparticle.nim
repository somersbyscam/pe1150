import api
import gfxparticlestypes

proc alphaTesting(layer: int32, shape: int32): bool =
  let u = cast[uint32](shape - 2)
  if u < 0x1f:
    if ((0x40100100'u32 shr (u and 0x1f)) and 1) != 0:
      return false
    if ((0x21'u32 shr (u and 0x1f)) and 1) != 0:
      return true
  if (layer or 4) == 7:
    return false
  true

proc useAlphaTesting(T: typedesc[TerrainParticle], layer: int32, shape: BlockShape): bool {.impl: "terrainparticle_useAlphaTesting".} =
  alphaTesting(layer, int32(shape))

proc construct(self: TerrainParticle, region: BlockSource, kind: ParticleType) {.impl: "terrainparticle_construct".} =
  construct(Particle(self), region, kind)
  self.tex = initTextureUVCoordinateSet()
  self.graphics = nil
  self.fullBlock = FullBlock()
  self.layer = 0
  self.noPhysics = false

proc init(self: TerrainParticle, pos: Vec3, dir: Vec3, data: int32, engine: var ParticleEngine) {.impl: "terrainparticle_init".} =
  let d = cast[uint32](data)
  self.fullBlock.id.value = uint8(d and 0xff)
  self.fullBlock.data = uint8((d shr 8) and 0xff)
  let texRand = float32(int32(d shr 16)) * 1.5259021893143654e-05'f32
  self.velocity.x = dir.x * 0.2'f32 + self.velocity.x
  self.velocity.y = dir.y * 0.2'f32 + self.velocity.y
  self.velocity.z = 0.2'f32 * dir.z + self.velocity.z
  self.graphics = BlockGraphics.mBlocks[d and 0xff]
  if self.graphics == nil:
    self.graphics = BlockGraphics.mBlocks[Block.mBedrock.blockId.value]
  self.tex = self.getTexture(self.fullBlock, texRand)
  let blk = Block.mBlocks[self.graphics.blockId]
  self.gravity = blk.getGravity()
  let layer = int32(blk.getRenderLayer())
  self.layer = int32(ord(alphaTesting(layer, int32(self.graphics.getBlockShape()))))
  let size = self.size
  self.size = 0.5'f32 * size
  self.setSize(size * 0.075'f32)
  if blk != Block.mGrass:
    let bp = initBlockPos(pos)
    let col = blk.getColorForParticle(self.region, bp, int32(self.fullBlock.data))
    if not blk.isSeasonTinted(self.region, bp):
      self.color = argbColor(col)
    else:
      var c = engine.seasonsRenderer[].getTintedColor(argbColor(col))

      c.r = minss(maxss(0'f32, c.r), 1'f32)
      c.g = minss(maxss(0'f32, c.g), 1'f32)
      c.b = minss(maxss(0'f32, c.b), 1'f32)
      c.a = minss(maxss(0'f32, c.a), 1'f32)
      self.color = c
    self.lightColor = self.getParticleLightColor(0'f32)
    self.noPhysics = false

proc getTexture(self: TerrainParticle, fullBlock: FullBlock, value: float32): TextureUVCoordinateSet {.impl: "terrainparticle_getTexture".} =
  var face = 0'i8
  if self.graphics.getBlock() != Block.mBed:
    if self.graphics.getBlock() == Block.mCactus:
      face = 2
    elif self.graphics.getBlock() == Block.mLever:
      face = 5
    elif self.graphics.getBlock() == Block.mBeacon:
      face = 2
  let graphics = self.graphics
  let variant = graphics.getBlock().getVariant(int32(fullBlock.data))
  BlockGraphics.chooseRandomTexture(value, graphics.getTextureVariations(face, variant))

proc render(self: TerrainParticle, tessellator: Tessellator, partialTicks: float32) {.impl: "terrainparticle_render".} =
  let uOff = self.uOffset * 0.25'f32
  var u1 = self.tex.u1
  var u0 = self.tex.u0
  var v0 = self.tex.v0
  let vOff = 0.25'f32 * self.vOffset
  var v1 = self.tex.v1
  let bounds = self.aabb.getBounds()
  let off = Particle.Off
  let x = ((self.pos.x - self.oldPos.x) * partialTicks + self.oldPos.x) - off.x
  let y = ((self.pos.y - self.oldPos.y) * partialTicks + self.oldPos.y) - off.y
  let z = ((self.pos.z - self.oldPos.z) * partialTicks + self.oldPos.z) - off.z
  let distSq = z * z + x * x + y * y
  if not (distSq >= Particle.MinDistSq):
    return
  u1 = u1 - u0
  u0 = uOff * u1 + u0
  u1 = u1 * 0.24975000321865082'f32 + u0
  u1 = minss(u1, 1'f32)
  v1 = v1 - v0
  v0 = vOff * v1 + v0
  v1 = v1 * 0.24975000321865082'f32 + v0
  v1 = minss(v1, 1'f32)
  let s = bounds.x * 0.5'f32
  tessellator.color(Color(
    r: self.lightColor.r * self.color.r,
    g: self.lightColor.g * self.color.g,
    b: self.lightColor.b * self.color.b,
    a: self.lightColor.a * self.color.a))
  self.updateVertexData(distSq)
  let d = self.vertexData
  tessellator.vertexUV(x - (d[2] + d[0]) * s, y - d[4] * s, z - (d[3] + d[1]) * s, u0, v1)
  tessellator.vertexUV((d[2] - d[0]) * s + x, d[4] * s + y, (d[3] - d[1]) * s + z, u0, v0)
  tessellator.vertexUV((d[2] + d[0]) * s + x, d[4] * s + y, (d[3] + d[1]) * s + z, u1, v0)
  tessellator.vertexUV((d[0] - d[2]) * s + x, y - d[4] * s, (d[1] - d[3]) * s + z, u1, v1)

proc destruct(self: TerrainParticle) {.impl: "terrainparticle_destruct".} =
  discard

proc getParticleTexture(self: TerrainParticle): MceTexturePtr {.impl: "terrainparticle_getParticleTexture".} =
  Particle.TERRAIN_ATLAS
