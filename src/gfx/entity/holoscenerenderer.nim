import gamemath
import gfxentitytypes
import ../models/gfxmodelstypes
import api

const unitMatrix = Matrix(m: [1'f32, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1])

template holoConstants(): MceWorldConstantsHolographic =
  MceGlobalConstantBuffers.instance.worldConstantsHolographic

proc loadObj(model: var ObjModel, file: string) =
  discard LoadObjModel(model, ResourceLocation(path: file))

proc scaledIdentity(scale: float32): Matrix =
  let ident = Matrix.IDENTITY.m
  for i in 0 .. 7:
    result.m[i] = ident[i] * scale
  for i in 8 .. 11:
    result.m[i] = scale * ident[i]
  for i in 12 .. 15:
    result.m[i] = ident[i]

proc construct(self: HolosceneRenderer, a0: ClientInstance) {.impl: "holoscenerenderer_construct".} =
  construct(AppPlatformListener(self))
  for i in 0 .. 12:
    construct(self.meshes[i])
  for i in 0 .. 4:
    self.textures[i] = newMceTexturePtr()
  self.materials[0] = newMceMaterialPtr()
  self.materials[1] = newMceMaterialPtr()
  self.materials[2] = newMceMaterialPtr()
  self.materials[3] = newMceMaterialPtr(MceRenderMaterialGroup.common, "sign_text")
  self.materials[4] = newMceMaterialPtr()
  self.materials[5] = newMceMaterialPtr()
  self.materials[6] = newMceMaterialPtr()
  self.clientInstance = a0
  self.hintColor = Color(r: 0'f32, g: 0'f32, b: 0'f32, a: 0'f32)
  self.hintText = ""
  self.hintCycles = 9
  self.unk5f4 = 1'f32
  self.unk8 = a0.getHoloInput().getDefaultHalfHoloScreenWidth()
  self.buildGazeIconMesh()
  self.buildCursorMeshes()
  self.buildHoloScreenFrame()
  self.buildHoloScreenLivingRoomAndTable()
  self.buildCoordFrameMesh(self.meshes[5], Vec3(x: 0.05'f32, y: 0.05'f32, z: 0.15'f32), 0.005'f32)
  self.buildCoordFrameMesh(self.meshes[7], Vec3(x: 1'f32, y: 1'f32, z: 1'f32), 0.02'f32)
  self.buildHandPointerMesh()
  self.buildHandMesh()
  const texturePaths = [
    "textures/hologram_icon_white",
    "textures/hologram_wall_RGBA",
    "textures/gui/icons",
    "textures/hologram_VR_living_room",
    "textures/hologram_hands"]
  for i in 0 .. 4:
    var loaded = self.clientInstance.getTextures().getTexture(ResourceLocation(path: texturePaths[i]), false)
    self.textures[i].assign(loaded)
    destruct(loaded)
  const materialNames = [
    (0, "hololens_UICursor_ingame_pseudoshadow"),
    (1, "hololens_UICursor_ingame_mainpart"),
    (2, "living_room"),
    (4, "holo_coord_frame"),
    (5, "holo_hand_pointer"),
    (6, "holo_hand")]
  for entry in materialNames:
    var found = MceRenderMaterialGroup.switchable.getMaterial(entry[1])
    self.materials[entry[0]].assign(found)
    destruct(found)

proc initResources(self: HolosceneRenderer) {.impl: "holoscenerenderer_initResources".} =
  self.buildGazeIconMesh()
  self.buildCursorMeshes()
  self.buildHoloScreenFrame()
  self.buildHoloScreenLivingRoomAndTable()
  self.buildCoordFrameMesh(self.meshes[5], Vec3(x: 0.05'f32, y: 0.05'f32, z: 0.15'f32), 0.005'f32)
  self.buildCoordFrameMesh(self.meshes[7], Vec3(x: 1'f32, y: 1'f32, z: 1'f32), 0.02'f32)
  self.buildHandPointerMesh()
  self.buildHandMesh()

proc destruct(self: HolosceneRenderer) {.impl: "holoscenerenderer_destruct".} =
  for i in countdown(6, 0):
    destruct(self.materials[i])
  for i in countdown(4, 0):
    destruct(self.textures[i])
  for i in countdown(12, 0):
    destruct(self.meshes[i])
  AppPlatformListener_destruct(self)

proc buildGazeIconMesh(self: HolosceneRenderer) {.impl: "holoscenerenderer_buildGazeIconMesh".} =
  self.meshes[0].reset()
  if self.clientInstance.getHoloInput().holographicMode() == 0:
    return
  var model: ObjModel
  var blank: MceMesh
  construct(blank)
  self.meshes[0].assign(blank)
  destruct(blank)
  loadObj(model, "holograms/hologram_icon_crosshair_white.obj")
  var built = model.buildMesh(5.999999848427251e-05'f32)
  self.meshes[0].assign(built)
  destruct(built)

proc buildCursorMeshes(self: HolosceneRenderer) {.impl: "holoscenerenderer_buildCursorMeshes".} =
  let tessellator = Tessellator.instance
  self.meshes[4].reset()
  tessellator.begin(McePrimitiveMode(2), 4'i32)
  tessellator.vertexUV(Vec3(x: -8'f32, y: 8'f32, z: 0'f32), 0'f32, 0.0625'f32)
  tessellator.vertexUV(Vec3(x: 8'f32, y: 8'f32, z: 0'f32), 0.0625'f32, 0.0625'f32)
  tessellator.vertexUV(Vec3(x: 8'f32, y: -8'f32, z: 0'f32), 0.0625'f32, 0'f32)
  tessellator.vertexUV(Vec3(x: -8'f32, y: -8'f32, z: 0'f32), 0'f32, 0'f32)
  tessellator.beginIndices(6)
  tessellator.quad(3, 2, 1, 0)
  var built1 = tessellator.`end`(nil, false)
  self.meshes[4].assign(built1)
  destruct(built1)
  self.meshes[8].reset()
  tessellator.begin(McePrimitiveMode(2), 4'i32)
  tessellator.vertex(Vec3(x: -0.0075000003'f32, y: 0.05'f32, z: 0.015999999'f32))
  tessellator.vertex(Vec3(x: 0.0075000003'f32, y: 0.05'f32, z: 0.015999999'f32))
  tessellator.vertex(Vec3(x: 0.05'f32, y: 0.0075000003'f32, z: 0.015999999'f32))
  tessellator.vertex(Vec3(x: 0.05'f32, y: -0.0075000003'f32, z: 0.015999999'f32))
  tessellator.vertex(Vec3(x: 0.0075000003'f32, y: -0.05'f32, z: 0.015999999'f32))
  tessellator.vertex(Vec3(x: -0.0075000003'f32, y: -0.05'f32, z: 0.015999999'f32))
  tessellator.vertex(Vec3(x: -0.05'f32, y: -0.0075000003'f32, z: 0.015999999'f32))
  tessellator.vertex(Vec3(x: -0.05'f32, y: 0.0075000003'f32, z: 0.015999999'f32))
  tessellator.vertex(Vec3(x: -0.0075000003'f32, y: 0.05'f32, z: 0.006'f32))
  tessellator.vertex(Vec3(x: 0.0075000003'f32, y: 0.05'f32, z: 0.006'f32))
  tessellator.vertex(Vec3(x: 0.05'f32, y: 0.0075000003'f32, z: 0.006'f32))
  tessellator.vertex(Vec3(x: 0.05'f32, y: -0.0075000003'f32, z: 0.006'f32))
  tessellator.vertex(Vec3(x: 0.0075000003'f32, y: -0.05'f32, z: 0.006'f32))
  tessellator.vertex(Vec3(x: -0.0075000003'f32, y: -0.05'f32, z: 0.006'f32))
  tessellator.vertex(Vec3(x: -0.05'f32, y: -0.0075000003'f32, z: 0.006'f32))
  tessellator.vertex(Vec3(x: -0.05'f32, y: 0.0075000003'f32, z: 0.006'f32))
  tessellator.vertex(Vec3(x: -0.0075000003'f32, y: 0.0075000003'f32, z: 0.015999999'f32))
  tessellator.vertex(Vec3(x: 0.0075000003'f32, y: 0.0075000003'f32, z: 0.015999999'f32))
  tessellator.vertex(Vec3(x: 0.0075000003'f32, y: -0.0075000003'f32, z: 0.015999999'f32))
  tessellator.vertex(Vec3(x: -0.0075000003'f32, y: -0.0075000003'f32, z: 0.015999999'f32))
  tessellator.vertex(Vec3(x: -0.0075000003'f32, y: 0.0075000003'f32, z: 0.006'f32))
  tessellator.vertex(Vec3(x: 0.0075000003'f32, y: 0.0075000003'f32, z: 0.006'f32))
  tessellator.vertex(Vec3(x: 0.0075000003'f32, y: -0.0075000003'f32, z: 0.006'f32))
  tessellator.vertex(Vec3(x: -0.0075000003'f32, y: -0.0075000003'f32, z: 0.006'f32))
  tessellator.beginIndices(0)
  tessellator.quad(1, 0, 5, 4)
  tessellator.quad(19, 16, 7, 6)
  tessellator.quad(3, 2, 17, 18)
  tessellator.quad(5, 0, 8, 13)
  tessellator.quad(0, 1, 9, 8)
  tessellator.quad(1, 4, 12, 9)
  tessellator.quad(4, 5, 13, 12)
  tessellator.quad(2, 3, 11, 10)
  tessellator.quad(3, 18, 22, 11)
  tessellator.quad(19, 6, 14, 23)
  tessellator.quad(6, 7, 15, 14)
  tessellator.quad(7, 16, 20, 15)
  tessellator.quad(17, 2, 10, 21)
  var built2 = tessellator.`end`(nil, false)
  self.meshes[8].assign(built2)
  destruct(built2)
  self.meshes[9].reset()
  tessellator.begin(McePrimitiveMode(2), 4'i32)
  tessellator.vertex(Vec3(x: -0.014'f32, y: 0.056500003'f32, z: 0.006'f32))
  tessellator.vertex(Vec3(x: 0.014'f32, y: 0.056500003'f32, z: 0.006'f32))
  tessellator.vertex(Vec3(x: 0.056500003'f32, y: 0.014'f32, z: 0.006'f32))
  tessellator.vertex(Vec3(x: 0.056500003'f32, y: -0.014'f32, z: 0.006'f32))
  tessellator.vertex(Vec3(x: 0.014'f32, y: -0.056500003'f32, z: 0.006'f32))
  tessellator.vertex(Vec3(x: -0.014'f32, y: -0.056500003'f32, z: 0.006'f32))
  tessellator.vertex(Vec3(x: -0.056500003'f32, y: -0.014'f32, z: 0.006'f32))
  tessellator.vertex(Vec3(x: -0.056500003'f32, y: 0.014'f32, z: 0.006'f32))
  tessellator.vertex(Vec3(x: -0.014'f32, y: 0.056500003'f32, z: 0'f32))
  tessellator.vertex(Vec3(x: 0.014'f32, y: 0.056500003'f32, z: 0'f32))
  tessellator.vertex(Vec3(x: 0.056500003'f32, y: 0.014'f32, z: 0'f32))
  tessellator.vertex(Vec3(x: 0.056500003'f32, y: -0.014'f32, z: 0'f32))
  tessellator.vertex(Vec3(x: 0.014'f32, y: -0.056500003'f32, z: 0'f32))
  tessellator.vertex(Vec3(x: -0.014'f32, y: -0.056500003'f32, z: -0.0'f32))
  tessellator.vertex(Vec3(x: -0.056500003'f32, y: -0.014'f32, z: -0.0'f32))
  tessellator.vertex(Vec3(x: -0.056500003'f32, y: 0.014'f32, z: 0'f32))
  tessellator.beginIndices(0)
  tessellator.quad(1, 0, 5, 4)
  tessellator.quad(3, 2, 7, 6)
  tessellator.quad(5, 0, 8, 13)
  tessellator.quad(0, 1, 9, 8)
  tessellator.quad(1, 4, 12, 9)
  tessellator.quad(4, 5, 13, 12)
  tessellator.quad(2, 3, 11, 10)
  tessellator.quad(3, 6, 14, 11)
  tessellator.quad(6, 7, 15, 14)
  tessellator.quad(7, 2, 10, 15)
  var built3 = tessellator.`end`(nil, false)
  self.meshes[9].assign(built3)
  destruct(built3)
  self.meshes[10].reset()
  tessellator.begin(McePrimitiveMode(2), 4'i32)
  tessellator.vertex(Vec3(x: -0.0075000003'f32, y: 0.0075000003'f32, z: 0.01'f32))
  tessellator.vertex(Vec3(x: 0.0075000003'f32, y: 0.0075000003'f32, z: 0.01'f32))
  tessellator.vertex(Vec3(x: 0.0075000003'f32, y: -0.0075000003'f32, z: 0.01'f32))
  tessellator.vertex(Vec3(x: -0.0075000003'f32, y: -0.0075000003'f32, z: 0.01'f32))
  tessellator.vertex(Vec3(x: -0.0075000003'f32, y: 0.0075000003'f32, z: 0'f32))
  tessellator.vertex(Vec3(x: 0.0075000003'f32, y: 0.0075000003'f32, z: 0'f32))
  tessellator.vertex(Vec3(x: 0.0075000003'f32, y: -0.0075000003'f32, z: 0'f32))
  tessellator.vertex(Vec3(x: -0.0075000003'f32, y: -0.0075000003'f32, z: -0.0'f32))
  tessellator.beginIndices(0)
  tessellator.quad(6, 2, 3, 7)
  tessellator.quad(5, 1, 2, 6)
  tessellator.quad(4, 0, 1, 5)
  tessellator.quad(7, 3, 0, 4)
  tessellator.quad(3, 2, 1, 0)
  var built4 = tessellator.`end`(nil, false)
  self.meshes[10].assign(built4)
  destruct(built4)

proc buildHoloScreenFrame(self: HolosceneRenderer) {.impl: "holoscenerenderer_buildHoloScreenFrame".} =
  self.meshes[1].reset()
  var model: ObjModel
  loadObj(model, "holograms/hologram_livingroom_frame.obj")
  var built = model.buildMesh(0.03999999910593033'f32)
  self.meshes[1].assign(built)
  destruct(built)

proc buildHoloScreenLivingRoomAndTable(self: HolosceneRenderer) {.impl: "holoscenerenderer_buildHoloScreenLivingRoomAndTable".} =
  self.meshes[2].reset()
  self.meshes[3].reset()
  var model: ObjModel
  loadObj(model, "holograms/hologram_VR_livingroom.obj")
  var room = model.buildMesh(0.004999999888241291'f32)
  self.meshes[2].assign(room)
  destruct(room)
  loadObj(model, "holograms/hologram_livingroom_table.obj")
  var table = model.buildMesh(0.004999999888241291'f32)
  self.meshes[3].assign(table)
  destruct(table)

proc buildCoordFrameMesh(self: HolosceneRenderer, mesh: var MceMesh, origin: Vec3, size: float32) {.impl: "holoscenerenderer_buildCoordFrameMesh".} =
  mesh.reset()
  let tessellator = Tessellator.instance
  tessellator.begin(McePrimitiveMode(2), 0x14'i32)
  tessellator.color(Color(r: 0'f32, g: 0'f32, b: 0'f32, a: 1'f32))
  let n = -size
  let p = size
  tessellator.vertex(Vec3(x: n, y: n, z: n))
  tessellator.vertex(Vec3(x: n, y: p, z: n))
  tessellator.vertex(Vec3(x: p, y: p, z: n))
  tessellator.vertex(Vec3(x: p, y: n, z: n))
  tessellator.vertex(Vec3(x: n, y: n, z: p))
  tessellator.vertex(Vec3(x: n, y: p, z: p))
  tessellator.vertex(Vec3(x: p, y: p, z: p))
  tessellator.vertex(Vec3(x: p, y: n, z: p))
  tessellator.color(Color(r: 1'f32, g: 0'f32, b: 0'f32, a: 1'f32))
  tessellator.vertex(Vec3(x: origin.x, y: n, z: n))
  tessellator.vertex(Vec3(x: origin.x, y: n, z: p))
  tessellator.vertex(Vec3(x: origin.x, y: p, z: p))
  tessellator.vertex(Vec3(x: origin.x, y: p, z: n))
  tessellator.color(Color(r: 0'f32, g: 1'f32, b: 0'f32, a: 1'f32))
  tessellator.vertex(Vec3(x: n, y: origin.y, z: n))
  tessellator.vertex(Vec3(x: n, y: origin.y, z: p))
  tessellator.vertex(Vec3(x: p, y: origin.y, z: p))
  tessellator.vertex(Vec3(x: p, y: origin.y, z: n))
  tessellator.color(Color(r: 0'f32, g: 0'f32, b: 1'f32, a: 1'f32))
  tessellator.vertex(Vec3(x: n, y: n, z: origin.z))
  tessellator.vertex(Vec3(x: n, y: p, z: origin.z))
  tessellator.vertex(Vec3(x: p, y: p, z: origin.z))
  tessellator.vertex(Vec3(x: p, y: n, z: origin.z))
  tessellator.beginIndices(0)
  tessellator.quad(0, 1, 2, 3)
  tessellator.quad(7, 6, 5, 4)
  tessellator.quad(4, 5, 1, 0)
  tessellator.quad(5, 6, 2, 1)
  tessellator.quad(6, 7, 3, 2)
  tessellator.quad(7, 4, 0, 3)
  tessellator.quad(11, 10, 9, 8)
  tessellator.quad(2, 6, 10, 11)
  tessellator.quad(6, 7, 9, 10)
  tessellator.quad(7, 3, 8, 9)
  tessellator.quad(3, 2, 11, 8)
  tessellator.quad(12, 13, 14, 15)
  tessellator.quad(1, 5, 13, 12)
  tessellator.quad(5, 6, 14, 13)
  tessellator.quad(6, 2, 15, 14)
  tessellator.quad(2, 1, 12, 15)
  tessellator.quad(19, 18, 17, 16)
  tessellator.quad(7, 6, 18, 19)
  tessellator.quad(6, 5, 17, 18)
  tessellator.quad(5, 4, 16, 17)
  tessellator.quad(4, 7, 19, 16)
  var built = tessellator.`end`(nil, false)
  mesh.assign(built)
  destruct(built)

proc buildHandPointerMesh(self: HolosceneRenderer) {.impl: "holoscenerenderer_buildHandPointerMesh".} =
  self.meshes[6].reset()
  let tessellator = Tessellator.instance
  tessellator.begin(McePrimitiveMode(2), 9'i32)
  tessellator.color(Color(r: 1'f32, g: 1'f32, b: 1'f32, a: 0'f32))
  tessellator.vertex(Vec3(x: -0.001'f32, y: -0.001'f32, z: 0'f32))
  tessellator.vertex(Vec3(x: -0.001'f32, y: 0.001'f32, z: 0'f32))
  tessellator.vertex(Vec3(x: 0.001'f32, y: 0.001'f32, z: 0'f32))
  tessellator.vertex(Vec3(x: 0.001'f32, y: -0.001'f32, z: 0'f32))
  tessellator.color(Color(r: 1'f32, g: 1'f32, b: 1'f32, a: 0.1'f32))
  tessellator.vertex(Vec3(x: -0.0006666'f32, y: -0.0006666'f32, z: 0.375'f32))
  tessellator.vertex(Vec3(x: -0.0006666'f32, y: 0.0006666'f32, z: 0.375'f32))
  tessellator.vertex(Vec3(x: 0.0006666'f32, y: 0.0006666'f32, z: 0.375'f32))
  tessellator.vertex(Vec3(x: 0.0006666'f32, y: -0.0006666'f32, z: 0.375'f32))
  tessellator.color(Color(r: 1'f32, g: 1'f32, b: 1'f32, a: 0'f32))
  tessellator.vertex(Vec3(x: 0'f32, y: 0'f32, z: 0.75'f32))
  tessellator.beginIndices(0)
  tessellator.quad(0, 1, 5, 4)
  tessellator.quad(1, 2, 6, 5)
  tessellator.quad(2, 3, 7, 6)
  tessellator.quad(3, 0, 4, 7)
  tessellator.triangle(5, 4, 8)
  tessellator.triangle(6, 5, 8)
  tessellator.triangle(7, 6, 8)
  tessellator.triangle(4, 7, 8)
  var built = tessellator.`end`(nil, false)
  self.meshes[6].assign(built)
  destruct(built)

proc buildHandMesh(self: HolosceneRenderer) {.impl: "holoscenerenderer_buildHandMesh".} =
  self.meshes[11].reset()
  self.meshes[12].reset()
  var model: ObjModel
  loadObj(model, "holograms/hologram_hand_left.obj")
  var left = model.buildMesh(0.004999999888241291'f32)
  self.meshes[11].assign(left)
  destruct(left)
  loadObj(model, "holograms/hologram_hand_right.obj")
  var right = model.buildMesh(0.004999999888241291'f32)
  self.meshes[12].assign(right)
  destruct(right)

proc onAppSuspended(self: HolosceneRenderer) {.impl: "holoscenerenderer_onAppSuspended".} =
  self.meshes[0].reset()
  self.meshes[4].reset()
  self.meshes[8].reset()
  self.meshes[9].reset()
  self.meshes[10].reset()
  self.meshes[1].reset()
  self.meshes[2].reset()
  self.meshes[3].reset()
  self.meshes[5].reset()
  self.meshes[6].reset()
  self.meshes[11].reset()
  self.meshes[12].reset()

proc onAppResumed(self: HolosceneRenderer) {.impl: "holoscenerenderer_onAppResumed".} =
  self.buildGazeIconMesh()
  self.buildCursorMeshes()
  self.buildHoloScreenFrame()
  self.buildHoloScreenLivingRoomAndTable()
  self.buildCoordFrameMesh(self.meshes[5], Vec3(x: 0.05'f32, y: 0.05'f32, z: 0.15'f32), 0.005'f32)
  self.buildCoordFrameMesh(self.meshes[7], Vec3(x: 1'f32, y: 1'f32, z: 1'f32), 0.02'f32)
  self.buildHandPointerMesh()
  self.buildHandMesh()

proc renderFrame_Iconograph(self: HolosceneRenderer) {.impl: "holoscenerenderer_renderFrameIconograph".} =
  if not HolosceneRenderer.tvIconMeshReady:
    construct(HolosceneRenderer.tvIconMesh)
    HolosceneRenderer.tvIconMeshReady = true
  let holo = self.clientInstance.getHoloInput()
  if not holo.drawHolographicBordersForUI():
    return
  if holo.holographicMode() == 0:
    return
  if not HolosceneRenderer.tvIconLoaded:
    HolosceneRenderer.tvIconLoaded = true
    var model: ObjModel
    loadObj(model, "holograms/hologram_icon_tv_white.obj")
    var built = model.buildMesh(0.0001714285754133016'f32)
    HolosceneRenderer.tvIconMesh.assign(built)
    destruct(built)
  let transform = holo.getTransform(TransformSpace(7), TransformSpace(0xf), TransformSpace(0))
  let scaled = scaledIdentity(self.unk8)
  var patch = glmMul(scaled, transform)

  patch.m[12] = transform.m[12]
  patch.m[13] = transform.m[13]
  patch.m[14] = transform.m[14]
  holoConstants().setMatrixPatch(patch)
  var mref = MatrixStack.World.push()
  mref.assign(Matrix.IDENTITY)
  var material = MceRenderMaterialGroup.switchable.getMaterial("hologram")
  HolosceneRenderer.tvIconMesh.render(material, self.textures[0], 0, 0)
  destruct(material)
  destruct(mref)
  holoConstants().setMatrixPatch(transform)
  holo.defaultLSRPlane(HolographicPlatformMCLocation(0))
  self.renderFrame_Level(self.unk8, Matrix.IDENTITY)

proc renderFrame_Level(self: HolosceneRenderer, partialTicks: float32, matrix: Matrix) {.impl: "holoscenerenderer_renderFrameLevel".} =
  let holo = self.clientInstance.getHoloInput()
  if holo.holographicMode() == 0:
    return
  var transform = holo.getTransform(TransformSpace(7), TransformSpace(0xf), TransformSpace(0))
  transform = glmMul(transform, matrix)
  var saved = unitMatrix
  holoConstants().getMatrixPatch(saved)
  holoConstants().setMatrixPatch(transform)
  var outer = MatrixStack.World.push()
  outer.assign(Matrix.IDENTITY)
  var inner = MatrixStack.World.push()
  inner.assign(scaledIdentity(partialTicks))
  ShaderColor.currentShaderColor.setColor(Color(r: 1'f32, g: 1'f32, b: 1'f32, a: 1'f32))
  self.meshes[1].render(self.materials[2], self.textures[1], 0, 0)
  destruct(inner)
  holoConstants().setMatrixPatch(saved)
  destruct(outer)

proc renderLivingRoom(self: HolosceneRenderer) {.impl: "holoscenerenderer_renderLivingRoom".} =
  let holo = self.clientInstance.getHoloInput()
  if holo.holographicMode() == 0:
    return
  var saved = unitMatrix
  holoConstants().getMatrixPatch(saved)
  holoConstants().setMatrixPatch(Matrix.IDENTITY)
  var mref = MatrixStack.World.push()
  mref.assign(Matrix.IDENTITY)
  let ident = Matrix.IDENTITY.m

  var turn: Matrix
  var lift: Matrix
  for i in 0 .. 3:
    turn.m[i] = 8.742277657347586e-08'f32 * ident[8 + i] - ident[i]
    turn.m[4 + i] = ident[4 + i]
    turn.m[8 + i] = ident[i] * -8.742277657347586e-08'f32 - ident[8 + i]
    turn.m[12 + i] = ident[12 + i]
    lift.m[i] = ident[i]
    lift.m[4 + i] = ident[4 + i]
    lift.m[8 + i] = ident[8 + i]
    lift.m[12 + i] = ident[4 + i] * 1.25'f32 + ident[12 + i]
  mref.assign(GlobalScope.glmInverse(glmMul(lift, turn)))
  ShaderColor.currentShaderColor.setColor(Color(r: 1'f32, g: 1'f32, b: 1'f32, a: 1'f32))
  self.meshes[2].render(self.materials[2], self.textures[3], 0, 0)
  self.meshes[3].render(self.materials[2], self.textures[1], 0, 0)
  if not self.clientInstance.isHoloCursorNeeded():
    self.renderLivingRoomHintText()
  holoConstants().setMatrixPatch(saved)
  destruct(mref)

proc renderLivingRoomHintText(self: HolosceneRenderer) {.impl: "holoscenerenderer_renderLivingRoomHintText".} =
  if self.hintCycles <= 0:
    return
  var mref = MatrixStack.World.push()
  mref.assign(Matrix.IDENTITY)
  block:
    let m = mref.deref()
    for i in 0 .. 3:
      m.m[12 + i] = (m.m[8 + i] * -1.9'f32 - m.m[4 + i] * 0.6'f32) + m.m[12 + i]
  matScale(mref.deref()[], 0.01'f32, -0.01'f32, 0.01'f32)
  var alpha = self.hintColor.a
  if not (0'f32 >= alpha):
    let font = self.clientInstance.getFont()
    let text = I18n.get(self.hintText)
    let buffers = MceGlobalConstantBuffers.instance
    buffers.entityConstants.tileLightColor.putColor(Color.WHITE)
    syncEntityConstants(buffers)
    let length = font.getLineLength(text, 1'f32, false)
    font.drawCached(text, float32(-length) * 0.5'f32, 0'f32, self.hintColor, false, false,
      addr self.materials[3], -1'i32, false)
    alpha = self.hintColor.a
  let cycles = self.hintCycles
  alpha = alpha + (if cycles mod 2 == 1: -0.01'f32 else: 0.01'f32)
  self.hintColor.a = alpha
  if not (alpha >= 0'f32) or alpha > 1'f32:
    self.hintCycles = cycles - 1
    self.hintColor.a = if (cycles - 1) mod 2 == 1: 1'f32 else: 0'f32
  destruct(mref)

proc computeAlphaFromHintCycles(self: HolosceneRenderer): float32 {.impl: "holoscenerenderer_computeAlphaFromHintCycles".} =
  if self.hintCycles mod 2 == 1: 1'f32 else: 0'f32

proc resetLivingRoomHintText(self: HolosceneRenderer, text: string, color: Color, cycles: int32) {.impl: "holoscenerenderer_resetLivingRoomHintText".} =
  self.hintText = text
  self.hintColor.b = color.b
  self.hintColor.r = color.r
  self.hintColor.g = color.g
  self.hintCycles = cycles
  self.hintColor.a = if cycles mod 2 == 1: 1'f32 else: 0'f32

proc setLivingRoomHintText(self: HolosceneRenderer, text: string) {.impl: "holoscenerenderer_setLivingRoomHintText".} =
  self.hintText = text

proc renderSurfaces(self: HolosceneRenderer) {.impl: "holoscenerenderer_renderSurfaces".} =
  let holo = self.clientInstance.getHoloInput()
  holo.defaultLSRPlane(HolographicPlatformMCLocation(0))
  holo.renderSRData(-1'f32, -1'f32)

proc renderSurfaceIcon(self: HolosceneRenderer) {.impl: "holoscenerenderer_renderSurfaceIcon".} =
  let holo = self.clientInstance.getHoloInput()
  if holo.holographicMode() == 0:
    return
  var saved = unitMatrix
  holoConstants().getMatrixPatch(saved)
  holoConstants().setMatrixPatch(Matrix.IDENTITY)
  var point = Vec3(x: 0'f32, y: 0'f32, z: 0'f32)
  var unused = Vec3(x: 0'f32, y: 0'f32, z: 0'f32)
  var normal = Vec3(x: 0'f32, y: 0'f32, z: 0'f32)
  var placed = Matrix.IDENTITY
  discard holo.getGazeCastResultPS(point, unused, normal)
  if not (abs(normal.y) > 0.71'f32):
    placed.m[2] = -normal.x
    placed.m[6] = 0'f32
    placed.m[1] = 0'f32
    placed.m[10] = normal.z
    placed.m[5] = 1'f32
    placed.m[0] = normal.z
  else:
    placed.m[2] = 0'f32
    placed.m[10] = 0'f32
    placed.m[6] = 1'f32
    placed.m[5] = 0'f32
    placed.m[0] = -normal.y
    placed.m[1] = normal.x
  placed.m[4] = 0'f32
  placed.m[8] = normal.x
  placed.m[9] = normal.y
  placed.m[12] = point.x
  placed.m[13] = point.y
  placed.m[14] = point.z
  var mref = MatrixStack.World.push()
  mref.assign(placed)
  var material = MceRenderMaterialGroup.switchable.getMaterial("hologram")
  self.meshes[0].render(material, self.textures[0], 0, 0)
  destruct(material)
  destruct(mref)
  holoConstants().setMatrixPatch(saved)

proc renderHoloUICursor(self: HolosceneRenderer, a0: bool) {.impl: "holoscenerenderer_renderHoloUICursor".} =
  let holo = self.clientInstance.getHoloInput()
  if holo.holographicMode() == 0:
    return
  var mref = MatrixStack.World.pushIdentity()
  let gameRenderer = self.clientInstance.getGameRenderer()
  let cursorX = gameRenderer.unk108
  let cursorY = gameRenderer.unk10c
  let screen = holo.getTransform(TransformSpace(6), TransformSpace(5), TransformSpace(0))
  var patch = unitMatrix
  if a0:
    patch = Matrix.IDENTITY
  else:
    patch = holo.getTransform(TransformSpace(5), TransformSpace(0xf), TransformSpace(8))
  var saved = unitMatrix
  holoConstants().getMatrixPatch(saved)
  holoConstants().setMatrixPatch(patch)
  block:
    let m = mref.deref()
    m.m[12] = screen.m[4] * cursorY + (screen.m[0] * cursorX + screen.m[12])
    m.m[13] = screen.m[5] * cursorY + (screen.m[1] * cursorX + screen.m[13])
    m.m[14] = cursorY * screen.m[6] + (cursorX * screen.m[2] + screen.m[14])
  ShaderColor.currentShaderColor.setColor(Color(r: 1'f32, g: 1'f32, b: 1'f32, a: 1'f32))
  var material = MceRenderMaterialGroup.switchable.getMaterial("hololens_UICursor")
  self.meshes[4].render(material, self.textures[2], 0, 0)
  destruct(material)
  holoConstants().setMatrixPatch(saved)
  destruct(mref)

proc renderHandFrames(self: HolosceneRenderer) {.impl: "holoscenerenderer_renderHandFrames".} =
  let holo = self.clientInstance.getHoloInput()
  if holo.holographicMode() == 0:
    return
  var rightTracked = ((int32(holo.unk294) shr 8) and 0xff) != 0
  if (int32(holo.unk294) and 0xff) != 0:
    self.renderDebugHand(TransformSpace(0x11))
    rightTracked = ((int32(holo.unk294) shr 8) and 0xff) != 0
  if rightTracked:
    self.renderDebugHand(TransformSpace(0x12))

proc renderDebugHand(self: HolosceneRenderer, a0: TransformSpace) {.impl: "holoscenerenderer_renderDebugHand".} =
  let transform = self.clientInstance.getHoloInput().getTransform(a0, TransformSpace(0xf), TransformSpace(0))
  var saved = unitMatrix
  holoConstants().getMatrixPatch(saved)
  holoConstants().setMatrixPatch(transform)
  var mref = MatrixStack.World.pushIdentity()
  self.meshes[5].render(self.materials[4], 0, 0)
  holoConstants().setMatrixPatch(saved)
  destruct(mref)

proc renderHandPointer(self: HolosceneRenderer) {.impl: "holoscenerenderer_renderHandPointer".} =
  let holo = self.clientInstance.getHoloInput()
  if holo.holographicMode() != 0 and ((int32(holo.unk294) shr 8) and 0xff) != 0:
    self.renderHandPointer(TransformSpace(0x12))

proc renderHandPointer(self: HolosceneRenderer, a0: TransformSpace) {.impl: "holoscenerenderer_renderHandPointerV2".} =
  let transform = self.clientInstance.getHoloInput().getTransform(a0, TransformSpace(0xf), TransformSpace(0))
  var saved = unitMatrix
  holoConstants().getMatrixPatch(saved)
  holoConstants().setMatrixPatch(transform)
  var mref = MatrixStack.World.pushIdentity()
  self.meshes[6].render(self.materials[5], 0, 0)
  holoConstants().setMatrixPatch(saved)
  destruct(mref)

proc renderHand(self: HolosceneRenderer) {.impl: "holoscenerenderer_renderHand".} =
  let holo = self.clientInstance.getHoloInput()
  if holo.holographicMode() == 0:
    return
  var rightTracked = ((int32(holo.unk294) shr 8) and 0xff) != 0
  if (int32(holo.unk294) and 0xff) != 0:
    self.renderHand(TransformSpace(0x11), true)
    rightTracked = ((int32(holo.unk294) shr 8) and 0xff) != 0
  if rightTracked:
    self.renderHand(TransformSpace(0x12), false)

proc renderHand(self: HolosceneRenderer, a0: TransformSpace, a1: bool) {.impl: "holoscenerenderer_renderHandV2".} =
  let transform = self.clientInstance.getHoloInput().getTransform(a0, TransformSpace(0xf), TransformSpace(0))
  var saved = unitMatrix
  holoConstants().getMatrixPatch(saved)
  holoConstants().setMatrixPatch(transform)
  var mref = MatrixStack.World.pushIdentity()
  glmRotate(mref.deref()[], 90'f32, 1, 0, 0)
  if not a1:
    self.meshes[12].render(self.materials[6], self.textures[4], 0, 0)
  else:
    self.meshes[11].render(self.materials[6], self.textures[4], 0, 0)
  holoConstants().setMatrixPatch(saved)
  destruct(mref)

proc renderCoordinateFrame(self: HolosceneRenderer, a0: Matrix, a1: float32) {.impl: "holoscenerenderer_renderCoordinateFrame".} =
  var saved = unitMatrix
  holoConstants().getMatrixPatch(saved)
  holoConstants().setMatrixPatch(a0)
  var mref = MatrixStack.World.pushIdentity()
  matScale(mref.deref()[], a1)
  self.meshes[7].render(self.materials[4], 0, 0)
  holoConstants().setMatrixPatch(saved)
  destruct(mref)

proc renderInWorldHoloCursor(self: HolosceneRenderer, a0: HolographicPlatformHoloCursorWorldParams) {.impl: "holoscenerenderer_renderInWorldHoloCursor".} =
  if self.clientInstance.getOptions().getHideGui():
    return
  var saved = unitMatrix
  holoConstants().getMatrixPatch(saved)
  holoConstants().setMatrixPatch(Matrix.IDENTITY)
  var mref = MatrixStack.World.pushIdentity()
  let base = self.clientInstance.getHoloInput().getTransformTranslation(TransformSpace(1), TransformSpace(2), TransformSpace(0))
  var point = Vec3(x: 0'f32, y: 0'f32, z: 0'f32)
  var normal = Vec3(x: 0'f32, y: 0'f32, z: 0'f32)
  let kind = cast[uint32](int32(a0.hit.kind))
  var pos: Vec3
  var mode = 0'i32
  var billboard = true

  var side = Vec3(x: 0'f32, y: 0'f32, z: 0'f32)
  var up = Vec3(x: 0'f32, y: 0'f32, z: 0'f32)
  var facing = Vec3(x: 0'f32, y: 0'f32, z: 0'f32)
  var upY = 0'f32
  var upX = 0'f32
  if (kind and 0xfffffffe'u32) == 2:
    if kind == 2:
      pos = Vec3(x: base.x + a0.hit.pos.x, y: base.y + a0.hit.pos.y, z: base.z + a0.hit.pos.z)
      mode = 2
    else:
      let reach = a0.unk44 + -1.7'f32
      pos = Vec3(
        x: base.x + a0.unk54.x + a0.unk60.x * reach,
        y: base.y + a0.unk54.y + a0.unk60.y * reach,
        z: base.z + a0.unk54.z + reach * a0.unk60.z)
      mode = 1
  else:
    pos = Vec3(x: base.x + a0.hit.pos.x, y: base.y + a0.hit.pos.y, z: base.z + a0.hit.pos.z)
    if kind == 0:
      if self.getPreciseHitPointNorm(point, normal, a0.hit, a0.unk48):
        facing.y = normal.y
        facing.z = normal.z
        upY = 1'f32
        upX = 0'f32
        if 0.5'f32 < abs(normal.y):
          upX = 1'f32
          upY = 0'f32
        side.x = upY * normal.z
        pos = Vec3(x: base.x + point.x, y: base.y + point.y, z: base.z + point.z)
        side.z = upX * normal.y - normal.x * upY
        side.y = -(normal.z * upX)
        billboard = false
        facing.x = normal.x
  if a0.unk82:
    mode = 3
  pos.x = pos.x - a0.unk6c.x
  pos.y = pos.y - a0.unk6c.y
  pos.z = pos.z - a0.unk6c.z
  let holo = self.clientInstance.getHoloInput()
  up = Vec3(x: upX, y: upY, z: 0'f32)
  if not a0.unk80:
    let t = holo.getTransform(TransformSpace(2), TransformSpace(0xf), TransformSpace(10)).m
    let px = pos.x
    let py = pos.y
    let pz = pos.z
    pos.x = t[8] * pz + t[0] * px + t[4] * py + t[12]
    pos.y = t[9] * pz + t[1] * px + t[5] * py + t[13]
    pos.z = pz * t[10] + px * t[2] + py * t[6] + t[14]
    if not billboard:
      let f = facing
      let s = side
      facing.x = t[8] * f.z + t[0] * f.x + t[4] * f.y
      facing.z = f.z * t[10] + f.x * t[2] + f.y * t[6]
      side.y = t[9] * s.z + t[1] * s.x + t[5] * s.y
      side.z = t[10] * s.z + s.x * t[2] + s.y * t[6]
      up.x = t[4] * upY + t[0] * upX
      up.y = t[5] * upY + t[1] * upX
      up.z = t[6] * upY + t[2] * upX
      facing.y = t[9] * f.z + t[1] * f.x + t[5] * f.y
      side.x = t[8] * s.z + t[0] * s.x + t[4] * s.y
  var eye = self.clientInstance.getHoloInput().getTransformTranslation(TransformSpace(0x10), TransformSpace(0xf), TransformSpace(0))
  if a0.unk80:
    eye = Vec3(x: 0'f32, y: 0'f32, z: 0'f32)
  let distance = sqrt((pos.z - eye.z) * (pos.z - eye.z) + (pos.x - eye.x) * (pos.x - eye.x) +
    (pos.y - eye.y) * (pos.y - eye.y))
  let nearLimit = if a0.unk80: 1.5'f32 else: 2'f32
  let farLimit = if a0.unk80: 1.5'f32 else: 6'f32
  var size = 1'f32
  if not (nearLimit <= distance):
    size = distance / nearLimit
  if farLimit < distance:
    size = distance / farLimit
  if 0.25'f32 < distance or not self.clientInstance.isRealityFullVRMode():
    if billboard:
      var head = holo.getTransform(TransformSpace(0x14), TransformSpace(0xf), TransformSpace(0))
      if a0.unk80:
        head = GlobalScope.glmInverse(self.clientInstance.getGameRenderer().headTransform)
      let hx = head.m[8]
      let hy = head.m[9]
      let hz = head.m[10]
      let flat = sqrt(hx * hx + hz * hz)
      if 1.1920928955078125e-07'f32 <= flat:
        let negX = -hx
        var upRawY = hz * hz - hx * negX
        let upRawZ = hz * hy
        var upRawX = hy * negX
        if 0.0001'f32 <= flat:
          side.x = hz * (1'f32 / flat)
          side.z = negX * (1'f32 / flat)
          side.y = 0'f32
        else:
          side.x = Vec3.ZERO.x
          side.y = Vec3.ZERO.y
          side.z = Vec3.ZERO.z
        let upLength = sqrt(upRawY * upRawY + upRawX * upRawX + upRawZ * upRawZ)
        facing.y = hy
        facing.x = hx
        facing.z = hz
        if 0.0001'f32 <= upLength:
          let inv = 1'f32 / upLength
          upRawX = upRawX * inv
          upRawY = upRawY * inv
          up = Vec3(x: upRawX, y: upRawY, z: inv * -upRawZ)
        else:
          up = Vec3(x: Vec3.ZERO.x, y: Vec3.ZERO.y, z: Vec3.ZERO.z)
      else:
        up = Vec3(x: 0'f32, y: 0'f32, z: 1'f32)
        side = Vec3(x: -1'f32, y: 0'f32, z: 0'f32)
        facing = Vec3(x: 0'f32, y: -1'f32, z: 0'f32)
    var fade = 1'f32
    let scale = size * a0.unk7c
    var basis: Matrix
    basis.m[0] = side.x * scale
    basis.m[1] = side.y * scale
    basis.m[2] = side.z * scale
    basis.m[3] = 0'f32
    basis.m[4] = up.x * scale
    basis.m[5] = up.y * scale
    basis.m[6] = up.z * scale
    basis.m[7] = 0'f32
    basis.m[8] = facing.x * scale
    basis.m[9] = facing.y * scale
    basis.m[10] = facing.z * scale
    basis.m[11] = 0'f32
    basis.m[12] = pos.x
    basis.m[13] = pos.y
    basis.m[14] = pos.z
    basis.m[15] = Matrix.IDENTITY.m[15]
    let single = a0.unk81
    if not (distance >= 0.5'f32) and self.clientInstance.isRealityFullVRMode():
      fade = (-0.25'f32 + distance) * 4'f32
    let stretch = (distance + -2'f32) * 0.25'f32

    let grow = maxss(0'f32, stretch)
    var growth = minss(grow * 0.2'f32, 0.2'f32)
    growth = growth + 1'f32
    template mainMesh: untyped = (if single: self.meshes[10] else: self.meshes[8])
    template shadowMesh: untyped = (if single: self.meshes[10] else: self.meshes[9])
    if not a0.unk80:
      self.drawCrosshairMeshes(mainMesh, shadowMesh, fade, a0.unk78, growth, 1'f32, basis,
        HolosceneRendererInWorldCursorMode(mode))
    else:
      var projectionRef = MatrixStack.Projection.push()
      var viewRef = MatrixStack.View.push()
      var scratch = MatrixStack.World.pushIdentity()
      destruct(scratch)
      projectionRef.deref()[] = self.clientInstance.getGameRenderer().unk190
      viewRef.deref()[] = self.clientInstance.getGameRenderer().headTransform
      self.drawCrosshairMeshes(mainMesh, shadowMesh, fade, a0.unk78, growth, 0.75'f32, basis,
        HolosceneRendererInWorldCursorMode(mode))
      destruct(viewRef)
      destruct(projectionRef)
  holoConstants().setMatrixPatch(saved)
  destruct(mref)

proc getPreciseHitPointNorm(self: HolosceneRenderer, point: var Vec3, normal: var Vec3, hit: HitResult, a3: Vec3): bool {.impl: "holoscenerenderer_getPreciseHitPointNorm".} =
  let blockPos = hit.blockPos
  let region = self.clientInstance.getLocalPlayer().getRegion()
  let blk = region.getBlock(blockPos)
  var buffer = initAABB()
  let shape = blk.getAABB(region, blockPos, buffer, 0'i32, false, 0'i32)
  let boxes = region.fetchCollisionShapes(region, shape, nil, false, nil)
  if boxes[].len == 0:
    return false
  var dir = a3
  let length = sqrt(dir.z * dir.z + dir.x * dir.x + dir.y * dir.y)
  if 0.0001'f32 <= length:
    let inv = 1'f32 / length
    dir.x = dir.x * inv
    dir.y = dir.y * inv
    dir.z = dir.z * inv
  else:
    dir = Vec3(x: Vec3.ZERO.x, y: Vec3.ZERO.y, z: Vec3.ZERO.z)
  let start = Vec3(x: hit.pos.x - dir.x, y: hit.pos.y - dir.y, z: hit.pos.z - dir.z)
  let finish = Vec3(x: dir.x * 3'f32 + start.x, y: dir.y * 3'f32 + start.y, z: dir.z * 3'f32 + start.z)
  var best = 3.4028234663852886e+38'f32
  var bestPoint = Vec3(x: 0'f32, y: 0'f32, z: 0'f32)
  var bestNormal = Vec3(x: 0'f32, y: 0'f32, z: 0'f32)
  for box in boxes[]:
    var near = Vec3(x: 0'f32, y: 0'f32, z: 0'f32)
    var far = Vec3(x: 0'f32, y: 0'f32, z: 0'f32)
    if box.intersectSegment(start, finish, near, far):
      let reach = sqrt((near.z - start.z) * (near.z - start.z) + (near.x - start.x) * (near.x - start.x) +
        (near.y - start.y) * (near.y - start.y))
      if not (reach >= best):
        if 1.1920928955078125e-07'f32 < sqrt(far.z * far.z + far.x * far.x + far.y * far.y):
          bestPoint = near
          bestNormal = far
          best = reach
  if feq(best, 3.4028234663852886e+38'f32):
    return false
  point = bestPoint
  normal = bestNormal
  true

proc drawCrosshairMeshes(self: HolosceneRenderer, a0: MceMesh, a1: MceMesh, a2: float32, a3: float32, a4: float32, a5: float32, a6: Matrix, a7: HolosceneRendererInWorldCursorMode) {.impl: "holoscenerenderer_drawCrosshairMeshes".} =
  var tone = a3
  var alphaScale = 1'f32
  case int32(a7)
  of 0, 3:
    discard
  of 1, 2:
    tone = a3 * 0.5'f32
    alphaScale = 0.25'f32
  else:
    alphaScale = 0.15'f32
    tone = 0.5'f32
  var shadowRef = MatrixStack.World.push()
  shadowRef.assign(a6)
  block:
    let m = shadowRef.deref()
    let tx = m.m[12]
    let ty = m.m[13]
    let tz = m.m[14]
    matScale(m[], a4 * a5)
    m.m[12] = tx
    m.m[13] = ty
    m.m[14] = tz
  let shade = 0.1'f32 * tone
  ShaderColor.currentShaderColor.setColor(Color(r: shade, g: shade, b: shade, a: 0.7'f32 * a2 * alphaScale))
  a1.render(self.materials[0], 0, 0)
  destruct(shadowRef)
  var mainRef = MatrixStack.World.push()
  mainRef.assign(a6)
  block:
    let m = mainRef.deref()
    let tx = m.m[12]
    let ty = m.m[13]
    let tz = m.m[14]
    matScale(m[], a5)
    m.m[12] = tx
    m.m[13] = ty
    m.m[14] = tz
  let bright = tone * 0.85'f32
  ShaderColor.currentShaderColor.setColor(Color(r: bright, g: bright, b: bright, a: alphaScale * a2))
  a0.render(self.materials[1], 0, 0)
  destruct(mainRef)

proc renderRedHitEffect(self: HolosceneRenderer, a0: float32) {.impl: "holoscenerenderer_renderRedHitEffect".} =
  let holo = self.clientInstance.getHoloInput()
  let mode = holo.holographicMode()
  if 0'f32 >= a0 or mode == 0:
    return
  var mref = MatrixStack.World.pushIdentity()
  let transform = holo.getTransform(TransformSpace(0x10), TransformSpace(0xf), TransformSpace(0))
  var saved = unitMatrix
  holoConstants().getMatrixPatch(saved)
  holoConstants().setMatrixPatch(transform)
  let tessellator = Tessellator.instance
  tessellator.begin(McePrimitiveMode(2), 4'i32)
  tessellator.vertex(-10'f32, -10'f32, 1'f32)
  tessellator.vertex(-10'f32, 10'f32, 1'f32)
  tessellator.vertex(10'f32, 10'f32, 1'f32)
  tessellator.vertex(10'f32, -10'f32, 1'f32)
  tessellator.beginIndices(6)
  tessellator.quad(0, 1, 2, 3)
  let previous = ShaderColor.currentShaderColor.getColor()
  let strength = minss(a0, 1'f32)
  ShaderColor.currentShaderColor.setColor(Color(r: 1'f32, g: 0'f32, b: 0'f32, a: strength * 0.25'f32))
  var built = tessellator.`end`(nil, false)
  var material = MceRenderMaterialGroup.switchable.getMaterial("hologram_hit_effect")
  built.render(material, 0, 0)
  destruct(material)
  ShaderColor.currentShaderColor.setColor(previous)
  holoConstants().setMatrixPatch(saved)
  destruct(built)
  destruct(mref)
