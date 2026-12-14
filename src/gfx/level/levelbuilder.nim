import gamemath
import api
import gfx/level/gfxleveltypes

proc construct(self: LevelBuilder, level: Level, levelRenderer: LevelRenderer, camera: LevelRendererCamera) {.impl: "levelbuilder_construct".} =
  self.maxCullingSteps = 0
  self.rebuildsThisFrame = 0
  self.rebuildsLastFrame = 0
  self.builderCount = AppPlatform.singleton().getMaxActiveTesselatorChunks()
  self.unk14 = true
  self.useCullFrustum = false
  self.frustum = initFrustumData()
  self.frustumOrigin = Vec3()
  self.cullFrustum = initFrustumData()
  self.cullFrustumOrigin = Vec3()
  new(self.visibilityCache)
  self.visibilityCache[].construct()
  self.cacheSide = -1
  self.lastCameraChunk = ChunkPos(x: 0, z: 0)
  self.cacheDimension = 3
  self.cullingQueue = @[]
  self.frameCounter = 0
  self.chunkBuilders = @[]
  self.mainBuilder = nil
  self.levelRenderer = levelRenderer
  self.camera = camera
  level.addListener(self)
  self.recreateTessellators()

proc recreateTessellators(self: LevelBuilder) {.impl: "levelbuilder_recreateTessellators".} =
  let region = self.camera.region
  if region != nil:
    for i in 0 ..< self.builderCount:
      self.chunkBuilders.add(newRenderChunkBuilder(region.getChunkSource(), nil, nil))
    let old = self.mainBuilder
    self.mainBuilder = newRenderChunkBuilder(region.getChunkSource(), Tessellator.instance, nil)
    if old != nil:
      old.destruct()

proc destroyPools(self: LevelBuilder) =
  for i in 0 ..< self.chunkBuilders.len:
    if self.chunkBuilders[i] != nil:
      self.chunkBuilders[i].destruct()
    self.chunkBuilders[i] = nil
  self.chunkBuilders.setLen(0)
  let main = self.mainBuilder
  self.mainBuilder = nil
  if main != nil:
    main.destruct()

proc destruct(self: LevelBuilder) {.impl: "levelbuilder_destruct".} =
  self.levelRenderer.level.removeListener(self)
  for queue in self.layerQueues.mitems:
    queue.setLen(0)
  if self.mainBuilder != nil:
    self.mainBuilder.destruct()
  self.mainBuilder = nil
  for builder in self.chunkBuilders.mitems:
    if builder != nil:
      builder.destruct()
    builder = nil
  self.chunkBuilders.setLen(0)
  self.cullingQueue.setLen(0)
  self.visibilityCache = nil

proc onAppSuspended(self: LevelBuilder) {.impl: "levelbuilder_onAppSuspended".} =
  self.destroyPools()

proc onAppResumed(self: LevelBuilder) {.impl: "levelbuilder_onAppResumed".} =
  self.recreateTessellators()

proc onLowMemory(self: LevelBuilder) {.impl: "levelbuilder_onLowMemory".} =
  for builder in self.chunkBuilders:
    builder.trim()

proc onBrightnessChanged(self: LevelBuilder, region: BlockSource, pos: BlockPos) {.impl: "levelbuilder_onBrightnessChanged".} =
  self.setDirty(BlockPos(x: pos.x -% 1, y: pos.y -% 1, z: pos.z -% 1), BlockPos(x: pos.x +% 1, y: pos.y +% 1, z: pos.z +% 1),
    false, false)

proc chunkY(y: int32): int32 =
  if y < 0x100:
    (if -1 < y: y else: 0) div 16
  else:
    0xf

proc setDirty(self: LevelBuilder, min: BlockPos, max: BlockPos, immediate: bool, changesVisibility: bool) {.impl: "levelbuilder_setDirty".} =
  let x0 = ashr(min.x, 4)
  let y0 = chunkY(min.y)
  let z0 = ashr(min.z, 4)
  let x1 = ashr(max.x, 4)
  let y1 = chunkY(max.y)
  let z1 = ashr(max.z, 4)
  let total = ((x1 +% 1) -% x0) *% ((z1 +% 1) -% z0) *% ((y1 +% 1) -% y0)
  if ((z1 -% z0) +% 1) *% ((x1 -% x0) +% 1) *% ((y1 -% y0) +% 1) != 0:
    var p = Pos(x: x0, y: y0, z: z0)
    var visited = 0'i32
    while true:
      let x = p.x
      self.setDirty(p, immediate, changesVisibility)
      p.x = x +% 1
      visited = visited +% 1
      if x1 <= x:
        p.x = x0
        if p.z < z1:
          p.z = p.z +% 1
        else:
          p.z = z0
          p.y = p.y +% 1
      if total == visited:
        break

proc onAreaChanged(self: LevelBuilder, region: BlockSource, min: BlockPos, max: BlockPos) {.impl: "levelbuilder_onAreaChanged".} =
  self.setDirty(min, max, false, true)

proc onBlockChanged(self: LevelBuilder, region: BlockSource, pos: BlockPos, newBlock: FullBlock, oldBlock: FullBlock, updateFlags: int32, entity: Entity) {.impl: "levelbuilder_onBlockChanged".} =
  if not LevelRendererCamera.affectsTessellation(newBlock.id) and not LevelRendererCamera.affectsTessellation(oldBlock.id):
    return
  let target = self.levelRenderer.client.getCameraTargetEntity()
  let d = if newBlock.id.value != oldBlock.id.value: 1'i32 else: 0'i32
  self.setDirty(BlockPos(x: pos.x -% d, y: pos.y -% d, z: pos.z -% d), BlockPos(x: pos.x +% d, y: pos.y +% d, z: pos.z +% d),
    ((cast[uint32](updateFlags) shr 16) and 1) != 0 or target == entity,
    Block.mSolid[newBlock.id.value] != Block.mSolid[oldBlock.id.value])

proc inViewArea(camera: LevelRendererCamera, x, y, z: int32): bool =
  let b = camera.viewBounds
  0 < b.area and b.min.x <= x and x <= b.max.x and b.min.y <= y and y <= b.max.y and b.min.z <= z and z <= b.max.z

proc cacheIndex(cache: ChunkVisibilityCache, x, y, z: int32): int32 =
  (y shl (cache.shiftY and 0x1f)) +% cast[int32]((cache.mask and cast[uint32](z)) shl (cache.shiftZ and 0x1f)) +%
    cast[int32](cast[uint32](x) and cache.mask)

proc setDirty(self: LevelBuilder, pos: Pos, immediate: bool, changesVisibility: bool) {.impl: "levelbuilder_setDirtyV2".} =
  let camera = self.camera
  if inViewArea(camera, pos.x, pos.y, pos.z):
    let b = camera.viewBounds
    let index = b.area *% (pos.y -% b.min.y) +% (pos.x -% b.min.x) +% (pos.z -% b.min.z) *% b.dim.x
    let chunk = camera.viewChunks[index].value
    if chunk != nil:
      if changesVisibility:
        chunk.setVisibilityChanged()
      discard chunk.setDirty(Tick(t: cast[uint64](self.levelRenderer.ticks)), immediate)
  let cache = self.visibilityCache
  if cache.elements.len != 0:
    let e = addr cache.elements[cacheIndex(cache[], pos.x, pos.y, pos.z)]
    e.flags = e.flags and 0xdf

proc setDirty(self: LevelBuilder, pos: BlockPos, immediate: bool, changesVisibility: bool) {.impl: "levelbuilder_setDirtyV3".} =
  var y = if -1 < pos.y: pos.y else: 0
  if not (pos.y < 0x100):
    y = 0xff
  self.setDirty(Pos(x: ashr(pos.x, 4), y: y div self.camera.viewBounds.side, z: ashr(pos.z, 4)), immediate, changesVisibility)

proc tick(self: LevelBuilder) {.impl: "levelbuilder_tick".} =
  discard

proc startLevelBuildForThisFrame(self: LevelBuilder, params: LevelRenderPreRenderUpdateParameters, cameraPos: Vec3, a2: bool) {.impl: "levelbuilder_startLevelBuildForThisFrame".} =
  self.rebuildsLastFrame = self.rebuildsThisFrame
  self.rebuildsThisFrame = 0
  self.useCullFrustum = params.unk30 == 1
  for i in 0 .. 12:
    self.layerQueues[i].setLen(0)

  self.frustum = params.frustum[].frustum
  self.frustumOrigin = params.frustum[].origin
  self.cullFrustum = params.cullFrustum[].frustum
  self.cullFrustumOrigin = params.cullFrustum[].origin
  discard self.scheduleChunksForBuildAndCull(cameraPos, a2, params.unk24 == 1)

proc distanceSq(c: Vec3, p: Vec3): float32 =
  (c.z - p.z) * (c.z - p.z) + (c.x - p.x) * (c.x - p.x) + (c.y - p.y) * (c.y - p.y)

proc scheduleChunksForBuildAndCull(self: LevelBuilder, cameraPos: Vec3, a1: bool, a2: bool): int32 {.impl: "levelbuilder_scheduleChunksForBuildAndCull".} =
  self.frameCounter = self.frameCounter + 1
  if self.frameCounter == 0xff:
    self.frameCounter = 1
    self.visibilityCache[].resetFrameCounters()
  let camera = self.camera
  var side = camera.viewBounds.dim.x
  if side < camera.viewBounds.dim.z:
    side = camera.viewBounds.dim.z
  let dimension = int32(camera.dimension.getId())
  let farDistance = camera.unk1cc
  let cameraBlock = initBlockPos(cameraPos)
  self.cullingQueue.setLen(0)
  let height = int32(camera.getDimensionHeight())
  let cameraChunk = initChunkPos(cameraBlock)
  let cameraY = cast[int8](uint8((cameraBlock.y div 16) and 0xff))
  let cache = self.visibilityCache
  var last: ChunkPos
  if self.cacheSide == side and dimension == self.cacheDimension:
    last = self.lastCameraChunk
  else:
    cache[].resetViewAreaSide(side, height div 16)
    last = initChunkPos(cameraBlock)
    self.lastCameraChunk = last
    self.cacheSide = side
    self.cacheDimension = dimension
  if ((1'i32 shl (cache.shiftZ and 0x1f)) shl (cache.shiftZ and 0x1f)) <
      (last.z -% cameraChunk.z) *% (last.z -% cameraChunk.z) +% (last.x -% cameraChunk.x) *% (last.x -% cameraChunk.x):
    cache[].invalidateAllElements()
  self.lastCameraChunk = cameraChunk
  let maxY = height div 16
  let bounds = camera.viewBounds
  if not inViewArea(camera, ashr(cameraBlock.x, 4), ashr(cameraBlock.y, 4), ashr(cameraBlock.z, 4)):
    let above = -1 < cameraBlock.y
    let layer = if above: maxY -% 1 else: 0'i32
    let top = cast[int8](uint8((maxY -% 1) and 0xff))
    var x = bounds.min.x
    var y = bounds.min.y
    var z = bounds.min.z
    var visited = 0'i32
    while bounds.volume != visited:
      if y == layer:
        let origin = Vec3(x: float32(x) * 16.0'f32, y: float32(y) * 16.0'f32, z: float32(z) * 16.0'f32)
        if self.cullerIsVisible(initAABB(origin, 16.0'f32)):
          var yy = cast[int8](uint8((cameraBlock.y div 16) and 0xff))
          if yy < 0:
            yy = 0
          if not (yy < top):
            yy = top
          self.cullingQueue.add(CullingStepFast(pos: initChunkPos(origin), steps: 1, y: yy, fromFace: int8(ord(above)),
            cameFrom: ByteMask(bits: 0)))
      visited = visited +% 1
      if x < bounds.max.x:
        x = x +% 1
      else:
        x = bounds.min.x
        if z < bounds.max.z:
          z = z +% 1
        else:
          z = bounds.min.z
          y = y +% 1
  else:
    self.cullingQueue.add(CullingStepFast(pos: cameraChunk, steps: 0, y: cameraY, fromFace: -1, cameFrom: ByteMask(bits: 0)))
  var visible = 0'i32
  if self.cullingQueue.len != 0:
    let maxDistance = camera.fogDistance + 13.856406'f32
    var brightnessSum = 0.0'f32
    var brightnessCount = 0'i32
    var i = 0
    while i < self.cullingQueue.len:
      let step = self.cullingQueue[i]
      inc i
      let sy = int32(cast[uint8](step.y))
      let e = addr cache.elements[cacheIndex(cache[], step.pos.x, sy, step.pos.z)]
      let shift = cache.shiftZ and 0x1f
      if (e.flags and 0x10) == 0 or ((cast[uint32](step.pos.x) shr shift) and 1) != uint32((e.flags shr 2) and 1) or
          ((cast[uint32](step.pos.z) shr shift) and 1) != uint32((e.flags shr 3) and 1):
        let boxed = camera.getOrCreateChunkAt(initBlockPos(step.pos, sy shl 4))
        let chunk = boxed[].value
        if chunk == nil:
          continue
        chunk.updateDistanceFromPlayer(cameraPos)
        self.tryRebuild(boxed[], cameraPos, a2)
        if not chunk.isReady():
          continue
        let dark = chunk.isAllDark() and not chunk.isSkyLit()
        cache[].setElem(Pos(x: step.pos.x, y: sy, z: step.pos.z), chunk.visibility, true, dark)
        e.flags = (e.flags and 0xfe) or uint8(ord(chunk.isEmpty()))
      let flags = e.flags
      if e.frameCounter != self.frameCounter or (flags and 2) == 0:
        var current = flags or 2
        e.flags = current
        e.frameCounter = self.frameCounter
        if (flags and 0x20) == 0:
          let boxed = camera.getOrCreateChunkAt(initBlockPos(step.pos, sy shl 4))
          let chunk = boxed[].value
          if chunk == nil:
            continue
          chunk.updateDistanceFromPlayer(cameraPos)
          self.tryRebuild(boxed[], cameraPos, a2)
          if chunk.isReady():
            e.flags = (e.flags and 0xfe) or uint8(ord(chunk.isEmpty()))
            let dark = chunk.isAllDark() and not chunk.isSkyLit()
            e.flags = (e.flags and 0xbf) or (uint8(ord(dark)) shl 6)
            e[].updateVisibilityMatrix(chunk.visibility)
            if chunk.isDirty(Tick(t: cast[uint64](self.levelRenderer.ticks)), 0, 0):
              if not chunk.isReady():
                continue
            else:
              e.flags = e.flags or 0x20
          elif not chunk.isReady():
            continue
          current = e.flags
        if (current and 1) == 0:
          let chunk = camera.getOrCreateChunkAt(initBlockPos(step.pos, sy shl 4))[].value
          if chunk == nil:
            continue
          visible = visible +% 1
          chunk.updateDistanceFromPlayer(cameraPos)
          camera.queueChunk(chunk, farDistance * farDistance, a1)
          brightnessCount = brightnessCount +% 1
          brightnessSum = brightnessSum + chunk.getAverageBrightness()
        for face in 0'i32 .. 5:
          let opposite = Facing.OPPOSITE_FACING[face]
          if ((step.cameFrom.bits shr (cast[uint8](opposite) and 0x1f)) and 1) != 0:
            continue
          if (e.flags and 1) == 0 and -1 < step.fromFace:
            if ((e.matrix[step.fromFace] shr (uint8(face) and 0x1f)) and 1) == 0:
              continue
          let dir = Facing.dIRECTION[face]
          let ny = sy +% dir.y
          if not (-1 < ny and ny < maxY):
            continue
          let nx = dir.x +% step.pos.x
          let nz = dir.z +% step.pos.z
          let ne = addr cache.elements[cacheIndex(cache[], nx, ny, nz)]
          if ne.frameCounter == self.frameCounter:
            continue
          var center = Vec3(x: float32((nx *% 0x10) or 8), y: float32((ny *% 0x10) or 8), z: float32((nz *% 0x10) or 8))
          var reject = true
          if not (distanceSq(center, cameraPos) > maxDistance * maxDistance):
            let cell = initBlockPos(center)
            if inViewArea(camera, ashr(cell.x, 4), ashr(cell.y, 4), ashr(cell.z, 4)):
              if self.cullerIsVisible(center, 13.856406'f32):
                reject = false
                let taken = int32(cast[uint16](step.steps))
                var steps = taken +% 1
                if face != 1 and (ne.flags and 1) == 0:
                  if face == 0 and ny < 3:
                    steps = taken +% 3
                  if (ne.flags and 0x40) != 0 and 1 < taken:
                    steps = steps +% 3
                if steps < self.maxCullingSteps:
                  self.cullingQueue.add(CullingStepFast(pos: ChunkPos(x: nx, z: nz), steps: cast[int16](uint16(steps and 0xffff)),
                    y: cast[int8](uint8(ny and 0xff)), fromFace: opposite,
                    cameFrom: ByteMask(bits: uint8((1 shl face) and 0xff) or step.cameFrom.bits)))
          if reject:
            ne.flags = ne.flags and 0xfd
            ne.frameCounter = self.frameCounter
    if brightnessCount != 0:
      let old = camera.averageBrightness
      camera.averageBrightness = (brightnessSum / float32(brightnessCount) - old) * 0.1'f32 + old
  visible

proc cullerIsVisible(self: LevelBuilder, bb: AABB): bool {.impl: "levelbuilder_cullerIsVisible".} =
  let o = self.frustumOrigin
  if self.frustum.cubeInFrustum(Vec3(x: bb.min.x - o.x, y: bb.min.y - o.y, z: bb.min.z - o.z),
      Vec3(x: bb.max.x - o.x, y: bb.max.y - o.y, z: bb.max.z - o.z)):
    return true
  if self.useCullFrustum:
    let c = self.cullFrustumOrigin
    if self.cullFrustum.cubeInFrustum(Vec3(x: bb.min.x - c.x, y: bb.min.y - c.y, z: bb.min.z - c.z),
        Vec3(x: bb.max.x - c.x, y: bb.max.y - c.y, z: bb.max.z - c.z)):
      return true
  false

proc tryRebuild(self: LevelBuilder, chunk: var Boxed_RenderChunk, cameraPos: Vec3, a2: bool) {.impl: "levelbuilder_tryRebuild".} =
  let rc = chunk.value
  if rc.isBuildState(RenderChunkBuildState(1)):
    return
  var rebuild = false
  if rc.isDirty(Tick(t: cast[uint64](self.levelRenderer.ticks)), 0, 10) and not rc.isBuildState(RenderChunkBuildState(1)):
    rebuild = true
  elif not rc.isFaceSortDirty():
    return
  let region = self.camera.region
  if region.hasChunksAt(rc.getDataBounds()):
    self.rebuildsThisFrame = self.rebuildsThisFrame +% 1
    inc self.totalRebuilds
    var p = rc.getPosition()
    p.y = p.y -% 0x10
    let allocated = int32(self.camera.region.getAllocatedHeightAt(p))
    if rebuild:
      if p.y < allocated:
        if rc.hasImmediateChange():
          if not (distanceSq(initVec3(rc.getCenter()), cameraPos) >= 576.0'f32):
            self.buildChunk(chunk, a2)
            return
        self.scheduleChunkBuild(chunk, false)
      else:
        discard rc.makeReadyAsEmpty((region.getDimension2().defaultBrightness.sky).value == Brightness.MIN.value)
    elif p.y < allocated:
      discard self.camera.scheduleChunkSort(chunk)

proc cullerIsVisible(self: LevelBuilder, center: var Vec3, radius: float32): bool {.impl: "levelbuilder_cullerIsVisibleV2".} =
  let o = self.frustumOrigin
  if self.frustum.sphereInFrustum(Vec3(x: center.x - o.x, y: center.y - o.y, z: center.z - o.z), radius):
    return true
  if self.useCullFrustum:
    let c = self.cullFrustumOrigin
    if self.cullFrustum.sphereInFrustum(Vec3(x: center.x - c.x, y: center.y - c.y, z: center.z - c.z), radius):
      return true
  false

proc destroyBuildPools(self: LevelBuilder) {.impl: "levelbuilder_destroyBuildPools".} =
  self.destroyPools()

proc onDimensionChanged(self: LevelBuilder) {.impl: "levelbuilder_onDimensionChanged".} =
  let camera = self.camera
  var side = camera.viewBounds.dim.x
  if side < camera.viewBounds.dim.z:
    side = camera.viewBounds.dim.z
  let height = int32(camera.getDimensionHeight())
  self.visibilityCache[].resetViewAreaSide(side, height div 16)
  self.cacheSide = side
  self.cacheDimension = int32(camera.dimension.getId())
  self.lastCameraChunk = ChunkPos(x: 0, z: 0)
  self.recreateTessellators()

proc finishBuildingChunk(self: LevelBuilder, chunk: RenderChunk): RenderChunkBuilder {.impl: "levelbuilder_finishBuildingChunk".} =
  var wasEmpty = true
  if chunk.isReady():
    wasEmpty = chunk.isEmpty()
  result = chunk.endRebuild(self.camera.cameraPos)
  chunk.builder = nil
  if wasEmpty != chunk.isEmpty():
    self.camera.updateColumnVisibility(chunk.getPosition())

proc getCameraDeltaToUpdateArea(self: LevelBuilder): float32 {.impl: "levelbuilder_getCameraDeltaToUpdateArea".} =
  let radius = self.camera.viewRadius
  if radius < 0x41:
    float32(radius) * 0.0625'f32
  elif radius < 0x51:
    8.0'f32
  else:
    16.0'f32

proc buildChunk(self: LevelBuilder, chunk: var Boxed_RenderChunk, a1: bool) {.impl: "levelbuilder_buildChunk".} =
  if a1:
    let rc = chunk.value
    let builder = self.mainBuilder
    self.mainBuilder = nil
    discard rc.startRebuild(builder)
    let options = self.levelRenderer.options
    rc.rebuild(options.getTransparentLeaves(), options.getSmoothLighting())
    let finished = self.finishBuildingChunk(rc)
    let old = self.mainBuilder
    self.mainBuilder = finished
    if old != nil:
      old.destruct()
  else:
    self.scheduleChunkBuild(chunk, true)

type
  BuildDoneChunkObj = object of RootObj

    chunk: RenderChunk

proc `=destroy`(held: BuildDoneChunkObj) =
  let rc = held.chunk
  if rc != nil:
    if threadAtomicAdd(addr rc.refCount, -1) == 1:
      rc.destruct()
  `=destroy`(held.chunk)

proc scheduleChunkBuild(self: LevelBuilder, chunk: var Boxed_RenderChunk, a1: bool) {.impl: "levelbuilder_scheduleChunkBuild".} =
  let self {.cursor.} = self
  if self.chunkBuilders.len != 0:
    let rc = chunk.value
    let builder = self.chunkBuilders[^1]
    self.chunkBuilders[^1] = nil
    discard rc.startRebuild(builder)
    self.chunkBuilders.setLen(self.chunkBuilders.len - 1)
    let options = self.levelRenderer.options
    let leaves = options.getTransparentLeaves()
    let smooth = options.getSmoothLighting()
    discard threadAtomicAdd(addr rc.refCount, 1)
    var boxed: ref BuildDoneChunkObj
    new(boxed)
    boxed.chunk = rc
    let work = proc (): bool {.closure, raises: [].} =
      rc.rebuild(leaves, smooth)
      true
    let done = proc () {.closure, raises: [].} =
      let held = boxed
      discard held
      let finished = self.finishBuildingChunk(rc)
      self.chunkBuilders.add(finished)
    let priority = if a1: 0'i32 else: ftoi(sqrt(rc.distanceFromPlayerSq))
    self.levelRenderer.taskGroup.queue(work, done, priority, (if a1: 0'i32 else: 0x40'i32))

proc closeEnoughForImmediateRebuild(self: LevelBuilder, chunk: RenderChunk, cameraPos: Vec3): bool {.impl: "levelbuilder_closeEnoughForImmediateRebuild".} =
  not (distanceSq(initVec3(chunk.getCenter()), cameraPos) >= 576.0'f32)

proc isChunkAllEmpty(self: LevelBuilder, chunk: RenderChunk): bool {.impl: "levelbuilder_isChunkAllEmpty".} =
  var p = chunk.getPosition()
  p.y = p.y -% 0x10
  int32(self.camera.region.getAllocatedHeightAt(p)) <= p.y
