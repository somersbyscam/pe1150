import api
import gamemath
import gfxentitytypes
import ../models/gfxmodelstypes

proc construct(self: BeaconRenderer, textures: MceTextureGroup) {.impl: "beaconrenderer_construct".} =
  construct(BaseEntityRenderer(self))
  self.beamTexture = newMceTexturePtr(textures, ResourceLocation(path: "textures/entity/beacon_beam"), false)
  let group = MceRenderMaterialGroup.switchable
  self.beamMaterial = newMceMaterialPtr(group, "beacon_beam")
  self.beamAlphaMaterial = newMceMaterialPtr(group, "beacon_beam_transparent")

proc destruct(self: BeaconRenderer) {.impl: "beaconrenderer_destruct".} =
  destruct(self.beamAlphaMaterial)
  destruct(self.beamMaterial)
  destruct(self.beamTexture)
  BlockEntityRenderer_destruct(self)

proc render(self: BeaconRenderer, region: BlockSource, entity: BlockEntity, pos: Vec3, a3: uint8, a4: float32, material: MceMaterialPtr, texture: MceTexturePtr, a7: int32) {.impl: "beaconrenderer_render".} =
  let beacon = BeaconBlockEntity(entity)
  let time = float32(beacon.tickCount) + a4
  let tessellator = Tessellator.instance
  tessellator.begin(int32(beacon.beamSections.len) *% 16)
  var height = 0'f32
  if beacon.beamSections.len != 0:
    for section in beacon.beamSections:
      let corner = Vec3(x: pos.x, y: height + pos.y, z: pos.z)
      BeaconRenderer.tessellateOpaqueBeamSegment(tessellator, corner, float32(section.height), section.color, time)
      height = float32(section.height) + height
    height = height + height
  EntityShaderManager(self).setupShaderParameters(Color.NIL, Color.WHITE, Color.NIL, 0'f32, 0'f32, 0'f32, 0'f32, Vec2.ONE, Vec4(x: 0'f32, y: time * 0.05'f32, z: 1'f32, w: height), 1'f32)
  if self.forceTessellateIntercept():
    tessellator.triggerIntercept(self.beamMaterial, self.beamTexture)
  else:
    tessellator.draw(self.beamMaterial, self.beamTexture)
proc tessellateOpaqueBeamSegment(T: typedesc[BeaconRenderer], a0: Tessellator, a1: Vec3, a2: float32, a3: Color, a4: float32) {.impl: "beaconrenderer_tessellateOpaqueBeamSegment".} =
  var angle = (a4 * -0.0375'f32) mod Math.TAU
  if not (0'f32 <= angle):
    angle = Math.TAU + angle
  let scale = Math.mSinScale
  let first = (0.75'f32 * Math.PI + angle) * scale
  let second = (1.25'f32 * Math.PI + angle) * scale
  let third = (1.75'f32 * Math.PI + angle) * scale
  let fourth = (Math.PI * 0.25'f32 + angle) * scale
  let cx = a1.x + 0.5'f32
  let x1 = mthTable(ftoi(first + 16384'f32)) * 0.2'f32 + cx
  let x2 = mthTable(ftoi(second + 16384'f32)) * 0.2'f32 + cx
  let x3 = mthTable(ftoi(third + 16384'f32)) * 0.2'f32 + cx
  let x4 = mthTable(ftoi(16384'f32 + fourth)) * 0.2'f32 + cx
  let cz = 0.5'f32 + a1.z
  let z1 = mthTable(ftoi(first)) * 0.2'f32 + cz
  let z2 = mthTable(ftoi(second)) * 0.2'f32 + cz
  let z3 = mthTable(ftoi(third)) * 0.2'f32 + cz
  let z4 = 0.2'f32 * mthTable(ftoi(fourth)) + cz
  a0.color(a3)
  a0.normal(-1'f32, 0'f32, 0'f32)
  a0.vertexUV(x2, a1.y, z2, 0'f32, 1'f32)
  a0.vertexUV(x1, a1.y, z1, 1'f32, 1'f32)
  a0.vertexUV(x1, a1.y + a2, z1, 1'f32, 0'f32)
  a0.vertexUV(x2, a1.y + a2, z2, 0'f32, 0'f32)
  a0.normal(0'f32, 0'f32, 1'f32)
  a0.vertexUV(x3, a1.y, z3, 0'f32, 1'f32)
  a0.vertexUV(x2, a1.y, z2, 1'f32, 1'f32)
  a0.vertexUV(x2, a1.y + a2, z2, 1'f32, 0'f32)
  a0.vertexUV(x3, a1.y + a2, z3, 0'f32, 0'f32)
  a0.normal(0'f32, 0'f32, 1'f32)
  a0.vertexUV(x4, a1.y, z4, 0'f32, 1'f32)
  a0.vertexUV(x3, a1.y, z3, 1'f32, 1'f32)
  a0.vertexUV(x3, a1.y + a2, z3, 1'f32, 0'f32)
  a0.vertexUV(x4, a1.y + a2, z4, 0'f32, 0'f32)
  a0.normal(0'f32, 0'f32, 1'f32)
  a0.vertexUV(x1, a1.y, z1, 0'f32, 1'f32)
  a0.vertexUV(x4, a1.y, z4, 1'f32, 1'f32)
  a0.vertexUV(x4, a1.y + a2, z4, 1'f32, 0'f32)
  a0.vertexUV(x1, a2 + a1.y, z1, 0'f32, 0'f32)

proc renderAlpha(self: BeaconRenderer, region: BlockSource, entity: BlockEntity, pos: Vec3, a3: uint8, a4: float32, material: MceMaterialPtr, texture: MceTexturePtr, a7: int32) {.impl: "beaconrenderer_renderAlpha".} =
  let beacon = BeaconBlockEntity(entity)
  let tessellator = Tessellator.instance
  tessellator.begin(int32(beacon.beamSections.len) *% 16)
  var height = 0'f32
  for section in beacon.beamSections:
    let corner = Vec3(x: pos.x, y: height + pos.y, z: pos.z)
    BeaconRenderer.tessellateAlphaBeamSegment(tessellator, corner, float32(section.height), section.color, 0'f32)
    height = height + float32(section.height)
  EntityShaderManager(self).setupShaderParameters(Color.NIL, Color.WHITE, Color.NIL, 0'f32, 0'f32, 0'f32, 0'f32, Vec2.ONE, Vec4(x: 0'f32, y: 0'f32, z: 1'f32, w: 1'f32), 1'f32)
  if self.forceTessellateIntercept():
    tessellator.triggerIntercept(self.beamAlphaMaterial, self.beamTexture)
  else:
    tessellator.draw(self.beamAlphaMaterial, self.beamTexture)
proc tessellateAlphaBeamSegment(T: typedesc[BeaconRenderer], a0: Tessellator, a1: Vec3, a2: float32, a3: Color, a4: float32) {.impl: "beaconrenderer_tessellateAlphaBeamSegment".} =
  let x1 = a1.x + 0.25'f32
  let x2 = a1.x + 0.75'f32
  let z1 = 0.25'f32 + a1.z
  let z2 = a1.z + 0.75'f32
  a0.color(a3.r, a3.g, a3.b, 0.125'f32)
  a0.normal(-1'f32, 0'f32, 0'f32)
  a0.vertexUV(x1, a1.y, z1, 0'f32, 1'f32)
  a0.vertexUV(x1, a1.y, z2, 1'f32, 1'f32)
  a0.vertexUV(x1, a1.y + a2, z2, 1'f32, 0'f32)
  a0.vertexUV(x1, a1.y + a2, z1, 0'f32, 0'f32)
  a0.normal(0'f32, 0'f32, 1'f32)
  a0.vertexUV(x1, a1.y, z2, 0'f32, 1'f32)
  a0.vertexUV(x2, a1.y, z2, 1'f32, 1'f32)
  a0.vertexUV(x2, a1.y + a2, z2, 1'f32, 0'f32)
  a0.vertexUV(x1, a1.y + a2, z2, 0'f32, 0'f32)
  a0.normal(0'f32, 0'f32, 1'f32)
  a0.vertexUV(x2, a1.y, z2, 0'f32, 1'f32)
  a0.vertexUV(x2, a1.y, z1, 1'f32, 1'f32)
  a0.vertexUV(x2, a1.y + a2, z1, 1'f32, 0'f32)
  a0.vertexUV(x2, a1.y + a2, z2, 0'f32, 0'f32)
  a0.normal(0'f32, 0'f32, 1'f32)
  a0.vertexUV(x2, a1.y, z1, 0'f32, 1'f32)
  a0.vertexUV(x1, a1.y, z1, 1'f32, 1'f32)
  a0.vertexUV(x1, a1.y + a2, z1, 1'f32, 0'f32)
  a0.vertexUV(x2, a2 + a1.y, z1, 0'f32, 0'f32)
