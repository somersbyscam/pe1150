import gfxentitytypes
import ../models/gfxmodelstypes
import api

proc construct(self: WitherBossRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryGroup) {.impl: "witherbossrenderer_construct".} =
  var geometry = a2.getGeometry("geometry.witherBoss")
  let model = newWitherBossModel(geometry, false)
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/wither_boss/wither"), false)
  construct(MobRenderer(self), dispatcher, model, skin, 0.5'f32)
  destruct(skin)
  destruct(geometry)
  var armorGeometry = a2.getGeometry("geometry.witherBoss.armor")
  self.armorModel = newWitherBossModel(armorGeometry, true)
  destruct(armorGeometry)
  self.textures[0] = newMceTexturePtr(textures, ResourceLocation(path: "textures/entity/wither_boss/wither_armor"), false)
  self.textures[1] = newMceTexturePtr(textures, ResourceLocation(path: "textures/entity/wither_boss/wither"), false)
  self.textures[2] = newMceTexturePtr(textures, ResourceLocation(path: "textures/entity/wither_boss/wither_invulnerable"), false)
  self.setArmor(self.armorModel)

proc prepareArmor(self: WitherBossRenderer, mob: Mob, slot: ArmorSlot, partialTicks: float32): int32 {.impl: "witherbossrenderer_prepareArmor".} =
  let powered = WitherBoss(mob).isPowered()
  result = -1
  if int32(slot) == 1 and powered:
    let sway = mthTable(ftoi(0.02'f32 * float32(mob.tickCount) * mthSinScale() + 16384'f32)) * 3'f32
    let scroll = float32(mob.tickCount) * 0.01'f32
    let previous = mob.unke0
    mob.unke0 = true
    self.setupShaderParameters(mob, Color.WHITE, Color.WHITE, Vec4(x: sway, y: scroll, z: 1'f32, w: 1'f32), 1'f32, partialTicks)
    mob.unke0 = previous
    self.armorModel.activeTexture = addr self.textures[0]
    result = 1

proc getOverlayColor(self: WitherBossRenderer, entity: Entity, partialTicks: float32): Color {.impl: "witherbossrenderer_getOverlayColor".} =
  let wither = WitherBoss(entity)
  if wither.getInvulnerableTicks() < 1:
    return EntityShaderManager_getOverlayColor(self, entity, partialTicks)
  result = Color.WHITE
  result.a = wither.getOverlayAlpha()

proc render(self: WitherBossRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "witherbossrenderer_render".} =
  let ticks = WitherBoss(entity).getInvulnerableTicks()
  if ticks < 1 or (ticks < 0x51 and (ticks div 5) mod 2 == 1):
    self.renderModel(self.model, self.textures[1], entity, pos, yaw, partialTicks)
  else:
    self.renderModel(self.model, self.textures[2], entity, pos, yaw, partialTicks)

proc setupScale(self: WitherBossRenderer, mob: Mob, matrix: var Matrix, partialTicks: float32) {.impl: "witherbossrenderer_setupScale".} =
  let swelling = WitherBoss(mob).getSwellAmount(partialTicks)
  let wobble = 0.01'f32 * swelling * mthTable(ftoi(100'f32 * swelling * mthSinScale())) + 1'f32

  let clamped = minss(maxss(0'f32, swelling), 1'f32)
  let squared = clamped * clamped
  let fourth = squared * squared
  let spread = 0.4'f32 * fourth + 1'f32
  var vertical = (fourth * 0.1'f32 + 1'f32) / wobble
  let sideways = (spread + spread) * wobble
  vertical = vertical + vertical
  matScale(matrix, sideways, vertical, sideways)

proc destruct(self: WitherBossRenderer) {.impl: "witherbossrenderer_destruct".} =
  destruct(self.textures[2])
  destruct(self.textures[1])
  destruct(self.textures[0])
  if self.armorModel != nil:
    self.armorModel.destruct()
  self.armorModel = nil
  MobRenderer_destruct(self)
