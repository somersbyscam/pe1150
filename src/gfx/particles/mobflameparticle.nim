import gamemath
import api
import gfxparticlestypes

proc construct(self: MobFlameParticle, region: BlockSource, kind: ParticleType) {.impl: "mobflameparticle_construct".} =
  construct(Particle(self), region, kind)
  self.entityId.id = -1
  self.offset = Vec3()
  self.color.b = 1'f32
  self.color.g = 1'f32
  self.color.r = 1'f32
  self.noPhysics = true
  self.unk4 = -0.25'f32
  var uv: TextureUVCoordinateSet
  construct(uv, 0'f32, 0'f32, 1'f32, 0.03125'f32, 0x10'u16, 0x200'u16, ResourceLocation(path: ""), 1'f32)
  self.uv = uv

proc init(self: MobFlameParticle, pos: Vec3, dir: Vec3, data: int32, engine: var ParticleEngine) {.impl: "mobflameparticle_init".} =
  let vx = self.velocity.x * 0.1'f32
  let vy = self.velocity.y * 0.1'f32
  let vz = 0.1'f32 * self.velocity.z
  self.velocity.x = vx + dir.x
  self.velocity.y = vy + dir.y
  self.velocity.z = vz + dir.z
  let s = self.size * 3'f32
  self.size = s
  self.baseSize = s
  self.lifetime = 0x19
  self.entityId.id = -1

proc getEntity(self: MobFlameParticle): Entity {.impl: "mobflameparticle_getEntity".} =
  if self.entityId.id == -1:
    return nil
  self.region.getLevel2().fetchEntity(self.entityId, false)

proc setEmittingEntity(self: MobFlameParticle, entity: Entity) {.impl: "mobflameparticle_setEmittingEntity".} =
  self.entityId = entity.getUniqueID()
  self.pos.y = self.pos.y + 0.7'f32
  let hw = entity.width * 0.5'f32
  let px = self.pos.x
  let ex = entity.pos.x
  let rx = nextFloat01(Particle.SharedRandom) * 0.2'f32 + -0.1'f32
  let py = self.pos.y
  let pz = self.pos.z
  let ey = entity.pos.y
  let ez = entity.pos.z
  let rz = nextFloat01(Particle.SharedRandom)
  self.offset.x = rx + (px - ex) * hw
  self.offset.y = py - ey
  self.offset.z = rz * 0.2'f32 + -0.1'f32 + (pz - ez) * hw
  self.rise = entity.height * 0.005'f32

proc render(self: MobFlameParticle, tessellator: Tessellator, partialTicks: float32) {.impl: "mobflameparticle_render".} =
  if self.age < self.lifetime:
    let f = floor(((float32(self.age) + partialTicks) / float32(self.lifetime)) * 32'f32) * 0.03125'f32
    self.uv.v0 = f
    self.uv.v1 = f + 0.03125'f32
    Particle_render(self, tessellator, partialTicks)

proc getParticleLightColor(self: MobFlameParticle, partialTicks: float32): Color {.impl: "mobflameparticle_getParticleLightColor".} =
  Color.WHITE

proc normalTick(self: MobFlameParticle) {.impl: "mobflameparticle_normalTick".} =
  self.oldPos = self.pos
  self.offset.y = self.offset.y + self.rise
  if self.entityId.id != -1:
    let entity = self.region.getLevel2().fetchEntity(self.entityId, false)
    if entity != nil:
      if not entity.isOnFire():
        self.lifetime = 0
        return
      self.rise = entity.height * 0.002'f32 + self.rise
      self.pos.x = entity.pos.x + self.offset.x
      self.pos.y = entity.pos.y + self.offset.y
      self.pos.z = entity.pos.z + self.offset.z
      return
  self.rise = self.rise + 0.002'f32

proc destruct(self: MobFlameParticle) {.impl: "mobflameparticle_destruct".} =
  discard

proc getParticleTexture(self: MobFlameParticle): MceTexturePtr {.impl: "mobflameparticle_getParticleTexture".} =
  Particle.FLAME_ATLAS
