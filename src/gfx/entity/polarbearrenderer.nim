import ../models/gfxmodelstypes
import api

proc construct(self: PolarBearRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: Model, a3: float32) {.impl: "polarbearrenderer_construct".} =
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/polarbear"), false)
  construct(MobRenderer(self), dispatcher, a2, skin, a3)
  destruct(skin)

proc setupScale(self: PolarBearRenderer, mob: Mob, matrix: var Matrix, partialTicks: float32) {.impl: "polarbearrenderer_setupScale".} =
  matScale(matrix, 1.2'f32)

proc destruct(self: PolarBearRenderer) {.impl: "polarbearrenderer_destruct".} =
  MobRenderer_destruct(self)
