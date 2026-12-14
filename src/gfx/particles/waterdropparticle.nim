import api
import gfxparticlestypes

proc construct(self: WaterDropParticle, region: BlockSource, kind: ParticleType) {.impl: "waterdropparticle_construct".} =
  construct(Particle(self), region, kind)

proc init(self: WaterDropParticle, pos: Vec3, dir: Vec3, data: int32, engine: var ParticleEngine) {.impl: "waterdropparticle_init".} =
  self.velocity.x = self.velocity.x * 0.3'f32
  self.velocity.y = nextFloat01(Particle.SharedRandom) * 0.2'f32 + 0.1'f32
  self.velocity.z = 0.3'f32 * self.velocity.z
  self.color.r = 1'f32
  self.color.g = 1'f32
  self.color.b = 1'f32
  self.uv = TextureUVCoordinateSet.fromOldSystem(int32(Particle.SharedRandom.genrand_int32() and 3) + 0x13)
  self.setSize(0.01'f32)
  self.gravity = 0.06'f32
  self.lifetime = f2i(8'f32 / (nextFloat01(Particle.SharedRandom) * 0.8'f32 + 0.2'f32))

proc normalTick(self: WaterDropParticle) {.impl: "waterdropparticle_normalTick".} =
  self.oldPos = self.pos
  self.velocity.y = self.velocity.y - self.gravity
  self.move(self.velocity)
  self.velocity.x = self.velocity.x * 0.98'f32
  self.velocity.y = self.velocity.y * 0.98'f32
  self.velocity.z = 0.98'f32 * self.velocity.z
  if self.onGround:
    if not (nextFloat01(Particle.SharedRandom) >= 0.5'f32):
      self.lifetime = 0
    self.velocity.x = self.velocity.x * 0.7'f32
    self.velocity.z = 0.7'f32 * self.velocity.z
  let material = self.region.getBlock(initBlockPos(self.pos)).getMaterial()
  if not material.isLiquid() and not material.isSolid():
    return
  let iy = f2i(self.pos.y)
  let fy = int32(ord(self.pos.y < float32(iy)))
  let ix = f2i(self.pos.x)
  let iz = f2i(self.pos.z)
  let data = self.region.getData(
    ix -% int32(ord(self.pos.x < float32(ix))), iy -% fy,
    iz -% int32(ord(self.pos.z < float32(iz))))
  let h = LiquidBlock.getHeightFromData(int32(data) and 0xff)
  let top = float32((iy +% 1) -% fy) - h
  if self.pos.y < top:
    self.lifetime = 0

proc shouldUpdateVertexData(self: WaterDropParticle, partialTicks: float32): bool {.impl: "waterdropparticle_shouldUpdateVertexData".} =
  false

proc destruct(self: WaterDropParticle) {.impl: "waterdropparticle_destruct".} =
  discard
