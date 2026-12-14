import gamemath
import api
import gfxentitytypes

const noUvAnim = Vec4(x: 0'f32, y: 0'f32, z: 1'f32, w: 1'f32)
const fullUvAnim = Vec4(x: 1'f32, y: 1'f32, z: 1'f32, w: 1'f32)

proc glintScroll(scaleX: float32): tuple[x, y: float32] =
  let time = getTimeMs()
  let inv = 1'f32 / scaleX
  result.x = float32(time mod 1750) * cast[float32](0xba15cbec'u32) * inv
  result.y = float32(time mod 3000) * cast[float32](0x39aec33e'u32) * inv

proc foilScale(uv: TextureUVCoordinateSet): Vec2 =
  let width = float32(uv.texWidth)
  var uHigh: float32
  var uLow: float32
  if not (uv.u1 > uv.u0):
    uHigh = round(uv.u0 * width)
    uLow = round(uv.u1 * width)
  else:
    uHigh = round(uv.u1 * width)
    uLow = round(uv.u0 * width)
  let height = float32(uv.texHeight)
  var vHigh: float32
  var vLow: float32
  if not (uv.v1 > uv.v0):
    vHigh = round(uv.v0 * height)
    vLow = round(uv.v1 * height)
  else:
    vHigh = round(uv.v1 * height)
    vLow = round(uv.v0 * height)
  Vec2(
    x: (width / float32((ftoi(uHigh) -% ftoi(uLow)) and 0xffff)) * 0.5'f32,
    y: (height / float32((ftoi(vHigh) -% ftoi(vLow)) and 0xffff)) * 0.5'f32)

proc construct(self: EntityShaderManager) {.impl: "entityshadermanager_construct".} =
  let group = MceRenderMaterialGroup.switchable
  self.entityMaterial = newMceMaterialPtr(group, "entity")
  self.transparentEntityMaterial = newMceMaterialPtr(group, "entity_alphatest")
  self.staticMaterial = newMceMaterialPtr(group, "entity_static")

proc getEntityMaterial(self: EntityShaderManager): MceMaterialPtr {.impl: "entityshadermanager_getEntityMaterial".} =
  self.entityMaterial

proc getTransparentEntityMaterial(self: EntityShaderManager): MceMaterialPtr {.impl: "entityshadermanager_getTransparentEntityMaterial".} =
  self.transparentEntityMaterial

proc getStaticMaterial(self: EntityShaderManager): MceMaterialPtr {.impl: "entityshadermanager_getStaticMaterial".} =
  self.staticMaterial

proc setupShaderParameters(self: EntityShaderManager, brightness: float32, overlay: Color, a2: bool) {.impl: "entityshadermanager_setupShaderParameters".} =
  let buffers = MceGlobalConstantBuffers.instance
  var alpha = 1'f32
  if a2:
    alpha = -1'f32
  buffers.entityConstants.tileLightColor.putFloat4(brightness, brightness, brightness, alpha)
  buffers.entityConstants.overlayColor.putColor(overlay)
  buffers.syncEntityConstants()

proc setupShaderParameters(self: EntityShaderManager, entity: Entity, partialTicks: float32) {.impl: "entityshadermanager_setupShaderParametersV2".} =
  let overlay = self.getOverlayColor(entity, partialTicks)
  self.setupShaderParameters(entity, overlay, entity.unke4, Color.BLACK, 0'f32, 0'f32, 0'f32, 0'f32, Vec2.ONE, noUvAnim, 1'f32, false)

proc setupShaderParameters(self: EntityShaderManager, entity: Entity, overlay: Color, a2: Color, uvAnim: Vec4, partialTicks: float32, a5: float32) {.impl: "entityshadermanager_setupShaderParametersV3".} =
  self.setupShaderParameters(entity, overlay, a2, Color.BLACK, 0'f32, 0'f32, 0'f32, 0'f32, Vec2.ONE, uvAnim, partialTicks, false)

proc setupShaderParameters(self: EntityShaderManager, entity: Entity, overlay: Color, partialTicks: float32, a3: bool) {.impl: "entityshadermanager_setupShaderParametersV4".} =
  self.setupShaderParameters(entity, overlay, entity.unke4, Color.BLACK, 0'f32, 0'f32, 0'f32, 0'f32, Vec2.ONE, noUvAnim, 1'f32, a3)

proc setupShaderParameters(self: EntityShaderManager, entity: Entity, overlay: Color, a2: Color, a3: Color, a4: float32, a5: float32, a6: float32, a7: float32, uvScale: Vec2, uvAnim: Vec4, a10: float32, a11: bool) {.impl: "entityshadermanager_setupShaderParametersV5".} =
  let buffers = MceGlobalConstantBuffers.instance
  let constants = buffers.entityConstants
  let pos = entity.getPos()
  if a11:
    constants.tileLightColor.putColor(Color.WHITE)
  else:
    var color = Color.WHITE
    if not entity.unke0:
      var upper: BlockPos
      var lower: BlockPos
      construct(upper, Vec3(x: pos.x, y: entity.aabb.max.y + 0.01'f32, z: pos.z))
      construct(lower, Vec3(x: pos.x, y: entity.aabb.min.y + -0.01'f32, z: pos.z))
      var light = entity.getRegion().getLightColor(upper, Brightness.MIN)
      if upper.y != lower.y:
        let next = entity.getRegion().getLightColor(lower, Brightness.MIN)
        light.sky = max(light.sky, next.sky)
        light.blk = max(light.blk, next.blk)
      if entity.unke1:
        var west: BlockPos
        var east: BlockPos
        var north: BlockPos
        var south: BlockPos
        construct(west, Vec3(x: entity.aabb.min.x, y: pos.y, z: pos.z))
        construct(east, Vec3(x: entity.aabb.max.x, y: pos.y, z: pos.z))
        construct(north, Vec3(x: pos.x, y: pos.y, z: entity.aabb.min.z))
        construct(south, Vec3(x: pos.x, y: pos.y, z: entity.aabb.max.z))
        if west.x != east.x:
          for p in [west, east]:
            let next = entity.getRegion().getLightColor(p, Brightness.MIN)
            light.sky = max(light.sky, next.sky)
            light.blk = max(light.blk, next.blk)
        if north.z != south.z:
          for p in [north, south]:
            let next = entity.getRegion().getLightColor(p, Brightness.MIN)
            light.sky = max(light.sky, next.sky)
            light.blk = max(light.blk, next.blk)
      color = LightTexture.getColorForUV(light)
      if entity.getDimension().hasCeiling():
        color.a = -1'f32
      else:
        color.a = 1'f32
    color.r = color.r * a10
    color.g = color.g * a10
    color.b = a10 * color.b
    constants.tileLightColor.putColor(color)
  constants.overlayColor.putColor(overlay)
  constants.changeColor.putColor(a2)
  constants.glintColor.putColor(a3)
  constants.uvAnim.putVec4(uvAnim)
  constants.uvOffset.putFloat2(a4, a5)
  constants.uvRotation.putFloat2(a6 * Math.DEGRAD, a7 * Math.DEGRAD)
  constants.glintUVScale.putFloat2(uvScale.x, uvScale.y)
  buffers.syncEntityConstants()

proc setupShaderParameters(self: EntityShaderManager, entity: Entity, overlay: Color, partialTicks: float32, uvAnim: Vec4) {.impl: "entityshadermanager_setupShaderParametersV6".} =
  self.setupShaderParameters(entity, overlay, entity.unke4, Color.BLACK, 0'f32, 0'f32, 0'f32, 0'f32, Vec2.ONE, uvAnim, 1'f32, false)

proc setupShaderParameters(self: EntityShaderManager, entity: Entity, overlay: Color, a2: Color, partialTicks: float32, a4: bool) {.impl: "entityshadermanager_setupShaderParametersV7".} =
  self.setupShaderParameters(entity, overlay, a2, Color.BLACK, 0'f32, 0'f32, 0'f32, 0'f32, Vec2.ONE, noUvAnim, 1'f32, a4)

proc setupShaderParameters(self: EntityShaderManager, entity: Entity, overlay: Color, a2: Color, a3: float32, a4: float32, a5: float32, a6: float32, uvScale: Vec2, a8: float32) {.impl: "entityshadermanager_setupShaderParametersV8".} =
  let computed = self.getOverlayColor(entity, a8)
  self.setupShaderParameters(entity, computed, overlay, a2, a3, a4, a5, a6, uvScale, noUvAnim, 1'f32, false)

proc setupFoilShaderParameters(self: EntityShaderManager, entity: Entity, uv: TextureUVCoordinateSet, partialTicks: float32) {.impl: "entityshadermanager_setupFoilShaderParameters".} =
  let scale = foilScale(uv)
  let scroll = glintScroll(scale.x)
  let overlay = self.getOverlayColor(entity, partialTicks)
  self.setupShaderParameters(entity, overlay, Color.WHITE, EntityShaderManager.glintColor, scroll.x, scroll.y, -20'f32, 80'f32, scale, fullUvAnim, 1'f32, false)

proc setupFoilShaderParameters(self: EntityShaderManager, entity: Entity, color: Color, uvScale: Vec2, partialTicks: float32, a4: bool) {.impl: "entityshadermanager_setupFoilShaderParametersV2".} =
  let scroll = glintScroll(uvScale.x)
  let overlay = self.getOverlayColor(entity, partialTicks)
  self.setupShaderParameters(entity, overlay, color, EntityShaderManager.glintColor, scroll.x, scroll.y, -20'f32, 80'f32, uvScale, fullUvAnim, 1'f32, a4)

proc setupFoilShaderParameters(self: EntityShaderManager, entity: Entity, color: Color, uv: TextureUVCoordinateSet, partialTicks: float32) {.impl: "entityshadermanager_setupFoilShaderParametersV3".} =
  let scale = foilScale(uv)
  let scroll = glintScroll(scale.x)
  let overlay = self.getOverlayColor(entity, partialTicks)
  self.setupShaderParameters(entity, overlay, color, EntityShaderManager.glintColor, scroll.x, scroll.y, -20'f32, 80'f32, scale, fullUvAnim, 1'f32, false)

proc setupFoilShaderParameters(self: EntityShaderManager, uv: TextureUVCoordinateSet) {.impl: "entityshadermanager_setupFoilShaderParametersV4".} =
  let scale = foilScale(uv)
  self.setupFoilShaderParameters(Color.NIL, Color.WHITE, scale)

proc setupFoilShaderParameters(self: EntityShaderManager, color: Color, uvScale: Vec2) {.impl: "entityshadermanager_setupFoilShaderParametersV5".} =
  self.setupFoilShaderParameters(color, Color.WHITE, uvScale)

proc setupFoilShaderParameters(self: EntityShaderManager, uvScale: Vec2) {.impl: "entityshadermanager_setupFoilShaderParametersV6".} =
  self.setupFoilShaderParameters(Color.NIL, Color.WHITE, uvScale)

proc setupFoilShaderParameters(self: EntityShaderManager, a0: Color, a1: Color, uvScale: Vec2) {.impl: "entityshadermanager_setupFoilShaderParametersV7".} =
  let scroll = glintScroll(uvScale.x)
  let buffers = MceGlobalConstantBuffers.instance
  let constants = buffers.entityConstants
  constants.tileLightColor.putColor(Color.WHITE)
  constants.overlayColor.putColor(a0)
  constants.changeColor.putColor(a1)
  constants.glintColor.putColor(EntityShaderManager.glintColor)
  constants.uvAnim.putVec4(fullUvAnim)
  constants.uvOffset.putFloat2(scroll.x, scroll.y)
  constants.uvRotation.putFloat2(-20'f32 * Math.DEGRAD, Math.DEGRAD * 80'f32)
  constants.glintUVScale.putFloat2(uvScale.x, uvScale.y)
  buffers.syncEntityConstants()

proc setupShaderParameters(self: EntityShaderManager, overlay: Color, a1: Color, a2: Color, a3: float32, a4: float32, a5: float32, a6: float32, uvScale: Vec2, uvAnim: Vec4, a9: float32) {.impl: "entityshadermanager_setupShaderParametersV9".} =
  let buffers = MceGlobalConstantBuffers.instance
  let constants = buffers.entityConstants
  constants.tileLightColor.putColor(Color.WHITE)
  constants.overlayColor.putColor(overlay)
  constants.changeColor.putColor(a1)
  constants.glintColor.putColor(a2)
  constants.uvAnim.putVec4(uvAnim)
  constants.uvOffset.putFloat2(a3, a4)
  constants.uvRotation.putFloat2(a5 * Math.DEGRAD, Math.DEGRAD * a6)
  constants.glintUVScale.putFloat2(uvScale.x, uvScale.y)
  buffers.syncEntityConstants()

proc setupShaderParameters(self: EntityShaderManager, region: BlockSource, pos: BlockPos, a2: float32, uvScale: Vec2) {.impl: "entityshadermanager_setupShaderParametersV10".} =
  let light = region.getLightColor(pos, Brightness.MIN)
  let buffers = MceGlobalConstantBuffers.instance
  let constants = buffers.entityConstants
  var color = LightTexture.getColorForUV(light)
  if region.getDimension2().hasCeiling():
    color.a = -1'f32
  else:
    color.a = 1'f32
  constants.tileLightColor.putColor(color)
  constants.changeColor.putColor(Color.WHITE)
  constants.overlayColor.putColor(Color.NIL)
  constants.glintUVScale.putFloat2(uvScale.x, uvScale.y)
  buffers.syncEntityConstants()

proc setupShaderParameters(self: EntityShaderManager, region: BlockSource, pos: BlockPos, color: Color, a3: float32, uvScale: Vec2) {.impl: "entityshadermanager_setupShaderParametersV11".} =
  let light = region.getLightColor(pos, Brightness.MIN)
  let buffers = MceGlobalConstantBuffers.instance
  let constants = buffers.entityConstants
  var tile = LightTexture.getColorForUV(light)
  if region.getDimension2().hasCeiling():
    tile.a = -1'f32
  else:
    tile.a = 1'f32
  constants.tileLightColor.putColor(tile)
  constants.changeColor.putColor(color)
  constants.overlayColor.putColor(Color.NIL)
  constants.glintUVScale.putFloat2(uvScale.x, uvScale.y)
  buffers.syncEntityConstants()

proc getOverlayColor(self: EntityShaderManager, entity: Entity, partialTicks: float32): Color {.impl: "entityshadermanager_getOverlayColor".} =
  if entity.unk180 >= 0:
    let elapsed = entity.tickCount - entity.unk180
    var strength = 0'f32
    var apply = false
    if entity.onFire == 0 and not entity.isOnFire():
      if not (4 < elapsed):
        strength = float32(elapsed) * 0.2'f32
        if not (1'f32 < strength):
          strength = maxss(strength, 0'f32)
          strength = 1'f32 - strength
          apply = 0'f32 < strength
    else:
      let scaled = 0.2'f32 * float32(elapsed)
      if 1'f32 < scaled:
        strength = 1'f32
        apply = true
      else:
        strength = maxss(scaled, 0'f32)
        apply = 0'f32 < strength
    if apply:
      result = Color.NIL
      let s = sin(float32(elapsed) * 0.1'f32 * Math.PI)
      result.r = 0.8'f32
      result.g = s * s * -0.15'f32 + 0.3'f32
      result.a = strength * strength * 0.7'f32 * (-2'f32 * strength + 3'f32)
      return
  if entity.hasCategory(EntityCategory(2)):
    let mob = Mob(entity)
    if 0 < mob.hurtTime or 0 < mob.deathTime:
      return entity.getHurtColor()
    if entity.unkbc0:
      entity.unkbc0 = false
      return Color(r: 1'f32, g: 1'f32, b: 1'f32, a: 0.15'f32)
  Color.NIL

proc destruct(self: EntityShaderManager) {.impl: "entityshadermanager_destruct".} =
  destruct(self.staticMaterial)
  destruct(self.transparentEntityMaterial)
  destruct(self.entityMaterial)
