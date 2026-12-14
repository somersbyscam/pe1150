import api
import ../models/gfxmodelstypes
import crossedarmsitem

proc construct(self: WitchRenderer, a0: EntityRenderDispatcher, a1: Model, a2: MceTexturePtr) {.impl: "witchrenderer_construct".} =
  let skin = newMceTexturePtr(a2)
  construct(MobRenderer(self), a0, a1, skin, 0.5'f32)
  destruct(skin)

proc destruct(self: WitchRenderer) {.impl: "witchrenderer_destruct".} =
  MobRenderer_destruct(self)

proc render(self: WitchRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "witchrenderer_render".} =
  let model = WitchModel(self.model)
  let item = Mob(entity).getCarriedItem()
  var holding = false
  if item.valid and item.item != nil:
    holding = not item[].isNull()
  model.unk564 = holding
  MobRenderer_render(self, entity, pos, yaw, partialTicks)

proc setupScale(self: WitchRenderer, mob: Mob, matrix: var Matrix, partialTicks: float32) {.impl: "witchrenderer_setupScale".} =
  matScale(matrix, 0.9375'f32)

proc additionalRendering(self: WitchRenderer, model: Model, mob: Mob, a2: float32, a3: float32, a4: float32, a5: float32, a6: float32, a7: float32, a8: float32) {.impl: "witchrenderer_additionalRendering".} =
  let item = mob.getCarriedItem()
  if not item.valid or item.item == nil or item[].isNull():
    return
  model.setupAnim(a3, a4, a5, a6, a7, a8)
  var mref = MatrixStack.World.push()
  poseCrossedArmsItem(mref.deref()[], mob, item)
  self.dispatcher.itemInHandRenderer.renderItem(mob, item[], false, a2, false, true)
  destruct(mref)
