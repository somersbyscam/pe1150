import ../models/gfxmodelstypes
import api

proc construct(self: CreeperRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryGroup) {.impl: "creeperrenderer_construct".} =
  var geometry = a2.getGeometry("geometry.creeper")
  let model = newCreeperModel(geometry, false)
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/creeper/creeper"), false)
  construct(MobRenderer(self), dispatcher, model, skin, 0.5'f32)
  destruct(skin)
  destruct(geometry)
  var chargedGeometry = a2.getGeometry("geometry.creeper.charged")
  self.armorModel = newCreeperModel(chargedGeometry, true)
  destruct(chargedGeometry)
  self.armorTexture = newMceTexturePtr(textures, ResourceLocation(path: "textures/entity/creeper/creeper_armor"), false)
  self.setArmor(self.armorModel)

proc setupScale(self: CreeperRenderer, mob: Mob, matrix: var Matrix, partialTicks: float32) {.impl: "creeperrenderer_setupScale".} =
  let swelling = Creeper(mob).getSwelling(partialTicks)
  let wobble = 0.01'f32 * swelling * mthTable(ftoi(100'f32 * swelling * mthSinScale())) + 1'f32

  let clamped = minss(maxss(0'f32, swelling), 1'f32)
  let squared = clamped * clamped
  let fourth = squared * squared
  let sideways = (0.4'f32 * fourth + 1'f32) * wobble
  let vertical = (fourth * 0.1'f32 + 1'f32) / wobble
  matScale(matrix, sideways, vertical, sideways)

proc getOverlayColor(self: CreeperRenderer, entity: Entity, partialTicks: float32): Color {.impl: "creeperrenderer_getOverlayColor".} =
  let creeper = Creeper(entity)
  if (ftoi(creeper.getSwelling(partialTicks) * 10'f32) and 1) == 0 or creeper.getSwellDir() < 0:
    return EntityShaderManager_getOverlayColor(self, entity, partialTicks)
  Color.WHITE

proc prepareArmor(self: CreeperRenderer, mob: Mob, slot: ArmorSlot, partialTicks: float32): int32 {.impl: "creeperrenderer_prepareArmor".} =
  let powered = mob.isPowered()
  result = -1
  if int32(slot) == 1 and powered:
    let scroll = (float32(mob.tickCount) + partialTicks) * 0.01'f32
    let previous = mob.unke0
    mob.unke0 = true
    self.setupShaderParameters(mob, Color.WHITE, Color.WHITE, Vec4(x: scroll, y: scroll, z: 1'f32, w: 1'f32), 0.5'f32, partialTicks)
    mob.unke0 = previous
    self.armorModel.activeTexture = addr self.armorTexture
    result = 1

proc destruct(self: CreeperRenderer) {.impl: "creeperrenderer_destruct".} =
  destruct(self.armorTexture)
  if self.armorModel != nil:
    self.armorModel.destruct()
  self.armorModel = nil
  MobRenderer_destruct(self)
