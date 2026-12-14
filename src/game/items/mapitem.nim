import api, itemutil
import game/worldgen/worldgentypes

proc construct(self: MapItem) {.impl: "mapitem_construct".} =
  construct(ComplexItem(self), "map", 0x66)
  self.uvItem = TextureAtlasItem()
  discard Item_setStackedByData(self, true)

proc getSavedData(T: typedesc[MapItem], inst: ItemInstance, level: Level): MapItemSavedData {.impl: "mapitem_getSavedData".} =
  level.getMapSavedData(MapItem.getMapId(inst))

proc getMapId(T: typedesc[MapItem], inst: ItemInstance): EntityUniqueID {.impl: "mapitem_getMapId".} =
  if inst.hasUserData():
    if inst.getUserData().contains(MapItem.TAG_MAP_UUID):
      let text = inst.getUserData().getString(MapItem.TAG_MAP_UUID)
      var parsed = -1'i64
      if Util.toInt(text, parsed) == 0:
        return EntityUniqueID(id: parsed)
  EntityUniqueID(id: -1'i64)

proc getSavedData(T: typedesc[MapItem], id: EntityUniqueID, level: Level): MapItemSavedData {.impl: "mapitem_getSavedDataV2".} =
  level.getMapSavedData(id)

proc update(self: MapItem, level: Level, entity: Entity, data: MapItemSavedData) {.impl: "mapitem_update".} =
  if int32(entity.getDimensionId()) != data.unk18:
    return
  if not entity.hasCategory(EntityCategory(1)):
    return
  let scale = 1'i32 shl (cast[uint8](data.scale) and 0x1f)
  let tracked = data.getTrackedMapEntity(entity)

  tracked.unk18 = tracked.unk18 + 1
  let region = entity.getRegion()
  let origin = BlockPos(x: data.origin.x, y: int32(entity.getRegion().maxHeight), z: data.origin.z)
  MapItem.sampleMapData(region, scale, origin, initBlockPos(entity.getPos()), 0x80, 0x80, nil, data, tracked)

proc sampleMapData(T: typedesc[MapItem], region: BlockSource, scale: int32, a2: BlockPos, a3: BlockPos, a4: int32, a5: int32, samples: ptr seq[MapSample], data: MapItemSavedData, tracked: MapItemSavedDataTrackedMapEntity) {.impl: "mapitem_sampleMapData".} =
  template same(a, b: float32): bool = not (a < b or a > b)
  const brightness = [0.7058823704719543'f32, 0.8627451658248901'f32, 1.0'f32]
  var radius = 0x80'i32 div scale
  let ceiling = region.getDimension2().hasCeiling()
  let centerY = a3.y
  var centerX = (a3.x - a2.x) div scale
  var centerZ = (a3.z - a2.z) div scale
  if ceiling:
    radius = radius div 2
  var counts = newSeqOfCap[(MapSample, int32)](15)
  let halfWidth = a4 div 2
  centerX = centerX + halfWidth
  var x0 = centerX - radius + 1
  if x0 < 0:
    x0 = 0
  if centerX - radius >= a4 - 1:
    x0 = a4 - 1
  var x1 = 0'i32
  if centerX + radius >= 0:
    x1 = centerX + radius
  if centerX + radius > a4:
    x1 = a4
  if x0 >= x1:
    return
  let halfHeight = a5 div 2
  centerZ = centerZ + halfHeight
  var z0 = -1'i32
  if centerZ - radius - 1 > -2:
    z0 = centerZ - radius - 1
  if centerZ - radius > a5:
    z0 = a5 - 1
  var z1 = 0'i32
  if centerZ + radius >= 0:
    z1 = centerZ + radius
  if centerZ + radius > a5:
    z1 = a5
  let innerSq = (radius - 2) * (radius - 2)
  let slopeDiv = float32(scale + 4)
  let cells = scale * scale
  let radiusSq = radius * radius
  let noRows = z0 >= z1
  var changed = false
  var x = x0
  while true:
    block column:
      if tracked != nil:
        let skip = (not changed) and ((tracked.unk18 xor x) and 0xf) != 0
        if not skip:
          changed = false
        if skip or noRows:
          break column
      elif noRows:
        changed = false
        break column
      let dxSq = (x - centerX) * (x - centerX)
      let relX = x - halfWidth
      var prevHeight = 0.0'f32
      var hadPrev = false
      changed = false
      var z = z0
      while true:
        block cell:
          if z >= a5 or x >= a4 or x < 0 or z < -1:
            break cell
          let wz = (z - halfHeight + a2.z div scale) * scale
          let wx = (a2.x div scale + relX) * scale
          if region.getChunkSource().getAvailableChunkAt(BlockPos(x: wx, y: centerY, z: wz)) == nil:
            break cell
          counts.setLen(0)
          var heightWord = cast[uint16](region.maxHeight)
          var cur = 0.0'f32
          var depth = 0'i32
          var sampled = false
          if ceiling:
            let h = wz *% 0x389bf'i32 +% wx
            if (((h *% 0x1dd6751'i32 +% 0xb'i32) *% h) and 0x100000) == 0:
              counts.add((MapSample(color: Block.mDirt.getMapColor(), blockId: Block.mDirt.blockId.value, blockData: 0, height: 0), 10'i32))
            else:
              counts.add((MapSample(color: Block.mStone.getMapColor(), blockId: Block.mStone.blockId.value, blockData: 0, height: 0), 100'i32))
            cur = 100.0'f32
          else:
            var dx = 0'i32
            while dx < scale:
              var dz = 0'i32
              while dz < scale:
                block sub:
                  let spot = BlockPos(x: wx + dx, y: 0, z: wz + dz)
                  let chunk = region.getChunkSource().getAvailableChunkAt(spot)
                  if chunk == nil:
                    break sub
                  let top = int32(chunk.getHeightmap(initChunkBlockPos(spot))) + 1
                  let rain = chunk.getTopRainBlockPos(initChunkBlockPos(spot)).y
                  let highest = if top < rain: rain else: top
                  var h16 = cast[int16](uint16(highest and 0xffff))
                  if highest >= a2.y:
                    h16 = cast[int16](uint16(a2.y and 0xffff))
                  heightWord = cast[uint16](h16)
                  var fb = FullBlock.AIR
                  var color = Color.NIL
                  if int32(h16) >= 2:
                    var y = int32(cast[int16](uint16((if highest > a2.y: a2.y else: highest) and 0xffff)))
                    while true:
                      let below = y - 1
                      h16 = cast[int16](uint16(below and 0xffff))
                      heightWord = cast[uint16](h16)

                      let at = BlockPos(x: wx, y: below, z: wz)
                      fb = region.getBlockAndData(at)
                      color = fb.getBlock().getMapColor(region, at)
                      if same(color.r, Color.NIL.r) and same(Color.NIL.g, color.g) and same(Color.NIL.b, color.b):
                        if y >= 2 and same(Color.NIL.a, color.a):
                          y = below
                          continue
                        if y < 2:
                          break
                      elif h16 <= 0:
                        break
                      if fb.getBlock().getMaterial().isLiquid():
                        var d = below - 1
                        depth = depth + 1
                        while true:
                          let under = region.getBlockAndData(BlockPos(x: wx + dx, y: d, z: wz + dz)).getBlock()
                          if d < 2:
                            break
                          let liquid = under.getMaterial().isLiquid()
                          d = d - 1
                          if not liquid:
                            break
                          depth = depth + 1
                      break
                  let word = uint16(fb.id.value) or (uint16(fb.data) shl 8)
                  var slot = -1
                  for i in 0 ..< counts.len:
                    let known = counts[i][0]
                    if same(color.r, known.color.r) and same(color.g, known.color.g) and same(color.b, known.color.b) and
                        same(color.a, known.color.a) and (uint16(known.blockId) or (uint16(known.blockData) shl 8)) == word:
                      slot = i
                      break
                  if slot < 0:
                    counts.add((MapSample(color: color, blockId: fb.id.value, blockData: fb.data, height: 0), 0'i32))
                    slot = counts.high
                  cur = cur + float32(int32(h16) div cells)
                  counts[slot][1] = counts[slot][1] + 1
                  sampled = true
                dz = dz + 1
              dx = dx + 1
          let depthAvg = depth div cells
          let base = if hadPrev: prevHeight else: cur
          let slope = (cur - base) * 4.0'f32 / slopeDiv
          let parity = (z + x) and 1
          let shade = (float32(parity) + -0.5'f32) * 0.4000000059604645'f32 + slope
          var level = int32(shade > 0.6000000238418579'f32) + 1
          if not (shade >= -0.6000000238418579'f32):
            level = 0
          var best = MapSample()
          var bestCount = 0'i32
          for entry in counts:
            if entry[1] > bestCount:
              best = entry[0]
              bestCount = entry[1]
          let water = FullBlock(id: BlockID(value: best.blockId), data: best.blockData).getBlock().getMaterial().isType(MaterialType(5))
          let distSq = (z - centerZ) * (z - centerZ) + dxSq
          if water:
            let f = float32(parity) * 0.20000000298023224'f32 + float32(depthAvg) * 0.10000000149011612'f32
            level = 1 + int32(not (f >= 0.5'f32))
            if f > 0.8999999761581421'f32:
              level = 0
          let outer = cast[uint32](innerSq) < cast[uint32](distSq)
          if z >= 0 and cast[uint32](distSq) < cast[uint32](radiusSq) and not (outer and parity == 0):
            let mult = brightness[level]
            best.color.r = best.color.r * mult
            best.color.g = best.color.g * mult
            best.color.b = mult * best.color.b
            best.color.a = 1.0'f32
            let index = z * a4 + x
            var unchanged = false
            if data != nil:
              let old = data.pixels[index]
              let k = 0.003921568859368563'f32
              let oldColor = Color(r: float32(old and 0xff) * k, g: float32((old shr 8) and 0xff) * k,
                b: float32((old shr 16) and 0xff) * k, a: float32(old shr 24) * k)
              unchanged = oldColor.toABGR() == best.color.toABGR()
            if not unchanged:
              if samples != nil:
                best.height = heightWord
                samples[][index] = best
              changed = true
              if data != nil:
                data.pixels[index] = cast[uint32](best.color.toABGR())
                data.setDirty(x, z)
          hadPrev = sampled
          prevHeight = cur
        z = z + 1
        if not (z < z1):
          break
    x = x + 1
    if not (x < x1):
      break

proc update(self: MapItem, region: BlockSource, pos: BlockPos, data: MapItemSavedData) {.impl: "mapitem_updateV2".} =
  let tracked = data.getTrackedMapEntity(pos, region)
  if tracked != nil:
    tracked.unk18 = tracked.unk18 + 1

proc inventoryTick(self: MapItem, inst: var ItemInstance, level: Level, owner: Entity, slot: int32, selected: bool) {.impl: "mapitem_inventoryTick".} =
  let id = MapItem.getMapId(inst)
  if not level.isClientSide():
    if id.id == -1'i64:
      let made = level.createMapSavedData(EntityUniqueID(id: -1'i64))
      made.scale = cast[int8](uint8(MapConstants.DEFAULT_SCALE and 0xff))
      made.setOrigin(owner.getPos(), int32(made.scale))
      made.unk18 = int32(owner.getDimensionId())
      made.dirty = true
      MapItem.setItemInstanceInfo(inst, made)

    if level.doesMapExist(id):
      let data = MapItem.getSavedData(inst, level)
      data.tickCarriedBy(owner, inst)
      if selected:
        self.update(level, owner, data)
  else:
    if not level.doesMapExist(id):
      if level.isClientSide():
        level.requestMapInfo(id)

proc setItemInstanceInfo(T: typedesc[MapItem], inst: var ItemInstance, data: MapItemSavedData) {.impl: "mapitem_setItemInstanceInfo".} =
  if not inst.hasUserData():
    inst.setUserData(newCompoundTag())
  inst.getUserData().putString(MapItem.TAG_MAP_UUID, data.id)

proc blockTick(self: MapItem, inst: var ItemInstance, region: BlockSource, pos: BlockPos) {.impl: "mapitem_blockTick".} =
  let id = MapItem.getMapId(inst)
  let level = region.getLevel2()
  if not level.isClientSide():
    if level.doesMapExist(id):
      let data = level.getMapSavedData(id)
      data.tickByBlock(pos, region)
      let tracked = data.getTrackedMapEntity(pos, region)
      if tracked != nil:
        tracked.unk18 = tracked.unk18 + 1
  else:
    if not level.doesMapExist(id):
      if level.isClientSide():
        level.requestMapInfo(id)

proc getUpdatePacket(self: MapItem, inst: ItemInstance, level: Level, entity: Entity): Packet {.impl: "mapitem_getUpdatePacket".} =
  let id = MapItem.getMapId(inst)
  if not level.doesMapExist(id):
    return nil
  MapItem.getSavedData(inst, level).getUpdatePacket(inst, level, entity)

proc onCraftedBy(self: MapItem, inst: var ItemInstance, level: Level, player: Player) {.impl: "mapitem_onCraftedBy".} =
  let data = MapItem.getSavedData(inst, level)
  if not inst.hasUserData():
    return
  if not inst.getUserData().getBoolean(MapItem.TAG_MAP_SCALING):
    return
  if not level.doesMapExist(data.getParentMapId()):
    return
  let parent = level.getMapSavedData(data.getParentMapId())
  var scale = int32(data.scale) + 1
  if scale <= 0:
    scale = 0
  if int32(data.scale) >= MapConstants.MAX_SCALE:
    scale = MapConstants.MAX_SCALE
  parent.scale = cast[int8](uint8(scale and 0xff))
  parent.setOrigin(initVec3(data.origin), int32(parent.scale))
  parent.unk18 = data.unk18
  parent.dirty = true
  MapItem.setItemInstanceInfo(inst, parent)
  inst.getUserData().remove(MapItem.TAG_MAP_SCALING)

proc buildDescriptionName(self: MapItem, inst: ItemInstance): string {.impl: "mapitem_buildDescriptionName".} =
  let aux = cast[int16](uint16(inst.getAuxValue() and 0xffff))
  if aux == 4:
    return I18n.get("item.map.exploration.mansion.name")
  if aux == 3:
    return I18n.get("item.map.exploration.monument.name")

  Item_buildDescriptionName(self, inst) & " " & $inst.getUserData().getInt(MapItem.TAG_MAP_NAME_INDEX)

proc appendFormattedHovertext(self: MapItem, inst: ItemInstance, level: Level, text: var string, showCategory: bool) {.impl: "mapitem_appendFormattedHovertext".} =
  let id = MapItem.getMapId(inst)
  if cast[int16](uint16(inst.getAuxValue() and 0xffff)) >= 3:
    if inst.hasCustomHoverName():
      text.add(inst.getHoverName())
    else:
      text.add(inst.getName())
    return
  if not level.doesMapExist(id):
    text.add(I18n.get("map.toolTip.unkown"))
    return
  let data = level.getMapSavedData(MapItem.getMapId(inst))
  if inst.hasCustomHoverName():
    text.add(inst.getHoverName())
  else:
    text.add(Item_buildDescriptionName(self, inst) & " " & $inst.getUserData().getInt(MapItem.TAG_MAP_NAME_INDEX))
    text.add(Util.NEW_LINE)
    text.add(I18n.get("item.map.name") & " " & data.id)
  if not showCategory:
    return
  text.add(Util.NEW_LINE)
  let scale = data.scale
  let scaling = inst.getUserData().getBoolean(MapItem.TAG_MAP_SCALING)
  let markers = I18n.get("map.toolTip.displayMarkers") & ": "
  var shown: string
  if inst.hasUserData() and inst.getUserData().contains(MapItem.TAG_MAP_PLAYER_DISPLAY) and
      inst.getUserData().getBoolean(MapItem.TAG_MAP_PLAYER_DISPLAY):
    shown = formatGreen & I18n.get("gui.yes")
  else:
    shown = formatRed & I18n.get("gui.no")
  text.add(markers & shown & formatReset & Util.NEW_LINE)
  let step = ((int32(scaling) + int32(scale)) and 0xffff) - MapConstants.DEFAULT_SCALE
  text.add(I18n.get("map.toolTip.scaling", @[$(1'i32 shl (step and 0x1f))]))
  text.add(Util.NEW_LINE)
  text.add(I18n.get("map.toolTip.level", @[$cast[int16](uint16(step and 0xffff)), $(MapConstants.MAX_SCALE - MapConstants.DEFAULT_SCALE)]))

proc doesDisplayPlayerMarkers(T: typedesc[MapItem], inst: ItemInstance): bool {.impl: "mapitem_doesDisplayPlayerMarkers".} =
  if not inst.hasUserData():
    return false
  if not inst.getUserData().contains(MapItem.TAG_MAP_PLAYER_DISPLAY):
    return false
  inst.getUserData().getBoolean(MapItem.TAG_MAP_PLAYER_DISPLAY)

proc setMapNameIndex(T: typedesc[MapItem], inst: var ItemInstance, index: int32) {.impl: "mapitem_setMapNameIndex".} =
  if not inst.hasUserData():
    inst.setUserData(newCompoundTag())
  inst.getUserData().putInt(MapItem.TAG_MAP_NAME_INDEX, index)

proc serializeMapData(T: typedesc[MapItem], samples: seq[MapSample], output: var string) {.impl: "mapitem_serializeMapData".} =
  var firstIndex = initHashMap[uint32, int32]()
  output.add('"')
  var run = 0'i32
  var last = 0'u32
  for i in 0 ..< samples.len:
    var color = samples[i].color
    color.a = 0.0'f32
    let key = (uint32(samples[i].height) shl 24) or cast[uint32](color.toARGB())
    var fresh = false
    if key notin firstIndex:
      firstIndex[key] = int32(i)
      fresh = true

    if key == last:
      run = run + 1
      continue
    if run != 0:
      output.add('*')
      output.add($run)
    if i != 0:
      output.add(',')
    if fresh:
      var bytes = newString(4)
      bytes[0] = char(key and 0xff)
      bytes[1] = char((key shr 8) and 0xff)
      bytes[2] = char((key shr 16) and 0xff)
      bytes[3] = char((key shr 24) and 0xff)
      output.add(Util.base64_encode(bytes, true))

      output.setLen(output.len - 1)
      output.setLen(output.len - 1)
    else:
      output.add($firstIndex.getOrDefault(key))
    run = 0
    last = key
  if run != 0:
    output.add('*')
    output.add($run)
  output.add('"')

type
  PreviewDoneObj = object of RootObj

    level: Level
    mapId: EntityUniqueID

proc `=destroy`(done: PreviewDoneObj) =
  if done.level != nil:
    done.level.getMapSavedData(done.mapId).unk59 = false

proc scheduleMapChunkRendering(T: typedesc[MapItem], dimension: Dimension, data: MapItemSavedData, bounds: MapItemSavedDataChunkBounds, flag: RootRef) {.impl: "mapitem_scheduleMapChunkRendering".} =
  let count = (bounds.maxY -% bounds.minY) *% (bounds.maxX -% bounds.minX)
  var colors: ref seq[uint32]
  new(colors)
  colors[] = newSeq[uint32](int(cast[uint32](count)))
  let blocksPerPixel = cast[uint32](1'i32 shl (int32(data.scale) and 0x1f))
  let mapId = data.getMapId()
  let origin = data.origin
  let task = proc (): bool {.closure, raises: [].} =
    var span: Buffer_span_unsigned_int
    if colors[].len != 0:
      span.data = cast[ptr UncheckedArray[uint32]](addr colors[][0])
      span.dataEnd = cast[ptr uint32](cast[uint](span.data) + uint(colors[].len) * 4)
    GlobalScope.renderMapChunk(dimension.getBiomes()[].getLocal(), span, blocksPerPixel, origin, bounds)
    true
  let callback = proc () {.closure, raises: [].} =

    let held = flag
    discard held
    var span: Buffer_span_unsigned_int
    if colors[].len != 0:
      span.data = cast[ptr UncheckedArray[uint32]](addr colors[][0])
      span.dataEnd = cast[ptr uint32](cast[uint](span.data) + uint(colors[].len) * 4)
    dimension.getLevel().getMapSavedData(mapId).setMapSection(span, bounds)
  dimension.taskGroup.queue(task, callback, 2000, -1)

proc renderBiomePreviewMap(T: typedesc[MapItem], dimension: Dimension, data: MapItemSavedData) {.impl: "mapitem_renderBiomePreviewMap".} =
  let level = dimension.getLevel()
  if int32(dimension.getId()) != data.unk18:
    return
  var done: ref PreviewDoneObj
  new(done)
  done.level = level
  done.mapId = data.getMapId()
  for row in 0'i32 ..< 8:
    let z0 = row * 16
    var x0 = 0'i32
    while x0 != 0x80:
      let bounds = MapItemSavedDataChunkBounds(minX: x0, minY: z0, maxX: x0 + 16, maxY: z0 + 16)
      if data.isChunkAllEmpty(bounds):
        MapItem.scheduleMapChunkRendering(dimension, data, bounds, done)
      x0 = x0 + 16

proc setIcon(self: MapItem, name: string, index: int32): Item {.impl: "mapitem_setIcon".} =
  discard Item_setIcon(self, name, index)
  self.uvItem = Item.getTextureItem(name)[]
  self

proc getIcon(self: MapItem, aux: int32, frame: int32, inventory: bool): ptr TextureUVCoordinateSet {.impl: "mapitem_getIcon".} =
  firstUv(self.uvItem, aux)

proc destruct(self: MapItem) {.impl: "mapitem_destruct".} = ComplexItem_destruct(self)
