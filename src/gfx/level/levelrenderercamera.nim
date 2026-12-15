import gamemath
import api
import gfx/level/gfxleveltypes
from gfx/models/gfxmodelstypes import glmRotate

proc affectsTessellation(T: typedesc[LevelRendererCamera], blockId: BlockID): bool {.impl: "levelrenderercamera_affectsTessellation".} =
  let graphics = BlockGraphics.mBlocks[blockId.value]
  if graphics == nil:
    return false
  if not (1.0'f32 > Block.mTranslucency[blockId.value]):
    if int32(graphics.getBlockShape()) == -1:
      return false
    return int32(graphics.getBlockShape()) != 0x16
  true

proc getCameraDeltaToUpdateArea(T: typedesc[LevelRendererCamera], a0: float32): float32 {.impl: "levelrenderercamera_getCameraDeltaToUpdateArea".} =
  if 64.0'f32 < a0:
    if not (80.0'f32 >= a0): 16.0'f32 else: 8.0'f32
  else:
    0.0625'f32 * a0

method makeLevelListener*(self: LevelRendererCamera): LevelListener {.base, raises: [].} =
  new(result)

proc construct(self: LevelRendererCamera, levelRenderer: LevelRenderer, region: BlockSource) {.impl: "levelrenderercamera_construct".} =
  let common = MceRenderMaterialGroup.common
  self.materials[0] = newMceMaterialPtr(common, "shadow_back")
  self.materials[1] = newMceMaterialPtr(common, "shadow_front")
  self.materials[2] = newMceMaterialPtr(common, "shadow_overlay")
  self.materials[3] = newMceMaterialPtr(common, "stars")
  self.materials[4] = newMceMaterialPtr(common, "stars_below_water")
  self.materials[5] = newMceMaterialPtr(common, "skyplane")
  self.materials[6] = newMceMaterialPtr(common, "skyplane_below_water")
  self.materials[7] = newMceMaterialPtr(common, "sun_moon")
  self.materials[8] = newMceMaterialPtr(common, "end_sky")
  self.materials[9] = newMceMaterialPtr(common, "sun_moon_below_water")
  self.materials[10] = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "clouds")
  self.viewRadius = -1
  self.unk1cc = 0.0'f32
  self.renderDistance = 1.0'f32
  self.sorterCount = AppPlatform.singleton().getMaxActiveTesselatorChunks()
  self.viewCircle = false
  self.lastSortPos = BlockPos()
  self.lastCameraPos = Vec3(x: 3.4028235e38'f32, y: 3.4028235e38'f32, z: 3.4028235e38'f32)
  self.mesh = initMceMesh()
  self.unk32c = false
  self.unk32d = true
  self.level = region.getLevel2()
  self.region = region
  self.dimension = region.getDimension2()
  self.levelRenderer = levelRenderer
  self.levelBuilder = newLevelBuilder(region.getLevel2(), levelRenderer, self)
  self.tessellator = newTessellator(nil)
  self.textureTessellator = newTextureTessellator(self.tessellator)
  self.setupViewArea()
  self.recreateSortTessellators()
  self.mesh.reset()
  self.levelListener = self.makeLevelListener()
  self.level.addListener(self.levelListener)
  let player = self.level.getPrimaryLocalPlayer()
  player.addListener(self)

proc releaseChunk(slot: var Boxed_RenderChunk) =
  let old = slot.value
  if old != nil:
    let count = threadAtomicAdd(addr old.refCount, -1)
    if count == 1:
      old.destruct()
  slot.value = nil

proc notifyDestroy(self: LevelRendererCamera) =
  if self.viewDestroy != nil:
    for slot in self.viewChunks.mitems:
      if slot.value != nil:
        self.viewDestroy(slot)

proc viewClear(self: LevelRendererCamera) =
  self.notifyDestroy()
  for slot in self.viewChunks.mitems:
    releaseChunk(slot)
  self.viewChunks.setLen(0)
  self.viewBounds = Bounds()

proc clampHeight(y: int32): int32 =
  result = if -1 < y: y else: 0
  if 0xff < y:
    result = 0xff

proc initBounds(lo, hi: BlockPos, side: int32): Bounds =
  result.min = Pos(x: ashr(lo.x, 4), y: clampHeight(lo.y) div side, z: ashr(lo.z, 4))
  result.max = Pos(x: ashr(hi.x, 4), y: clampHeight(hi.y) div side, z: ashr(hi.z, 4))
  result.dim = Pos(x: (result.max.x -% result.min.x) +% 1, y: (result.max.y -% result.min.y) +% 1,
    z: (result.max.z -% result.min.z) +% 1)
  result.area = result.dim.z *% result.dim.x
  result.volume = result.area *% result.dim.y
  result.side = side

proc viewMoveOldChunks(self: LevelRendererCamera, nb: Bounds) =
  var x = self.viewBounds.min.x
  var y = self.viewBounds.min.y
  var z = self.viewBounds.min.z
  let volume = self.viewBounds.volume
  var i = 0'i32
  while true:
    while true:
      if volume == i:
        return
      var move = 0 < nb.area and self.viewChunks[i].value != nil and nb.min.x <= x and x <= nb.max.x and
        nb.min.y <= y and y <= nb.max.y and nb.min.z <= z and z <= nb.max.z
      if move and self.viewCircle:
        let b = self.viewBounds
        let dx = float32(x) - float32(b.max.x +% b.min.x) * 0.5'f32
        let dy = float32(y) - float32(b.max.y +% b.min.y) * 0.5'f32
        let dz = float32(z) - float32(b.max.z +% b.min.z) * 0.5'f32
        let radius = float32(b.dim.x) * 0.5'f32 + 1.7320508'f32
        move = not (dz * dz + dx * dx + dy * dy >= radius * radius)
      if move:
        let index = ((nb.area *% (y -% nb.min.y) +% (z -% nb.min.z) *% nb.dim.x) -% nb.min.x) +% x
        releaseChunk(self.viewNewChunks[index])
        self.viewNewChunks[index] = self.viewChunks[i]
        self.viewChunks[i].value = nil
      i = i +% 1
      let more = x < self.viewBounds.max.x
      x = x +% 1
      if not more:
        break
    x = self.viewBounds.min.x
    let wrap = self.viewBounds.max.z <= z
    z = z +% 1
    if wrap:
      z = self.viewBounds.min.z
      y = y +% 1

proc viewMove(self: LevelRendererCamera, lo, hi: BlockPos) =
  let nb = initBounds(lo, hi, self.viewBounds.side)
  let b = self.viewBounds
  if b.min != nb.min or b.max != nb.max or b.dim != nb.dim or b.area != nb.area or b.volume != nb.volume:
    let size = cast[uint32](self.viewNewChunks.len)
    let volume = cast[uint32](nb.volume)
    if volume <= size:
      if volume < size:
        for i in int(volume) ..< int(size):
          releaseChunk(self.viewNewChunks[i])
        self.viewNewChunks.setLen(int(volume))
    else:
      self.viewNewChunks.setLen(int(volume))
    self.viewMoveOldChunks(nb)
    self.notifyDestroy()
    self.viewBounds = nb
    swap(self.viewChunks, self.viewNewChunks)
    for slot in self.viewNewChunks.mitems:
      releaseChunk(slot)
    self.viewNewChunks.setLen(0)

proc maxCullingStepsFor(radius: int32): int32 =
  ftoi(ceil(float32(radius) * 0.0625'f32 * sin(Math.PI * 0.25'f32))) *% 3

proc resetViewArea(self: LevelRendererCamera) =
  self.viewClear()
  self.frame = 0
  self.setupViewArea()
  self.lastCameraPos = self.cameraPos

proc clearSorters(self: LevelRendererCamera) =
  for sorter in self.sorterPool.mitems:
    if sorter != nil:
      sorter.destruct()
    sorter = nil
  self.sorterPool.setLen(0)

proc setupViewArea(self: LevelRendererCamera) {.impl: "levelrenderercamera_setupViewArea".} =
  let self {.cursor.} = self
  var center = initBlockPos(self.cameraPos)
  var radius = self.viewRadius
  if radius < 0:
    radius = 0
  var lo = BlockPos(x: center.x -% radius, y: center.y -% radius, z: center.z -% radius)
  if 0x7ffe < center.y:
    lo.y = 0
    center.y = 0
  let hi = BlockPos(x: center.x +% radius, y: center.y +% radius, z: center.z +% radius)
  let bounds = initBounds(lo, hi, 0x10)
  var chunks = newSeq[Boxed_RenderChunk](int(cast[uint32](bounds.volume)))
  let destroy = proc (chunk: var Boxed_RenderChunk) {.closure, raises: [].} =
    let rc = chunk.value
    if rc != nil:
      let cache = self.levelBuilder.visibilityCache
      if cache.elements.len != 0:
        let c = rc.getCenter()
        let cp = initChunkPos(c)
        let index = cast[int32](cast[uint32](c.y div 16) shl (cache.shiftY and 0x1f)) +%
          cast[int32]((cache.mask and cast[uint32](cp.z)) shl (cache.shiftZ and 0x1f)) +%
          cast[int32](cast[uint32](cp.x) and cache.mask)
        cache.elements[index].flags = cache.elements[index].flags and 0xdf
  self.viewClear()
  self.viewDestroy = destroy
  self.viewBounds = bounds
  self.viewCircle = true
  self.viewChunks = move(chunks)
  self.viewNewChunks = @[]

proc recreateSortTessellators(self: LevelRendererCamera) {.impl: "levelrenderercamera_recreateSortTessellators".} =
  var count = self.sorterCount
  while count != 0:
    self.sorterPool.add(newRenderChunkSorter())
    count = count -% 1

proc initResources(self: LevelRendererCamera) {.impl: "levelrenderercamera_initResources".} =
  self.mesh.reset()

proc destruct(self: LevelRendererCamera) {.impl: "levelrenderercamera_destruct".} =
  let player = self.level.getPrimaryLocalPlayer()
  player.removeListener(self)
  self.level.removeListener(self.levelListener)
  var fresh: ChunkVisibilityCache
  fresh.construct()
  self.levelBuilder.visibilityCache[] = fresh
  self.viewClear()
  self.viewDestroy = nil
  self.viewCircle = false
  self.viewNewChunks.setLen(0)
  self.levelBuilder.destruct()
  if self.weatherRenderer != nil:
    self.weatherRenderer.destruct()
  self.weatherRenderer = nil
  self.clearSorters()
  if self.textureTessellator != nil:
    self.textureTessellator.destruct()
  self.textureTessellator = nil
  if self.tessellator != nil:
    self.tessellator.destruct()
  self.tessellator = nil
  self.mesh.destruct()
  self.blockEntities.setLen(0)
  self.blockEntitiesAlpha.setLen(0)
  self.entityQueue.clear()
  for queue in self.renderQueues.mitems:
    queue.setLen(0)

proc onAppSuspended(self: LevelRendererCamera) {.impl: "levelrenderercamera_onAppSuspended".} =
  for slot in self.viewChunks:
    let chunk = slot.value
    if chunk != nil:
      chunk.reset()
  self.mesh.reset()
  self.clearSorters()
  self.levelBuilder.onAppSuspended()

proc onAppResumed(self: LevelRendererCamera) {.impl: "levelrenderercamera_onAppResumed".} =
  self.levelBuilder.onAppResumed()
  self.levelBuilder.maxCullingSteps = maxCullingStepsFor(self.viewRadius)
  self.resetViewArea()

proc onViewRadiusChanged(self: LevelRendererCamera, firstTime: bool) {.impl: "levelrenderercamera_onViewRadiusChanged".} =
  self.levelBuilder.maxCullingSteps = maxCullingStepsFor(self.viewRadius)
  if firstTime:
    self.resetViewArea()
  else:
    let center = initBlockPos(self.lastCameraPos)
    let radius = self.viewRadius
    self.viewMove(BlockPos(x: center.x -% radius, y: center.y -% radius, z: center.z -% radius),
      BlockPos(x: center.x +% radius, y: center.y +% radius, z: center.z +% radius))

proc onLowMemory(self: LevelRendererCamera) {.impl: "levelrenderercamera_onLowMemory".} =
  self.levelBuilder.onLowMemory()

proc tick(self: LevelRendererCamera) {.impl: "levelrenderercamera_tick".} =
  self.brightnessO = self.brightness
  var value = 1.0'f32
  if self.dimension != nil and int32(self.dimension.getId()) != 2:
    let light = self.region.getBrightness(initBlockPos(self.cameraPos))
    let base = clamp(float32(self.viewRadius) / 192.0'f32, 0.0'f32, 1.0'f32)
    value = ((base - self.brightness) + (1.0'f32 - base) * light) * 0.1'f32 + self.brightness
  self.brightness = value
  if self.weatherRenderer != nil:
    self.tickRain()

proc ticksF(self: LevelRendererCamera): float32 =
  float32(cast[uint64](self.levelRenderer.ticks))

proc tickClouds(self: LevelRendererCamera, params: LevelRenderPreRenderUpdateParameters, a1: float32) {.impl: "levelrenderercamera_tickClouds".} =
  let self {.cursor.} = self
  let x = (self.ticksF() + a1) * 0.02'f32 + self.cameraTargetPos.x
  let z = self.cameraTargetPos.z
  let above = not (129.0'f32 > self.cameraPos.y)
  let allSides = params.unk30 == 1
  let dz = self.cloudPos.z - z
  let dx = self.cloudPos.x - x
  if not (dz * dz + dx * dx + self.cloudPos.y * self.cloudPos.y > 225.0'f32) and self.mesh.isValid() and
      (self.cameraPos.y >= 129.0'f32) == self.cloudsFromAbove:
    return
  if self.cloudBuildPending:
    return
  let pair = self.levelRenderer.textures.getTexturePair(
    ResourceLocation(path: "textures/environment/clouds", fileSystem: ResourceFileSystem(0)))
  if not pair.textureData.isValid():
    discard ImageUtils.uncompress(pair.textureData, true)
  let image = pair.textureData.getImage(0)
  self.cloudBuildPending = true
  let pos = Vec3(x: x, y: 0.0'f32, z: z)
  let work = proc (): bool {.closure, raises: [].} =
    let center = initChunkPos(pos)
    let tt = self.textureTessellator
    tt.lightDir = Vec3(x: cast[float32](0x3f1fec04'u32), y: cast[float32](0x3f47e704'u32), z: 0.0'f32)
    tt.color = Color(r: 0.7'f32, g: 0.7'f32, b: 0.7'f32, a: 1.0'f32)
    if allSides:
      tt.tessellate(image[], center.x -% 0x20, center.z -% 0x20, center.x +% 0x20, center.z +% 0x20, true, true, false)
    else:
      tt.tessellate(image[], center.x -% 0x20, center.z -% 0x20, center.x +% 0x20, center.z +% 0x20, not above, above,
        false)
    true
  let done = proc () {.closure, raises: [].} =
    self.cloudPos = pos
    self.cloudsFromAbove = above
    var built = self.textureTessellator.`end`()
    self.mesh.assign(built)
    built.destruct()
    self.cloudBuildPending = false
  self.levelRenderer.taskGroup.queue(work, done, (if self.mesh.isValid(): 900'i32 else: 0'i32), -1)

proc getCloudCenterPos(self: LevelRendererCamera, a: float32): Vec3 {.impl: "levelrenderercamera_getCloudCenterPos".} =
  Vec3(x: (self.ticksF() + a) * 0.02'f32 + self.cameraTargetPos.x, y: 0.0'f32, z: self.cameraTargetPos.z)

proc tickRain(self: LevelRendererCamera) {.impl: "levelrenderercamera_tickRain".} =
  var rain = self.dimension.getWeather().getRainLevel(1.0'f32)
  if not self.levelRenderer.options.getFancyGraphics():
    rain = rain * 0.5'f32
  let region = self.region
  self.weatherRenderer.tick(region, self.ticksF())
  if 0.0'f32 < rain:
    var random = seededRandom(cast[uint32](self.levelRenderer.ticks and 0xffffffff'i64) * 0x12a7ce5f'u32)
    let center = initBlockPos(self.cameraPos)
    let count = ftoi(rain * rain * 100.0'f32)
    self.rainPos = Vec3()
    self.rainSoundCount = 0
    self.rainCount = count
    var i = 0'i32
    while i < self.rainCount:
      let a = random.genrand_int32()
      let b = random.genrand_int32()
      let x = cast[int32]((a mod 10) - (b mod 10)) +% center.x
      let c = random.genrand_int32()
      let d = random.genrand_int32()
      let z = cast[int32]((c mod 10) - (d mod 10)) +% center.z
      let top = region.getTopRainBlockPos(BlockPos(x: x, y: center.y, z: z))
      let material = region.getMaterial(BlockPos(x: top.x, y: top.y -% 1, z: top.z))
      let biome = region.getBiome(top)
      if top.y <= center.y +% 10 and center.y -% 10 <= top.y and biome.rain:
        if self.dimension.getWeather().isRainingAt(region, top):
          let u = random.genrand_int32()
          let v = random.genrand_int32()
          if material.isType(MaterialType(6)):
            let roll = region.getLevel2().getRandom().genrand_int32()
            if roll mod 20 == 0:
              discard region.getLevel2().addParticle(ParticleType(4), initVec3(top), Vec3(), 0xfa)
          elif not material.isType(MaterialType(0)):
            self.rainSoundCount = self.rainSoundCount +% 1
            var p: Vec3
            p.x = float32(x) + float32(float64(u) * 2.3283064365386963e-10)
            self.rainPos.x = p.x
            p.y = float32(top.y) + 0.2'f32
            self.rainPos.y = p.y
            p.z = float32(z) + float32(float64(v) * 2.3283064365386963e-10)
            self.rainPos.z = p.z
            let spot = initVec3(top)
            if not ((spot.z - self.cameraPos.z) * (spot.z - self.cameraPos.z) +
                (spot.x - self.cameraPos.x) * (spot.x - self.cameraPos.x) +
                (spot.y - self.cameraPos.y) * (spot.y - self.cameraPos.y) > 1024.0'f32):
              discard region.getLevel2().addParticle(ParticleType(0x1f), p, Vec3(), 0)
      i = i +% 1

proc updateViewArea(self: LevelRendererCamera, params: LevelRenderPreRenderUpdateParameters) {.impl: "levelrenderercamera_updateViewArea".} =
  let self {.cursor.} = self
  var pos: Vec3 = params.cameraPos
  var chunkPos = initBlockPos(pos.x * 0.0625'f32, pos.y * 0.0625'f32, 0.0625'f32 * pos.z)
  chunkPos.x = chunkPos.x *% 0x10
  chunkPos.y = chunkPos.y *% 0x10
  chunkPos.z = chunkPos.z *% 0x10
  if chunkPos.x != self.lastSortPos.x or chunkPos.y != self.lastSortPos.y or chunkPos.z != self.lastSortPos.z:
    self.updateChunksFaceSortState(chunkPos, self.lastSortPos, pos)
    self.lastSortPos = chunkPos
  let radius = self.viewRadius
  let delta =
    if radius < 0x41: float32(radius) * 0.0625'f32
    elif 0x50 < radius: 16.0'f32
    else: 8.0'f32
  let dx = pos.x - self.lastCameraPos.x
  let dy = pos.y - self.lastCameraPos.y
  let dz = pos.z - self.lastCameraPos.z
  if delta < sqrt(dz * dz + dx * dx + dy * dy):
    let target = pos
    let work = proc (): bool {.closure, raises: [].} =
      let center = initBlockPos(target)
      let r = self.viewRadius
      self.viewMove(BlockPos(x: center.x -% r, y: center.y -% r, z: center.z -% r),
        BlockPos(x: center.x +% r, y: center.y +% r, z: center.z +% r))
      true
    self.level.taskGroup.queue(work, nil, 1, -1)
    self.lastCameraPos = pos
  self.cameraPos = params.cameraPos
  self.cameraTargetPos = params.cameraTargetPos

proc updateChunksFaceSortState(self: LevelRendererCamera, a0: BlockPos, a1: BlockPos, cameraPos: Vec3) {.impl: "levelrenderercamera_updateChunksFaceSortState".} =
  let radius = self.viewRadius
  let eye = cameraPos
  template visit(cx, cy, cz: int32) =
    let b = self.viewBounds
    if 0 < b.area and b.min.x <= cx and cx <= b.max.x and b.min.y <= cy and cy <= b.max.y and b.min.z <= cz and
        cz <= b.max.z:
      let chunk = (self.viewChunks[b.area *% (cy -% b.min.y) +% (cx -% b.min.x) +% (cz -% b.min.z) *% b.dim.x]).value
      if chunk != nil and not chunk.isEmpty():
        discard chunk.updateFaceSortState(initBlockPos(eye))
  template sweep(x0, x1, y0, y1, z0, z1: int32) =
    if x0 <= x1:
      var x = x0
      while true:
        var y = y0
        if z0 <= z1 and y0 <= y1:
          while true:
            var z = z0
            while true:
              visit(x, y, z)
              let moreZ = z < z1
              z = z +% 1
              if not moreZ:
                break
            let moreY = y < y1
            y = y +% 1
            if not moreY:
              break
        let moreX = x < x1
        x = x +% 1
        if not moreX:
          break
  template clampedY(lo, hi: untyped) =
    var lo = a0.y -% radius
    if lo < 0:
      lo = 0
    var hi = int32(self.dimension.height) -% 1
    if radius +% a0.y <= hi:
      hi = radius +% a0.y
  if a0.x != a1.x:
    let xLo = (if a1.x < a0.x: a1.x else: a0.x) div 16
    let xHi = (if a0.x < a1.x: a1.x else: a0.x) div 16
    clampedY(yLo, yHi)
    sweep(xLo, xHi, yLo div 16, yHi div 16, (a0.z -% radius) div 16, (a0.z +% radius) div 16)
  if a0.y != a1.y:
    let yLo = (if a1.y < a0.y: a1.y else: a0.y) div 16
    let yHi = (if a1.y <= a0.y: a0.y else: a1.y) div 16
    sweep((a0.x -% radius) div 16, (a0.x +% radius) div 16, yLo, yHi, (a0.z -% radius) div 16, (a0.z +% radius) div 16)
  if a0.z != a1.z:
    let zLo = (if a1.z < a0.z: a1.z else: a0.z) div 16
    let zHi = (if a1.z <= a0.z: a0.z else: a1.z) div 16
    clampedY(yLo, yHi)
    sweep((a0.x -% radius) div 16, (a0.x +% radius) div 16, yLo div 16, yHi div 16, zLo, zHi)

proc renderEntityEffects(self: LevelRendererCamera, a: float32) {.impl: "levelrenderercamera_renderEntityEffects".} =
  discard

proc renderBlockEntities(self: LevelRendererCamera, a0: bool, a1: float32) {.impl: "levelrenderercamera_renderBlockEntities".} =
  let list = if a0: addr self.blockEntitiesAlpha else: addr self.blockEntities
  for blockEntity in list[]:
    let data = self.region.getData(blockEntity.getPosition())
    BlockEntityRenderDispatcher.getInstance()[].render(self.region, blockEntity, data, a0, a1, MceMaterialPtr.NONE,
      MceTexturePtr.NONE, 0)

proc renderNameTags(self: LevelRendererCamera, a: float32) {.impl: "levelrenderercamera_renderNameTags".} =
  discard

proc scaleAll(m: ptr Matrix, s: float32) =
  for i in 0 .. 11:
    m.m[i] = m.m[i] * s

proc renderSky(self: LevelRendererCamera, a0: float32, a1: float32) {.impl: "levelrenderercamera_renderSky".} =
  let center = initChunkPos(self.cameraTargetPos)
  let sky = self.region.getDimension2().getSkyColor(self.region, initBlockPos(center, 0), a1)
  let lr = self.levelRenderer
  if int32(self.dimension.getId()) == 2:
    var top = MatrixStack.World.push()
    scaleAll(top.deref(), -2000.0'f32)
    ShaderColor.currentShaderColor.setColor(Color(r: self.fogColor.r + self.fogColor.r, g: self.fogColor.g + self.fogColor.g,
      b: self.fogColor.b + self.fogColor.b, a: self.fogColor.a + self.fogColor.a))
    self.skyDarken = 0.0'f32
    var uv = [16.0'f32, 0.0, 0.0, 0.0, 16.0, 0.0]
    MceGlobalConstantBuffers.instance.shaderConstants.setUVTransform(MceRenderContextImmediate.get()[], addr uv)
    lr.meshes[4].render(self.materials[8], lr.texturePtrs[4], 0, 0)
    top.destruct()
  else:
    var top = MatrixStack.World.push()
    let m = top.deref()
    for i in 0 .. 3:
      m.m[12 + i] = m.m[4 + i] * 256.0'f32 + m.m[12 + i]
    scaleAll(top.deref(), 2000.0'f32)
    let ambient = self.getAmbientBrightness()
    let darken = self.skyDarken * 0.2'f32
    ShaderColor.currentShaderColor.setColor(Color(r: sky.r * ambient - darken, g: sky.g * ambient - darken,
      b: ambient * sky.b - darken, a: 1.0'f32))
    lr.meshes[2].render(self.materials[5], 0, 0)
    if self.underLiquid:
      ShaderColor.currentShaderColor.setColor(self.fogColor)
      lr.meshes[2].render(self.materials[6], 0, 0)
    top.destruct()
    self.renderSunOrMoon(a1, true)
    self.renderSunOrMoon(a1, false)
    self.renderStars(a1, a0)

proc skyDarkeningFactor(self: LevelRendererCamera): float32 {.impl: "levelrenderercamera_skyDarkeningFactor".} =
  self.skyDarken * 0.2'f32

proc renderSunOrMoon(self: LevelRendererCamera, a0: float32, a1: bool) {.impl: "levelrenderercamera_renderSunOrMoon".} =
  let sun = self.dimension.getSunAngle(a0)
  let angle = ((sun / Math.TAU) * 360.0'f32 + (if a1: 0.0'f32 else: 180.0'f32)) mod 360.0'f32

  if not (angle > 105.0'f32) or 255.0'f32 <= angle:
    let distance = self.renderDistance
    let size = tan((if a1: 14.04'f32 else: 9.462'f32) * Math.DEGRAD)
    let lr = self.levelRenderer
    var top = MatrixStack.World.push()
    glmRotate(top.deref()[], angle, 0.0'f32, 0.0'f32, 1.0'f32)
    let m = top.deref()
    let lift = 1.05'f32 * distance
    for i in 0 .. 3:
      m.m[12 + i] = lift * m.m[4 + i] + m.m[12 + i]
    scaleAll(top.deref(), distance * 2.1'f32 * size)
    var color = Color.WHITE
    let fog = self.dimension.getWeather().getFogLevel() * -2.0'f32 + 1.0'f32
    var alpha = 0.0'f32
    alpha = maxss(0.0'f32, fog)
    color.a = if 1.0'f32 < fog: 1.0'f32 else: alpha
    ShaderColor.currentShaderColor.setColor(color)
    let material = if not self.underLiquid: self.materials[7] else: self.materials[9]
    if a1:
      scaleAll(top.deref(), self.skyDarken * 0.35'f32 + 1.0'f32)
      lr.meshes[5].render(material, lr.texturePtrs[2], 0, 0)
      let darken = self.skyDarken
      if not (0.2'f32 >= darken):
        color.r = color.r * darken
        color.g = color.g * darken
        color.b = darken * color.b
        ShaderColor.currentShaderColor.setColor(color)
        lr.meshes[5].render(material, lr.texturePtrs[2], 0, 0)
        lr.meshes[5].render(material, lr.texturePtrs[2], 0, 0)
    else:
      let phase = self.dimension.getMoonPhase()
      lr.meshes[6 + phase].render(material, lr.texturePtrs[3], 0, 0)
    top.destruct()

proc renderStars(self: LevelRendererCamera, a0: float32, a1: float32) {.impl: "levelrenderercamera_renderStars".} =
  let brightness = self.dimension.getStarBrightness(a0)
  if 0.0'f32 < brightness:
    let c = brightness * a1
    ShaderColor.currentShaderColor.setColor(Color(r: c, g: c, b: c, a: 1.0'f32))
    let sun = self.dimension.getSunAngle(1.0'f32)
    var top = MatrixStack.World.push()
    scaleAll(top.deref(), self.renderDistance * 0.011'f32)
    glmRotate(top.deref()[], (sun / Math.TAU) * 360.0'f32, 1.0'f32, 0.0'f32, 0.0'f32)
    let material = if not self.underLiquid: self.materials[3] else: self.materials[4]
    self.levelRenderer.meshes[3].render(material, 0, 0)
    top.destruct()

proc renderClouds(self: LevelRendererCamera, a0: float32) {.impl: "levelrenderercamera_renderClouds".} =
  let targetX = self.cameraTargetPos.x
  let targetZ = self.cameraTargetPos.z
  let height = 128.33'f32 - self.cameraTargetPos.y
  if self.mesh.isValid():
    let origin = initVec3(initBlockPos(initChunkPos(self.cloudPos), 0))
    let x = ((self.ticksF() + a0) * -0.02'f32 - targetX) + origin.x
    var top = MatrixStack.World.push()
    var m = top.deref()
    let z = origin.z - targetZ
    for i in 0 .. 3:
      m.m[12 + i] = z * m.m[8 + i] + x * m.m[i] + m.m[12 + i] + height * m.m[4 + i]
    m = top.deref()
    for i in 0 .. 3:
      m.m[i] = m.m[i] * 16.0'f32
      m.m[4 + i] = m.m[4 + i] * 4.0'f32
      m.m[8 + i] = m.m[8 + i] * 16.0'f32
    m = top.deref()
    for i in 0 .. 3:
      m.m[12 + i] = m.m[12 + i] - (m.m[8 + i] + m.m[i]) * 32.0'f32
    let sunrise = self.dimension.getSunriseColor(a0)
    let cloud = self.dimension.getCloudColor(a0)
    let blend = sunrise.a * 0.35'f32
    let inv = 1.0'f32 - blend
    let darken = self.skyDarken * -0.2'f32
    var color: Color
    color.r = cloud.r * inv + darken + sunrise.r * blend
    color.r = maxss(color.r, 0.0'f32)
    color.g = cloud.g * inv + darken + sunrise.g * blend
    color.g = maxss(color.g, 0.0'f32)
    color.b = darken + inv * cloud.b + blend * sunrise.b
    color.b = maxss(color.b, 0.0'f32)
    color.a = 0.7'f32
    ShaderColor.currentShaderColor.setColor(color)
    self.mesh.render(self.materials[10], 0, 0)
    top.destruct()

proc renderShadow(self: LevelRendererCamera, a0: float32, pos: Vec3) {.impl: "levelrenderercamera_renderShadow".} =
  var top = MatrixStack.World.push()
  let m = top.deref()
  for i in 0 .. 3:
    m.m[12 + i] = pos.y * m.m[4 + i] + m.m[12 + i] + pos.z * m.m[8 + i] + pos.x * m.m[i]
  scaleAll(top.deref(), a0)
  let lr = self.levelRenderer
  lr.meshes[0].render(self.materials[0], 0, 0)
  lr.meshes[0].render(self.materials[1], 0, 0)
  top.destruct()

proc renderEntityShadow(self: LevelRendererCamera, entity: Entity, a1: float32) {.impl: "levelrenderercamera_renderEntityShadow".} =
  let radius = entity.getShadowRadius()
  if 0.0'f32 < radius and not entity.isOnFire() and not entity.isUnderLiquid(MaterialType(0x25)):
    if entity.hasCategory(EntityCategory(2)) and entity.isInvisible():
      return
    let scale = entity.getEntityDataConst().getFloat(0x27)
    var p: Vec3
    p.x = (entity.pos.x - entity.posPrev.x) * a1 + entity.posPrev.x
    p.y = (entity.posPrev.y - entity.heightOffset) + (entity.pos.y - entity.posPrev.y) * a1 + entity.unk134 +
      entity.unk13c * scale
    p.z = (entity.pos.z - entity.posPrev.z) * a1 + entity.posPrev.z
    self.renderShadow(radius, p)

proc renderBlockEntityShadow(self: LevelRendererCamera, blockEntity: BlockEntity, a: float32) {.impl: "levelrenderercamera_renderBlockEntityShadow".} =
  let radius = blockEntity.getShadowRadius(self.region)
  if 0.0'f32 < radius:
    let p = initVec3(blockEntity.getPosition())
    self.renderShadow(radius, Vec3(x: p.x + 0.5'f32, y: p.y, z: 0.5'f32 + p.z))

proc renderShadows(self: LevelRendererCamera, a0: float32) {.impl: "levelrenderercamera_renderShadows".} =
  var top = MatrixStack.World.push()
  let m = top.deref()
  let x = -self.cameraTargetPos.x
  let y = -self.cameraTargetPos.y
  let z = -self.cameraTargetPos.z
  for i in 0 .. 3:
    m.m[12 + i] = z * m.m[8 + i] + x * m.m[i] + m.m[12 + i] + y * m.m[4 + i]
  for id, entity in self.entityQueue:
    self.renderEntityShadow(entity, a0)
  for blockEntity in self.shadowBlockEntities:
    let radius = blockEntity.getShadowRadius(self.region)
    if 0.0'f32 < radius:
      let p = initVec3(blockEntity.getPosition())
      self.renderShadow(radius, Vec3(x: p.x + 0.5'f32, y: p.y, z: p.z + 0.5'f32))
  top.destruct()
  self.renderStencilShadowOverlayCube(a0)

proc renderStencilShadowOverlayCube(self: LevelRendererCamera, a: float32) {.impl: "levelrenderercamera_renderStencilShadowOverlayCube".} =
  let sky = self.dimension.getSkyColor(self.region, initBlockPos(self.cameraPos), a)
  let skyR = sky.r * 0.5'f32 + 0.4'f32
  let skyG = sky.g * 0.5'f32 + 0.4'f32
  let skyB = sky.b * 0.5'f32 + 0.4'f32
  let sunrise = self.dimension.getSunriseColor(a)
  let inv = 1.0'f32 - sunrise.a
  var color: Color
  color.r = sunrise.a * sunrise.r + inv * skyR
  color.g = sunrise.a * sunrise.g + inv * skyG
  var b = sunrise.a * sunrise.b + inv * skyB
  let luma = 0.0722'f32 * b + 0.2126'f32 * color.r + color.g * 0.7152'f32
  color.r = color.r - luma
  color.g = color.g - luma
  b = b - luma
  if feq(b, 0.0'f32) and feq(color.r, 0.0'f32) and feq(color.g, 0.0'f32):
    color = Color(r: Color.NIL.r, g: Color.NIL.g, b: Color.NIL.b, a: Color.NIL.a + 1.0'f32)
  else:
    var peak = abs(color.g)

    if not (peak > abs(color.r)):
      peak = abs(color.r)
    let top = maxss(abs(b), peak)
    let k = 0.03'f32 / top
    color.r = k * color.r
    color.g = color.g * k
    color.b = k * b
    color.a = 1.0'f32
  color.r = color.r + 0.7'f32
  color.g = color.g + 0.7'f32
  color.b = color.b + 0.7'f32
  ShaderColor.currentShaderColor.setColor(color)
  self.levelRenderer.meshes[1].render(self.materials[2], 0, 0)

proc renderEntities(self: LevelRendererCamera, a0: float32) {.impl: "levelrenderercamera_renderEntities".} =
  EntityRenderDispatcher.getInstance().prepare(self.level, self.levelRenderer.font, self.levelRenderer.options, a0)
  EntityRenderDispatcher.setCameraPos(self.cameraPos)
  EntityRenderDispatcher.setCameraTargetPos(self.cameraTargetPos)
  BlockEntityRenderDispatcher.setCameraTargetPos(self.cameraTargetPos)
  for id, entity in self.entityQueue:

    if entity != nil:
      EntityRenderDispatcher.getInstance().render(entity, a0)

proc renderWeather(self: LevelRendererCamera, a: float32) {.impl: "levelrenderercamera_renderWeather".} =
  self.weatherRenderer.render(a)

proc renderWaterHoles(self: LevelRendererCamera, a0: float32) {.impl: "levelrenderercamera_renderWaterHoles".} =
  for entity in self.waterHoleEntities:
    let renderer = EntityRenderDispatcher.getInstance().getRenderer(entity)
    if renderer != nil:
      let p = entity.getInterpolatedPosition(a0)
      let rel = Vec3(x: p.x - self.cameraTargetPos.x, y: p.y - self.cameraTargetPos.y, z: p.z - self.cameraTargetPos.z)
      let rot = entity.getInterpolatedRotation(a0)
      renderer.renderWaterHole(entity, rel, rot, a0)

proc renderCracks(self: LevelRendererCamera, a: float32) {.impl: "levelrenderercamera_renderCracks".} =
  discard

proc renderHolographicCursor(self: LevelRendererCamera, a: float32) {.impl: "levelrenderercamera_renderHolographicCursor".} =
  discard

proc renderVRHitFlash(self: LevelRendererCamera, a: float32) {.impl: "levelrenderercamera_renderVRHitFlash".} =
  discard

proc renderChunkQueue(self: LevelRendererCamera, context: var RenderGraphContext, a1: RenderChunkRenderParameters) {.impl: "levelrenderercamera_renderChunkQueue".} =
  let constants = MceGlobalConstantBuffers.instance.renderChunkConstants
  let renderContext = MceRenderContextImmediate.get()
  for chunk in a1.queue[]:
    let p = chunk.getPosition()
    let origin = constants.chunkOriginAndScale
    origin.dirty = true
    let data = cast[ptr array[4, float32]](origin.data)
    data[0] = float32(p.x) - self.cameraTargetPos.x
    data[1] = float32(p.y) - self.cameraTargetPos.y
    data[2] = float32(p.z) - self.cameraTargetPos.z
    data[3] = 1.0'f32
    constants.sync(renderContext[])
    chunk.render(a1, float64(context.clock[].currentTime()))

proc renderChunks(self: LevelRendererCamera, context: var RenderGraphContext, a1: TerrainLayer, a2: bool, a3: bool) {.impl: "levelrenderercamera_renderChunks".} =
  let geometry = int32(LevelRenderer.terrainRenderLayerToGeometryLayer(a1))
  if cast[uint32](geometry -% 7) < 2 or self.renderQueues[geometry].len != 0:
    var params: RenderChunkRenderParameters
    params.queue = addr self.renderQueues[geometry]
    params.layer = a1
    params.fog = a2
    params.forceUnsorted = a3
    params.lit = false
    self.renderChunkQueue(context, params)

proc viewInCircle(self: LevelRendererCamera, pos: BlockPos): bool =
  let b = self.viewBounds
  let cx = ashr(pos.x, 4)
  var y = if -1 < pos.y: pos.y else: 0
  if not (pos.y < 0x100):
    y = 0xff
  let radius = float32(b.dim.x) * 0.5'f32 + 1.7320508'f32
  let cz = ashr(pos.z, 4)
  let dx = float32(cx) - float32(b.max.x +% b.min.x) * 0.5'f32
  let dy = float32(y div b.side) - float32(b.max.y +% b.min.y) * 0.5'f32
  let dz = float32(cz) - float32(b.max.z +% b.min.z) * 0.5'f32
  if radius * radius <= dz * dz + dx * dx + dy * dy:
    return false
  let cy = ashr(pos.y, 4)
  b.min.z <= cz and cy <= b.max.y and b.min.y <= cy and cx <= b.max.x and 0 < b.area and cz <= b.max.z and b.min.x <= cx

proc viewIndex(self: LevelRendererCamera, cx, y, cz: int32): int32 =
  let b = self.viewBounds
  var yc = if -1 < y: y else: 0
  if not (y < 0x100):
    yc = 0xff
  b.area *% (yc div b.side -% b.min.y) +% (cx -% b.min.x) +% (cz -% b.min.z) *% b.dim.x

proc getOrCreateChunkAt(self: LevelRendererCamera, pos: BlockPos): ptr Boxed_RenderChunk {.impl: "levelrenderercamera_getOrCreateChunkAt".} =
  let b = self.viewBounds
  result = addr LevelRendererCamera.emptyChunk
  if 0 < b.area:
    let cx = ashr(pos.x, 4)
    if b.min.x <= cx and cx <= b.max.x:
      let cy = ashr(pos.y, 4)
      if b.min.y <= cy:
        if b.max.y < cy:
          return
        let cz = ashr(pos.z, 4)
        if b.min.z <= cz and cz <= b.max.z and self.viewInCircle(pos):
          let slot = addr self.viewChunks[self.viewIndex(cx, pos.y, cz)]
          if slot[].value != nil:
            return slot
          if not self.region.hasBlock(pos):
            return slot
          if self.region.getChunkAt(pos).isReadOnly():
            return slot
          var origin = initBlockPos(initChunkPos(pos), 0)
          origin.y = (pos.y div 0x10) *% 0x10
          let column = self.region.getChunkAt(pos)
          if column != nil and not column.isReadOnly():
            let chunk = newRenderChunk(origin)
            chunk.refCount = 1
            let old = slot[].value
            if old != nil:
              let count = threadAtomicAdd(addr old.refCount, -1)
              if count == 1:
                old.destruct()
            slot[].value = chunk
            return slot

proc finishSortingChunkFaces(self: LevelRendererCamera, chunk: RenderChunk): RenderChunkSorter {.impl: "levelrenderercamera_finishSortingChunkFaces".} =
  result = chunk.endFaceSort()
  chunk.sorter = nil

type
  SortDoneChunkObj = object of RootObj

    chunk: RenderChunk

proc `=destroy`(held: SortDoneChunkObj) =
  let rc = held.chunk
  if rc != nil:
    if threadAtomicAdd(addr rc.refCount, -1) == 1:
      rc.destruct()
  `=destroy`(held.chunk)

proc scheduleChunkSort(self: LevelRendererCamera, chunk: var Boxed_RenderChunk): bool {.impl: "levelrenderercamera_scheduleChunkSort".} =
  let self {.cursor.} = self
  if self.sorterPool.len == 0:
    return false
  let rc = chunk.value
  if not rc.isBuildState(RenderChunkBuildState(3)):
    return false
  let sorter = self.sorterPool[^1]
  self.sorterPool[^1] = nil
  discard rc.startFaceSort(sorter)
  self.sorterPool.setLen(self.sorterPool.len - 1)
  discard threadAtomicAdd(addr rc.refCount, 1)
  var boxed: ref SortDoneChunkObj
  new(boxed)
  boxed.chunk = rc
  let work = proc (): bool {.closure, raises: [].} =
    rc.faceSort()
    true
  let done = proc () {.closure, raises: [].} =
    let held = boxed
    discard held
    self.sorterPool.add(self.finishSortingChunkFaces(rc))
  self.levelRenderer.taskGroup.queue(work, done, ftoi(sqrt(rc.distanceFromPlayerSq)), 0x40)
  true

proc getDimensionHeight(self: LevelRendererCamera): int32 {.impl: "levelrenderercamera_getDimensionHeight".} =
  int32(self.dimension.height)

proc isBlockVisible(self: LevelRendererCamera, pos: BlockPos): bool {.impl: "levelrenderercamera_isBlockVisible".} =
  let y = pos.y
  result = true
  if -1 < y and y < int32(self.dimension.height):
    result = false
    let b = self.viewBounds
    let cx = ashr(pos.x, 4)
    let cy = ashr(y, 4)
    let cz = ashr(pos.z, 4)
    if 0 < b.area and b.min.x <= cx and cx <= b.max.x and b.min.y <= cy and cy <= b.max.y and b.min.z <= cz and
        cz <= b.max.z:
      let chunk = (self.viewChunks[self.viewIndex(cx, y, cz)]).value
      if chunk != nil:
        result = chunk.isVisible(self.frame)

proc isAABBVisible(self: LevelRendererCamera, bb: AABB, a1: bool): bool {.impl: "levelrenderercamera_isAABBVisible".} =
  let height = float32(int32(self.dimension.height))
  if 0.0'f32 > bb.min.y or not (height > bb.max.y):
    return true
  let cache = self.levelBuilder.visibilityCache
  let lo = initBlockPos(bb.min)
  let hi = initBlockPos(bb.max)
  var y0 = 0xf'i32
  if lo.y < 0x100:
    y0 = (if -1 < lo.y: lo.y else: 0) div 16
  var y1 = 0xf'i32
  if hi.y < 0x100:
    y1 = (if -1 < hi.y: hi.y else: 0) div 16
  let x0 = ashr(lo.x, 4)
  let z0 = ashr(lo.z, 4)
  let x1 = ashr(hi.x, 4)
  let z1 = ashr(hi.z, 4)
  var count = 0'i32
  var y = y0
  var z = z0
  if not a1:
    while true:
      var x = x0
      while true:
        if ((x1 +% 1) -% x0) *% ((z1 +% 1) -% z0) *% ((y1 +% 1) -% y0) == count:
          return false
        let b = self.viewBounds
        if 0 < b.area and b.min.x <= x and x <= b.max.x and b.min.y <= y and y <= b.max.y and b.min.z <= z and
            z <= b.max.z:
          let chunk = (self.viewChunks[((b.area *% (y -% b.min.y) +% (z -% b.min.z) *% b.dim.x) -% b.min.x) +% x]).value
          if chunk != nil and chunk.isVisible(self.frame):
            return true
        count = count +% 1
        let more = x < x1
        x = x +% 1
        if not more:
          break
      let wrap = z1 <= z
      z = z +% 1
      if wrap:
        z = z0
        y = y +% 1
  if ((1 -% y0) +% y1) *% ((1 -% x0) +% x1) *% ((1 -% z0) +% z1) == count:
    return false
  let index = cast[int32](cast[uint32](y) shl (cache.shiftY and 0x1f)) +%
    cast[int32]((cast[uint32](z) and cache.mask) shl (cache.shiftZ and 0x1f)) +%
    cast[int32](cast[uint32](x0) and cache.mask)
  (cache.elements[index].flags and 2) != 0

proc updateFarChunksDistance(self: LevelRendererCamera) {.impl: "levelrenderercamera_updateFarChunksDistance".} =
  let ambient = self.getAmbientBrightness()
  var far = 0.0'f32
  if not self.underWater:
    far = ambient * 0.5'f32 + 0.5'f32
  let half = self.renderDistance * 0.5'f32
  let span = if 160.0'f32 < half: 160.0'f32 else: maxss(half, 48.0'f32)
  far = far * span
  far = maxss(far, 36.0'f32)
  let fogEnd = (far - span) + self.renderDistance
  var fade = (-40.0'f32 + fogEnd) * 0.5'f32
  let capped = 96.0'f32 < fade
  fade = maxss(fade, 4.0'f32)
  self.unk1cc = far
  self.fogEndDistance = fogEnd
  let fogStart = fogEnd - (if capped: 96.0'f32 else: fade)
  let limit = -13.856406'f32 + fogStart
  self.fogStartDistance = fogStart
  self.unk1cc = if far <= limit: far else: limit
  if self.underWater:
    self.unk1cc = if 40.0'f32 < self.unk1cc: self.unk1cc else: 40.0'f32

proc updateColumnVisibility(self: LevelRendererCamera, pos: BlockPos) {.impl: "levelrenderercamera_updateColumnVisibility".} =
  var minY = self.viewBounds.min.y
  if minY < self.viewBounds.max.y:
    var y = self.viewBounds.max.y -% 1
    let cx = ashr(pos.x, 4)
    let cz = ashr(pos.z, 4)
    var empty = true
    while true:
      let b = self.viewBounds
      if 0 < b.area and b.min.x <= cx and cx <= b.max.x and minY <= ashr(y, 4) and ashr(y, 4) <= b.max.y and
          b.min.z <= cz and cz <= b.max.z:
        var yc = if -1 < y: y else: 0
        if 0xff < y:
          yc = 0xff
        let index = b.area *% (yc div b.side -% minY) +% (cx -% b.min.x) +% (cz -% b.min.z) *% b.dim.x
        let chunk = self.viewChunks[index].value
        if chunk != nil:
          if empty:
            empty = chunk.isEmpty()
            minY = self.viewBounds.min.y
          chunk.columnAboveEmpty = empty
      y = y -% 0x10
      if not (minY <= y):
        break

proc onWillChangeDimension(self: LevelRendererCamera, player: Player) {.impl: "levelrenderercamera_onWillChangeDimension".} =
  self.levelRenderer.taskGroup.flush()
  self.viewClear()
  self.entityQueue.clear()
  self.cloudBuildPending = false
  self.clearSorters()
  self.levelRenderer.particleEngine[].clear()
  self.levelBuilder.destroyBuildPools()

proc onDimensionChanged(self: LevelRendererCamera, player: Player) {.impl: "levelrenderercamera_onDimensionChanged".} =
  self.dimension = player.getDimension()
  self.region = player.getRegion()
  self.levelBuilder.maxCullingSteps = maxCullingStepsFor(self.viewRadius)
  self.resetViewArea()
  self.levelBuilder.onDimensionChanged()
  let oldTessellator = self.tessellator
  self.tessellator = newTessellator(nil)
  if oldTessellator != nil:
    oldTessellator.destruct()
  let oldTextureTessellator = self.textureTessellator
  self.textureTessellator = newTextureTessellator(self.tessellator)
  if oldTextureTessellator != nil:
    oldTextureTessellator.destruct()

proc onPlayerDestruction(self: LevelRendererCamera, player: Player) {.impl: "levelrenderercamera_onPlayerDestruction".} =
  player.removeListener(self)

proc setViewArea(self: LevelRendererCamera, radius: int32) {.impl: "levelrenderercamera_setViewArea".} =
  let old = self.viewRadius
  if old != radius:
    self.viewRadius = radius
    self.onViewRadiusChanged(old == -1)

proc getViewArea(self: LevelRendererCamera): pointer {.impl: "levelrenderercamera_getViewArea".} =
  addr self.viewDestroy

proc determineUnderwaterStatus(self: LevelRendererCamera, region: BlockSource) {.impl: "levelrenderercamera_determineUnderwaterStatus".} =
  var pos = self.cameraPos
  if not (self.cameraTargetPos.y >= self.cameraPos.y):
    pos.y = self.cameraTargetPos.y
  let was = self.underLiquid
  self.underWater = region.isPositionUnderLiquid(initBlockPos(pos), MaterialType(5))
  self.underLava = region.isPositionUnderLiquid(initBlockPos(pos), MaterialType(6))
  self.underLiquid = self.underWater or self.underLava
  self.liquidChanged = was != self.underLiquid
  if was != self.underLiquid:
    RenderChunk.setMaterialsBasedOnCameraUnderLiquid(self.underWater, self.underLava)
  self.unk32d = if self.dimension.showSky(): not self.underLava else: false

proc setupFog(self: LevelRendererCamera, context: var RenderGraphContext, a1: float32) {.impl: "levelrenderercamera_setupFog".} =
  let a = context.uiScreenContext.unkc
  let time = self.dimension.getTimeOfDay(a)
  let c = cos(Math.TAU * time)
  let value = c + c + 0.5'f32
  var clamped = 0.0'f32
  clamped = maxss(0.0'f32, value)
  let brightness = if 1.0'f32 < value: 1.0'f32 else: clamped
  self.fogColor = self.dimension.getFogColor(brightness)
  self.fogStartScale = 0.0'f32
  self.fogEndScale = 0.0'f32
  if self.underWater:
    let biome = self.region.getBiome(initBlockPos(self.cameraPos))
    let k = brightness * 0.65'f32 + 0.35'f32
    self.fogColor = Color(r: k * biome.underwaterColor.r, g: k * biome.underwaterColor.g, b: k * biome.underwaterColor.b,
      a: k * biome.underwaterColor.a)
    self.fogStartScale = 0.0'f32
    self.fogEndScale = (1.0'f32 - self.fogColor.a) * 10.0'f32
  elif self.underLava:
    self.fogColor = Color(r: 0.6'f32, g: 0.1'f32, b: 0.0'f32, a: 1.0'f32)
    self.fogStartScale = 0.0'f32
    self.fogEndScale = cast[float32](0x3f23d70a'u32)
  else:
    self.fogColor = self.dimension.getFogColor(brightness)
    self.fogStartScale = self.fogStartDistance * self.dimension.getFogDistanceScale()
    self.fogEndScale = self.fogEndDistance * self.dimension.getFogDistanceScale()
    let fog = self.region.getDimension2().getWeather().getFogLevel()
    if 0.0'f32 < fog and not self.dimension.hasCeiling():
      let r = self.fogColor.r
      let g = self.fogColor.g
      let b = self.fogColor.b
      let luma = 0.114'f32 * b + 0.299'f32 * r + 0.587'f32 * g
      let inv = 1.0'f32 - fog
      let tint = 0.5'f32 * fog * luma
      self.fogColor = Color(r: r * inv + tint, g: g * inv + tint, b: b * inv + tint, a: fog + inv * self.fogColor.a)
      let f = fog * -0.75'f32
      self.fogStartScale = f * self.fogStartScale + self.fogStartScale
      self.fogEndScale = f * self.fogEndScale + self.fogEndScale
  let light = (self.brightnessO - self.brightness) * a + self.brightness
  self.fogColor.r = self.fogColor.r * light
  self.fogColor.g = self.fogColor.g * light
  self.fogColor.b = light * self.fogColor.b
  if not self.underLiquid:
    let sunrise = self.dimension.getSunriseColor(a)
    let forward = context.camera[].getForward()
    var sun = a1
    if feq(sun, 0.0'f32):
      sun = self.dimension.getSunIntensity(a, forward, 0.35'f32)
    sun = sun * sunrise.a
    let inv = 1.0'f32 - sun
    let darken = self.skyDarken * 0.2'f32
    self.fogColor = Color(r: (self.fogColor.r * inv + sun * sunrise.r) - darken,
      g: (self.fogColor.g * inv + sun * sunrise.g) - darken, b: (self.fogColor.b * inv + sun * sunrise.b) - darken,
      a: (sunrise.a * sun + inv * self.fogColor.a) - darken)
  let unit = 1.0'f32 / self.renderDistance
  let start = self.fogStartScale * unit
  let old = self.fogControl[0]
  self.fogControl[0] = start
  self.fogControl[1] = unit * self.fogEndScale
  self.unk32c = 1.1920929e-07'f32 < abs(old - start)
  self.fogDistance = self.fogEndScale

proc getFogBrightness(self: LevelRendererCamera, a0: float32): float32 {.impl: "levelrenderercamera_getFogBrightness".} =
  let time = self.dimension.getTimeOfDay(a0)
  let c = cos(Math.TAU * time)
  let value = c + c + 0.5'f32
  var clamped = 0.0'f32
  clamped = maxss(0.0'f32, value)
  if 1.0'f32 < value: 1.0'f32 else: clamped

proc getFogStartDistance(self: LevelRendererCamera): float32 {.impl: "levelrenderercamera_getFogStartDistance".} =
  self.fogStartDistance

proc getFogEndDistance(self: LevelRendererCamera): float32 {.impl: "levelrenderercamera_getFogEndDistance".} =
  self.fogEndDistance

proc getAmbientBrightness(self: LevelRendererCamera): float32 {.impl: "levelrenderercamera_getAmbientBrightness".} =
  result = 0.0'f32
  if self.dimension.defaultBrightness.sky.value != 0:
    let bonus = if not (55.0'f32 > self.cameraTargetPos.y): 3.5'f32 else: 0.35'f32
    result = minss(self.averageBrightness + bonus, 10.0'f32)
    result = result * 0.1'f32

proc recalculateRenderDistance(self: LevelRendererCamera, a0: float32) {.impl: "levelrenderercamera_recalculateRenderDistance".} =
  let radius = self.viewRadius
  var distance =
    if radius < 0x41: 0.0625'f32 * float32(radius)
    elif 0x50 < radius: 16.0'f32
    else: 8.0'f32
  distance = float32(radius) - distance
  if not self.underLiquid:
    self.renderDistance = distance * a0
  else:
    self.renderDistance = if self.fogDistance <= distance: self.fogDistance else: distance
  if not (40.0'f32 <= self.renderDistance):
    self.renderDistance = 40.0'f32
  self.updateFarChunksDistance()

proc preRenderUpdate(self: LevelRendererCamera, context: var RenderGraphContext, params: var LevelRenderPreRenderUpdateParameters) {.impl: "levelrenderercamera_preRenderUpdate".} =
  for queue in self.renderQueues.mitems:
    queue.setLen(0)
  self.frame = self.frame + 1
  let a = context.uiScreenContext.unkc
  var sun = 0.0'f32
  if params.unk34 == 0:
    sun = self.dimension.getSunIntensity(a, context.camera[].getForward(), 0.9'f32)
  self.skyDarken = sun
  self.setupFog(context, params.sunIntensity)
  self.updateViewArea(params)
  let old = self.viewRadius
  if old != params.viewRadius:
    self.viewRadius = params.viewRadius
    self.onViewRadiusChanged(old == -1)
  self.determineUnderwaterStatus(self.region)
  self.tickClouds(params, a)
  self.recalculateRenderDistance(params.renderDistanceScale)
  self.levelBuilder.startLevelBuildForThisFrame(params, self.cameraPos, self.underWater)
  self.queueRenderEntities(params)
  let frame = MceGlobalConstantBuffers.instance.perFrameConstants
  cast[ptr float32](frame.time.data)[] = context.clock[].accumulatedTime()
  frame.time.dirty = true
  cast[ptr Vec3](frame.viewPos.data)[] = context.camera[].getWorldPosition()
  frame.viewPos.dirty = true
  cast[ptr Color](frame.fogColor.data)[] = self.fogColor
  frame.fogColor.dirty = true
  cast[ptr array[2, float32]](frame.fogControl.data)[] = self.fogControl
  frame.fogControl.dirty = true
  cast[ptr float32](frame.renderDistance.data)[] = self.renderDistance
  frame.renderDistance.dirty = true
  cast[ptr float32](frame.farChunksDistance.data)[] = self.unk1cc + -7.0'f32
  frame.farChunksDistance.dirty = true
  frame.sync(MceRenderContextImmediate.get()[])

proc render(self: LevelRendererCamera, context: var RenderGraphContext, settings: LevelRenderSettings) {.impl: "levelrenderercamera_render".} =
  self.renderLevel(context, settings)

proc renderLevel(self: LevelRendererCamera, context: var RenderGraphContext, settings: LevelRenderSettings) {.impl: "levelrenderercamera_renderLevel".} =
  let a = context.uiScreenContext.unkc
  let unsorted = settings.forceUnsorted
  self.renderChunks(context, TerrainLayer(2), settings.fog, unsorted)
  self.renderChunks(context, TerrainLayer(0), settings.fog, unsorted)
  if settings.insideCubes:
    self.levelRenderer.gameRenderer.renderInsideCubes(a)
  self.renderChunks(context, TerrainLayer(3), settings.fog, unsorted)
  self.renderEntities(a)
  if self.waterHoleEntities.len != 0:
    self.renderWaterHoles(a)
  self.renderChunks(context, TerrainLayer(0xb), settings.fog, unsorted)
  self.renderChunks(context, TerrainLayer(0xc), settings.fog, unsorted)
  self.renderChunks(context, TerrainLayer(10), settings.fog, unsorted)
  if self.underLiquid:
    self.renderChunks(context, TerrainLayer(9), settings.fog, unsorted)
  if settings.sky and self.dimension.showSky():
    self.renderSky(settings.skyAlpha, a)
  self.renderChunks(context, TerrainLayer(4), settings.fog, unsorted)
  self.renderChunks(context, TerrainLayer(5), settings.fog, unsorted)
  self.renderChunks(context, TerrainLayer(6), settings.fog, unsorted)
  if settings.entityEffects:
    self.renderEntityEffects(a)
  if settings.particles:
    self.levelRenderer.particleEngine[].render(self.cameraPos, self.cameraTargetPos, a, settings.unk0)
  if settings.shadows:
    self.renderShadows(a)
  self.renderBlockEntities(false, a)
  if self.region != nil:
    self.renderCracks(a)
  if settings.holographicCursor:
    self.renderHolographicCursor(a)
  if settings.particles:
    self.levelRenderer.particleEngine[].renderBlended(self.cameraPos, self.cameraTargetPos, a, settings.unk0)
  if settings.weather and self.underWater:
    self.weatherRenderer.render(a)
  self.renderChunks(context, TerrainLayer(8), settings.fog, unsorted)
  self.renderChunks(context, TerrainLayer(1), settings.fog, false)
  if settings.sky and self.unk32d and not self.underWater and self.dimension.isNaturalDimension():
    self.renderClouds(a)
  self.renderChunks(context, TerrainLayer(7), settings.fog, unsorted)
  self.renderBlockEntities(true, a)
  if settings.nameTags:
    self.renderNameTags(a)
  if settings.weather and not self.underWater:
    self.weatherRenderer.render(a)
  if settings.vrHitFlash:
    self.renderVRHitFlash(a)

proc isPositionTooCloseToCamera(self: LevelRendererCamera, pos: Vec3): bool {.impl: "levelrenderercamera_isPositionTooCloseToCamera".} =
  false

proc getFogClearColor(self: LevelRendererCamera): Color {.impl: "levelrenderercamera_getFogClearColor".} =
  Color(r: self.fogColor.r, g: self.fogColor.g, b: self.fogColor.b, a: 1.0'f32)

proc getRenderDistance(self: LevelRendererCamera): float32 {.impl: "levelrenderercamera_getRenderDistance".} =
  self.renderDistance

proc getCameraTargetPos(self: LevelRendererCamera): Vec3 {.impl: "levelrenderercamera_getCameraTargetPos".} =
  self.cameraTargetPos

proc setDimension(self: LevelRendererCamera, dimension: Dimension, a1: bool, a2: bool) {.impl: "levelrenderercamera_setDimension".} =
  discard

proc queueChunk(self: LevelRendererCamera, chunk: RenderChunk, distance: float32, a2: bool) {.impl: "levelrenderercamera_queueChunk".} =
  if not (chunk.distanceFromPlayerSq > distance):
    for layer in 0'i32 .. 9:
      if chunk.hasLayer(TerrainLayer(layer)):
        self.renderQueues[layer].add(unowned(chunk))
  else:
    if chunk.hasLayer(TerrainLayer(10)):
      self.renderQueues[10].add(unowned(chunk))
    if chunk.hasLayer(TerrainLayer(0xb)):
      self.renderQueues[11].add(unowned(chunk))
    if chunk.hasLayer(TerrainLayer(0xc)):
      self.renderQueues[12].add(unowned(chunk))
    if a2:
      if chunk.hasLayer(TerrainLayer(8)):
        self.renderQueues[8].add(unowned(chunk))
      if chunk.hasLayer(TerrainLayer(7)):
        self.renderQueues[7].add(unowned(chunk))

proc getLevelBuilder(self: LevelRendererCamera): LevelBuilder {.impl: "levelrenderercamera_getLevelBuilder".} =
  self.levelBuilder

proc queueBlockEntity(self: LevelRendererCamera, blockEntity: BlockEntity, alpha: bool) =
  if alpha and not blockEntity.hasAlphaLayer():
    return
  if self.isPositionTooCloseToCamera(initVec3(blockEntity.getPosition())):
    return
  let bounds = blockEntity.getAABB()
  if not self.isAABBVisible(bounds, true) or not self.levelBuilder.cullerIsVisible(bounds):
    if blockEntity.getType() != betBed:
      return
    let data = self.region.getData(blockEntity.getPosition())
    if not BedBlock.isHeadPiece(int32(data)):
      return
    # the head renders both halves even across chunk boundaries
    let offset = BedBlock.HEAD_DIRECTION_OFFSETS[data and 3'u8]
    let foot = bounds.translated(Vec3(x: -float32(offset[0]), z: -float32(offset[1])))
    if not self.isAABBVisible(foot, true) or not self.levelBuilder.cullerIsVisible(foot):
      return
  if zfNe(blockEntity.getShadowRadius(self.region), 0.0'f32):
    self.shadowBlockEntities.add(unowned(blockEntity))
  if alpha:
    self.blockEntitiesAlpha.add(unowned(blockEntity))
  else:
    self.blockEntities.add(unowned(blockEntity))

proc queueRenderEntities(self: LevelRendererCamera, params: LevelRenderPreRenderUpdateParameters) {.impl: "levelrenderercamera_queueRenderEntities".} =
  let self {.cursor.} = self
  self.entityQueue.clear()
  self.waterHoleEntities.setLen(0)
  self.entities.setLen(0)
  self.blockEntities.setLen(0)
  self.blockEntitiesAlpha.setLen(0)
  self.shadowBlockEntities.setLen(0)
  let region = self.region
  let center = initChunkPos(if params.entityCenter != nil: params.entityCenter[] else: self.cameraTargetPos)
  let clientSide = self.level.isClientSide()
  if clientSide:
    var lo = initVec3(initBlockPos(ChunkPos(x: center.x -% 4, z: center.z -% 4), 0))
    var hi = initVec3(initBlockPos(ChunkPos(x: center.x +% 4, z: center.z +% 4), 0))
    hi.y = 3.4028235e38'f32
    lo.y = -3.4028235e38'f32
    for entity in region.getEntities(nil, initAABB(lo, hi))[]:
      self.entities.add(unowned(entity))
  for offset in Level.tickingChunksOffset:
    let chunk = region.getChunk(ChunkPos(x: offset.x +% center.x, z: offset.z +% center.z))
    if chunk != nil:
      for pos, blockEntity in chunk.getBlockEntities():
        self.queueBlockEntity(blockEntity, false)
        self.queueBlockEntity(blockEntity, true)
      if not clientSide:
        for entity in chunk.getEntities():
          self.entities.add(unowned(entity))
  for entity in self.entities:
    if self.isAABBVisible(entity.aabb, true) and not entity.isRemoved() and not entity.isGlobal():
      var queue = self.levelBuilder.cullerIsVisible(entity.aabb)
      if not queue:
        queue = entity.isRide() and entity.riders[0].isControlledByLocalInstance()
      if not queue and entity.isLeashed():
        let holder = self.level.fetchEntity(entity.getLeashHolder(), false)
        queue = holder == nil or self.levelBuilder.cullerIsVisible(holder.aabb)
      if queue:
        self.entityQueue.add(entity.unkf4, entity)
  for entity in self.level.getGlobalEntities():
    if entity.getDimensionId() == region.getDimensionId():
      self.entityQueue.add(entity.unkf4, entity)
  let dimensionId = region.getDimensionId()
  self.level.forEachPlayer(proc (player: Player): bool {.closure, raises: [].} =
    if player.getDimensionId() == dimensionId:
      self.entityQueue.add(player.unkf4, unowned(Entity(player)))
    true)
  for id, entity in self.entityQueue:

    if entity != nil:
      if not entity.hasCategory(EntityCategory(1)):
        entity.setRegion(self.region)
      let renderer = EntityRenderDispatcher.getInstance().getRenderer(entity)
      if renderer != nil and renderer.hasWaterHole():
        self.waterHoleEntities.add(entity)

proc getAllocatedChunks(self: LevelRendererCamera): int32 {.impl: "levelrenderercamera_getAllocatedChunks".} =
  for slot in self.viewChunks:
    if slot.value != nil:
      result = result +% 1

proc getRenderChunkMeshCount(self: LevelRendererCamera): int32 {.impl: "levelrenderercamera_getRenderChunkMeshCount".} =
  for slot in self.viewChunks:
    let chunk = slot.value
    if chunk != nil:
      result = result +% int32(ord(chunk.isMeshValid()))

proc getMeshSizeInBytes(self: LevelRendererCamera): int32 {.impl: "levelrenderercamera_getMeshSizeInBytes".} =
  for slot in self.viewChunks:
    let chunk = slot.value
    if chunk != nil:
      result = result +% chunk.getMeshSize()
