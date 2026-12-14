import api

proc construct(self: var CircuitSystem) {.impl: "circuitsystem_construct".} =
  self.lockGraph = false
  construct(self.sceneGraph)
  self.unka8 = @[]
  self.hasBeenEvaluated = true

proc updateDependencies(self: var CircuitSystem, region: BlockSource) {.impl: "circuitsystem_updateDependencies".} =
  self.sceneGraph.update(region)
  self.hasBeenEvaluated = false

proc evaluate(self: var CircuitSystem, region: BlockSource) {.impl: "circuitsystem_evaluate".} =
  self.shouldEvaluate(region)
  self.cacheValues()
  self.evaluateComponents(true)
  self.evaluateComponents(false)
  self.checkLocks()
  self.hasBeenEvaluated = true

proc shouldEvaluate(self: var CircuitSystem, region: BlockSource) {.impl: "circuitsystem_shouldEvaluate".} =
  if region.isNil:
    return
  for chunkPos, list in self.sceneGraph.activeComponentsPerChunk.pairs:
    let loaded = region.areChunksFullyLoaded(chunkPos, 0x20)
    for item in list.components:
      if not item.component.isNil:
        item.component.shouldEvaluate = loaded

proc cacheValues(self: var CircuitSystem) {.impl: "circuitsystem_cacheValues".} =
  var i = 0
  while i < self.sceneGraph.activeComponents.components.len:
    let item = self.sceneGraph.activeComponents.components[i]
    if not item.component.isNil and item.component.shouldEvaluate:
      item.component.cacheValues(self, item.pos)
    inc i

proc evaluateComponents(self: var CircuitSystem, onlyProducers: bool) {.impl: "circuitsystem_evaluateComponents".} =
  var i = 0
  while i < self.sceneGraph.activeComponents.components.len:
    let item = self.sceneGraph.activeComponents.components[i]
    let baseType = item.component.getBaseType()
    let isProducer = baseType == 0x43534341'u64 or baseType == 0x43535043'u64
    if item.component.shouldEvaluate and isProducer == onlyProducers:
      if item.component.evaluate(self, item.pos):
        item.component.needsUpdate = true
    inc i

proc checkLocks(self: var CircuitSystem) {.impl: "circuitsystem_checkLocks".} =
  var i = 0
  while i < self.sceneGraph.activeComponents.components.len:
    let item = self.sceneGraph.activeComponents.components[i]
    if not item.component.isNil and item.component.shouldEvaluate:
      item.component.checkLock(self, item.pos)
    inc i

proc updateBlocks(self: var CircuitSystem, region: BlockSource, chunkPos: BlockPos) {.impl: "circuitsystem_updateBlocks".} =
  if not self.hasBeenEvaluated:
    return
  if self.sceneGraph.activeComponentsPerChunk.len == 0:
    return
  let list = self.sceneGraph.activeComponentsPerChunk.getPtr(chunkPos)
  if list.isNil:
    return
  var deferred: seq[CircuitComponentListItem]
  for item in list.components:
    let c = item.component
    if c.needsUpdate:
      c.needsUpdate = false
      if not c.isSecondaryPowered():
        let strength = c.getStrength()
        Block.mBlocks[region.getBlockID(item.pos).value].onRedstoneUpdate(region, item.pos, strength, c.isFirstTime)
        c.isFirstTime = false
      else:
        deferred.add item
  for item in deferred:
    let c = item.component
    let strength = c.getStrength()
    Block.mBlocks[region.getBlockID(item.pos).value].onRedstoneUpdate(region, item.pos, strength, c.isFirstTime)
    c.isFirstTime = false

proc updateIndividualBlock(self: var CircuitSystem, component: BaseCircuitComponent, chunkPos: BlockPos, pos: BlockPos, region: BlockSource) {.impl: "circuitsystem_updateIndividualBlock".} =
  let strength = component.getStrength()
  Block.mBlocks[region.getBlockID(pos).value].onRedstoneUpdate(region, pos, strength, component.isFirstTime)
  component.isFirstTime = false

proc createComponent(self: var CircuitSystem, pos: BlockPos, direction: int8, component: BaseCircuitComponent): BaseCircuitComponent {.impl: "circuitsystem_createComponent".} =
  component.setDirection(direction)
  if self.lockGraph:
    return nil
  self.sceneGraph.add(pos, component)
  self.sceneGraph.getFromPendingAdd(pos)

proc removeComponents(self: var CircuitSystem, pos: BlockPos) {.impl: "circuitsystem_removeComponents".} =
  if not self.lockGraph:
    let component = self.sceneGraph.getBaseComponent(pos)
    self.sceneGraph.remove(pos, component)

proc setStrength(self: var CircuitSystem, pos: BlockPos, strength: int32) {.impl: "circuitsystem_setStrength".} =
  let component = self.sceneGraph.getBaseComponent(pos)
  if not component.isNil:
    component.setStrength(strength)

proc getStrength(self: var CircuitSystem, pos: BlockPos): int32 {.impl: "circuitsystem_getStrength".} =
  let component = self.sceneGraph.getBaseComponent(pos)
  if component.isNil:
    return 0
  component.getStrength()

proc getDirection(self: var CircuitSystem, pos: BlockPos): int32 {.impl: "circuitsystem_getDirection".} =
  let component = self.sceneGraph.getBaseComponent(pos)
  if component.isNil:
    return 6
  int32(cast[int8](component.getDirection() and 0xff))

proc hasDirectPower(self: var CircuitSystem, pos: BlockPos): bool {.impl: "circuitsystem_hasDirectPower".} =
  let component = self.sceneGraph.getBaseComponent(pos)
  if component.isNil:
    return false
  component.hasDirectPower()

proc isAvailableAt(self: var CircuitSystem, pos: BlockPos): bool {.impl: "circuitsystem_isAvailableAt".} =
  not self.sceneGraph.getBaseComponent(pos).isNil

proc invalidatePos(self: var CircuitSystem, pos: BlockPos) {.impl: "circuitsystem_invalidatePos".} =
  if not self.lockGraph:
    self.sceneGraph.invalidatePos(pos)

proc getChunkPos(self: var CircuitSystem, region: BlockSource, pos: BlockPos): BlockPos {.impl: "circuitsystem_getChunkPos".} =
  let chunk = region.getChunkAt(pos)
  construct(result, chunk.getPosition(), 0)
