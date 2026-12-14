import ../models/gfxmodelstypes
import api

proc construct(self: EvocationIllagerRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: Model) {.impl: "evocationillagerrenderer_construct".} =
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/illager/evoker"), false)
  construct(MobRenderer(self), dispatcher, a2, skin, 0.5'f32)
  destruct(skin)
  self.texture = newMceTexturePtr(textures, ResourceLocation(path: "textures/entity/illager/evoker"), false)
  self.model.activeTexture = addr self.texture

proc setupScale(self: EvocationIllagerRenderer, mob: Mob, matrix: var Matrix, partialTicks: float32) {.impl: "evocationillagerrenderer_setupScale".} =
  matScale(matrix, 0.9375'f32)

proc destruct(self: EvocationIllagerRenderer) {.impl: "evocationillagerrenderer_destruct".} =
  destruct(self.texture)
  MobRenderer_destruct(self)
