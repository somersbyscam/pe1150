import api
import gfxparticlestypes

proc construct(self: PortalParticle, region: BlockSource, kind: ParticleType) {.impl: "portalparticle_construct".} =
  construct(Particle(self), region, kind)
  self.lifetime = 0x10
  self.noPhysics = true
  self.uv = TextureUVCoordinateSet.fromOldSystem(0x50)

proc init(self: PortalParticle, pos: Vec3, dir: Vec3, data: int32, engine: var ParticleEngine) {.impl: "portalparticle_init".} =
  var random = initRandom()
  self.uv = TextureUVCoordinateSet.fromOldSystem(int32(random.genrand_int32() and 7))
  self.lifetime = int32(random.genrand_int32() mod 10) + 0x28
  self.velocity = dir
  self.startPos = pos
  self.pos = pos
  let s = nextFloat01(random) * 0.2'f32 + 0.5'f32
  self.size = s
  self.baseSize = s
  let c = nextFloat01(random)
  self.color.r = 0.6'f32 * c + 0.4'f32
  self.color.g = 0.18'f32 * c + 0.120000005'f32
  self.color.b = c * 0.54'f32 + 0.35999998'f32
  self.normalTick()

proc render(self: PortalParticle, tessellator: Tessellator, partialTicks: float32) {.impl: "portalparticle_render".} =
  let t = 1'f32 - (float32(self.age) + partialTicks) / float32(self.lifetime)
  self.size = (1'f32 - t * t) * self.baseSize
  Particle_render(self, tessellator, partialTicks)

proc normalTick(self: PortalParticle) {.impl: "portalparticle_normalTick".} =
  self.oldPos = self.pos
  let t = float32(self.age) / float32(self.lifetime)
  let f = t * t * -2'f32 + 1'f32 + t
  self.pos.x = self.velocity.x * f + self.startPos.x
  self.pos.y = (1'f32 - t) + self.startPos.y + self.velocity.y * f
  self.pos.z = f * self.velocity.z + self.startPos.z

proc destruct(self: PortalParticle) {.impl: "portalparticle_destruct".} =
  discard
