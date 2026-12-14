import api
import game/world/tickstats
import platform/hudinfo
from std/math import floor, sqrt
import core/util/coreutiltext

const
  colorMark = "\xc2\xa7"
  terrainLayerNames = ["Opaque", "EndPortal", "OpaqueSeasons", "DoubleSide", "Alpha", "AlphaSingleSide",
    "AlphaSeasons", "Blend", "Water", "WaterStencil", "Far", "FarSeasons", "FarSeasonsAlpha", "Count"]

func terrainLayerString(layer: int32): string =
  if layer >= 0 and layer < int32(terrainLayerNames.len):
    terrainLayerNames[layer]
  else:
    "Unknown Terrain Layer"

proc construct(self: HudDebugOverlayRenderer) {.impl: "huddebugoverlayrenderer_construct".} =
  self.material = newMceMaterialPtr(MceRenderMaterialGroup.common, "debug_texture")

proc destruct(self: HudDebugOverlayRenderer) {.impl: "huddebugoverlayrenderer_destruct".} = discard

proc clone(self: HudDebugOverlayRenderer): UICustomRenderer {.impl: "huddebugoverlayrenderer_clone".} = newHudDebugOverlayRenderer()

func xyz(pos: Vec3): string =
  formatFixed(pos.x, 3) & " / " & formatFixed(pos.y, 5) & " / " & formatFixed(pos.z, 3)

proc trafficTotals(handler: NetworkHandler): TrafficTotals =
  if handler == nil:
    return
  result = handler.localTraffic
  for connection in handler.connections:
    let peer = connection.compressedPeer
    if peer != nil:
      result.sent += peer.traffic.sent
      result.sentRaw += peer.traffic.sentRaw
      result.received += peer.traffic.received
      result.receivedRaw += peer.traffic.receivedRaw

func transferRate(compressed, raw: int64, seconds: float64): string =
  let wire = float64(max(0'i64, compressed))
  let plain = float64(max(0'i64, raw))
  let percent = if plain > 0: int(wire * 100 / plain + 0.5) else: 0
  let divisor = 1024 * seconds
  formatFixed(wire / divisor, 1) & "/" & formatFixed(plain / divisor, 1) & " KB/s (" & $percent & "%)"

proc sampleRates(self: HudDebugOverlayRenderer, client: ClientInstance, camera: LevelRendererPlayer) =
  let now = getTimeS()
  let elapsed = now - self.sampleStart
  if self.sampleStart > 0 and elapsed >= 0 and elapsed < 1:
    return
  let traffic = trafficTotals(client.getServerData().getNetworkHandler())
  let rebuilds = if camera != nil and camera.levelBuilder != nil: camera.levelBuilder.totalRebuilds else: 0'i64
  if self.sampleStart > 0 and elapsed >= 1 and elapsed < 3:
    let old = self.previousTraffic
    self.sentRate = transferRate(traffic.sent - old.sent, traffic.sentRaw - old.sentRaw, elapsed)
    self.receivedRate = transferRate(traffic.received - old.received, traffic.receivedRaw - old.receivedRaw, elapsed)
    self.rebuildRate = float64(max(0'i64, rebuilds - self.previousRebuilds)) / elapsed
  else:
    self.sentRate = "..."
    self.receivedRate = "..."
    self.rebuildRate = 0
  self.previousTraffic = traffic
  self.previousRebuilds = rebuilds
  self.sampleStart = now
  self.sampleHardware(client)

func entityTicks(ticks: TickCounts): string =
  $ticks.players & " Players, " & $ticks.monsters & " Monsters, " & $ticks.animals &
    " Animals, " & $ticks.villagers & " Villagers, " & $ticks.other & " Other"

proc updateDebugLines(self: HudDebugOverlayRenderer, client: ClientInstance, player: LocalPlayer) =
  const directions = ["south (Towards positive Z)", "west (Towards negative X)",
                      "north (Towards negative Z)", "east (Towards positive X)"]
  let level = client.getLevel()
  let pos = player.getPos()
  let feet = Vec3(x: pos.x, y: player.aabb.min.y, z: pos.z)
  let cell = initBlockPos(feet)
  let rotation = player.getRotation()
  let facing = int(floor(rotation.y / 90.0 + 0.5)) and 3
  let mode = if player.isCreative(): "Creative" elif player.isSurvival(): "Survival" else: "Adventure"
  let connection = if client.getServerData().isOnlineClient(): "online" else: "offline"
  let ticks = level.getTime()
  let v = player.velocity
  let renderer = client.getLevelRenderer()
  let camera = if renderer != nil: renderer.getLevelRendererPlayer() else: nil
  self.sampleRates(client, camera)
  self.lines.setLen(0)
  template line(text: string) = self.lines.add(text)
  line(I18n.get("resourcePack.vanilla.name") & " " & Common.getGameVersionString())
  line("Mode: " & mode & " (" & connection & ")")
  line("XYZ: " & xyz(feet))
  line("Camera XYZ: " & (if camera == nil: "N/A" else: xyz(camera.cameraPos)))
  line("Camera Target XYZ: " & (if camera == nil: "N/A" else: xyz(camera.cameraTargetPos)))
  line("Player Forward Ref XYZ: " & xyz(player.getViewVector(1'f32)))
  line("Camera Forward XYZ: " & (if camera == nil: "N/A" else: xyz(camera.cameraForward)))
  line("Block: " & $cell.x & " " & $cell.y & " " & $cell.z)
  line("Chunk: " & $(cell.x and 15) & " " & $(cell.y and 15) & " " & $(cell.z and 15) &
    " in " & $(cell.x shr 4) & " " & $(cell.y shr 4) & " " & $(cell.z shr 4))
  line("Facing: " & directions[facing] & " (" & formatFixed(rotation.y, 1) & " / " & formatFixed(rotation.x, 1) & ")")
  line("Speed: " & formatFixed(20.0 * sqrt(v.x * v.x + v.y * v.y + v.z * v.z), 2) & " m/s")
  var dirty, allocated, meshes: int
  if camera != nil:
    for slot in camera.viewChunks:
      let chunk = slot.value
      if chunk != nil:
        inc allocated
        if chunk.isMeshValid(): inc meshes
        if int32(chunk.buildState) == 0: inc dirty
  line("Render Chunks: " & $meshes & " / " & $allocated)
  let region = player.region
  var biomeName = "N/A"
  var lighting = "N/A"
  if region != nil and region.getChunkAt(cell) != nil:
    let biome = region.getBiome(cell)
    if biome != nil:
      biomeName = biome.name
    let light = region.getLightColor(cell, Brightness.MIN)
    lighting = $max(light.sky.value, light.blk.value) & " (" & $light.sky.value & " sky, " & $light.blk.value & " block)"
  line("Biome: " & biomeName)
  line("Light: " & lighting)
  line("Difficulty: " & $int32(level.getDifficulty()) & " (Day " & $(ticks div 24000) & ")")
  line("Time of Day: " & $(ticks mod 24000) & " Time in Moon Month: " & $(ticks mod 192000))
  line("Frame time: " & (if self.fps > 0: formatFixed(1000.0 / self.fps, 6) & " ms" else: "..."))
  line("Frame rate: " & (if self.fps > 0: formatFixed(self.fps, 6) & " fps" else: "..."))
  line("Chunk rebuilds: " & $int(self.rebuildRate + 0.5) & "/s, dirty: " & $dirty)
  let local = level.readCounts()
  var serverChunks = "N/A"
  var serverEntities = "N/A"
  if client.getMinecraftGame().isHostingLocalDedicatedServer():
    let server = client.getLocalServerLevel()
    if server != nil:
      let counts = server.readCounts()
      serverChunks = $counts.chunks
      serverEntities = entityTicks(counts)
  line("Server Chunks Ticked: " & serverChunks)
  line("Client Chunks Ticked: " & $local.chunks)
  line("Server Entity Ticks: " & serverEntities)
  line("Client Entity Ticks: " & entityTicks(local))
  line("Sent (zip/raw): " & self.sentRate)
  line("Received (zip/raw): " & self.receivedRate)

proc render(self: HudDebugOverlayRenderer, client: ClientInstance, owner: UIControl, pass: int32, renderAabb: var RectangleArea) {.impl: "huddebugoverlayrenderer_render".} =
  if not Options.mOptions[OptionID.debugMenu].getBool() or client.getOptions().getHideGui():
    self.frameStart = 0
    return
  let player = client.getLocalPlayer()
  if player == nil or client.getLevel() == nil:
    return
  let now = getTimeS()
  if self.frameStart == 0 or now < self.frameStart or now - self.frameStart > 2:
    self.frameStart = now
    self.frames = 0
    self.fps = 0
    self.refreshedAt = 0
    self.sampleStart = 0
  elif now - self.frameStart >= 0.5:
    self.fps = float64(self.frames) / (now - self.frameStart)
    self.frameStart = now
    self.frames = 0
  inc self.frames
  let font = client.getFont()
  if now - self.refreshedAt >= 0.1 or self.lines.len == 0:
    self.updateDebugLines(client, player)
    self.refreshedAt = now
  let guiScale = GuiData.getGuiScale()
  if guiScale <= 0: return
  let width = int(client.getUIWidth())
  let height = int(client.getUIHeight())
  const pixels = when defined(android): 4 else: 2
  const margin = 4
  let scale = float32(pixels) / guiScale
  var matrix = MatrixStack.World.push()
  let top = matrix.deref()
  for i in 0 .. 11:
    top.m[i] *= scale
  let x = float32(margin) / float32(pixels)
  let right = float32(width - margin) / float32(pixels)
  for i, line in self.lines:
    font.drawShadow(line, x, x + float32(i * 10), Color.WHITE, false, nil)
  for i, line in self.hardwareLines:
    if line.len > 0:
      let start = right - float32(font.getLineLength(line, 1'f32, false))
      font.drawShadow(line, start, x + float32(i * 10), Color.WHITE, false, nil)
  matrix.destruct()
  renderAabb.set(0, 0, float32(width) / guiScale, float32(height) / guiScale)

proc renderWorkerPoolOverlay(self: HudDebugOverlayRenderer, client: ClientInstance) {.impl: "huddebugoverlayrenderer_renderWorkerPoolOverlay".} =
  let font = client.getFont()
  let scheduler = Scheduler.singleton()
  let count = scheduler.pools.len
  if count == 0:
    return
  var y = 20'f32
  var index = 0
  while true:
    let pool = scheduler.pools[index]
    var text = "Workers for: " & pool.name & "\n"
    var lines = pool[].size() + 1
    for worker in pool.workers:
      var code = if worker.isIdle(): "4" else: "3"
      if not pool.async:
        if Scheduler.isStarved():
          code = "5"
      text.add("    " & colorMark & code & worker.getName() & " JOB: " & $cast[uint32](worker.getApproximateJobSize()) &
        " CBS: " & $cast[uint32](worker.getApproximateCallbackSize()) & " PQS: " & $cast[uint32](worker.getLocalJobPriorityQueueSize()) & "\n")
      if not pool.async:
        text.add("    Starved Frames: " & $Scheduler.singleton()[].getNumberOfStarvedFrames() & "\n")
        lines = lines + 1
    font.draw(text, 10'f32, y, Color.WHITE, false, nil, -1'i32)
    let lineHeight = font.getWrapHeight()
    inc index
    if index == count:
      break
    y = (y + 2'f32) + lineHeight * float32(float64(cast[uint32](lines)))

proc renderRenderChunkOverlay(self: HudDebugOverlayRenderer, font: Font, camera: var LevelRendererCamera) {.impl: "huddebugoverlayrenderer_renderRenderChunkOverlay".} =
  let bounds = addr camera.viewBounds
  let half = 0.5'f32
  var text = "ViewArea: \n"
  text.add("   Bounds Center: " & formatG(float64(float32(bounds.max.x +% bounds.min.x) * half)) & ", " &
    formatG(float64(float32(bounds.max.y +% bounds.min.y) * half)) & ", " &
    formatG(float64(float32(bounds.max.z +% bounds.min.z) * half)) & "\n")
  text.add("   Bounds Radius: " & $((bounds.side *% bounds.dim.x) div 2) & "\n")
  text.add("   Bounds Area: " & $bounds.area & "\n")
  text.add("   Bounds Volume: " & $bounds.volume & "\n")
  text.add("View Distance: " & $camera.viewRadius & "\n")
  text.add("Camera: \n")
  text.add("   Under Lava: " & $int(ord(camera.underLava)) & "\n")
  text.add("   Under Liquid: " & $int(ord(camera.underLiquid)) & "\n")
  text.add("   Under Water: " & $int(ord(camera.underWater)) & "\n")
  for layer in 0'i32 .. 12'i32:
    text.add(colorMark & "4 Layer:" & colorMark & "1 " & terrainLayerString(layer) & colorMark & "2 Size:" &
      colorMark & "2 " & $int32(camera.renderQueues[layer].len) & "\n")
  text.add(colorMark & "f Allocated Chunks: " & $cast[uint32](camera.getAllocatedChunks()) & "\n")
  text.add(colorMark & "f Valid RenderChunk Meshes: " & $cast[uint32](camera.getRenderChunkMeshCount()) & "\n")
  let megabytes = float32(float64(cast[uint32](camera.getMeshSizeInBytes()))) * cast[float32](0x35800000'u32)
  text.add(colorMark & "f Valid RenderChunk Mesh Size (MB): " & formatG(float64(megabytes)) & "\n")
  text.add(colorMark & "f Deferred Build Pool Size: " & $int32(camera.levelBuilder.chunkBuilders.len) & "\n")
  text.add(colorMark & "f Deferred Sort Pool Size: " & $int32(camera.sorterPool.len) & "\n")
  text.add("\n")
  font.draw(text, 10'f32, 20'f32, Color.WHITE, false, nil, -1'i32)
