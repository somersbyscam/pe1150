import api
import gfxmodelstypes

proc construct(self: ChalkboardModel, geometry: GeometryPtr) {.impl: "chalkboardmodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "chalkboard")
  construct(self.body, 0, 0, 64, 32)
  construct(self.leftLeg, 0, 0, 64, 32)
  construct(self.rightLeg, 0, 0, 64, 32)
  self.registerParts(self.body)
  self.registerParts(self.leftLeg)
  self.registerParts(self.rightLeg)
  self.activeMaterial = addr self.defaultMaterial
  discard self.body.load(geometry, "body", nil)
  discard self.leftLeg.load(geometry, "leftLeg", nil)
  discard self.rightLeg.load(geometry, "rightLeg", nil)

proc showLegs(self: ChalkboardModel, show: bool) {.impl: "chalkboardmodel_showLegs".} =
  self.leftLeg.visible = show
  self.rightLeg.visible = show

proc render(self: ChalkboardModel) {.impl: "chalkboardmodel_render".} =
  var mref = MatrixStack.World.push()
  self.body.render(self, 1.0'f32, false)
  self.leftLeg.render(self, 1.0'f32, false)
  self.rightLeg.render(self, 1.0'f32, false)
  destruct(mref)

proc destruct(self: ChalkboardModel) {.impl: "chalkboardmodel_destruct".} =
  destruct(self.rightLeg)
  destruct(self.leftLeg)
  destruct(self.body)
  destruct(self.defaultMaterial)
  Model_destruct(self)
