import api
import game/components/componentstypes
import core/util/jsontext

func hexToUInt(s: string): uint32 =
  var i = 0
  while i < s.len and s[i] in {' ', '\t', '\n', '\r', '\v', '\f'}: inc i
  var neg = false
  if i < s.len and s[i] in {'+', '-'}:
    neg = s[i] == '-'
    inc i
  if i + 1 < s.len and s[i] == '0' and s[i + 1] in {'x', 'X'}: i += 2
  var v = 0'u32
  var overflow = false
  while i < s.len:
    let c = s[i]
    var d: uint32
    if c in {'0' .. '9'}: d = uint32(ord(c) - ord('0'))
    elif c in {'a' .. 'f'}: d = uint32(ord(c) - ord('a') + 10)
    elif c in {'A' .. 'F'}: d = uint32(ord(c) - ord('A') + 10)
    else: break
    if v > (0xffffffff'u32 - d) div 16:
      overflow = true
    else:
      v = v * 16 + d
    inc i
  if overflow: 0xffffffff'u32
  elif neg: 0'u32 - v
  else: v

func sameColor(a, b: Color): bool =
  zfEq(a.r, b.r) and zfEq(a.g, b.g) and zfEq(a.b, b.b) and zfEq(a.a, b.a)

proc destruct(self: TextureAtlas) {.impl: "textureatlas_destruct".} =
  self.atlasTextureName = ""
  self.parsedNodes = @[]
  self.tiles = @[]
  self.items.clear()
  AppPlatformListener_destruct(self)

proc construct(self: TextureAtlas, location: ResourceLocation, resourcePackManager: ResourcePackManager, textureGroup: MceTextureGroup) {.impl: "textureatlas_construct".} =
  construct(AppPlatformListener(self), false)
  self.textureGroup = textureGroup
  self.resourcePackManager = resourcePackManager
  self.items = initHashMap[string, TextureAtlasItem](10)
  self.location = location
  construct(self.defaultItem, "", 0xff)
  self.tiles = @[]
  self.parsedNodes = @[]
  self.atlasTextureName = ""
  self.description.width = 0
  self.description.height = 0
  self.description.format = MceTextureFormat(0x1c)
  self.description.arraySize = 1
  self.description.isCubemap = false
  self.description.mipCount = 1
  self.description.sampleDescription = MceSampleDescription(count: 1, quality: 0)
  self.description.bindFlags = MceBindFlagsBit(0x28)
  self.description.unk24 = false
  self.unk90 = 0
  self.padSize = 0
  self.atlasFaceSize = Vec2()
  self.initListener(10.0)

proc tryAssignUVs(self: TextureAtlas, width: uint32, height: uint32, tiles: var seq[TextureAtlasTile]): bool {.impl: "textureatlas_tryAssignUVs".} =
  var y = cast[uint32](ashr(self.padSize, self.unk90 and 0x1f))
  if tiles.len != 0:
    let invHeight = 1.0'f32 / float32(float64(height))
    let invWidth = 1.0'f32 / float32(float64(width))
    var rowHeight = 0'u32
    var x = y
    for tile in tiles.mitems:
      let actualWidth = tile.getActualWidth()
      let actualHeight = tile.getActualHeight()
      let tileWidth = tile.getWidth()
      let side = min(tileWidth, tile.getHeight())
      let pad = ashr(self.padSize, self.unk90 and 0x1f)
      var rowMax = side + cast[uint32](pad * 2)
      if rowMax < rowHeight:
        rowMax = rowHeight
      if height < side + y + cast[uint32](pad):
        return false
      var uv: TextureUVCoordinateSet
      construct(uv, float32(float64(x)) * invWidth, float32(float64(y)) * invHeight,
        float32(float64(actualWidth + x)) * invWidth,
        float32(float64(min(actualWidth, actualHeight) + y)) * invHeight, uint16(width and 0xffff),
        uint16(height and 0xffff), tile.location, 1.0)
      for target in tile.uvs:
        target[] = uv
      let next = x + tileWidth + cast[uint32](pad * 2)
      x = cast[uint32](ashr(self.padSize, self.unk90 and 0x1f))
      var advance = rowMax
      rowHeight = 0
      if tileWidth + next + x < width:
        advance = 0
        x = next
        rowHeight = rowMax
      y = y + advance
  true

proc getPadSize(self: TextureAtlas): int32 {.impl: "textureatlas_getPadSize".} =
  ashr(self.padSize, self.unk90 and 0x1f)

func truncLow32(v: float32): int32 =
  if v != v or v >= 9223372036854775808.0'f32 or v < -9223372036854775808.0'f32: 0'i32
  else: cast[int32](uint32(cast[uint64](ftoi64(v)) and 0xffffffff'u64))

func trunc32(v: float32): int32 =
  if v != v or v >= 2147483648.0'f32 or v < -2147483648.0'f32: low(int32) else: ftoi(v)

proc samplePixel(dest: ptr UncheckedArray[uint8], u, v: float32, source: ptr MceImageBuffer, stride: uint32, maxX, maxY: int32) =
  let width = source[].getImageDescription().width
  let side = min(source[].getImageDescription().height, width)
  var x = truncLow32(float32(float64(width)) * u)
  var y = truncLow32(float32(float64(side)) * v)
  if x < 0:
    x = 0
  if maxX <= x:
    x = maxX
  if y < 0:
    y = 0
  if maxY <= y:
    y = maxY
  let offset = ((y *% cast[int32](width)) +% x) *% cast[int32](stride)
  let format = int32(source[].getImageDescription().format)
  if format == 0x74:
    let data = cast[ptr UncheckedArray[uint8]](source[].get(0))
    dest[0] = data[offset]
    dest[1] = data[offset + 1]
    dest[2] = data[offset + 2]
    dest[3] = 0xff
  elif format == 0x1c:
    let data = cast[ptr UncheckedArray[uint8]](source[].get(0))
    dest[0] = data[offset]
    dest[1] = data[offset + 1]
    dest[2] = data[offset + 2]
    dest[3] = data[offset + 3]

proc buildAtlas(self: TextureAtlas) {.impl: "textureatlas_buildAtlas".} =
  if self.textureGroup == nil:
    return
  let location = ResourceLocation(path: self.atlasTextureName)
  var pair: ptr TexturePair
  if self.textureGroup.isLoaded(location):
    pair = self.textureGroup.getTexturePair(location)
  else:
    let created = self.textureGroup.createEmptyTexture(location, self.description)
    created.destruct()
    pair = self.textureGroup.getTexturePair(location)
  pair.textureData.allocateStorage(self.description)
  const inv255 = 0.003921568859368563'f32
  let mipCount = self.description.mipCount
  var mip = 0'u32
  while mip != mipCount:
    let dest = pair.textureData.getImage(mip)
    let shift = self.unk90
    let pad = ashr(self.padSize, shift and 0x1f)
    if self.tiles.len != 0:
      let total = shift +% cast[int32](mip)
      let samples = 1'i32 shl (total and 0x1f)
      let inverse = 1.0'f32 / float32(samples)
      let weight = inverse * inverse
      let padF = float32(pad)
      let mipPad = -float32(ashr(pad, cast[int32](mip) and 0x1f))
      for tile in self.tiles.mitems:
        let source = tile.textureData[].getImage(0)
        let uv = tile.uvs[0]
        let overlay = tile.unkc
        let sourceWidth = source[].getImageDescription().width
        let side = min(source[].getImageDescription().height, sourceWidth)
        let maxX = cast[int32](sourceWidth - 1)
        let maxY = cast[int32](side - 1)
        let scale = if tile.unk2c: 2.0'f32 else: 1.0'f32
        let destWidth = dest[].getImageDescription().width
        let destHeight = dest[].getImageDescription().height
        let padU = padF / float32(int32(uv.texWidth))
        let startU = uv.u0 - padU
        let x0 = cast[uint32](truncLow32(float32(float64(destWidth)) * startU))
        let x1 = cast[uint32](truncLow32(float32(float64(destWidth)) *
          (startU + ((padU + padU) + (uv.u1 - uv.u0) * scale))))
        let padV = padF / float32(int32(uv.texHeight))
        let startV = uv.v0 - padV
        let y0 = cast[uint32](truncLow32(float32(float64(destHeight)) * startV))
        let y1 = cast[uint32](truncLow32(float32(float64(destHeight)) *
          (startV + ((padV + padV) + (uv.v1 - uv.v0) * scale))))
        let destStride = MceImageDescription.getStrideFromFormat(dest[].getImageDescription().format)
        let sourceStride = MceImageDescription.getStrideFromFormat(source[].getImageDescription().format)
        let scaledWidth = sourceWidth shr (cast[uint32](total) and 0x1f)
        let scaledSide = side shr (cast[uint32](total) and 0x1f)
        let destData = cast[ptr UncheckedArray[uint8]](dest[].get(0))
        if y1 == y0:
          continue
        let stepX = 1.0'f32 / float32(float64(x1 - x0))
        let stepY = 1.0'f32 / float32(float64(y1 - y0))
        let fWidth = float32(float64(scaledWidth))
        let fSide = float32(float64(scaledSide))
        let offsetX = float32(0.0 - float64(x0)) + mipPad
        let offsetY = float32(0.0 - float64(y0)) + mipPad
        let fade = tile.unk30
        let keep = 1.0'f32 - fade
        var y = y0
        while true:
          if x1 != x0:
            let ty = (float32(float64(y)) + offsetY) / fSide
            var x = x0
            while true:
              let at = ((destWidth * y) + x) * uint32(destStride)
              let pixel = cast[ptr UncheckedArray[uint8]](addr destData[at])
              let tx = (float32(float64(x)) + offsetX) / fWidth
              var c: array[4, float32]
              if samples <= 1:
                samplePixel(pixel, tx, ty, source, uint32(sourceStride), maxX, maxY)
                for i in 0 .. 3:
                  c[i] = float32(int32(pixel[i])) * inv255
              else:
                var texel: array[4, uint8]
                if total != 0x1f:
                  var j = 0'i32
                  while true:
                    let sy = float32(j) * stepY + ty
                    var i = 0'i32
                    while true:
                      samplePixel(cast[ptr UncheckedArray[uint8]](addr texel[0]), float32(i) * stepX + tx, sy, source,
                        uint32(sourceStride), maxX, maxY)
                      for k in 0 .. 3:
                        c[k] = c[k] + float32(int32(texel[k])) * inv255
                      inc i
                      if i == samples:
                        break
                    inc j
                    if j == samples:
                      break
                for k in 0 .. 3:
                  c[k] = c[k] * weight
              var r = tile.unk44.r * c[0]
              var g = c[1] * tile.unk44.g
              var b = c[2] * tile.unk44.b
              let mix = c[3] * overlay.a
              r = (r * overlay.r - r) * mix + r
              g = (g * overlay.g - g) * mix + g
              b = (b * overlay.b - b) * mix + b
              var a = if overlay.a > 0'f32: 1.0'f32 else: c[3]
              if fade > 0'f32:
                r = r * keep + tile.unk34.r * fade
                g = g * keep + tile.unk34.g * fade
                b = b * keep + tile.unk34.b * fade
                a = tile.unk34.a * fade + a * keep
              pixel[0] = uint8(trunc32(r * 255.0'f32) and 0xff)
              pixel[1] = uint8(trunc32(g * 255.0'f32) and 0xff)
              pixel[2] = uint8(trunc32(b * 255.0'f32) and 0xff)
              pixel[3] = uint8(trunc32(a * 255.0'f32) and 0xff)
              x = x + 1
              if x == x1:
                break
          y = y + 1
          if y == y1:
            break
    mip = mip + 1

proc uploadAtlas(self: TextureAtlas) {.impl: "textureatlas_uploadAtlas".} =
  if self.textureGroup != nil:
    let pair = self.textureGroup.getTexturePair(ResourceLocation(path: self.atlasTextureName))
    if isCreated(MceTexture(pair[])):
      pair[].unload()
    pair[].load()

proc addElementCollection(self: TextureAtlas, json: JsonValue, node: var ParsedAtlasNode, a2: int32, a3: float32, a4: Color) {.impl: "textureatlas_addElementCollection".} =
  var element = ParsedAtlasNodeElement(unkc: Color.NIL, unk40: 0, unk44: Color.NIL, unk54: Color.WHITE, unk64: 1.0)
  construct(element.uv)
  if json.isObject() or json.isString():
    self.loadElement(json, a3, a4, element)
    node.elements[a2].add element

proc loadElement(self: TextureAtlas, json: JsonValue, a1: float32, a2: Color, element: var ParsedAtlasNodeElement) {.impl: "textureatlas_loadElement".} =
  if json.isObject():
    element.location = ResourceLocation(path: json["path"].asString(""))
    let overlay = json["overlay_color"].asString("")
    element.unk40 = json["mip_fade_amount"].asFloat(a1)
    element.unk44 = a2
    discard jsonParseColor(json["mip_fade_color"], element.unk44)
    discard jsonParseColor(json["tint_color"], element.unk54)
    element.unk64 = json.get("weight", toJson(1.0'f64)).asFloat(0.0)
    if overlay.len != 0:
      let value = hexToUInt(overlay.substr(1))
      const inv255 = 0.003921568859368563'f32
      element.unkc.r = float32((value shr 16) and 0xff) * inv255
      element.unkc.g = float32((value shr 8) and 0xff) * inv255
      element.unkc.b = float32(value and 0xff) * inv255
      element.unkc.a = 1.0
  elif json.isString():
    element.location = ResourceLocation(path: json.asString(""))
    element.unk40 = a1
    element.unk44 = a2
    element.unk54 = Color.WHITE
    element.unk64 = 1.0

proc readNode(self: TextureAtlas, json: JsonValue, node: var ParsedAtlasNode, a2: bool) {.impl: "textureatlas_readNode".} =
  node.quad = json["quad"].asBool(false)
  let textures = json["textures"]
  let fade = json["mip_fade_amount"].asFloat(0.0)
  var fadeColor = Color.NIL
  discard jsonParseColor(json["mip_fade_color"], fadeColor)
  if not textures.isArray():
    if not a2:
      node.elements.setLen(1)
    self.addElementCollection(textures, node, 0, fade, fadeColor)
  else:
    if not a2:
      node.elements.setLen(int(cast[uint32](textures.size())))
    var index = 0'u32
    for value in textures:
      self.addElementCollection(value, node, cast[int32](index), fade, fadeColor)
      inc index
      if uint32(node.elements.len) <= index:
        break

proc loadAtlasNodes(self: TextureAtlas, json: JsonValue, nodes: var seq[ParsedAtlasNode]) {.impl: "textureatlas_loadAtlasNodes".} =
  for name in json.getMemberNames():
    var node = ParsedAtlasNode(name: "", quad: false)
    let value = json[name]
    node.name = name
    self.readNode(value, node, false)
    nodes.add node

proc addTile(self: TextureAtlas, tiles: var seq[TextureAtlasTile], uv: ptr TextureUVCoordinateSet, a2: bool, a3: float32, a4: Color, a5: Color, location: var ResourceLocation, a7: Color) {.impl: "textureatlas_addTile".} =
  var found = false
  for tile in tiles.mitems:
    if sameColor(a7, tile.unkc) and tile.unk2c == a2 and sameColor(a5, tile.unk44) and
        tile.location.path == location.path and int32(tile.location.fileSystem) == int32(location.fileSystem) and
        feq(a3, tile.unk30) and sameColor(a4, tile.unk34):
      tile.uvs.add uv
      found = true
  if found:
    return
  var tile: TextureAtlasTile
  construct(tile, a7, a2, location)
  tile.unk30 = a3
  tile.unk34 = a4
  tile.unk44 = a5
  tiles.add tile
  tiles[^1].uvs.add uv

proc loadMetaFile(self: TextureAtlas) {.impl: "textureatlas_loadMetaFile".} =
  self.items.clear()
  self.tiles.setLen(0)
  self.parsedNodes.setLen(0)
  var root = jsonNull()
  var versions = self.resourcePackManager.loadAllVersionsOf(self.location)
  while versions.len != 0:
    var parsed = jsonNull()
    if jsonParse(versions[^1], parsed, true):
      let patched = JsonUtil.patchJson(parsed, root, ' ')
      assign(root, patched)
    versions.setLen(versions.len - 1)
  if not MceRenderDevice.instance[].checkFeatureSupport(MceRenderFeature(3)):
    self.description.mipCount = 1
  else:
    self.description.mipCount = cast[uint32](root.get("num_mip_levels", toJson(1'i32)).asInt(0))
    if self.description.mipCount == 0:
      self.description.mipCount = 1
  self.padSize = root.get("padding", toJson(0'i32)).asInt(0)
  self.atlasTextureName = root["texture_name"].asString("")
  let data = root["texture_data"]
  self.loadAtlasNodes(data, self.parsedNodes)
  for node in self.parsedNodes.mitems:
    for group in node.elements.mitems:
      for element in group.mitems:
        self.addTile(self.tiles, addr element.uv, node.quad,
          element.unk40 / float32(float64(self.description.mipCount)), element.unk44, element.unk54,
          element.location, element.unkc)
  if self.textureGroup != nil:
    for tile in self.tiles.mitems:
      tile.loadTexture(self.textureGroup)
  self.description.height = 1
  self.description.width = 1
  var total = 0'u32
  for tile in self.tiles:
    let tileWidth = tile.getWidth()
    let shift = self.unk90
    let pad = self.padSize
    let tileHeight = tile.getHeight()
    total = total + (tileHeight + cast[uint32](ashr(self.padSize, self.unk90 and 0x1f) * 2)) *
      (tileWidth + cast[uint32](ashr(pad, shift and 0x1f) * 2))
  while self.description.height * self.description.width < total:
    if self.description.width > self.description.height:
      self.description.height = self.description.height shl 1
    else:
      self.description.width = self.description.width shl 1
  stdStableSort(self.tiles, proc (a, b: TextureAtlasTile): bool = a.getArea() < b.getArea())
  while not self.tryAssignUVs(self.description.width, self.description.height, self.tiles):
    if self.description.width > self.description.height:
      self.description.height = self.description.height shl 1
    else:
      self.description.width = self.description.width shl 1
  self.unk90 = 0
  let memory = AppPlatform.singleton().getTotalMemory()
  var limit: uint32
  if memory >= 0x400000000'i64:
    limit = 0x40000000'u32
  elif memory >= 0x100000000'i64:
    limit = 0x10000000'u32
  elif memory > 0x7fffffff'i64:
    limit = 0x4000000'u32
  elif memory > 0x3fffffff'i64:
    limit = 0x1000000'u32
  else:
    limit = 0x100000'u32
  var width = self.description.width
  var height = self.description.height
  var shift = self.unk90
  if height * width > limit:
    while true:
      inc shift
      width = width shr 1
      height = height shr 1
      if not (height * width > limit):
        break
    self.unk90 = shift
    self.description.width = width
    self.description.height = height
  if shift > 0:
    for tile in self.tiles:
      let uv = tile.uvs[0]
      uv.texHeight = uint16(uint32(uv.texHeight) shr (uint32(shift) and 0x1f))
      uv.texWidth = uint16(uint32(uv.texWidth) shr (uint32(shift) and 0x1f))
    if self.description.mipCount > 4:
      self.description.mipCount = max(4'u32, self.description.mipCount shr (uint32(self.unk90) and 0x1f))
  var index = 0'i32
  for node in self.parsedNodes.mitems:
    var item: TextureAtlasItem
    construct(item, node.name, uint32(node.elements.len))
    item.parsedNodeIndex = index
    for group in 0 ..< node.elements.len:
      for element in node.elements[group].mitems:
        element.uv.weight = element.unk64
        item.uvs[group].add element.uv
    let slot = addr self.items.mgetOrPut(node.name, TextureAtlasItem())
    slot.name = item.name
    slot.parsedNodeIndex = item.parsedNodeIndex
    slot.uvs = item.uvs
    inc index
  self.buildAtlas()
  self.uploadAtlas()

proc getTextureItem(self: TextureAtlas, name: string): var TextureAtlasItem {.impl: "textureatlas_getTextureItem".} =
  let found = self.items.getPtr(name)
  if found == nil:
    return self.defaultItem
  found[]

proc getAtlasFaceSize(self: TextureAtlas): Vec2 {.impl: "textureatlas_getAtlasFaceSize".} =
  self.atlasFaceSize

proc onAppResumed(self: TextureAtlas) {.impl: "textureatlas_onAppResumed".} =
  beginFrame(MceRenderContextImmediate.get()[])
  self.uploadAtlas()
  endFrame(MceRenderContextImmediate.get()[])
