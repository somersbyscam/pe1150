import api
import gfxparticlestypes

proc construct(self: EnchantingTableParticle, region: BlockSource, kind: ParticleType) {.impl: "enchantingtableparticle_construct".} =
  construct(Particle(self), region, kind)
  self.baseSize = 0
  self.startPos = Vec3()

proc init(self: EnchantingTableParticle, pos: Vec3, dir: Vec3, data: int32, engine: var ParticleEngine) {.impl: "enchantingtableparticle_init".} =
  self.velocity = dir
  self.startPos = pos
  let p = vec3(dir.x + pos.x, dir.y + pos.y, dir.z + pos.z)
  self.oldPos = p
  self.setPos(p)
  let c = nextFloat01(Particle.SharedRandom)
  let blue = 0.6'f32 * c + 0.4'f32
  let s = nextFloat01(Particle.SharedRandom) * 0.5'f32 + 0.2'f32
  self.size = s
  self.baseSize = s
  let rg = c * 0.54'f32 + 0.35999998450279236'f32
  self.color.r = rg
  self.color.g = rg
  self.color.b = blue
  self.color.a = 1'f32
  self.lifetime = f2i(nextFloat01(Particle.SharedRandom) * 40'f32 + 10'f32)
  self.noPhysics = true
  self.uv = TextureUVCoordinateSet.fromOldSystem(int32(Particle.SharedRandom.genrand_int32() mod 0x1a) + 0xe1)

proc normalTick(self: EnchantingTableParticle) {.impl: "enchantingtableparticle_normalTick".} =
  self.oldPos = self.pos
  let t = float32(self.age) / float32(self.lifetime)
  let f = 1'f32 - t
  self.pos.x = self.velocity.x * f + self.startPos.x
  self.pos.y = t * t * -1.2'f32 * t + self.startPos.y + self.velocity.y * f
  self.pos.z = f * self.velocity.z + self.startPos.z

proc destruct(self: EnchantingTableParticle) {.impl: "enchantingtableparticle_destruct".} =
  discard
