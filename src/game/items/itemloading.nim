import api
import game/worldgen/worldgentypes

const previewBrightness = [0.7058823704719543'f32, 0.8627451658248901'f32, 1'f32, 0.529411792755127'f32]

func truncI(f: float32): int32 =
  if f >= -2147483648.0'f32 and f < 2147483648.0'f32: ftoi(f) else: low(int32)

func differs(a, b: float32): bool {.inline.} =
  a < b or a > b

proc renderMapChunk(T: typedesc[GlobalScope], source: BiomeSource, pixels: Buffer_span_unsigned_int, scale: uint32, origin: BlockPos,
    bounds: MapItemSavedDataChunkBounds) {.impl: "map_renderChunk".} =
  let s = cast[int32](scale)
  let step = float32(s shl 7) * 0.0078125'f32
  let baseX = float32((origin.x div s -% 0x40) *% s)
  let baseZ = float32((origin.z div s -% 0x40) *% s)
  let box = BoundingBox(
    x0: truncI(float32(bounds.minX -% 1) * step + baseX), y0: origin.y,
    z0: truncI(float32(bounds.minY -% 1) * step + baseZ),
    x1: truncI(float32(bounds.maxX +% 1) * step + baseX), y1: origin.y,
    z1: truncI(float32(bounds.maxY +% 1) * step + baseZ))
  let area = source.getBiomeArea(box, scale)
  let rows = bounds.maxY -% bounds.minY
  if rows == 0:
    return
  let width = cast[int32](area.width)
  let empty = Color.NIL
  let sea = Color.ORANGE
  var rowStart = 0
  var z = 0'i32
  while true:
    if bounds.maxX != bounds.minX:
      let oddRow = ((z +% 1) and 1) != 0
      let waveIndex = int(cast[uint32](truncI(float32(float64(cast[uint32](z +% 1))) * Math.mSinScale)) and 0xffff'u32)
      var x = 1'i32
      var index = rowStart
      while true:
        let north = z *% width +% x
        let middle = (z +% 1) *% width +% x
        let south = (z +% 2) *% width +% x
        var wet = 8'i32
        for at in [north - 1, south - 1, middle - 1, north + 1, south + 1, middle + 1, north, south]:
          if not (0'f32 > area.biomes[at].depth):
            wet = wet - 1
        var level: uint32
        var r, g, b, a: float32
        if 0'f32 > area.biomes[middle].depth:
          if not oddRow and wet >= 8:
            let phase = ((cast[uint32](truncI(Math.mSin[waveIndex] * 7'f32)) + cast[uint32](x)) shr 3) mod 5
            level = if phase == 3: 1'u32 elif phase == 4: 0'u32 else: phase
            r = sea.r
            g = sea.g
            b = sea.b
            a = sea.a
          elif wet > 7:
            level = 3
            r = empty.r
            g = empty.g
            b = empty.b
            a = empty.a
          else:
            level = if wet > 5: 1'u32 elif wet > 3: 0'u32 elif wet < 2: 3'u32 else: 0'u32
            r = sea.r
            g = sea.g
            b = sea.b
            a = sea.a
        elif wet <= 0:
          level = 3
          r = empty.r
          g = empty.g
          b = empty.b
          a = empty.a
        else:
          level = if wet < 4: 3'u32 else: 1'u32
          r = 0.40000003576278687'f32
          g = 0.2980392277240753'f32
          b = 0.20000001788139343'f32
          a = 0'f32
        if differs(empty.a, a) or differs(empty.r, r) or differs(empty.g, g) or differs(empty.b, b):
          let mult = if level > 3: 0.8627451658248901'f32 else: previewBrightness[level]
          pixels.data[index] = cast[uint32](Color(r: r * mult, g: g * mult, b: b * mult, a: 1'f32).toABGR())
        let more = (bounds.minX -% bounds.maxX) +% x +% 1 != 1
        x = x +% 1
        index = index + 1
        if not more:
          break

    rowStart = rowStart + int(rows)
    z = z +% 1
    if z == rows:
      break

proc loadBlock(T: typedesc[GlobalScope], name: string, blocks: var SortedSet[Unowned[Block]]) {.impl: "itemloading_loadBlock".} =
  let blk = Block.lookupByName(name, true)
  if blk != nil:
    blocks.incl(unowned(blk))

proc loadItem(T: typedesc[GlobalScope], name: string, items: var SortedSet[Unowned[Item]]) {.impl: "itemloading_loadItem".} =
  let item = Item.lookupByName(name, true)
  if item != nil:
    items.incl(unowned(item))

proc foodSaturationFromString(T: typedesc[GlobalScope], name: string): float32 {.impl: "itemloading_foodSaturationFromString".} =
  case Util.toLower(name)
  of "poor": FoodConstants.FOOD_SATURATION_POOR
  of "low": FoodConstants.FOOD_SATURATION_LOW
  of "normal": FoodConstants.FOOD_SATURATION_NORMAL
  of "good": FoodConstants.FOOD_SATURATION_GOOD
  of "max": FoodConstants.FOOD_SATURATION_MAX
  of "supernatural": FoodConstants.FOOD_SATURATION_SUPERNATURAL
  else: FoodConstants.FOOD_SATURATION_NORMAL

proc findKnotAt(T: typedesc[GlobalScope], region: BlockSource, pos: BlockPos): Entity {.impl: "itemloading_findKnotAt".} =
  let box = initAABB(float32(pos.x) + -1.0'f32, float32(pos.y) + -1.0'f32, -1.0'f32 + float32(pos.z),
    float32(pos.x) + 1.0'f32, float32(pos.y) + 1.0'f32, float32(pos.z) + 1.0'f32)
  let found = region.getEntities(nil, box)
  var i = 0
  while i < found[].len:
    let e = found[][i]
    if e.getEntityTypeId() == 0x400058:
      let p = e.getPos()
      let at = initVec3(pos)
      if zfEq(p.x, at.x) and zfEq(p.y, at.y) and zfEq(p.z, at.z):
        return found[][i]
    inc i
  nil

proc createAndAddKnot(T: typedesc[GlobalScope], region: BlockSource, pos: BlockPos): Entity {.impl: "itemloading_createAndAddKnot".} =
  let at = initVec3(pos)
  let spawned = EntityFactory.createSpawnedEntity(initEntityDefinitionIdentifier(EntityType(0x400058)), nil,
    Vec3(x: at.x + 0.5'f32, y: at.y + 0.5'f32, z: 0.5'f32 + at.z), Vec2.ZERO)
  if spawned == nil:
    return nil
  discard region.getLevel().addEntity(region, spawned)
  spawned
