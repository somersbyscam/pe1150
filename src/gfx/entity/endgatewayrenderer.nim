import gfxentitytypes
import ../models/gfxmodelstypes
import gamemath
import beaconrenderer
import api

proc construct(self: EndGatewayRenderer, textures: MceTextureGroup) {.impl: "endgatewayrenderer_construct".} =
  construct(BaseEntityRenderer(self))
  self.beamHeight = 256'i16
  self.texture = newMceTexturePtr(textures, ResourceLocation(path: "textures/entity/beacon_beam"), false)
  let group = MceRenderMaterialGroup.switchable
  self.material = newMceMaterialPtr(group, "beacon_beam")
  self.alphaMaterial = newMceMaterialPtr(group, "beacon_beam_transparent")

proc render(self: EndGatewayRenderer, region: BlockSource, entity: BlockEntity, pos: Vec3, a3: uint8, a4: float32, material: MceMaterialPtr, texture: MceTexturePtr, a7: int32) {.impl: "endgatewayrenderer_render".} =
  if not entity.isType(BlockEntityType(24)):
    return
  let gateway = EndGatewayBlockEntity(entity)
  let spawning = gateway.isSpawning()
  var color: Color
  var percentage: float32
  if not gateway.isCoolingDown():
    if not spawning:
      return
    color = Palette.MAGENTA
    percentage = gateway.getSpawnPercentage()
  else:
    color = Palette.PURPLE
    percentage = gateway.getCoolDownPercentage()
  let height = float32(self.beamHeight div 2'i16) * mthTable(ftoi(percentage * Math.PI * Math.mSinScale))
  let time = float32(entity.tickCount) + a4
  let top = pos.y + 1'f32
  var scroll = (0.05'f32 * time) mod 1'f32
  if not (0'f32 <= scroll):
    scroll = scroll + 1'f32
  let tessellator = Tessellator.instance
  tessellator.begin(16'i32)
  BeaconRenderer.tessellateOpaqueBeamSegment(tessellator, Vec3(x: pos.x, y: pos.y - height, z: pos.z), height, color, time)
  EntityShaderManager(self).setupShaderParameters(Color.NIL, Color.WHITE, Color.NIL, 0'f32, 0'f32, 0'f32, 0'f32, Vec2.ONE, Vec4(x: 0'f32, y: 1'f32 - scroll, z: 1'f32, w: 128'f32), 1'f32)
  tessellator.draw(self.material, self.texture)
  tessellator.begin(16'i32)
  BeaconRenderer.tessellateOpaqueBeamSegment(tessellator, Vec3(x: pos.x, y: top, z: pos.z), height + -1'f32, color, time)
  EntityShaderManager(self).setupShaderParameters(Color.NIL, Color.WHITE, Color.NIL, 0'f32, 0'f32, 0'f32, 0'f32, Vec2.ONE, Vec4(x: 0'f32, y: scroll, z: 1'f32, w: 128'f32), 1'f32)
  if not BaseEntityRenderer(self).forceTessellateIntercept():
    tessellator.draw(self.material, self.texture)
  else:
    tessellator.triggerIntercept(self.material, self.texture)

proc renderAlpha(self: EndGatewayRenderer, region: BlockSource, entity: BlockEntity, pos: Vec3, a3: uint8, a4: float32, material: MceMaterialPtr, texture: MceTexturePtr, a7: int32) {.impl: "endgatewayrenderer_renderAlpha".} =
  if not entity.isType(BlockEntityType(24)):
    return
  let gateway = EndGatewayBlockEntity(entity)
  let spawning = gateway.isSpawning()
  var color: Color
  var percentage: float32
  if not gateway.isCoolingDown():
    if not spawning:
      return
    color = Palette.MAGENTA
    percentage = gateway.getSpawnPercentage()
  else:
    color = Palette.PURPLE
    percentage = gateway.getCoolDownPercentage()
  let height = float32(self.beamHeight div 2'i16) * mthTable(ftoi(percentage * Math.PI * Math.mSinScale))
  let ticks = entity.tickCount
  let tessellator = Tessellator.instance
  let top = pos.y + 1'f32
  tessellator.begin(16'i32)
  BeaconRenderer.tessellateAlphaBeamSegment(tessellator, Vec3(x: pos.x, y: pos.y - height, z: pos.z), height, color, float32(ticks) + a4)
  EntityShaderManager(self).setupShaderParameters(Color.NIL, Color.WHITE, Color.NIL, 0'f32, 0'f32, 0'f32, 0'f32, Vec2.ONE, Vec4(x: 0'f32, y: 0'f32, z: 1'f32, w: 1'f32), 1'f32)
  tessellator.draw(self.alphaMaterial, self.texture)
  tessellator.begin(16'i32)
  BeaconRenderer.tessellateAlphaBeamSegment(tessellator, Vec3(x: pos.x, y: top, z: pos.z), height + -1'f32, color, float32(ticks) + a4)
  EntityShaderManager(self).setupShaderParameters(Color.NIL, Color.WHITE, Color.NIL, 0'f32, 0'f32, 0'f32, 0'f32, Vec2.ONE, Vec4(x: 0'f32, y: 0'f32, z: 1'f32, w: 1'f32), 1'f32)
  if not BaseEntityRenderer(self).forceTessellateIntercept():
    tessellator.draw(self.alphaMaterial, self.texture)
  else:
    tessellator.triggerIntercept(self.alphaMaterial, self.texture)

proc destruct(self: EndGatewayRenderer) {.impl: "endgatewayrenderer_destruct".} =
  destruct(self.alphaMaterial)
  destruct(self.material)
  destruct(self.texture)
  BlockEntityRenderer_destruct(self)
