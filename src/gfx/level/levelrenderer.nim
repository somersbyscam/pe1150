import api

proc terrainRenderLayerToGeometryLayer(T: typedesc[LevelRenderer], layer: TerrainLayer): TerrainLayer {.impl: "levelrenderer_terrainRenderLayerToGeometryLayer".} =
  if int32(layer) != 9: layer else: TerrainLayer(8)

proc construct(self: LevelRenderer, client: ClientInstance, level: Level, options: Options, textures: MceTextureGroup, atlas: TextureAtlas, localPlayer: LocalPlayer, holographicPlatform: HolographicPlatform, gameRenderer: GameRenderer, font: Font, soundPlayer: SoundPlayer, geometryGroup: GeometryGroup, soundMapping: SoundMapping) {.impl: "levelrenderer_construct".} =
  self.appPlatformListener = LevelRendererAppListener(owner: self)
  construct(self.appPlatformListener)
  self.textures = textures
  for mesh in self.meshes.mitems:
    mesh = initMceMesh()
  self.texturePtrs[0] = newMceTexturePtr(textures, ResourceLocation(path: "atlas.terrain", fileSystem: ResourceFileSystem(0)), false)
  self.texturePtrs[1] = newMceTexturePtr()
  self.texturePtrs[2] = newMceTexturePtr(textures,
    ResourceLocation(path: "textures/environment/sun", fileSystem: ResourceFileSystem(0)), false)
  self.texturePtrs[3] = newMceTexturePtr(textures,
    ResourceLocation(path: "textures/environment/moon_phases", fileSystem: ResourceFileSystem(0)), false)
  self.texturePtrs[4] = newMceTexturePtr(textures,
    ResourceLocation(path: "textures/environment/end_sky", fileSystem: ResourceFileSystem(0)), false)
  self.destroyTextures = @[]
  self.debugRenderer = initDebugRenderer()
  self.ticks = 0
  self.blockTessellator = nil
  self.particleEngine = nil
  self.seasonsRenderer = nil
  self.levelRendererPlayer = newLevelRendererPlayer(client, options, level, self, localPlayer, soundPlayer, atlas,
    holographicPlatform, soundMapping)
  self.level = level
  self.options = options
  self.font = font
  self.client = client
  self.gameRenderer = gameRenderer
  self.localPlayer = localPlayer
  self.holographicPlatform = holographicPlatform
  self.taskGroup = newTaskGroup(WorkerPool.ASYNC[], "A LevelRenderer group")
  new(self.seasonsRenderer)
  self.seasonsRenderer[].construct(textures)
  new(self.particleEngine)
  self.particleEngine[].construct(options, level, textures, self.seasonsRenderer[])
  RenderChunk.initMaterials(textures)
  self.initResources()
  EntityRenderDispatcher.getInstance().setLevel(self.level)
  BlockEntityRenderDispatcher.getInstance()[].init(geometryGroup, textures, self.font, self.getBlockRenderer())
  self.level.addListener(self)
  self.onOptionsChanged()
proc initResources(self: LevelRenderer) {.impl: "levelrenderer_initResources".} =
  self.createMeshes()
  for i in 0 .. 9:
    let path = "textures/environment/destroy_stage_" & char(ord('0') + i)
    self.destroyTextures.add(self.textures.getTexture(ResourceLocation(path: path, fileSystem: ResourceFileSystem(0)), false))

proc getBlockRenderer(self: LevelRenderer): BlockTessellator {.impl: "levelrenderer_getBlockRenderer".} =
  let region = self.client.getCameraTargetEntity().getRegion()
  if self.blockTessellator == nil:
    self.blockTessellator = newBlockTessellator(Tessellator.instance, region)
  elif self.blockTessellator.getRegion() != region:
    self.blockTessellator.setRegion(region)
  self.blockTessellator

proc onOptionsChanged(self: LevelRenderer) {.impl: "levelrenderer_onOptionsChanged".} =
  let options = self.options
  Block.DEPRECATEDcallOnGraphicsModeChanged(options.getFancyGraphics(), options.getPreferPolyTessellation(),
    options.getTransparentLeaves())
  for i in 0 ..< 0x100:
    let graphics = BlockGraphics.mBlocks[i]
    if graphics != nil:
      graphics.onGraphicsModeChanged(options.getFancyGraphics(), options.getPreferPolyTessellation())

proc destruct(self: LevelRenderer) {.impl: "levelrenderer_destruct".} =
  self.level.removeListener(self)
  self.taskGroup.flush()
  if self.taskGroup != nil:
    self.taskGroup.destruct()
  self.taskGroup = nil
  LevelRendererPlayer_destruct(self.levelRendererPlayer)
  self.seasonsRenderer = nil
  if self.particleEngine != nil:
    self.particleEngine[].destruct()
  self.particleEngine = nil
  if self.blockTessellator != nil:
    self.blockTessellator.destruct()
  self.blockTessellator = nil
  self.debugRenderer.destruct()
  for texture in self.destroyTextures:
    texture.destruct()
  self.destroyTextures = @[]
  for i in countdown(4, 0):
    self.texturePtrs[i].destruct()
  for i in countdown(13, 0):
    self.meshes[i].destruct()
  self.appPlatformListener.destruct()

proc reinit(self: LevelRenderer, atlas: TextureAtlas, geometryGroup: GeometryGroup) {.impl: "levelrenderer_reinit".} =
  self.levelRendererPlayer.reinit(atlas)
  BlockEntityRenderDispatcher.getInstance()[].init(geometryGroup, self.textures, self.font, self.getBlockRenderer())

proc onAppSuspended(self: LevelRenderer) {.impl: "levelrenderer_onAppSuspended".} =
  self.resetMeshes()

  MceMesh.clearGlobalBuffers()
  self.levelRendererPlayer.onAppSuspended()
  self.taskGroup.pause()

proc resetMeshes(self: LevelRenderer) {.impl: "levelrenderer_resetMeshes".} =
  for i in [1, 0, 4, 6, 7, 8, 9, 10, 11, 12, 13, 5, 3, 2]:
    self.meshes[i].reset()

proc onAppResumed(self: LevelRenderer) {.impl: "levelrenderer_onAppResumed".} =
  self.taskGroup.resume()
  self.levelRendererPlayer.onAppResumed()
  self.createMeshes()

proc createMeshes(self: LevelRenderer) {.impl: "levelrenderer_createMeshes".} =
  self.meshes[2] = PrefabMeshGenerator.buildSkyMesh()
  self.meshes[3] = PrefabMeshGenerator.buildStarsMesh()
  self.meshes[5] = PrefabMeshGenerator.buildSunAndMoonQuad(true, 0)
  for phase in 0'i32 .. 7:
    self.meshes[6 + phase] = PrefabMeshGenerator.buildSunAndMoonQuad(false, phase)
  self.meshes[4] = PrefabMeshGenerator.buildUnitCube()
  self.meshes[0] = PrefabMeshGenerator.buildShadowVolume()
  self.meshes[1] = PrefabMeshGenerator.buildShadowOverlay()

proc onLowMemory(self: LevelRenderer) {.impl: "levelrenderer_onLowMemory".} =
  Tessellator.instance.trim()
  self.levelRendererPlayer.onLowMemory()

proc onNewChunkFor(self: LevelRenderer, player: Player, chunk: LevelChunk) {.impl: "levelrenderer_onNewChunkFor".} =
  if Player(self.localPlayer) == player and player.isRegionValid():
    let lo = chunk.getMin()
    let hi = chunk.getMax()
    let region = player.getRegion()
    var y0 = 0xf'i32
    if lo.y < 0x100:
      y0 = (if -1 < lo.y: lo.y else: 0) div 16
    var y1 = 0xf'i32
    if hi.y < 0x100:
      y1 = (if -1 < hi.y: hi.y else: 0) div 16
    let x0 = ashr(lo.x -% 0x10, 4)
    let z0 = ashr(lo.z -% 0x10, 4)
    let x1 = ashr(hi.x +% 0x10, 4)
    let z1 = ashr(hi.z +% 0x10, 4)
    let volume = ((z1 -% z0) +% 1) *% ((x1 -% x0) +% 1) *% ((y1 -% y0) +% 1)
    var p = Pos(x: x0, y: y0, z: z0)
    var count = 0'i32
    while volume != count:
      let other = region.getChunk(ChunkPos(x: p.x, z: p.z))
      if other != nil and other != chunk and other.isDirty():
        self.levelRendererPlayer.levelBuilder.setDirty(p, false, false)
      count = count +% 1
      let wrapX = x1 <= p.x
      p.x = p.x +% 1
      if wrapX:
        p.x = x0
        let wrapZ = z1 <= p.z
        p.z = p.z +% 1
        if wrapZ:
          p.z = z0
          p.y = p.y +% 1

proc addParticle(self: LevelRenderer, particleType: ParticleType, pos: Vec3, dir: Vec3, data: int32): Particle {.impl: "levelrenderer_addParticle".} =
  let camera = self.levelRendererPlayer.cameraPos
  var distance = float32(self.options.getViewDistanceChunks() shl 4) * 0.5'f32
  let limit = if not self.holographicPlatform.isVRMode(): 64.0'f32 else: 128.0'f32

  if not (distance > 40.0'f32):
    distance = 40.0'f32
  if limit <= distance:
    distance = limit
  distance = (distance + -32.0'f32) * self.options.getParticleViewDistance() + 32.0'f32
  let dx = pos.x - camera.x
  let dy = pos.y - camera.y
  let dz = pos.z - camera.z
  if not (dz * dz + dx * dx + dy * dy > distance * distance) and not self.levelRendererPlayer.isPositionTooCloseToCamera(pos):
    return self.particleEngine[].instance(particleType, pos, dir, data)
  nil

proc tick(self: LevelRenderer) {.impl: "levelrenderer_tick".} =
  inc self.ticks
  self.levelRendererPlayer.tick()

proc renderLevel(self: LevelRenderer, context: var RenderGraphContext, settings: LevelRenderSettings) {.impl: "levelrenderer_renderLevel".} =
  LevelRendererCamera(self.levelRendererPlayer).renderLevel(context, settings)

proc levelSoundEvent(self: LevelRenderer, name: string, pos: Vec3, volume: float32, pitch: float32) {.impl: "levelrenderer_levelSoundEvent".} =
  self.levelRendererPlayer.playSound(name, pos, volume, pitch)

proc stopSoundEvent(self: LevelRenderer, name: string) {.impl: "levelrenderer_stopSoundEvent".} =
  self.levelRendererPlayer.stopSound(name)

proc stopAllSounds(self: LevelRenderer) {.impl: "levelrenderer_stopAllSounds".} =
  self.levelRendererPlayer.stopSounds()

proc getLevelRendererPlayer(self: LevelRenderer): LevelRendererPlayer {.impl: "levelrenderer_getLevelRendererPlayer".} =
  self.levelRendererPlayer

proc takePicture(self: LevelRenderer, image: var MceImageBuffer, camera: Entity, target: Entity, options: ScreenshotOptions) {.impl: "levelrenderer_takePicture".} =
  let client = self.client
  let oldCamera = client.getCameraEntity()
  let oldTarget = client.getCameraTargetEntity()
  let hideItem = self.options.getHideItemInHand()
  let hideScreens = self.options.getHideScreens()
  let fixedCamera = self.options.getFixedCamera()
  let perspective = self.options.getPlayerViewPerspective()
  client.setCameraEntity(camera)
  client.setCameraTargetEntity(target)
  if options.unk16:
    self.options.setHideScreens(true)
    self.options.setHideItemInHand(true)
  if camera.getEntityTypeId() == 0x13e:
    self.options.setPlayerViewPerspective(1)
    self.options.setFixedCamera(true)
  self.options.setForceUseUnsortedPolys(true)
  let context = MceRenderContextImmediate.get()
  if not context[].isWithinFrame():
    context[].beginFrame()
    self.gameRenderer.render(0.0'f32)
    self.gameRenderer.render(0.0'f32)
    context[].endFrame()
  else:
    self.gameRenderer.render(0.0'f32)
    self.gameRenderer.render(0.0'f32)
  if client.getMinecraftGame().captureScreenAsImage(image):
    discard client.getMinecraftGame().composeScreenshot(image, options)
  client.setCameraEntity(oldCamera)
  client.setCameraTargetEntity(oldTarget)
  self.options.setHideItemInHand(hideItem)
  self.options.setHideScreens(hideScreens)
  self.options.setFixedCamera(fixedCamera)
  self.options.setPlayerViewPerspective(perspective)
  self.options.setForceUseUnsortedPolys(false)
  client.getMinecraftGame().forEachVisibleScreen(proc (screen: AbstractScreen) {.closure, raises: [].} =
    screen.setSize(screen.getWidth(), screen.getHeight()), false)

method onAppSuspended*(self: LevelRendererAppListener) =
  self.owner.onAppSuspended()

method onAppResumed*(self: LevelRendererAppListener) =
  self.owner.onAppResumed()

method onLowMemory*(self: LevelRendererAppListener) =
  self.owner.onLowMemory()
