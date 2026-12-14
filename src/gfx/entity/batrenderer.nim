import ../models/gfxmodelstypes
import api

proc construct(self: BatRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryPtr) {.impl: "batrenderer_construct".} =
  let model = newBatModel(a2)
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/bat"), false)
  construct(MobRenderer(self), dispatcher, model, skin, 0.25'f32)
  destruct(skin)

proc setupScale(self: BatRenderer, mob: Mob, matrix: var Matrix, partialTicks: float32) {.impl: "batrenderer_setupScale".} =
  matScale(matrix, 0.35'f32)

proc setupRotations(self: BatRenderer, entity: Entity, bob: float32, bodyYaw: float32, matrix: var Matrix, partialTicks: float32) {.impl: "batrenderer_setupRotations".} =
  if not entity.isResting():
    let wobble = mthTable(ftoi(0.3'f32 * bob * mthSinScale() + 16384'f32)) * 0.1'f32
    for i in 0 .. 3:
      matrix.m[12 + i] = matrix.m[4 + i] * wobble + matrix.m[12 + i]
  else:
    for i in 0 .. 3:
      matrix.m[12 + i] = matrix.m[12 + i] - matrix.m[4 + i] * 0.1'f32
  MobRenderer_setupRotations(self, entity, bob, bodyYaw, matrix, partialTicks)

proc destruct(self: BatRenderer) {.impl: "batrenderer_destruct".} =
  MobRenderer_destruct(self)
