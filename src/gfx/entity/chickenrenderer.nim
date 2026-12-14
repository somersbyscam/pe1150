import ../models/gfxmodelstypes
import api

proc construct(self: ChickenRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: Model, a3: float32) {.impl: "chickenrenderer_construct".} =
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/chicken"), false)
  construct(MobRenderer(self), dispatcher, a2, skin, a3)
  destruct(skin)

proc getBob(self: ChickenRenderer, mob: Mob, partialTicks: float32): float32 {.impl: "chickenrenderer_getBob".} =
  let chicken = Chicken(mob)
  let flapPrev = chicken.getOFlap()
  let flap = chicken.getFlap()
  let flapPrev2 = chicken.getOFlap()
  let speedPrev = chicken.getOFlapSpeed()
  let speed = chicken.getFlapSpeed()
  let speedPrev2 = chicken.getOFlapSpeed()
  (mthTable(ftoi(((flap - flapPrev2) * partialTicks + flapPrev) * mthSinScale())) + 1'f32) * ((speed - speedPrev2) * partialTicks + speedPrev)

proc destruct(self: ChickenRenderer) {.impl: "chickenrenderer_destruct".} =
  MobRenderer_destruct(self)
