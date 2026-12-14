import api
import gfx/level/gfxleveltypes

staticinit 463:
  constructLocal(RenderChunkBuilder.queuePool, proc (): ref array[10, BlockQueue] {.closure, raises: [].} =

    new(result))

proc visibilityPool(): VisibilityExtimator =
  VisibilityExtimator.pool.getLocal()

proc construct(self: RenderChunkBuilder, source: ChunkSource, tessellator: Tessellator, tracker: MemoryTracker) {.impl: "renderchunkbuilder_construct".} =
  self.source = nil
  self.blockTessellator = nil
  self.visibility = initVisibilityNode(false)
  self.queues = nil
  self.tessellator = nil
  self.sorter = newRenderChunkSorter()
  self.guiRendering = false
  self.buildBoundingBox = initAABB()
  self.source = newChunkViewSource(source, ChunkSourceLoadMode(0))
  var tess = tessellator
  if tess == nil:
    tess = newTessellator(tracker)
    self.tessellator = tess
  self.blockTessellator = newBlockTessellator(tess, nil)

proc destruct(self: RenderChunkBuilder) {.impl: "renderchunkbuilder_destruct".} =
  if self.sorter != nil:
    self.sorter.destruct()
  if self.tessellator != nil:
    self.tessellator.destruct()
  self.tessellator = nil
  if self.blockTessellator != nil:
    self.blockTessellator.destruct()
  self.blockTessellator = nil
  if self.source != nil:
    self.source.destruct()
  self.source = nil

proc trim(self: RenderChunkBuilder) {.impl: "renderchunkbuilder_trim".} =
  if self.tessellator != nil:
    self.tessellator.trim()

proc checkAllDark(self: RenderChunkBuilder, region: BlockSource, pos: BlockPos) {.impl: "renderchunkbuilder_checkAllDark".} =
  if self.allDark:
    let chunk = region.getChunkAt(pos)
    if chunk != nil:
      let above = initChunkBlockPos(BlockPos(x: pos.x, y: pos.y +% 1, z: pos.z))
      if chunk.getRawBrightness(above, Brightness.MIN).value > 2:
        self.allDark = false

proc setRange(self: RenderChunkBuilder, layer: TerrainLayer, start: uint32, count: uint32) {.impl: "renderchunkbuilder_setRange".} =
  discard self.layerRanges[int32(layer)].set(cast[int32](start), cast[int32](count))

proc setRenderLayerRange(self: RenderChunkBuilder, layer: BlockRenderLayer, start: uint32, count: uint32) {.impl: "renderchunkbuilder_setRenderLayerRange".} =
  discard self.renderLayerRanges[int32(layer)].set(cast[int32](start), cast[int32](count))

proc propagatedBrightness(self: RenderChunkBuilder, region: BlockSource, pos: BlockPos): bool =
  if not self.hasLight or self.allDark:
    let pair = region.getBrightnessPair(pos)
    if pair.sky.value != 0:
      self.hasLight = true
    if self.allDark:
      if uint8((uint32(pair.sky.value) + uint32(pair.blk.value)) and 0xff) < 3:
        return true
      self.allDark = false

proc checkPropagatedBrightness(self: RenderChunkBuilder, region: BlockSource, pos: BlockPos) {.impl: "renderchunkbuilder_checkPropagatedBrightness".} =
  discard self.propagatedBrightness(region, pos)

proc seesSkyDirectly(self: RenderChunkBuilder, chunk: RenderChunk, region: BlockSource): bool {.impl: "renderchunkbuilder_seesSkyDirectly".} =
  let origin = chunk.getPosition()
  var p = origin
  while true:
    p.z = origin.z
    while p.z < origin.z +% 0x10:
      var y = int32(region.getHeightmap(p))
      while true:
        p.y = y
        if Block.mTranslucency[region.getBlockID(p).value] <= 0.0'f32:
          break
        y = p.y -% 1
        if not (0 < p.y):
          break
      if p.y <= origin.y +% 0x10 and origin.y <= p.y:
        return true
      p.z = p.z +% 1
    if origin.x +% 0xf <= p.x:
      return false
    p.x = p.x +% 1

proc sortBlocks(self: RenderChunkBuilder, region: BlockSource, chunk: RenderChunk, visibility: VisibilityExtimator, a3: bool): bool {.impl: "renderchunkbuilder_sortBlocks".} =
  var lo = chunk.getPosition()
  var hi = BlockPos(x: lo.x +% 0x10, y: lo.y +% 0x10, z: lo.z +% 0x10)
  var section: ptr SubChunk
  if not self.guiRendering and ((lo.x or lo.y or lo.z) and 15) == 0 and
      lo.y >= 0 and hi.y <= int32(region.maxHeight):
    let column = region.getChunkAt(lo)
    if column != nil and uint32(lo.y shr 4) < column.subChunkCount:
      section = column.subChunks[lo.y shr 4]
  if self.guiRendering and not self.buildBoundingBox.isEmpty():
    let bmin = initBlockPos(self.buildBoundingBox.min)
    if lo.x < bmin.x: lo.x = bmin.x
    if lo.y < bmin.y: lo.y = bmin.y
    if lo.z < bmin.z: lo.z = bmin.z
    let bmax = initBlockPos(self.buildBoundingBox.max)
    if bmax.x <= hi.x: hi.x = bmax.x
    if bmax.y <= hi.y: hi.y = bmax.y
    if bmax.z <= hi.z: hi.z = bmax.z
  var p = lo
  while p.x < hi.x:
    p.z = lo.z
    while p.z < hi.z:

      let base = ((p.x and 15) shl 8) or ((p.z and 15) shl 4)
      var dark = self.propagatedBrightness(region, BlockPos(x: p.x, y: p.y +% 1, z: p.z))
      p.y = lo.y
      while p.y < hi.y:
        let blk = if section == nil: region.getBlock(p)
                  else: Block.mBlocks[section.blocks[base or (p.y and 15)]]
        if not blk.isType(Block.mAir):
          if visibility != nil:
            visibility.setBlock(p, blk)
          var layer = int32(blk.getRenderLayer(region, p))
          if not blk.hasProperty(BlockProperty(0x20)):
            if blk.canHaveExtraData():
              let extra = region.getExtraData(p)
              if extra != 0 and Block.mBlocks[extra and 0xff] != nil:
                self.queues[int32(Block.mBlocks[extra and 0xff].getRenderLayer())].add(p)
          else:
            let wasLayer = cast[uint32](layer - 7)
            let state = Block.mLeaves.getBlockState(BlockStateBlockStates(0x18))
            let data = uint32(region.getData(p))
            let value = (data shr ((1'u32 - state.numBits + state.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - state.numBits) and 0x1f))
            if value == 3 or LeafBlock.isDeepLeafBlock(region, p):
              layer = int32(ord(a3)) * 4 + 3
              if 1 < wasLayer:
                layer = 3
          let extraLayers = cast[uint32](blk.getExtraRenderLayers())
          if extraLayers != 0:
            for i in 0 .. 9:
              if (extraLayers and (1'u32 shl i)) != 0:
                self.queues[i].add(p)
          self.queues[layer].add(p)
        dark = self.propagatedBrightness(region, p)
        p.y = p.y +% 1
      if dark:
        let column = region.getChunkAt(p)
        if column != nil:
          let above = initChunkBlockPos(BlockPos(x: p.x, y: p.y +% 1, z: p.z))
          if column.getRawBrightness(above, Brightness.MIN).value > 2:
            self.allDark = false
      p.z = p.z +% 1
    p.x = p.x +% 1
  true

proc tessellateQueues(self: RenderChunkBuilder, chunk: RenderChunk, region: BlockSource): bool {.impl: "renderchunkbuilder_tessellateQueues".} =
  let tess = self.blockTessellator.getTessellator()
  for layer in 0'i32 .. 9:
    if not self.queues[layer].empty():
      if not tess.isTessellating():
        tess.begin(12000)
        let origin = chunk.getPosition()
        tess.setOffset(initVec3(BlockPos(x: 0 -% origin.x, y: 0 -% origin.y, z: 0 -% origin.z)))
      let firstVertex = tess.getVertexCount()
      self.blockTessellator.setRenderLayer(layer)
      self.blockTessellator.setForceOpaque(layer == 0)
      let pos = chunk.getPosition()
      self.blockTessellator.resetCache(pos, region)
      if self.guiRendering and not self.buildBoundingBox.isEmpty():
        self.blockTessellator.resetCacheToAir(chunk.getPosition(), region)
        var lo = initBlockPos(self.buildBoundingBox.min)
        if lo.x < pos.x: lo.x = pos.x
        if lo.y < pos.y: lo.y = pos.y
        if lo.z < pos.z: lo.z = pos.z
        let far = initBlockPos(Vec3(x: self.buildBoundingBox.max.x + -1.0'f32, y: self.buildBoundingBox.max.y + -1.0'f32,
                                    z: self.buildBoundingBox.max.z + -1.0'f32))
        var hi = BlockPos(x: pos.x +% 0x10, y: pos.y +% 0x10, z: pos.z +% 0x10)
        if far.x < hi.x: hi.x = far.x
        if far.y < hi.y: hi.y = far.y
        if far.z < hi.z: hi.z = far.z
        let box = initBlockPosIterator(lo, hi)
        var cur = box.begin()
        let last = box.`end`()
        while cur != last:
          let p = `*`(cur)
          self.blockTessellator.updateCache(region.getBlock(p), p)
          cur.incr()
      var it = self.queues[layer].begin()
      let stop = self.queues[layer].`end`()
      while it != stop:
        let p = `*`(it)[]
        let full = region.getBlockAndData(p)
        discard self.blockTessellator.tessellateInWorld(Block.mBlocks[full.id.value], p, full.data, false)
        it.incr()
      self.blockTessellator.setForceOpaque(false)
      self.queues[layer].setIndexCount(cast[int32]((cast[uint32](tess.getVertexCount() -% firstVertex) shr 2) * 6))
  true

proc buildRanges(self: RenderChunkBuilder) {.impl: "renderchunkbuilder_buildRanges".} =
  for i in 0 .. 12:
    self.layerRanges[i] = RangeIndices()
  for i in 0 .. 9:
    self.renderLayerRanges[i] = RangeIndices()
  var start = 0'i32
  for i in 0 .. 9:
    start = self.renderLayerRanges[i].set(start, self.queues[i].getIndexCount())
  self.sorter.setupIndexRanges(addr self.layerRanges[0], addr self.renderLayerRanges[0])

proc getVisibilityHelper(self: RenderChunkBuilder): VisibilityExtimator {.impl: "renderchunkbuilder_getVisibilityHelper".} =
  if not self.useVisibility:
    nil
  else:
    visibilityPool()

proc setGUIRendering(self: RenderChunkBuilder, value: bool) {.impl: "renderchunkbuilder_setGUIRendering".} =
  self.guiRendering = value

proc applyBuildBoundingBox(self: RenderChunkBuilder, box: AABB) {.impl: "renderchunkbuilder_applyBuildBoundingBox".} =
  self.buildBoundingBox = box

proc build(self: RenderChunkBuilder, chunk: RenderChunk, a1: bool, a2: bool) {.impl: "renderchunkbuilder_build".} =
  let region = newBlockSource(self.source.getLevel(), self.source.getDimension(), self.source, false, false)
  let column = region.getChunk(initChunkPos(chunk.getCenter()))
  if column != nil:
    column.updateCachedData(region)
  let useVisibility = self.useVisibility
  var visibility: VisibilityExtimator = nil
  if useVisibility:
    visibility = visibilityPool()
    visibility.start(chunk)
  self.blockTessellator.setRegion(region)
  self.blockTessellator.unk37 = a2
  self.hasLight = self.seesSkyDirectly(chunk, region)
  self.allDark = true
  self.queues = RenderChunkBuilder.queuePool.getLocal()
  for i in 0 .. 9:
    self.queues[i].reset()
  discard self.sortBlocks(region, chunk, visibility, a1)
  self.averageBrightness = if self.hasLight: 15.0'f32 else: 0.0'f32
  discard self.tessellateQueues(chunk, region)
  self.buildRanges()
  if useVisibility:
    self.visibility = visibility.finish()
  region.destruct()
