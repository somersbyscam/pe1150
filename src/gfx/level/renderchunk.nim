import api
import gfx/level/gfxleveltypes

proc initLayers(T: typedesc[RenderChunk], materials: ptr MceMaterialPtr, suffix: string) {.impl: "renderchunk_initLayers".} =
  let m = cast[ptr UncheckedArray[MceMaterialPtr]](materials)
  let group = MceRenderMaterialGroup.switchable
  m[0] = group.getMaterial("terrain_opaque" & suffix)
  m[2] = group.getMaterial("terrain_opaque_seasons" & suffix)
  m[7] = group.getMaterial("terrain_blend" & suffix)
  m[8] = group.getMaterial("terrain_water" & suffix)
  m[4] = group.getMaterial("terrain_alpha" & suffix)
  m[5] = group.getMaterial("terrain_alpha_single_side" & suffix)
  m[6] = group.getMaterial("terrain_alpha_seasons" & suffix)
  m[3] = group.getMaterial("terrain_doubleside" & suffix)
  m[10] = group.getMaterial("terrain_far" & suffix)
  m[11] = group.getMaterial("terrain_seasons_far" & suffix)
  m[12] = group.getMaterial("terrain_seasons_far_alpha" & suffix)
  m[1] = group.getMaterial("portal_base" & suffix)

proc initMaterials(T: typedesc[RenderChunk], textures: MceTextureGroup) {.impl: "renderchunk_initMaterials".} =
  let group = MceRenderMaterialGroup.switchable
  RenderChunk.sFadingChunksMaterial = group.getMaterial("terrain_fading_in")
  RenderChunk.sFadingSeasonsChunksMaterial = group.getMaterial("terrain_seasons_fading_in")
  RenderChunk.sFadingSeasonsAlphaChunkMaterial = group.getMaterial("terrain_seasons_fading_in_alpha")
  RenderChunk.sBelowWaterStencilMaterial = group.getMaterial("terrain_water_below_stencil")
  RenderChunk.atlasTexture = textures.getTexture(ResourceLocation(path: "atlas.terrain", fileSystem: ResourceFileSystem(0)), false)
  RenderChunk.foliageTexture = textures.getTexture(dynSeasonFoliage)
  RenderChunk.brightnessTexture = textures.getTexture(dynBrightness)
  RenderChunk.endPortalTexture = textures.getTexture(
    ResourceLocation(path: "textures/entity/end_portal", fileSystem: ResourceFileSystem(0)), false)
  RenderChunk.endPortalColorTexture = textures.getTexture(
    ResourceLocation(path: "textures/environment/end_portal_colors", fileSystem: ResourceFileSystem(0)), false)
  RenderChunk.initLayers(addr RenderChunk.sMaterialMap[0], "")
  RenderChunk.initLayers(addr RenderChunk.sFogMaterialMap[0], "_fog")
  RenderChunk.initLayers(addr RenderChunk.sLitMaterialMap[0], "_lit")

proc construct(self: RenderChunk, pos: BlockPos) {.impl: "renderchunk_construct".} =
  self.columnAboveEmpty = false
  self.sortDir = [0'i32, 0, 0]
  self.distanceFromPlayerSq = 3.4028235e38'f32
  self.position = BlockPos(x: 0x7fffffff'i32, y: 0x7fffffff'i32, z: 0x7fffffff'i32)
  self.center = BlockPos(x: 0, y: 0, z: 0)
  self.boundingBox = initAABB()
  self.mesh = initMceMesh()
  self.builder = nil
  self.sorter = nil
  self.buildState = RenderChunkBuildState(0)
  self.sortState = RenderChunkSortState(0)
  self.immediateChange = false
  self.visibility = initVisibilityNode(false)
  self.visibilityChanged = true
  self.visible = false
  self.visibleFrame = 0
  self.skyLit = false
  self.averageBrightness = 0.0'f32
  self.allDark = false
  self.buildTime = 0.0
  self.dirtyTick = Tick(t: 0)
  self.firstDirtyTick = Tick(t: 0)
  self.setPos(pos)

proc setPos(self: RenderChunk, pos: BlockPos) {.impl: "renderchunk_setPos".} =
  if pos.x != self.position.x or pos.y != self.position.y or pos.z != self.position.z:
    self.visible = false
    self.ready = false
    self.skyLit = false
    self.buildTime = 0.0
    self.mesh.reset()
    self.position = pos
    self.center = BlockPos(x: pos.x +% 8, y: pos.y +% 8, z: pos.z +% 8)
    self.boundingBox = initAABB(initVec3(self.position), 16.0'f32)
    for i in 0 .. 5:
      let dir = Facing.dIRECTION[i]
      self.faceCenters[i] = Vec3(x: float32(dir.x *% 8 +% self.center.x), y: float32(dir.y *% 8 +% self.center.y),
                                 z: float32(dir.z *% 8 +% self.center.z))
    let minX = ashr(pos.x -% 1, 4)
    let minZ = ashr(pos.z -% 1, 4)
    let maxX = ashr(pos.x +% 0x11, 4)
    let maxZ = ashr(pos.z +% 0x11, 4)
    self.dataBounds.min = Pos(x: minX, y: 0, z: minZ)
    self.dataBounds.max = Pos(x: maxX, y: 0, z: maxZ)
    let dimX = (maxX -% minX) +% 1
    let dimZ = (maxZ -% minZ) +% 1
    self.dataBounds.dim = Pos(x: dimX, y: 1, z: dimZ)
    self.dataBounds.area = dimZ *% dimX
    self.dataBounds.volume = dimZ *% dimX
    self.dataBounds.side = 0x10

proc destruct(self: RenderChunk) {.impl: "renderchunk_destruct".} =
  for i in 0 .. 6:
    self.facingQuads[i] = @[]
  if self.sorter != nil:
    self.sorter.destruct()
  self.sorter = nil
  if self.builder != nil:
    self.builder.destruct()
  self.builder = nil
  self.mesh.destruct()

proc reset(self: RenderChunk) {.impl: "renderchunk_reset".} =
  self.visible = false
  self.ready = false
  self.skyLit = false
  self.buildTime = 0.0
  self.mesh.reset()

proc getDataState(self: RenderChunk, region: BlockSource): int32 {.impl: "renderchunk_getDataState".} =
  var x = self.dataBounds.min.x
  var z = self.dataBounds.min.z
  var visited = 0'i32
  while true:
    if self.dataBounds.volume == visited:
      return 2
    let chunk = region.getChunkSource().getExistingChunk(ChunkPos(x: x, z: z))
    if chunk == nil:
      return 0
    if int32(chunk.getState()) < 8:
      return 1
    visited = visited +% 1
    if x < self.dataBounds.max.x:
      x = x +% 1
    else:
      x = self.dataBounds.min.x
      if z < self.dataBounds.max.z:
        z = z +% 1
      else:
        z = self.dataBounds.min.z

proc startRebuild(self: RenderChunk, builder: RenderChunkBuilder): RenderChunkBuildState {.impl: "renderchunk_startRebuild".} =
  let old = self.builder
  self.builder = builder
  if old != nil:
    old.destruct()
  let p = self.position
  builder.source.move(BlockPos(x: p.x -% 1, y: p.y -% 1, z: p.z -% 1), BlockPos(x: p.x +% 0x11, y: p.y +% 0x11, z: p.z +% 0x11))
  builder.useVisibility = self.visibilityChanged
  self.visibilityChanged = false
  builder.visibility = self.visibility
  self.immediateChange = false
  self.dirtyTick = Tick.MAX
  self.firstDirtyTick = Tick.MAX
  discard threadAtomicCmpXchg32(addr self.buildState, 0, 1)
  discard threadAtomicCmpXchg32(addr self.sortState, 3, 0)
  RenderChunkBuildState(int32(threadAtomicCmpXchg32(addr self.sortState, 1, 2)))

proc changeBuildState(self: RenderChunk, expected: RenderChunkBuildState, next: RenderChunkBuildState): RenderChunkBuildState {.impl: "renderchunk_changeBuildState".} =
  RenderChunkBuildState(int32(threadAtomicCmpXchg32(addr self.buildState, uint32(int32(expected)), uint32(int32(next)))))

proc tryChangeSortState(self: RenderChunk, expected: RenderChunkSortState, next: RenderChunkSortState): bool {.impl: "renderchunk_tryChangeSortState".} =
  threadAtomicCmpXchg32(addr self.sortState, uint32(int32(expected)), uint32(int32(next))) == uint32(int32(expected))

proc startFaceSort(self: RenderChunk, sorter: RenderChunkSorter): RenderChunkSortState {.impl: "renderchunk_startFaceSort".} =
  let old = self.sorter
  self.sorter = sorter
  if old != nil:
    old.destruct()
  RenderChunkSortState(int32(threadAtomicCmpXchg32(addr self.sortState, 0, 1)))

proc changeSortState(self: RenderChunk, expected: RenderChunkSortState, next: RenderChunkSortState): RenderChunkSortState {.impl: "renderchunk_changeSortState".} =
  RenderChunkSortState(int32(threadAtomicCmpXchg32(addr self.sortState, uint32(int32(expected)), uint32(int32(next)))))

proc faceSort(self: RenderChunk) {.impl: "renderchunk_faceSort".} =
  if self.sorter != nil:
    self.sorter.sortFaces(self)

proc endFaceSort(self: RenderChunk): RenderChunkSorter {.impl: "renderchunk_endFaceSort".} =
  let sorter = self.sorter
  result = sorter
  if int32(self.sortState) != 1:
    if int32(self.sortState) == 2:
      discard threadAtomicCmpXchg32(addr self.sortState, 2, 0)
    return
  if self.indexSize == 2:
    if sorter.indices16.len != 0:
      self.mesh.loadIndexBuffer(2, addr sorter.indices16[0], uint32(sorter.indices16.len))
  elif sorter.indices32.len != 0:
    self.mesh.loadIndexBuffer(self.indexSize, addr sorter.indices32[0], uint32(sorter.indices32.len))
  sorter.setupIndexRanges(addr self.sortedLayerRanges[0], addr self.sortRanges[0])
  if int32(self.sortState) == 1:
    discard threadAtomicCmpXchg32(addr self.sortState, 1, 3)

proc rebuild(self: RenderChunk, a0: bool, a1: bool) {.impl: "renderchunk_rebuild".} =
  if self.builder != nil:
    self.builder.build(self, a0, a1)

proc endRebuild(self: RenderChunk, cameraPos: Vec3): RenderChunkBuilder {.impl: "renderchunk_endRebuild".} =
  let builder = self.builder
  let tess = builder.blockTessellator.getTessellator()
  builder.source.clear()
  if int32(self.buildState) == 1:
    if not tess.isTessellating():
      self.mesh.reset()
    else:
      if not tess.forceTessellateIntercept():

        var built = tess.`end`(nil, false)
        self.mesh.assign(built)
        built.destruct()
      self.quadCount = uint32(tess.unk90.len)
      var sizes: array[7, int]
      for face in tess.unk90:
        inc sizes[face]
      for i, size in sizes:
        if size == 0:
          self.facingQuads[i] = @[]
        elif self.facingQuads[i].len < size or self.facingQuads[i].len > size * 2:
          self.facingQuads[i] = newSeqOfCap[uint32](size)
        else:
          self.facingQuads[i].setLen(0)
      for i in 0 ..< tess.unk90.len:
        self.facingQuads[cast[int8](tess.unk90[i])].add(uint32(i))
      tess.setOffset(0.0'f32, 0.0'f32, 0.0'f32)
      builder.trim()
    self.visibility = builder.visibility
    self.averageBrightness = builder.averageBrightness
    self.allDark = builder.allDark
    self.skyLit = builder.hasLight
    self.layerRanges = builder.layerRanges
    self.renderLayerRanges = builder.renderLayerRanges
    if self.dirtyTick.t < Tick.MAX.t:
      discard threadAtomicCmpXchg32(addr self.buildState, 1, 0)
    else:
      var next = 3'i32
      if self.ready:
        next = int32(ord(self.mesh.isValid())) or 2
      discard threadAtomicCmpXchg32(addr self.buildState, 1, cast[uint32](next))
    discard self.updateFaceSortState(initBlockPos(cameraPos))
    if not self.ready:
      self.buildTime = getTimeS()
    self.ready = true
  builder

proc isEmpty(self: RenderChunk): bool {.impl: "renderchunk_isEmpty".} =
  if not self.ready:
    false
  else:
    not self.mesh.isValid()

proc updateFaceSortState(self: RenderChunk, cameraPos: BlockPos): RenderChunkSortState {.impl: "renderchunk_updateFaceSortState".} =
  let state = int32(self.sortState)
  if state == 3 or state == 1 or state == 2 or state == 0:
    let cam = initBlockPos(float32(cameraPos.x) * 0.0625'f32, float32(cameraPos.y) * 0.0625'f32, float32(cameraPos.z) * 0.0625'f32)
    var d = [self.position.x div 16 -% cam.x, self.position.y div 16 -% cam.y, self.position.z div 16 -% cam.z]
    for i in 0 .. 2:
      if d[i] < -1: d[i] = -1
      if d[i] > 1: d[i] = 1
    result = RenderChunkSortState(d[2])
    if self.sortDir[0] != d[0] or self.sortDir[1] != d[1] or self.sortDir[2] != d[2]:
      self.sortDir = d

      if int32(self.sortState) == 3:
        return RenderChunkSortState(threadAtomicCmpXchg32(addr self.sortState, 3, 0))
      if int32(self.sortState) != 1:
        return self.sortState
      return RenderChunkSortState(threadAtomicCmpXchg32(addr self.sortState, 1, 2))
  else:
    result = self.sortState

proc makeReadyAsEmpty(self: RenderChunk, a0: bool): RenderChunkBuildState {.impl: "renderchunk_makeReadyAsEmpty".} =
  self.visibilityChanged = false
  self.immediateChange = false
  self.mesh.reset()
  self.quadCount = 0
  self.visibility = initVisibilityNode(true)
  self.averageBrightness = float32(if a0: Brightness.MIN.value else: Brightness.MAX.value)
  self.skyLit = a0
  self.allDark = not a0
  self.dirtyTick = Tick.MAX
  self.firstDirtyTick = Tick.MAX
  self.ready = true
  discard threadAtomicCmpXchg32(addr self.buildState, 0, 3)
  RenderChunkBuildState(int32(threadAtomicCmpXchg32(addr self.sortState, 0, 3)))

proc chooseMaterial(self: RenderChunk, layer: TerrainLayer, time: float64, a2: bool, a3: bool): MceMaterialPtr {.impl: "renderchunk_chooseMaterial".} =
  let l = cast[uint32](int32(layer))
  if l == 0xc or (l or 1) == 0xb:
    let age = time - self.buildTime
    if not (age >= 1.2000000476837158):
      var color = ShaderColor.currentShaderColor.getColor()
      color.r = float32((1.2000000476837158 - age) * 0.2)
      ShaderColor.currentShaderColor.setColor(color)
      if l - 10 < 3:
        case l
        of 10: return RenderChunk.sFadingChunksMaterial
        of 11: return RenderChunk.sFadingSeasonsChunksMaterial
        else: return RenderChunk.sFadingSeasonsAlphaChunkMaterial
  elif l == 9:
    return RenderChunk.sBelowWaterStencilMaterial
  if a2:
    RenderChunk.sFogMaterialMap[l]
  elif a3:
    RenderChunk.sLitMaterialMap[l]
  else:
    RenderChunk.sMaterialMap[l]

proc sortFaces(self: RenderChunk) {.impl: "renderchunk_sortFaces".} =
  self.indexSize = if 0x3fff'u32 < (self.quadCount and 0x3fffffff'u32): 4 else: 2
  let sorter = self.sorter
  sorter.indices16.setLen(0)
  sorter.indices32.setLen(0)
  var total = 0'i32
  for layer in 0'u32 .. 9'u32:
    self.sortRanges[layer].start = total
    let first = cast[uint32](self.renderLayerRanges[layer].start)
    let count = cast[uint32](self.renderLayerRanges[layer].count)
    if count == 0:
      self.sortRanges[layer].count = 0
      continue
    var order: array[7, int]
    var n = 0
    if (layer or 1) == 9 or layer - 5 < 2:
      order = [5, 4, 1, 0, 3, 2, 6]
      n = 7
    else:
      if self.sortDir[0] < 1:
        order[n] = 5
        inc n
        if -1 < self.sortDir[0]:
          order[n] = 4
          inc n
      else:
        order[n] = 4
        inc n
      if self.sortDir[1] < 1:
        order[n] = 1
        inc n
        if -1 < self.sortDir[1]:
          order[n] = 0
          inc n
      else:
        order[n] = 0
        inc n
      if self.sortDir[2] < 1:
        order[n] = 3
        inc n
        if -1 < self.sortDir[2]:
          order[n] = 2
          inc n
      else:
        order[n] = 2
        inc n
      order[n] = 6
      inc n
    for k in 0 ..< n:
      let face = order[k]
      for j in 0 ..< self.facingQuads[face].len:
        let quad = self.facingQuads[face][j]
        let index = quad * 6
        if index >= first + count:
          break
        if first <= index:
          let base = quad shl 2
          if self.indexSize == 2:
            let b = uint16(base and 0xffff)
            sorter.indices16.add(uint16((base + 1) and 0xffff))
            sorter.indices16.add(b or 2)
            sorter.indices16.add(b)
            sorter.indices16.add(b)
            sorter.indices16.add(b or 2)
            sorter.indices16.add(b or 3)
          else:
            sorter.indices32.add(base + 1)
            sorter.indices32.add(base or 2)
            sorter.indices32.add(base)
            sorter.indices32.add(base)
            sorter.indices32.add(base or 2)
            sorter.indices32.add(base or 3)
          total = total +% 6
    self.sortRanges[layer].count = total -% self.sortRanges[layer].start

proc getRenderMaterial(self: RenderChunk, layer: TerrainLayer, time: float64, a2: bool, a3: bool): MceMaterialPtr {.impl: "renderchunk_getRenderMaterial".} =
  self.chooseMaterial(layer, time, a2, a3)

proc getRenderTexture(self: RenderChunk, layer: TerrainLayer): MceTexturePtr {.impl: "renderchunk_getRenderTexture".} =
  if int32(layer) == 1:
    RenderChunk.endPortalTexture
  else:
    RenderChunk.atlasTexture

proc getIndexRange(self: RenderChunk, layer: TerrainLayer): RangeIndices {.impl: "renderchunk_getIndexRange".} =
  self.layerRanges[int32(layer)]

proc render(self: RenderChunk, params: RenderChunkRenderParameters, time: float64) {.impl: "renderchunk_render".} =
  let geometry = int32(LevelRenderer.terrainRenderLayerToGeometryLayer(params.layer))
  let material = self.chooseMaterial(params.layer, time, params.fog, params.lit)
  var texture = RenderChunk.atlasTexture
  var texture1 = RenderChunk.brightnessTexture
  if int32(params.layer) == 1:
    texture1 = RenderChunk.endPortalColorTexture
    texture = RenderChunk.endPortalTexture
  var range: RangeIndices
  if int32(self.sortState) == 3 and not params.forceUnsorted:
    if self.sortedLayerRanges[geometry].count < 1:
      return
    self.mesh.setIndexBufferUsageMode(MceIndexBufferUsageMode(0))
    range = self.sortedLayerRanges[geometry]
  else:
    self.mesh.setIndexBufferUsageMode(MceIndexBufferUsageMode(1))
    range = self.layerRanges[geometry]
  self.mesh.render(material, texture, texture1, RenderChunk.foliageTexture, cast[uint32](range.start), cast[uint32](range.count))

proc isMeshValid(self: RenderChunk): bool {.impl: "renderchunk_isMeshValid".} =
  self.mesh.isValid()

proc distanceToSqr(self: RenderChunk, entity: Entity): float32 {.impl: "renderchunk_distanceToSqr".} =
  let p = entity.pos
  (p.z - float32(self.center.z)) * (p.z - float32(self.center.z)) +
    (p.x - float32(self.center.x)) * (p.x - float32(self.center.x)) +
    (p.y - float32(self.center.y)) * (p.y - float32(self.center.y))

proc hasLayer(self: RenderChunk, layer: TerrainLayer): bool {.impl: "renderchunk_hasLayer".} =
  0 < self.layerRanges[int32(layer)].count

proc isCulled(self: RenderChunk): bool {.impl: "renderchunk_isCulled".} =
  not self.visible

proc isAllDark(self: RenderChunk): bool {.impl: "renderchunk_isAllDark".} =
  self.allDark

proc getAverageBrightness(self: RenderChunk): float32 {.impl: "renderchunk_getAverageBrightness".} =
  self.averageBrightness

proc canSeeChunkLookingFrom(self: RenderChunk, fromFace: uint8, toFace: uint8): bool {.impl: "renderchunk_canSeeChunkLookingFrom".} =
  ((self.visibility.`from`(cast[int8](fromFace)).bits shr (toFace and 0x1f)) and 1) != 0

proc isVisible(self: RenderChunk, frame: uint32): bool {.impl: "renderchunk_isVisible".} =
  self.visible and frame <= self.visibleFrame

proc isVisited(self: RenderChunk, frame: uint32): bool {.impl: "renderchunk_isVisited".} =
  frame <= self.visibleFrame

proc wasVisibileInPastFrames(self: RenderChunk): bool {.impl: "renderchunk_wasVisibileInPastFrames".} =
  self.visible

proc isBottom(self: RenderChunk): bool {.impl: "renderchunk_isBottom".} =
  self.position.y == 0

proc isFaceSortDirty(self: RenderChunk): bool {.impl: "renderchunk_isFaceSortDirty".} =
  int32(self.sortState) == 0

proc hasImmediateChange(self: RenderChunk): bool {.impl: "renderchunk_hasImmediateChange".} =
  self.immediateChange

proc setVisible(self: RenderChunk, visible: bool, frame: uint32) {.impl: "renderchunk_setVisible".} =
  self.visible = visible
  self.visibleFrame = frame

proc updateDistanceFromPlayer(self: RenderChunk, playerPos: Vec3) {.impl: "renderchunk_updateDistanceFromPlayer".} =
  let c = initVec3(self.center)
  self.distanceFromPlayerSq = (c.z - playerPos.z) * (c.z - playerPos.z) + (c.x - playerPos.x) * (c.x - playerPos.x) +
    (c.y - playerPos.y) * (c.y - playerPos.y)

proc isSkyLit(self: RenderChunk): bool {.impl: "renderchunk_isSkyLit".} =
  self.skyLit

proc getMeshSize(self: RenderChunk): int32 {.impl: "renderchunk_getMeshSize".} =
  cast[int32](self.mesh.getMeshSize())

proc getPriority(self: RenderChunk, other: RenderChunk): int32 {.impl: "renderchunk_getPriority".} =
  if feq(other.distanceFromPlayerSq, self.distanceFromPlayerSq): 0
  elif not (self.distanceFromPlayerSq > other.distanceFromPlayerSq): -1
  else: 1

proc getFacing(self: RenderChunk, face: int32): BlockPos {.impl: "renderchunk_getFacing".} =
  let dir = Facing.dIRECTION[face]
  BlockPos(x: dir.x *% 0x10 +% self.center.x, y: dir.y *% 0x10 +% self.center.y, z: dir.z *% 0x10 +% self.center.z)

proc getFaceCenter(self: RenderChunk, face: int32): Vec3 {.impl: "renderchunk_getFaceCenter".} =
  self.faceCenters[face]

proc tryChangeBuildState(self: RenderChunk, expected: RenderChunkBuildState, next: RenderChunkBuildState): bool {.impl: "renderchunk_tryChangeBuildState".} =
  threadAtomicCmpXchg32(addr self.buildState, uint32(int32(expected)), uint32(int32(next))) == uint32(int32(expected))

proc setDirty(self: RenderChunk, tick: Tick, immediate: bool): RenderChunkBuildState {.impl: "renderchunk_setDirty".} =
  self.immediateChange = self.immediateChange or immediate
  self.dirtyTick = tick
  if self.firstDirtyTick.t == Tick.MAX.t:
    self.firstDirtyTick = tick
  discard threadAtomicCmpXchg32(addr self.sortState, 1, 2)
  if threadAtomicCmpXchg32(addr self.buildState, 3, 0) == 3:
    return RenderChunkBuildState(3)
  RenderChunkBuildState(int32(threadAtomicCmpXchg32(addr self.buildState, 2, 0)))

proc isDirty(self: RenderChunk, now: Tick, delay: uint32, maxDelay: uint32): bool {.impl: "renderchunk_isDirty".} =
  if int32(self.buildState) == 0:
    let wait = if self.immediateChange: 0'u64 else: cast[uint64](int64(cast[int32](delay)))
    if now.t >= self.dirtyTick.t + wait:
      true
    else:
      now.t >= self.firstDirtyTick.t + cast[uint64](int64(cast[int32](maxDelay)))
  else:
    false

proc isBuildState(self: RenderChunk, state: RenderChunkBuildState): bool {.impl: "renderchunk_isBuildState".} =
  int32(self.buildState) == int32(state)

proc setVisibilityChanged(self: RenderChunk) {.impl: "renderchunk_setVisibilityChanged".} =
  self.visibilityChanged = true

proc isPending(self: RenderChunk): bool {.impl: "renderchunk_isPending".} =
  int32(self.buildState) == 0 or int32(self.buildState) == 1

proc isReady(self: RenderChunk): bool {.impl: "renderchunk_isReady".} =
  self.ready

proc isSortState(self: RenderChunk, state: RenderChunkSortState): bool {.impl: "renderchunk_isSortState".} =
  int32(self.sortState) == int32(state)

proc setMaterialsBasedOnCameraUnderLiquid(T: typedesc[RenderChunk], underLiquid: bool, a1: bool) {.impl: "renderchunk_setMaterialsBasedOnCameraUnderLiquid".} =
  let group = MceRenderMaterialGroup.switchable
  RenderChunk.sFogMaterialMap[0] = group.getMaterial(if a1: "terrain_opaque_fog_no_cull" else: "terrain_opaque_fog")
  RenderChunk.sMaterialMap[7] = group.getMaterial(if underLiquid: "terrain_blend_below" else: "terrain_blend")
  RenderChunk.sFogMaterialMap[7] = group.getMaterial(if underLiquid: "terrain_blend_below_fog" else: "terrain_blend_fog")
  RenderChunk.sMaterialMap[8] = group.getMaterial(if underLiquid: "terrain_water_below" else: "terrain_water")
  RenderChunk.sFogMaterialMap[8] = group.getMaterial(if underLiquid: "terrain_water_below_fog" else: "terrain_water_fog")

proc getPosition(self: RenderChunk): BlockPos {.impl: "renderchunk_getPosition".} =
  self.position

proc setPosition(self: RenderChunk, pos: BlockPos) {.impl: "renderchunk_setPosition".} =
  self.position = pos

proc getCenter(self: RenderChunk): BlockPos {.impl: "renderchunk_getCenter".} =
  self.center

proc setCenter(self: RenderChunk, pos: BlockPos) {.impl: "renderchunk_setCenter".} =
  self.center = pos

proc getDataBounds(self: RenderChunk): Bounds {.impl: "renderchunk_getDataBounds".} =
  self.dataBounds

proc setDataBounds(self: RenderChunk, bounds: Bounds) {.impl: "renderchunk_setDataBounds".} =
  self.dataBounds = bounds

proc getBoundingBox(self: RenderChunk): AABB {.impl: "renderchunk_getBoundingBox".} =
  self.boundingBox

proc setBoundingBox(self: RenderChunk, box: AABB) {.impl: "renderchunk_setBoundingBox".} =
  self.boundingBox = box
