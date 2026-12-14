import api
import gfxparticlestypes

proc construct(self: AngryVillagerParticle, region: BlockSource, kind: ParticleType) {.impl: "angryvillagerparticle_construct".} =
  construct(HeartParticle(self), region, kind)
  self.uv = TextureUVCoordinateSet.fromOldSystem(0x51)
  self.color = Color.WHITE

proc destruct(self: AngryVillagerParticle) {.impl: "angryvillagerparticle_destruct".} =
  discard
