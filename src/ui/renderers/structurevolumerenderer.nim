import api
import game/components/componentstypes
import gfx/models/gfxmodelstypes
import ui/components/controlhelpers
import ui/core/uicoretypes
import gamemath

method onSourceDestroyed(self: StructureVolumeRendererSourceListener, source: BlockSource) {.raises: [].} =
  self.owner.onSourceDestroyed(source)

method onBlockChanged(self: StructureVolumeRendererSourceListener, source: BlockSource, pos: BlockPos, blk: FullBlock, old: FullBlock, flags: int32, placer: Entity) {.raises: [].} =
  self.owner.onBlockChanged(source, pos, blk, old, flags, placer)

proc construct(self: StructureVolumeRenderer) {.impl: "structurevolumerenderer_construct".} =
  self.blockSourceListener = StructureVolumeRendererSourceListener(owner: self)
  self.unk8 = true
  self.unkc = 180.0'f32
  self.unk10 = 10.0'f32
  self.area = initAABB()
  self.builder = nil
  self.chunks = initHashMap[BlockPos, RenderChunk](10)
  self.visible = @[]
  self.tick = Tick(t: 0'u64)
  self.blockSource = nil

proc destruct(self: StructureVolumeRenderer) {.impl: "structurevolumerenderer_destruct".} =
  if self.blockSource != nil:
    self.blockSource.removeListener(self.blockSourceListener)

proc clone(self: StructureVolumeRenderer): UICustomRenderer {.impl: "structurevolumerenderer_clone".} = newStructureVolumeRenderer()

proc render(self: StructureVolumeRenderer, client: ClientInstance, owner: UIControl, pass: int32, renderAabb: var RectangleArea) {.impl: "structurevolumerenderer_render".} =
  self.tick.t = self.tick.t + 1
  let player = client.getLocalPlayer()
  if player == nil:
    return
  let region = player.getRegion()
  self.blockSource = region
  if self.unk8:
    region.addListener(self.blockSourceListener)
  if client.getLevelRenderer() == nil:
    return
  StructureVolumeRenderer.initializeGlobalVariables()
  var world = MatrixStack.World.pushIdentity()
  let position = owner.getPosition()
  let size = owner.getSize()
  let screenX = size.x * 0.5'f32 + position.x
  let screenY = 0.5'f32 * size.y + position.y
  let layer = owner.getLayer()
  block:
    let m = world.deref()
    let screenZ = float32(layer) + -500.0'f32
    for i in 0 .. 3:
      m.m[12 + i] = ((screenZ * m.m[8 + i] + screenX * m.m[i]) + m.m[12 + i]) + screenY * m.m[4 + i]
  block:
    let m = world.deref()
    for i in 4 .. 7:
      m.m[i] = -m.m[i]
  self.updateCursorRotation(owner)
  glmRotate(world.deref()[], self.unk10, 1, 0, 0)
  glmRotate(world.deref()[], self.unkc, 0, 1, 0)
  let area = self.getStructureArea(owner.getPropertyBag())
  if not (area == self.area):
    self.onAreaChanged(area)
    self.area = area
  block:
    let bounds = area.getBounds()
    let controlSize = owner.getSize()

    let smaller = if controlSize.x < controlSize.y: controlSize.x else: controlSize.y
    let m = world.deref()
    let scale = (smaller * 0.95'f32) / sqrt((bounds.z * bounds.z + bounds.x * bounds.x) + bounds.y * bounds.y)
    for i in 0 .. 11:
      m.m[i] = m.m[i] * scale
  block:
    let bounds = area.getBounds()
    let offsetX = bounds.x * -0.5'f32
    let offsetY = bounds.y * -0.5'f32
    let offsetZ = -0.5'f32 * bounds.z
    let m = world.deref()
    for i in 0 .. 3:
      m.m[12 + i] = ((offsetY * m.m[4 + i] + m.m[12 + i]) + offsetZ * m.m[8 + i]) + offsetX * m.m[i]
  self.initializeChunkBuilder(region, area)
  if self.getIncludePlayers(owner.getPropertyBag()):
    self.renderPlayers(region, area, 0.0'f32)
  if self.getIncludeEntities(owner.getPropertyBag()):
    self.renderEntities(region, area, 0.0'f32)
  if not self.getIgnoreBlocks(owner.getPropertyBag()):
    self.renderBlocks(region, area, 0.0'f32)
  if not self.getIgnoreBlocks(owner.getPropertyBag()):
    self.renderBlockEntities(region, area, false, 0.0'f32)
    self.renderBlockEntities(region, area, true, 0.0'f32)
  self.unk8 = false
  destruct(world)

proc initializeGlobalVariables(T: typedesc[StructureVolumeRenderer]) {.impl: "structurevolumerenderer_initializeGlobalVariables".} =
  let constants = MceGlobalConstantBuffers.instance.renderChunkConstants
  let origin = constants.chunkOriginAndScale
  origin.dirty = true
  let data = cast[ptr array[4, float32]](origin.data)
  data[0] = 0.0'f32
  data[1] = 0.0'f32
  data[2] = 0.0'f32
  data[3] = 1.0'f32
  constants.sync(MceRenderContextImmediate.get()[])

proc getScreenTranslation(T: typedesc[StructureVolumeRenderer], owner: UIControl): Vec3 {.impl: "structurevolumerenderer_getScreenTranslation".} =
  let position = owner.getPosition()
  let size = owner.getSize()
  Vec3(x: size.x * 0.5'f32 + position.x, y: 0.5'f32 * size.y + position.y, z: float32(owner.getLayer()) + -500.0'f32)

proc takeBagFloat(bag: UIPropertyBag, name: string): float32 =
  var value = 0.0'f32
  if not isNull(bag.bag.json) and isObject(bag.bag.json):
    let item = bag.bag.json.cget(name)
    if isNumeric(item):
      value = asFloat(item, 0.0'f32)
  setBagFloat(bag, name, 0.0'f32)
  value

proc updateCursorRotation(self: StructureVolumeRenderer, owner: UIControl) {.impl: "structurevolumerenderer_updateCursorRotation".} =
  let bag = owner.getPropertyBag()
  let size = owner.getSize()
  let deltaX = takeBagFloat(bag, "#gesture_mouse_delta_x")
  let deltaY = takeBagFloat(bag, "#gesture_mouse_delta_y")
  self.unkc = (deltaX * 360.0'f32) / size.x + self.unkc
  let pitch = (deltaY * 360.0'f32) / size.y + self.unk10
  var clamped = if pitch > -90.0'f32: pitch else: -90.0'f32
  if 90.0'f32 < pitch:
    clamped = 90.0'f32
  self.unk10 = clamped

proc bagIntList(bag: UIPropertyBag, name: string): seq[int32] =
  if isNull(bag.bag.json) or not isObject(bag.bag.json):
    return
  let item = jsonGet(bag.bag.json, name)
  if not isArray(item[]):
    return
  for i in 0 ..< int(item[].size()):
    result.add asInt(jsonAt(item[], i)[], 0'i32)

proc getStructureArea(self: StructureVolumeRenderer, bag: UIPropertyBag): AABB {.impl: "structurevolumerenderer_getStructureArea".} =
  let bottomLeft = bagIntList(bag, "#bottom_left_block")
  let topRight = bagIntList(bag, "#top_right_block")
  result = initAABB()
  if bottomLeft.len == 3 and topRight.len == 3:
    result.fromPoints(Vec3(x: float32(bottomLeft[0]), y: float32(bottomLeft[1]), z: float32(bottomLeft[2])),
      Vec3(x: float32(topRight[0]), y: float32(topRight[1]), z: float32(topRight[2])))

proc onAreaChanged(self: StructureVolumeRenderer, area: AABB) {.impl: "structurevolumerenderer_onAreaChanged".} =
  let starts = self.generateChunkStartPositions(area)
  var node = self.chunks.firstNode()
  while node != 0:
    let following = self.chunks.nextNode(node)
    let key = self.chunks.nodeKey(node)
    if key notin starts:
      discard self.chunks.del(key)
    else:
      discard self.chunks.getOrDefault(key).setDirty(self.tick, true)
    node = following

proc getStructureScale(T: typedesc[StructureVolumeRenderer], owner: UIControl, area: AABB): float32 {.impl: "structurevolumerenderer_getStructureScale".} =
  let bounds = area.getBounds()
  let size = owner.getSize()

  let smaller = if size.x < size.y: size.x else: size.y
  (smaller * 0.95'f32) / sqrt(bounds.z * bounds.z + bounds.x * bounds.x + bounds.y * bounds.y)

proc getStructureTranslation(T: typedesc[StructureVolumeRenderer], area: AABB): Vec3 {.impl: "structurevolumerenderer_getStructureTranslation".} =
  let bounds = area.getBounds()
  Vec3(x: bounds.x * -0.5'f32, y: bounds.y * -0.5'f32, z: -0.5'f32 * bounds.z)

proc initializeChunkBuilder(self: StructureVolumeRenderer, a0: BlockSource, a1: AABB) {.impl: "structurevolumerenderer_initializeChunkBuilder".} =
  if self.unk8:
    self.builder = newRenderChunkBuilder(a0.getChunkSource(), tessInstance(), nil)
  if self.builder != nil:
    self.builder.setGUIRendering(true)
    self.builder.applyBuildBoundingBox(a1)

proc getIncludePlayers(self: StructureVolumeRenderer, a0: UIPropertyBag): bool {.impl: "structurevolumerenderer_getIncludePlayers".} =
  bagGetBool(a0.bag.json, "#include_players", false)

proc renderEntityGroup(a0: BlockSource, a1: AABB, a2: float32, players: bool) =
  let dispatcher = EntityRenderDispatcher.getInstance()
  EntityRenderDispatcher.setCameraTargetPos(a1.min)
  let entities = a0.getEntities(nil, a1)
  for entity in entities[]:
    if entity != nil and entity.hasCategory(EntityCategory(1)) == players:
      let saved = entity.unke0
      entity.unke0 = true
      dispatcher.render(entity, a2)
      let renderer = dispatcher.getRenderer(entity)
      if renderer != nil:
        let position = entity.getInterpolatedPosition(a2)
        let offset = EntityRenderDispatcher.getOffset()
        let relative = Vec3(x: position.x - offset.x, y: position.y - offset.y, z: position.z - offset.z)
        let rotation = entity.getInterpolatedRotation(a2)
        renderer.renderEffects(entity, relative, rotation.y, a2)
      entity.unke0 = saved

proc renderPlayers(self: StructureVolumeRenderer, a0: BlockSource, a1: AABB, a2: float32) {.impl: "structurevolumerenderer_renderPlayers".} =
  renderEntityGroup(a0, a1, a2, true)

proc getIncludeEntities(self: StructureVolumeRenderer, a0: UIPropertyBag): bool {.impl: "structurevolumerenderer_getIncludeEntities".} =
  bagGetBool(a0.bag.json, "#include_entities", false)

proc renderEntities(self: StructureVolumeRenderer, a0: BlockSource, a1: AABB, a2: float32) {.impl: "structurevolumerenderer_renderEntities".} =
  renderEntityGroup(a0, a1, a2, false)

proc getIgnoreBlocks(self: StructureVolumeRenderer, a0: UIPropertyBag): bool {.impl: "structurevolumerenderer_getIgnoreBlocks".} =
  bagGetBool(a0.bag.json, "#remove_blocks", false)

proc renderBlocks(self: StructureVolumeRenderer, a0: BlockSource, a1: AABB, a2: float32) {.impl: "structurevolumerenderer_renderBlocks".} =
  if not (a1.getSize() >= 1.0'f32):
    return
  for start in self.generateChunkStartPositions(a1):
    let chunk = self.getRenderChunk(start)
    if chunk.getDataState(a0) != 2:

      return
    if chunk.isDirty(self.tick, 0, 0):
      let builder = self.builder
      self.builder = nil
      discard chunk.startRebuild(builder)
      chunk.rebuild(false, false)
      self.builder = chunk.endRebuild(Vec3.ZERO)
      chunk.builder = nil
    if chunk.isReady() and not chunk.isEmpty():
      self.visible.add unowned(chunk)
      let time = getTimeS()
      let origin = initBlockPos(a1.min)
      let relative = BlockPos(x: start.x -% origin.x, y: start.y -% origin.y, z: start.z -% origin.z)
      self.updateRenderChunkConstantBuffer(initVec3(relative))
      for layer in [2'i32, 0, 3, 4, 5, 6, 8, 7, 1]:
        if chunk.hasLayer(TerrainLayer(layer)):
          chunk.render(RenderChunkRenderParameters(queue: addr self.visible, layer: TerrainLayer(layer), fog: false,
            forceUnsorted: false, lit: true), time)
  self.visible.setLen(0)

proc renderBlockEntities(self: StructureVolumeRenderer, a0: BlockSource, a1: AABB, a2: bool, a3: float32) {.impl: "structurevolumerenderer_renderBlockEntities".} =
  BlockEntityRenderDispatcher.setCameraTargetPos(a1.min)
  var grown = a1.grow(Vec3(x: 0.005'f32, y: 0.005'f32, z: 0.005'f32))
  grown.move(Vec3(x: -0.005'f32, y: -0.005'f32, z: -0.005'f32))
  for start in self.generateChunkStartPositions(a1):
    let chunk = a0.getChunk(initChunkPos(start))
    if chunk != nil:
      let entities = addr chunk.getBlockEntities()
      var node = entities[].firstNode()
      while node != 0:
        let entity = entities[].nodeVal(node)
        if grown.contains(initVec3(entity.getPosition())) and (not a2 or entity.hasAlphaLayer()):
          let data = a0.getData(entity.getPosition())
          BlockEntityRenderDispatcher.getInstance()[].render(a0, entity, data, a2, a3, MceMaterialPtr.NONE, MceTexturePtr.NONE, 0'i32)
        node = entities[].nextNode(node)

proc onSourceDestroyed(self: StructureVolumeRenderer, source: BlockSource) {.impl: "structurevolumerenderer_onSourceDestroyed".} = self.blockSource = nil

proc onBlockChanged(self: StructureVolumeRenderer, a0: BlockSource, a1: BlockPos, a2: FullBlock, a3: FullBlock, a4: int32, a5: Entity) {.impl: "structurevolumerenderer_onBlockChanged".} =
  let key = BlockPos(x: a1.x div 16 *% 16, y: a1.y div 16 *% 16, z: a1.z div 16 *% 16)
  if key in self.chunks:
    discard self.chunks.getOrDefault(key).setDirty(self.tick, false)
  self.blockSource = a0

proc updateRenderChunkConstantBuffer(self: StructureVolumeRenderer, a0: Vec3) {.impl: "structurevolumerenderer_updateRenderChunkConstantBuffer".} =
  let constants = MceGlobalConstantBuffers.instance.renderChunkConstants
  let origin = constants.chunkOriginAndScale
  origin.dirty = true
  let data = cast[ptr array[4, float32]](origin.data)
  data[0] = a0.x
  data[1] = a0.y
  data[2] = a0.z
  data[3] = 1.0'f32
  constants.sync(MceRenderContextImmediate.get()[])

proc generateChunkStartPositions(self: StructureVolumeRenderer, area: AABB): seq[BlockPos] {.impl: "structurevolumerenderer_generateChunkStartPositions".} =
  let scaledX = area.min.x * 0.0625'f32
  let scaledY = area.min.y * 0.0625'f32
  let scaledZ = 0.0625'f32 * area.min.z
  let cellX = ftoi(scaledX)
  let cellY = ftoi(scaledY)
  let cellZ = ftoi(scaledZ)
  let startX = (cellX -% int32(scaledX < float32(cellX))) *% 16
  let startY = (cellY -% int32(scaledY < float32(cellY))) *% 16
  let startZ = (cellZ -% int32(scaledZ < float32(cellZ))) *% 16
  var x = startX
  while not (float32(x) >= area.max.x):
    var y = startY
    while not (float32(y) >= area.max.y):
      var z = startZ
      while not (float32(z) >= area.max.z):
        result.add BlockPos(x: x, y: y, z: z)
        z = z +% 16
      y = y +% 16
    x = x +% 16

proc getRenderChunk(self: StructureVolumeRenderer, pos: BlockPos): RenderChunk {.impl: "structurevolumerenderer_getRenderChunk".} =
  if pos notin self.chunks:
    self.chunks[pos] = newRenderChunk(pos)
    discard self.chunks.getOrDefault(pos).setDirty(self.tick, true)
  self.chunks.getOrDefault(pos)

proc getAndResetFloatValue(self: StructureVolumeRenderer, bag: var UIPropertyBag, name: string): float32 {.impl: "structurevolumerenderer_getAndResetFloatValue".} =
  takeBagFloat(bag, name)
