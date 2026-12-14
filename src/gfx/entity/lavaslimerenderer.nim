import ../models/gfxmodelstypes
import api

proc construct(self: LavaSlimeRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: LavaSlimeModel) {.impl: "lavaslimerenderer_construct".} =
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/slime/magmacube"), false)
  construct(MobRenderer(self), dispatcher, a2, skin, 0.25'f32)
  destruct(skin)

proc setupScale(self: LavaSlimeRenderer, mob: Mob, matrix: var Matrix, partialTicks: float32) {.impl: "lavaslimerenderer_setupScale".} =
  let slime = Slime(mob)
  let size = float32(slime.getSlimeSize())
  let oldSquish = slime.getOldSquishValue()
  let squish = slime.getSquishValue()
  var tall = ((squish - oldSquish) * partialTicks + oldSquish) / (0.5'f32 * size + 1'f32) + 1'f32
  let wide = (1'f32 / tall) * size
  tall = tall * size
  matScale(matrix, wide, tall, wide)

proc destruct(self: LavaSlimeRenderer) {.impl: "lavaslimerenderer_destruct".} =
  MobRenderer_destruct(self)
