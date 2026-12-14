import gfxentitytypes
import ../models/gfxmodelstypes
import api

proc construct(self: SlimeRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: SlimeModel, a3: SlimeModel) {.impl: "slimerenderer_construct".} =
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/slime/slime"), false)
  construct(MobRenderer(self), dispatcher, a2, skin, 0.25'f32)
  destruct(skin)
  self.outerModel = a3
  self.outerMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "slime_outer")
  self.outerModel.activeMaterial = addr self.outerMaterial
  self.outerModel.activeTexture = addr self.skin

proc prepareArmor(self: SlimeRenderer, mob: Mob, slot: ArmorSlot, partialTicks: float32): int32 {.impl: "slimerenderer_prepareArmor".} =
  result = -1
  if not mob.isInvisible():
    if int32(slot) == 1:
      ShaderColor.currentShaderColor.setColor(Color.WHITE)
    elif int32(slot) == 0:
      self.setArmor(self.outerModel)
      result = 1

proc render(self: SlimeRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "slimerenderer_render".} =
  MobRenderer_render(self, entity, pos, yaw, partialTicks)

proc setupScale(self: SlimeRenderer, mob: Mob, matrix: var Matrix, partialTicks: float32) {.impl: "slimerenderer_setupScale".} =
  let slime = Slime(mob)
  let size = float32(slime.getSlimeSize())
  let squish = slime.getSquishValue()
  let oldSquish = slime.getOldSquishValue()
  var tall = ((squish - oldSquish) * partialTicks + oldSquish) / (0.5'f32 * size + 1'f32) + 1'f32
  let wide = (1'f32 / tall) * size
  tall = tall * size
  matScale(matrix, wide, tall, wide)

proc destruct(self: SlimeRenderer) {.impl: "slimerenderer_destruct".} =
  destruct(self.outerMaterial)
  if self.outerModel != nil:
    self.outerModel.destruct()
  self.outerModel = nil
  MobRenderer_destruct(self)
