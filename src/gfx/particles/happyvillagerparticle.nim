import api
import gfxparticlestypes

proc construct(self: HappyVillagerParticle, region: BlockSource, kind: ParticleType) {.impl: "happyvillagerparticle_construct".} =
  construct(SuspendedTownParticle(self), region, kind)
  self.uv = TextureUVCoordinateSet.fromOldSystem(0x52)

proc init(self: HappyVillagerParticle, pos: Vec3, dir: Vec3, data: int32, engine: var ParticleEngine) {.impl: "happyvillagerparticle_init".} =
  SuspendedTownParticle_init(self, pos, dir, data, engine)
  self.color = Color.WHITE

proc destruct(self: HappyVillagerParticle) {.impl: "happyvillagerparticle_destruct".} =
  discard
