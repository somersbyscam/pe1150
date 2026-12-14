import gamemath
import api
import gfx/models/gfxmodelstypes

proc construct(self: CubemapBackgroundScreen, game: MinecraftGame, client: ClientInstance) {.impl: "cubemapbackgroundscreen_construct".} =
  construct(Screen(self), game, client)
  self.material = newMceMaterialPtr(MceRenderMaterialGroup.common, "ui_cubemap")
  self.textures = @[]
  self.textureLocations = @[]
  self.textureLocations.add ResourceLocation(path: "textures/gui/background/panorama_0", fileSystem: ResourceFileSystem(0))
  self.textureLocations.add ResourceLocation(path: "textures/gui/background/panorama_1", fileSystem: ResourceFileSystem(0))
  self.textureLocations.add ResourceLocation(path: "textures/gui/background/panorama_2", fileSystem: ResourceFileSystem(0))
  self.textureLocations.add ResourceLocation(path: "textures/gui/background/panorama_3", fileSystem: ResourceFileSystem(0))
  self.textureLocations.add ResourceLocation(path: "textures/gui/background/panorama_4", fileSystem: ResourceFileSystem(0))
  self.textureLocations.add ResourceLocation(path: "textures/gui/background/panorama_5", fileSystem: ResourceFileSystem(0))

proc destruct(self: CubemapBackgroundScreen) {.impl: "cubemapbackgroundscreen_destruct".} =
  self.textureLocations = @[]
  for texture in self.textures:
    texture.destruct()
  self.textures = @[]
  self.material.destruct()
  Screen_destruct(self)

proc init(self: CubemapBackgroundScreen, width: int32, height: int32) {.impl: "cubemapbackgroundscreen_init".} =
  for texture in self.textures:
    texture.destruct()
  self.textures.setLen(0)
  for location in self.textureLocations:
    let texture = self.minecraftGame.getTextures().getTexture(location, false)
    self.textures.add newMceTexturePtr(texture)
    texture.destruct()

proc terminate(self: CubemapBackgroundScreen) {.impl: "cubemapbackgroundscreen_terminate".} =
  if self.textures.len != 0:
    for location in self.textureLocations:
      self.minecraftGame.getTextures().unloadTexture(location)
    for texture in self.textures:
      texture.destruct()
  self.textures.setLen(0)
  self.textureLocations.setLen(0)

proc render(self: CubemapBackgroundScreen, context: var ScreenContext) {.impl: "cubemapbackgroundscreen_render".} =
  if self.textures.len != 0:
    context.renderContext[].clearDepthStencilBuffer()
    self.screenSetupCleanup.setupScreen(context)
    self.renderCubemap(context)
    if (self.client.getHoloInput().holographicMode() and 0xff) == 0:
      let width = ftoi(float32(self.minecraftGame.getUIWidth()) * GuiData.getInvGuiScale())
      let height = ftoi(float32(self.minecraftGame.getUIHeight()) * GuiData.getInvGuiScale())
      var renderer = initScreenRenderer()
      renderer.fillGradient(0'i32, 0'i32, width + 1, height + 1,
        Color(r: 1.0'f32, g: 1.0'f32, b: 1.0'f32, a: cast[float32](0x3eb33333'u32)),
        Color(r: 0.0'f32, g: 0.0'f32, b: 0.0'f32, a: cast[float32](0x3eb33333'u32)))
    self.screenSetupCleanup.cleanupScreen(context)

proc renderCubemap(self: CubemapBackgroundScreen, context: var ScreenContext) {.impl: "cubemapbackgroundscreen_renderCubemap".} =
  let holographic = (self.client.getHoloInput().holographicMode() and 0xff) != 0
  var size = 100.0'f32
  var far, halfFov: float32
  if not holographic:
    far = 10.0
    halfFov = cast[float32](0x3f860a92'u32)
    size = 1.0
  else:
    halfFov = self.client.getHoloInput().getVRFOV() * cast[float32](0x3c0efa35'u32)
    far = 300.0
  var proj = MatrixStack.Projection.push()
  var projection: Matrix
  let focal = 1.0'f32 / tan(halfFov)
  let invDepth = 1.0'f32 / (far + -0.05'f32)
  projection.m[0] = focal
  projection.m[5] = focal
  projection.m[10] = (-0.05'f32 - far) * invDepth
  projection.m[11] = -1.0
  projection.m[14] = far * -0.1'f32 * invDepth
  proj.assign(projection)
  if not holographic:
    CubemapBackgroundScreen.spin = float32(self.client.getServerData().lastFrameDuration) * 30.0'f32 + CubemapBackgroundScreen.spin
  var view = MatrixStack.View.pushIdentity()
  var world = MatrixStack.World.push()
  glmRotate(world.deref()[], 180.0'f32, 1.0, 0.0, 0.0)
  if not holographic:
    let tilt = Math.mSin[ftoi((context.uiScreenContext.unkc + CubemapBackgroundScreen.spin) * cast[float32](0x3b23d70a'u32) * Math.mSinScale) and 0xffff] * 25.0'f32 + 20.0'f32
    glmRotate(world.deref()[], tilt, 1.0, 0.0, 0.0)
    glmRotate(world.deref()[], (context.uiScreenContext.unkc + CubemapBackgroundScreen.spin) * -0.1'f32, 0.0, 1.0, 0.0)
  let tess = Tessellator.instance
  let neg = -size
  for face in 0 .. 5:
    tess.begin(4'i32)
    var faceMatrix = MatrixStack.World.push()
    case face
    of 1: glmRotate(faceMatrix.deref()[], 90.0'f32, 0.0, 1.0, 0.0)
    of 2: glmRotate(faceMatrix.deref()[], 180.0'f32, 0.0, 1.0, 0.0)
    of 3: glmRotate(faceMatrix.deref()[], -90.0'f32, 0.0, 1.0, 0.0)
    of 4: glmRotate(faceMatrix.deref()[], 90.0'f32, 1.0, 0.0, 0.0)
    of 5: glmRotate(faceMatrix.deref()[], -90.0'f32, 1.0, 0.0, 0.0)
    else: discard
    tess.vertexUV(neg, neg, size, 0.0, 0.0)
    tess.vertexUV(neg, size, size, 0.0, 1.0)
    tess.vertexUV(size, size, size, 1.0, 1.0)
    tess.vertexUV(size, neg, size, 1.0, 0.0)
    tess.draw(self.material, self.textures[face])
    destruct(faceMatrix)
  destruct(world)
  destruct(view)
  destruct(proj)

proc renderOnlyWhenTopMost(self: CubemapBackgroundScreen): bool {.impl: "cubemapbackgroundscreen_renderOnlyWhenTopMost".} =
  false

proc isShowingMenu(self: CubemapBackgroundScreen): bool {.impl: "cubemapbackgroundscreen_isShowingMenu".} =
  false

proc getScreenName(self: CubemapBackgroundScreen): string {.impl: "cubemapbackgroundscreen_getScreenName".} =
  "cubemap_background_screen"

proc getScreenNameW(self: CubemapBackgroundScreen): seq[uint32] {.impl: "cubemapbackgroundscreen_getScreenNameW".} =
  for c in "cubemap_background_screen":
    result.add uint32(c)

proc getSendEvents(self: CubemapBackgroundScreen): bool {.impl: "cubemapbackgroundscreen_getSendEvents".} =
  false
