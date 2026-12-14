import api
import gfxparticlestypes

proc construct(self: DragonBreathParticle, region: BlockSource, kind: ParticleType) {.impl: "dragonbreathparticle_construct".} =
  construct(Particle(self), region, kind)
  self.layer = 2

proc init(self: DragonBreathParticle, pos: Vec3, dir: Vec3, data: int32, engine: var ParticleEngine) {.impl: "dragonbreathparticle_init".} =
  self.velocity = dir
  self.color.r = Math.nextFloat(Particle.SharedRandom, 0.7176471'f32, 0.8745098'f32)
  self.color.g = Math.nextFloat(Particle.SharedRandom, 0'f32, 0'f32)
  self.color.b = Math.nextFloat(Particle.SharedRandom, 0.8235294'f32, 0.9764706'f32)
  let s = self.size * 0.75'f32
  self.size = s
  self.baseSize = s
  self.lifetime = d2i(20.0 / (float64(Math.random()) * 0.8 + 0.2))
  self.landed = false
  self.noPhysics = false

proc render(self: DragonBreathParticle, tessellator: Tessellator, partialTicks: float32) {.impl: "dragonbreathparticle_render".} =
  let t = ((float32(self.age) + partialTicks) / float32(self.lifetime)) * 32'f32

  let f = if 1'f32 < t: 1'f32 else: maxss(0'f32, t)
  self.size = f * self.baseSize
  Particle_render(self, tessellator, partialTicks)

proc normalTick(self: DragonBreathParticle) {.impl: "dragonbreathparticle_normalTick".} =
  self.oldPos = self.pos
  let age = self.age
  self.age = age + 1
  if self.lifetime <= age:
    return
  self.uv = TextureUVCoordinateSet.fromOldSystem(((age + 1) * 3) div self.lifetime + 5)
  if self.onGround:
    self.velocity.y = 0
    self.landed = true
  if self.landed:
    self.velocity.y = float32(float64(self.velocity.y) + 0.002)
  self.move(self.velocity)
  var vx = self.velocity.x
  var vz: float32
  if zfEq(self.pos.y, self.oldPos.y):
    vx = float32(float64(vx) * 1.1)
    self.velocity.x = vx
    vz = float32(float64(self.velocity.z) * 1.1)
    self.velocity.z = vz
  else:
    vz = self.velocity.z
  self.velocity.x = vx * 0.96'f32
  self.velocity.z = vz * 0.96'f32
  if self.landed:
    self.velocity.y = self.velocity.y * 0.96'f32

proc destruct(self: DragonBreathParticle) {.impl: "dragonbreathparticle_destruct".} =
  discard
