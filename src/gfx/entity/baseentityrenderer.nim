import api
import gfxentitytypes
import ../models/gfxmodelstypes

proc construct(self: BaseEntityRenderer) {.impl: "baseentityrenderer_construct".} =
  construct(EntityShaderManager(self))
  let group = MceRenderMaterialGroup.common
  self.nameTagMat = newMceMaterialPtr(group, "name_tag")
  self.depthTestedNameTagMat = newMceMaterialPtr(group, "name_tag_depth_tested")
  self.depthTestedNameTextMat = newMceMaterialPtr(group, "name_text_depth_tested")

proc destruct(self: BaseEntityRenderer) {.impl: "baseentityrenderer_destruct".} =
  destruct(self.depthTestedNameTextMat)
  destruct(self.depthTestedNameTagMat)
  destruct(self.nameTagMat)
  EntityShaderManager_destruct(self)

proc renderText(self: BaseEntityRenderer, text: string, pos: Vec3, color: Color) {.impl: "baseentityrenderer_renderText".} =
  if self.isRealityFullVRMode():
    self.renderTextInternal(text, pos, color, addr self.depthTestedNameTagMat, addr self.depthTestedNameTextMat, BaseEntityRenderer.NAME_TAG_COLOR)
    var faded = color
    faded.a = color.a * 0.25'f32
    let base = BaseEntityRenderer.NAME_TAG_COLOR
    let dim = Color(r: base.r * 0.25'f32, g: base.g * 0.25'f32, b: base.b * 0.25'f32, a: base.a * 0.25'f32)
    self.renderTextInternal(text, pos, faded, addr self.nameTagMat, nil, dim)
  else:
    self.renderTextInternal(text, pos, color, addr self.nameTagMat, nil, BaseEntityRenderer.NAME_TAG_COLOR)

proc renderTextInternal(self: BaseEntityRenderer, text: string, pos: Vec3, color: Color, tagMat: ptr MceMaterialPtr, textMat: ptr MceMaterialPtr, tagColor: Color) {.impl: "baseentityrenderer_renderTextInternal".} =
  let font = self.getFont()
  var mref = MatrixStack.World.push()
  let m = mref.deref()
  let eye = self.getOffset()
  let dx = pos.x - eye.x
  let dy = pos.y - eye.y
  let dz = pos.z - eye.z
  for i in 0 .. 3:
    m.m[12 + i] = dz * m.m[8 + i] + dx * m.m[i] + m.m[12 + i] + dy * m.m[4 + i]
  let eye2 = self.getOffset()
  let rotation = MceMathUtility.getRotationFromNegZToVector(Vec3(x: eye2.x - pos.x, y: eye2.y - pos.y, z: eye2.z - pos.z))
  glmRotate(m[], -(rotation.y * Math.RADDEG), 0, 1, 0)
  glmRotate(m[], rotation.x * Math.RADDEG, 1, 0, 0)
  matScale(m[], -0.026666669'f32, -0.026666669'f32, 0.026666669'f32)
  let width = font.getLineLength(text, 1'f32, false)
  ShaderColor.currentShaderColor.setColor(tagColor)
  let tessellator = Tessellator.instance
  tessellator.begin(4)
  let half = float32(width div 2)
  let left = -1'f32 - half
  tessellator.vertex(left, -1'f32, 0'f32)
  tessellator.vertex(left, 8'f32, 0'f32)
  let right = 1'f32 + half
  tessellator.vertex(right, 8'f32, 0'f32)
  tessellator.vertex(right, -1'f32, 0'f32)
  let material = if tagMat != nil: tagMat else: addr self.nameTagMat
  tessellator.draw(material[])
  font.drawCached(text, -half, 0'f32, color, false, false, textMat, -1, false)
  destruct(mref)
proc getDepthTestedNameTagMat(self: BaseEntityRenderer): MceMaterialPtr {.impl: "baseentityrenderer_getDepthTestedNameTagMat".} =
  self.depthTestedNameTagMat

proc getDepthTestedNameTextMat(self: BaseEntityRenderer): MceMaterialPtr {.impl: "baseentityrenderer_getDepthTestedNameTextMat".} =
  self.depthTestedNameTextMat

proc forceTessellateIntercept(self: BaseEntityRenderer): bool {.impl: "baseentityrenderer_forceTessellateIntercept".} =
  Tessellator.instance.forceTessellateIntercept()
