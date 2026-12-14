import api
import std/strutils
import gamemath
import core/util/coreutiltext
import gfx/models/gfxmodelstypes

type
  LineCallback = proc (a0: string, a1: float32, a2: var uint32): bool {.closure, raises: [].}

func trunc32(v: float32): int32 =
  if v != v or v >= 2147483648.0'f32 or v < -2147483648.0'f32: low(int32) else: ftoi(v)

proc iter(text: string, pos: int, cp: var int32): int32 =
  if pos < 0:
    cp = -1
    return utf8InvalidError
  utf8Iterate(text, pos, cp)

proc destroyTextObject(obj: var FontTextObject) =
  for page in obj.pages.mitems:
    page.texture.destruct()
    page.mesh.destruct()
  obj.pages.setLen(0)

proc eraseCache(self: Font) =
  for key, list in self.textCache.mpairs:
    for obj in list.mitems:
      destroyTextObject(obj)
  self.textCache.clear()

proc drawShadowRef(self: Font, text: string, x: float32, y: float32, color: ptr Color, a4: bool, material: ptr MceMaterialPtr) {.raises: [].}
proc drawCachedRef(self: Font, text: string, x: float32, y: float32, color: ptr Color, a4: bool, a5: bool, material: ptr MceMaterialPtr, a7: int32, a8: bool) {.raises: [].}
proc makeTextObjectRef(self: Font, text: string, color: ptr Color, a2: bool, a3: int32, a4: bool): FontTextObject {.raises: [].}

proc construct(self: Font, fontName: string, unicodeFontName: string, textureGroup: MceTextureGroup) {.impl: "font_construct".} =
  construct(AppPlatformListener(self))
  self.unk8 = 0
  self.unkc = true
  self.unkd = true
  self.unke = false
  self.currentColor = Color.WHITE
  self.caretColor = Color.ORANGE
  self.unk34 = false
  self.formatFlags = 0
  self.material = newMceMaterialPtr(MceRenderMaterialGroup.common, "ui_text")
  self.materialSmooth = newMceMaterialPtr(MceRenderMaterialGroup.common, "ui_text_smooth")
  self.materialMsdf = newMceMaterialPtr(MceRenderMaterialGroup.common, "ui_text_msdf")
  self.colorTable = default(array[32, Color])
  self.glyphWidths = default(array[256, float32])
  self.unk25c = 0x10
  self.unk260 = 0x10
  self.fontName = fontName
  self.unicodeFontName = unicodeFontName
  self.textureGroup = textureGroup
  self.isMsdf = false
  self.unicodeWidths = initHashMap[int32, float32](10)
  self.unicodeOffsets = initHashMap[int32, float32](10)
  construct(self.random)
  self.textCache.clear()
  self.obfuscatedTextIndex = 0
  self.obfuscatedTime = 0
  self.resetFontData()

proc resetFontData(self: Font) {.impl: "font_resetFontData".} =
  self.unkf = self.fontName.len == 0
  self.unicodeWidths.clear()
  self.unicodeOffsets.clear()
  if self.unicodeFontName.len != 0:
    var data = ""
    let name = self.getUnicodeFontNameWithPage(self.unicodeFontName, 0) & ".fontdata"
    if Resource.load(ResourceLocation(path: name), data):
      self.isMsdf = true
  if self.fontName.len != 0:
    self.loadAsciiFontInformation(self.fontName)
  elif self.unicodeFontName.len != 0 and self.isMsdf:
    self.loadMsdfFontInformation(self.unicodeFontName, 0)
  for i in 0 ..< 32:
    let bright = if ((i shr 3) and 1) != 0: 85 else: 0
    var red = (if ((i shr 2) and 1) != 0: 170 else: 0) or bright
    var green = (if ((i shr 1) and 1) != 0: 170 else: 0) or bright
    var blue = (if (i and 1) != 0: 170 else: 0) or bright
    if i == 6:
      red += 85
    if i > 15:
      red = red shr 2
      green = green shr 2
      blue = blue shr 2
    self.colorTable[i] = Color(r: float32(red and 0xff) * 0.003921568859368563'f32,
      g: float32(green and 0xff) * 0.003921568859368563'f32,
      b: float32(blue and 0xff) * 0.003921568859368563'f32, a: 0)
  let language = I18n.getCurrentLanguage().getFullLanguageCode()
  self.unke = not (language == "zh_TW" or language == "ja_JP")

proc destruct(self: Font) {.impl: "font_destruct".} =
  self.eraseCache()
  self.unicodeOffsets.clear()
  self.unicodeWidths.clear()
  self.unicodeFontName = ""
  self.fontName = ""
  self.materialMsdf.destruct()
  self.materialSmooth.destruct()
  self.material.destruct()
  AppPlatformListener_destruct(self)

proc switchFontsource(self: Font, fontName: string, unicodeFontName: string) {.impl: "font_switchFontsource".} =
  self.fontName = fontName
  self.unicodeFontName = unicodeFontName
  self.isMsdf = false
  self.resetFontData()

proc getUnicodeFontNameWithPage(self: Font, name: string, page: uint8): string {.impl: "font_getUnicodeFontNameWithPage".} =
  name & toHex(int(page), 2)

proc loadAsciiFontInformation(self: Font, name: string) {.impl: "font_loadAsciiFontInformation".} =
  let cells = self.unk25c * self.unk260
  let pair = self.textureGroup.getTexturePair(ResourceLocation(path: name))
  discard ImageUtils.uncompress(pair.textureData, false)
  let storage = pair.textureData.getImage(0)[].storage
  let cellWidth = int32(pair.textureData.getTextureDescription().width div uint32(self.unk25c))
  let cellHeight = int32(pair.textureData.getTextureDescription().height div uint32(self.unk260))
  if cells > 0:
    let scale = float32(cellWidth) * 0.125'f32
    for i in 0 ..< cells:
      var column = cellWidth
      if cellHeight >= 1:
        while column >= 1:
          var transparent = true
          var row = 0'i32
          while true:
            let x = (i mod self.unk25c) * cellWidth + (column - 1)
            let y = (i div self.unk25c) * cellHeight + row
            let at = (y * int32(pair.textureData.getTextureDescription().width) + x) * 4 + 3
            if storage[int(at)] != 0:
              transparent = false
            inc row
            if row >= cellHeight or not transparent:
              break
          if not transparent:
            break
          dec column
      else:
        column = 0
      if column < 0:
        column = 0
      self.glyphWidths[i] = if i != 0x20: float32(column) / scale + 1.0'f32 else: 4.0'f32

proc loadMsdfFontInformation(self: Font, name: string, page: uint8) {.impl: "font_loadMsdfFontInformation".} =
  let cells = self.unk25c * self.unk260
  var data = ""
  let path = self.getUnicodeFontNameWithPage(name, page) & ".fontdata"
  if not Resource.load(ResourceLocation(path: path), data):
    return
  if data.len < 4:
    return
  let version = int32(uint32(uint8(data[0])) or (uint32(uint8(data[1])) shl 8) or (uint32(uint8(data[2])) shl 16) or
    (uint32(uint8(data[3])) shl 24))
  if version != 0:
    return
  for i in 0 ..< cells:
    var bits = 0'u32
    let at = 4 + i * 4
    if i < 256 and at + 3 < data.len:
      bits = uint32(uint8(data[at])) or (uint32(uint8(data[at + 1])) shl 8) or (uint32(uint8(data[at + 2])) shl 16) or
        (uint32(uint8(data[at + 3])) shl 24)
    self.unicodeWidths.mgetOrPut(i + int32(page) * 0x100, 0'f32) = cast[float32](bits) * 8.0'f32

proc onLanguageChanged(self: Font, language: string) {.impl: "font_onLanguageChanged".} =
  if language == "zh_TW" or language == "ja_JP":
    self.unke = false
  else:
    self.unke = true

proc setCaretColor(self: Font, color: Color) {.impl: "font_setCaretColor".} =
  self.caretColor = color

proc drawTransformed(self: Font, text: string, x: float32, y: float32, color: Color, a4: float32, a5: float32, a6: bool, a7: float32) {.impl: "font_drawTransformed".} =
  var length = 0'f32
  if cast[float32](0x7f7fffff'u32) > a7 or a6:
    length = float32(self.getLineLength(text, 1.0, false))
  var scale = a5
  if length > a7:
    scale = a5 * (a7 / length)
  var mref: MatrixStackMatrixStackRef = MatrixStack.World.push()
  var m = mref.deref()
  for i in 0 .. 3:
    m.m[12 + i] = (x * m.m[i] + m.m[12 + i]) + y * m.m[4 + i]
  m = mref.deref()
  for i in 0 .. 11:
    m.m[i] = m.m[i] * scale
  m = mref.deref()
  glmRotate(m[], a4, 0, 0, 1)
  if a6:
    m = mref.deref()
    let shift = length * -0.5'f32
    for i in 0 .. 3:
      m.m[12 + i] = shift * m.m[i] + m.m[12 + i]
  self.drawCachedRef(text, 1.0, 1.0, unsafeAddr color, true, false, nil, -1, false)
  self.drawCachedRef(text, 0.0, 0.0, unsafeAddr color, false, false, nil, -1, false)
  destruct(mref)

proc getLineLength(self: Font, text: string, scale: float32, a2: bool): int32 {.impl: "font_getLineLength".} =
  let wide = self.unkf or self.containsWideChar(text)
  var pos = 0
  var cp = 0'i32
  var n = iter(text, pos, cp)
  var longest = 0'f32
  var cur = 0'f32
  var bold = false
  block scan:
    if n < 1:
      break scan
    while true:
      cur = 0
      while true:
        var w = 0'f32
        var newline = false
        if not a2:
          while true:
            pos += n
            var c = cp
            if cp == 0xa7:
              w = 0
            else:
              let cw = self.getCharWidth(cp, wide)
              if cp == 10:
                newline = true
                break
              w = (if self.isMsdf: cast[float32](0x3faaaaab'u32) else: 1.0'f32) * cw
              c = cp
            if text.len - pos < 1 or c != 0xa7:
              if 0'f32 < w:
                break
            else:
              if text[pos] == 'r':
                bold = false
              if text[pos] == 'l':
                bold = true
              n = iter(text, pos, cp)
              pos += n
            n = iter(text, pos, cp)
            if n < 1:
              break scan
        else:
          while true:
            let cw = self.getCharWidth(cp, wide)
            pos += n
            if cp == 10:
              newline = true
              break
            w = (if self.isMsdf: cast[float32](0x3faaaaab'u32) else: 1.0'f32) * cw
            if text.len - pos > 0 and cp == 0xa7:
              if text[pos] == 'r':
                bold = false
              if text[pos] == 'l':
                bold = true
            if 0'f32 < w:
              break
            n = iter(text, pos, cp)
            if n < 1:
              break scan
        if newline:
          break
        cur = cur + w
        if bold:
          cur = cur + 1.0'f32
        n = iter(text, pos, cp)
        if n < 1:
          break scan
      longest = maxss(longest, cur)
      n = iter(text, pos, cp)
      cur = 0
      if n < 1:
        break scan
  let a = trunc32(ceil(cur * scale))
  let b = trunc32(ceil(longest * scale))
  if a < b: b else: a

proc draw(self: Font, text: string, x: float32, y: float32, color: Color, a4: bool, a5: bool, material: ptr MceMaterialPtr, a7: int32, a8: bool) {.impl: "font_draw".} =
  self.drawCachedRef(text, x, y, unsafeAddr color, a4, a5, material, a7, a8)

proc draw(self: Font, text: string, x: float32, y: float32, color: Color, a4: bool, material: ptr MceMaterialPtr, a6: int32) {.impl: "font_drawV2".} =
  self.drawCachedRef(text, x, y, unsafeAddr color, false, a4, material, a6, false)

proc drawShadowRef(self: Font, text: string, x: float32, y: float32, color: ptr Color, a4: bool, material: ptr MceMaterialPtr) {.raises: [].} =
  if not self.isMsdf:
    let savedColor = self.currentColor
    let savedFlags = self.formatFlags
    let savedObfuscated = self.unk34
    var offset = 1.0'f32
    var pos = 0
    var cp = 0'i32
    while true:
      let n = iter(text, pos, cp)
      if n < 1:
        break
      pos += n
      if cp >= 0x100:
        offset = 0.5'f32
        break
    self.drawCachedRef(text, offset + x, offset + y, color, true, a4, material, -1, false)
    if not self.unkc:
      self.currentColor = savedColor
      self.formatFlags = savedFlags
      self.unk34 = savedObfuscated
  self.drawCachedRef(text, x, y, color, false, a4, material, -1, true)

proc drawShadow(self: Font, text: string, x: float32, y: float32, color: Color, a4: bool, material: ptr MceMaterialPtr) {.impl: "font_drawShadow".} =
  self.drawShadowRef(text, x, y, unsafeAddr color, a4, material)

proc containsUnicodeChar(self: Font, text: string): bool {.impl: "font_containsUnicodeChar".} =
  var pos = 0
  while true:
    var cp = 0'i32
    let used = iter(text, pos, cp)
    if used < 1:
      return false
    pos += used
    if cp >= 0x100:
      return true

proc drawWordWrap(self: Font, text: string, x: float32, y: float32, width: float32, color: Color, maxLines: uint32, scale: float32, a7: bool, a8: bool, a9: bool, material: ptr MceMaterialPtr): int32 {.impl: "font_drawWordWrap".} =
  let self {.cursor.} = self
  self.unkc = false
  self.currentColor = color
  self.unk34 = false
  self.formatFlags = 0
  var pos = 0
  var cp = 0'i32
  while true:
    let n = iter(text, pos, cp)
    if n < 1:
      break
    pos += n
    if cp == 0xa7:
      self.unkd = false
      break
  let callback: proc (a0: string, a1: float32, a2: var uint32): bool {.closure, raises: [].} = proc (line: string, lineY: float32, lines: var uint32): bool {.closure, raises: [].} =
    if lines == 0:
      return false
    var lineX = x
    if a8:
      lineX = lineX + float32(self.getLineLength(line, 1.0, false)) * -0.5'f32
    if a7:
      self.drawShadowRef(line, lineX, lineY, addr self.currentColor, a9, material)
    else:
      self.drawCachedRef(line, lineX, lineY, addr self.currentColor, false, a9, material, -1, false)
    lines = lines - 1
    true
  self.processHeightWrap(text, 0, y, width, maxLines, a9, a8, scale, callback)

proc resetFormat(self: Font, color: Color) {.impl: "font_resetFormat".} =
  self.currentColor = color
  self.unk34 = false
  self.formatFlags = 0

proc hasFormattingCodes(self: Font, text: string): bool {.impl: "font_hasFormattingCodes".} =
  var pos = 0
  while true:
    var cp = 0'i32
    let used = iter(text, pos, cp)
    if used < 1:
      return false
    pos += used
    if cp == 0xa7:
      return true

proc processHeightWrap(self: Font, text: string, a1: float32, a2: float32, a3: float32, a4: uint32, a5: bool, a6: bool, a7: float32, callback: proc (a0: string, a1: float32, a2: var uint32): bool {.closure, raises: [].}): int32 {.impl: "font_processHeightWrap".} =
  let spaceLength = float32(self.getLineLength(" ", 1.0, false))
  var y = a2
  var line = ""
  var width = a3
  if fne(a7, 0'f32):
    width = width / a7
  width = width - spaceLength
  if width < spaceLength or width != width:
    return trunc32(a2)
  var lines = a4
  if lines != 0:
    var pos = 0'u32
    block wrap:
      while pos < uint32(text.len):
        var wordEnd = pos
        if text[int(pos)] != ' ':
          let space = text.find(' ', int(pos))
          var limit = if space < 0: uint32(text.len) else: uint32(space) - 1
          let newline = text.find('\n', int(pos))
          wordEnd = limit
          if newline >= 0 and uint32(newline) < limit:
            wordEnd = uint32(newline)
        let count = (wordEnd + 1) - pos
        if count == 0:
          break
        var word = text.substr(int(pos), min(text.len, int(pos) + int(count)) - 1)
        var candidate = line & word
        var status = 0
        var flush = false
        if not (float32(self.getLineLength(candidate, 1.0, a5)) > width):
          line = candidate
          flush = true
        elif width <= float32(self.getLineLength(word, 1.0, a5)):
          let before = Util.utf8len(candidate, true)
          var ok = self.chopString(candidate, y, lines, width, a5, false, a7, callback) != 0
          if not ok:
            status = 3
          else:
            let wordLength = Util.utf8len(word, true)
            var rest = (before + 1) - Util.utf8len(candidate, true)
            while true:
              line = Util.utf8substring(word, wordLength - rest, wordLength)
              if float32(self.getLineLength(line, 1.0, a5)) < width:
                break
              let lineLength = Util.utf8len(line, true)
              ok = self.chopString(line, y, lines, width, a5, false, a7, callback) != 0
              if not ok:
                break
              rest = (lineLength + 1) - Util.utf8len(line, true)
            if ok:
              flush = true
            else:
              status = 3
        else:
          if word == " ":
            line = candidate
            word = ""
          let lineY = y
          status = 3
          if callback(line, y, lines):
            y = (if self.isMsdf: 7.5'f32 else: 10.0'f32) * a7 + lineY
            line = word
            flush = true
        if flush:
          status = 0
          var stop = false
          if line.len != 0 and line[^1] == '\n':
            let lineY = y
            if callback(line, y, lines):
              y = (if self.isMsdf: 7.5'f32 else: 10.0'f32) * a7 + lineY
              line = ""
            else:
              status = 3
              stop = true
          if not stop:
            pos = wordEnd + 1
        if status != 0 or lines == 0:
          break wrap
      if line.len != 0:
        discard callback(line, y, lines)
  self.unkc = true
  self.unkd = true
  trunc32((if self.isMsdf: cast[float32](0x3faaaaab'u32) else: 1.0'f32) * y)

proc findNextWordPosition(self: Font, text: string, start: uint32, delimiter: char, wordStart: var uint32, wordEnd: var uint32): int32 {.impl: "font_findNextWordPosition".} =
  wordStart = start
  wordEnd = start
  if int(start) >= text.len:
    return 0
  var pos = start
  if text[int(start)] != delimiter:
    let found = text.find(delimiter, int(start))
    wordEnd = if found < 0: uint32(text.len) else: uint32(found) - 1
    let newline = text.find('\n', int(start))
    pos = wordEnd
    if newline >= 0 and uint32(newline) < pos:
      wordEnd = uint32(newline)
      pos = uint32(newline)
  int32((pos + 1) - wordStart)

proc willTextFitOnNextLine(self: Font, text: string, a1: bool, width: float32): bool {.impl: "font_willTextFitOnNextLine".} =
  not (float32(self.getLineLength(text, 1.0, a1)) >= width)

proc getWrapHeight(self: Font): float32 {.impl: "font_getWrapHeight".} =
  if not self.isMsdf: 10.0 else: 7.5

proc chopString(self: Font, text: var string, a1: var float32, a2: var uint32, a3: float32, a4: bool, a5: bool, a6: float32, callback: proc (a0: string, a1: float32, a2: var uint32): bool {.closure, raises: [].}): int32 {.impl: "font_chopString".} =
  let length = Util.utf8len(text, false)
  let chop = self.getStringChopAmount(text, a4, a3)
  text = Util.utf8substring(text, 0, (length + 1) - chop)
  if text.len == 0 or text[^1] != ' ':
    text.add "-"
  if not callback(text, a1, a2):
    return 0
  a1 = (if self.isMsdf: 7.5'f32 else: 10.0'f32) * a6 + a1
  1

proc getScaleFactor(self: Font): float32 {.impl: "font_getScaleFactor".} =
  if not self.isMsdf: 1.0'f32 else: cast[float32](0x3faaaaab'u32)

proc drawTextSegment(self: Font, text: string, x: float32, y: float32, color: Color, a4: bool, a5: bool, a6: bool, material: ptr MceMaterialPtr) {.impl: "font_drawTextSegment".} =
  var lineX = x
  if a4:
    lineX = lineX + float32(self.getLineLength(text, 1.0, false)) * -0.5'f32

  if a5:
    self.drawShadowRef(text, lineX, y, addr self.currentColor, a6, material)
  else:
    self.drawCachedRef(text, lineX, y, addr self.currentColor, false, a6, material, -1, false)

proc renderCached(self: Font, list: var seq[FontTextObject], material: ptr MceMaterialPtr) =
  let count = uint32(list.len)
  if count < 2:
    list[^1].render(self, material)
  else:
    list[int(uint32(self.obfuscatedTextIndex) mod count)].render(self, material)

proc drawCachedRef(self: Font, text: string, x: float32, y: float32, color: ptr Color, a4: bool, a5: bool, material: ptr MceMaterialPtr, a7: int32, a8: bool) {.raises: [].} =
  if a7 == -1 and text.len == 0:
    return
  let cached = self.unkd
  var mref: MatrixStackMatrixStackRef = MatrixStack.World.push()
  let fx = GuiData.floorAlignToScreenPixel(x)
  let fy = GuiData.floorAlignToScreenPixel(y)
  let m = mref.deref()
  for i in 0 .. 3:
    m.m[12 + i] = (fx * m.m[i] + m.m[12 + i]) + fy * m.m[4 + i]
  if a4:
    ShaderColor.currentShaderDarkColor.setColor(Color(r: 0.25, g: 0.25, b: 0.25, a: 1.0))
  else:
    ShaderColor.currentShaderDarkColor.setColor(Color.WHITE)
  if not cached or a5 or Tessellator.instance.forceTessellateIntercept():
    var obj = self.makeTextObjectRef(text, color, a5, a7, a8)
    obj.render(self, material)
    destroyTextObject(obj)
  else:
    let key = FontTextKey(text: text, color: color[])
    let found = self.textCache.getPtr(key)
    if found == nil:
      discard self.textCache.mgetOrPut(key, @[])
      if text.find(ColorFormat.OBFUSCATED) < 0:
        let obj = self.makeTextObjectRef(text, color, a5, -1, a8)
        self.textCache.getPtr(key)[].add obj
      else:
        for i in 0 ..< 10:
          let obj = self.makeTextObjectRef(text, color, a5, -1, a8)
          self.textCache.getPtr(key)[].add obj
      self.renderCached(self.textCache.getPtr(key)[], material)
      if self.textCache.len >= 500:
        self.eraseCache()
    else:
      self.renderCached(found[], material)
  destruct(mref)

proc drawCached(self: Font, text: string, x: float32, y: float32, color: Color, a4: bool, a5: bool, material: ptr MceMaterialPtr, a7: int32, a8: bool) {.impl: "font_drawCached".} =
  self.drawCachedRef(text, x, y, unsafeAddr color, a4, a5, material, a7, a8)

proc containsWideChar(self: Font, text: string): bool {.impl: "font_containsWideChar".} =
  var pos = 0
  var cp = 0'i32
  var n = iter(text, pos, cp)
  while n > 0:
    if cp != 0xa0 and cp > 0x7f:
      if Font.asciiGlyphs.find(cp) < 0:
        return true
    pos += n
    n = iter(text, pos, cp)
  false

proc getCharWidth(self: Font, codepoint: int32, a1: bool): float32 {.impl: "font_getCharWidth".} =
  var cp = codepoint
  if cp == 0xa0 or cp == 0:
    cp = 0x20
  if cp <= 0xff and not a1:
    return self.glyphWidths[cp]
  if cp >= 0x10000:
    cp = if self.isMsdf: 0x3f else: 0xfffd
  if not a1:
    let index = Font.asciiGlyphs.find(cp)
    if index >= 0:
      cp = int32(index)
    if cp <= 0xff:
      return self.glyphWidths[cp]
  self.scanUnicodeCharacterWidth(cp, cp, cp div 256, a1)
  if not self.unicodeWidths.contains(cp):
    cp = if self.isMsdf: 0x3f else: 0xfffd
  if self.unicodeWidths.contains(cp):
    return self.unicodeWidths.getOrDefault(cp)
  0'f32

proc getReplacementCharacter(self: Font): int32 {.impl: "font_getReplacementCharacter".} =
  if not self.isMsdf: 0xfffd else: 0x3f

proc scanUnicodeCharacterWidth(self: Font, a0: int32, a1: int32, a2: int32, a3: bool) {.impl: "font_scanUnicodeCharacterWidth".} =
  if a1 >= 0x10000:
    let replacement = if self.isMsdf: 0x3f'i32 else: 0xfffd'i32
    self.scanUnicodeCharacterWidth(replacement, replacement, replacement shr 8, a3)
    return
  if self.unicodeWidths.contains(a1):
    let known = self.unicodeWidths.getOrDefault(a1)
    if known < 0'f32 or known > 0'f32:
      return
  if self.isMsdf:
    self.loadMsdfFontInformation(self.unicodeFontName, uint8(a2 and 0xff))
    return
  let pair = self.textureGroup.getTexturePair(self.getFontSheetLocation(a2, a3))
  discard ImageUtils.uncompress(pair.textureData, false)
  let image = pair.textureData.getImage(0)
  template alpha(at: int32): bool =
    image.storage[int(at) * 4 + 3] != 0
  let columns = self.unk25c
  let rows = self.unk260
  let cellWidth = cast[int32](pair.textureData.getTextureDescription().width div cast[uint32](self.unk25c))
  let cellHeight = cast[int32](pair.textureData.getTextureDescription().height div cast[uint32](self.unk260))
  if a0 == 0 or a0 == 0x20 or a0 == 0xa0:
    self.unicodeWidths.mgetOrPut(a0, 0'f32) = 4.0'f32
    self.unicodeOffsets.del(a0)
    return
  let index = a1 mod (columns * rows)
  let column = index mod self.unk25c
  let row = index div self.unk260
  let columnBase = column * cellWidth
  let rowBase = row * cellHeight
  var right = cellWidth
  while true:
    if right <= 0:
      right = cellHeight - 1
      break
    dec right
    if self.unk260 <= 0:
      continue
    var transparent = true
    var y = 0'i32
    var i = 1'i32
    while true:
      if alpha((y + rowBase) * cast[int32](pair.textureData.getTextureDescription().width) + (right + columnBase)):
        transparent = false
      if not transparent:
        break
      inc y
      let more = i < self.unk260
      inc i
      if not more:
        break
    if not transparent:
      break
  var left = 0'i32
  if cellWidth > 0:
    var x = 0'i32
    while true:
      var transparent = true
      if self.unk260 > 0:
        let base = self.unk25c * column + x
        var i = 1'i32
        while true:

          if alpha((i + self.unk260 * row - 1) * cast[int32](pair.textureData.getTextureDescription().width) + base):
            transparent = false
          if not transparent:
            break
          let more = i < self.unk260
          inc i
          if not more:
            break
      if not transparent:
        left = x
        break
      inc x
      if x >= cellWidth:
        break
  let scale = float32(cellWidth) * 0.125'f32
  let span = float32(float64(cast[uint32]((right + 1) - left)))
  self.unicodeWidths.mgetOrPut(a0, 0'f32) = span / scale + 1.0'f32
  if left == 1:
    self.unicodeOffsets.del(a0)
    return
  let offset = (float32(0.0 - float64(cast[uint32](left))) + 1.0'f32) / scale
  self.unicodeOffsets.mgetOrPut(a0, 0'f32) = offset

proc getStringChopAmount(self: Font, text: string, a1: bool, width: float32): int32 {.impl: "font_getStringChopAmount".} =
  let dash = self.getLineLength("-", 1.0, false)
  var length = Util.utf8len(text, false)
  var line = text
  while true:
    let lineLength = self.getLineLength(line, 1.0, a1)
    if not (float32(lineLength +% dash) > width):
      break
    if Util.utf8len(line, false) < 2:
      break
    line = Util.utf8substring(line, 0, length)
    inc result
    dec length

proc containsObfuscatedFormatting(self: Font, text: string): bool {.impl: "font_containsObfuscatedFormatting".} =
  text.find(ColorFormat.OBFUSCATED) >= 0

proc getTextHeight(self: Font, text: string, a1: int32, a2: float32, a3: bool): int32 {.impl: "font_getTextHeight".} =
  let callback: proc (a0: string, a1: float32, a2: var uint32): bool {.closure, raises: [].} = proc (line: string, lineY: float32, lines: var uint32): bool {.closure, raises: [].} =
    true
  self.processHeightWrap(text, 0, 8.0, float32(a1), 0xffffffff'u32, a3, false, a2, callback)

proc getTextHeight(self: Font, text: string, scale: float32): int32 {.impl: "font_getTextHeightV2".} =
  var height = ftoi(8.0'f32 * scale)
  for c in text:
    if c == '\n':
      height = ftoi(float32(height) + self.getWrapHeight() * scale)
  ftoi(self.getScaleFactor() * float32(height))

proc getTranslationFactor(self: Font): Vec2 {.impl: "font_getTranslationFactor".} =
  Vec2(x: 0, y: if self.isMsdf: -1.3333333730697632'f32 else: 0'f32)

proc isScreenPixelAligned(self: Font): bool {.impl: "font_isScreenPixelAligned".} =
  not self.isMsdf

proc processLinesInBox(self: Font, text: string, a1: float32, a2: uint32, a3: bool, callback: proc (a0: string, a1: float32, a2: var uint32): bool {.closure, raises: [].}): int32 {.impl: "font_processLinesInBox".} =
  self.processHeightWrap(text, 0, 0, a1, a2, a3, false, 1.0, callback)

proc tickObfuscatedTextIndex(self: Font, dt: float32) {.impl: "font_tickObfuscatedTextIndex".} =
  var t = self.obfuscatedTime + dt
  self.obfuscatedTime = t
  if 0.75'f32 <= t:
    var index = self.obfuscatedTextIndex
    while true:
      t = t - 0.75'f32
      inc index
      if not (0.75'f32 <= t):
        break
    self.obfuscatedTime = t
    self.obfuscatedTextIndex = index

proc drawWordWrap(self: Font, text: string, x: float32, y: float32, width: float32, color: Color, scale: float32, a6: bool, a7: bool, a8: bool, material: ptr MceMaterialPtr) {.impl: "font_drawWordWrapV2".} =
  discard self.drawWordWrap(text, x, y, width, color, 0xffffffff'u32, scale, a6, a7, a8, material)

proc drawWordWrapMaxLine(self: Font, text: string, x: float32, y: float32, width: float32, color: Color, maxLines: int32, scale: float32, a7: bool, a8: bool, a9: bool, material: ptr MceMaterialPtr) {.impl: "font_drawWordWrapMaxLine".} =
  discard self.drawWordWrap(text, x, y, width, color, cast[uint32](maxLines), scale, a7, a8, a9, material)

proc clearCache(self: Font) {.impl: "font_clearCache".} =
  self.eraseCache()

proc append(self: FontGlyphQuad, tessellator: Tessellator) {.impl: "font_append".} =
  tessellator.color(self.color)
  let texel = 0.00390625'f32
  let slant = float32(self.unk18)
  tessellator.vertexUV(self.x - slant, self.unk8 + self.y, 0, self.u * texel, (self.unkc + self.v) * texel)
  tessellator.vertexUV((self.x + self.unk8) - slant, self.unk8 + self.y, 0, (self.u + self.unkc) * texel,
    (self.unkc + self.v) * texel)
  tessellator.vertexUV(slant + (self.unk8 + self.x), self.y, 0, (self.unkc + self.u) * texel, self.v * texel)
  tessellator.vertexUV(slant + self.x, self.y, 0, self.u * texel, texel * self.v)

proc getFontSheetLocation(self: Font, page: int32, a1: bool): ResourceLocation {.impl: "font_getFontSheetLocation".} =
  if page == 0 and not a1:
    return ResourceLocation(path: self.fontName)
  if self.unicodeFontName.len == 0:
    return ResourceLocation(path: Font.notFoundSheet)
  let location = ResourceLocation(path: self.getUnicodeFontNameWithPage(self.unicodeFontName, uint8(page and 0xff)))
  if self.textureGroup.getTexturePair(location) == nil:
    return ResourceLocation(path: Font.notFoundSheet)
  location

proc applyFormatCode(self: Font, code: char, color: ptr Color): bool =
  result = true
  if ColorFormat.IsColorCode(code):
    let found = ColorFormat.ColorFromChar(code)
    self.currentColor = if found == nil: Color.WHITE else: found[]
    return
  case code
  of 'k': self.unk34 = true
  of 'l': self.formatFlags = self.formatFlags or 0x100'u32
  of 'm': self.formatFlags = self.formatFlags or 0x10000'u32
  of 'n': self.formatFlags = self.formatFlags or 0x1000000'u32
  of 'o': self.formatFlags = (self.formatFlags and 0xffffff00'u32) or 1'u32
  of 'r':
    self.currentColor = color[]
    self.unk34 = false
    self.formatFlags = 0
  else: result = false

proc makeTextObjectRef(self: Font, text: string, color: ptr Color, a2: bool, a3: int32, a4: bool): FontTextObject {.raises: [].} =
  if self.unkc:
    self.currentColor = color[]
    self.unk34 = false
    self.formatFlags = 0
  let unicode = self.unkf or self.containsWideChar(text)
  result.color = color[]
  self.currentColor = color[]
  result.isUnicode = unicode
  result.unk1d = a4
  var caretY = 0'f32
  var caretX = 0'f32
  var codeCountdown = -1'i32
  var maxPage = 0'i32
  var y = 0'f32
  var x = 0'f32
  var countdown = a3
  var pos = 0
  var cp = 0'i32
  block scan:
    while true:
      var n: int32
      if a2:
        n = iter(text, pos, cp)
        if n < 1:
          break scan
        if cp >= 0xffff:
          cp = if self.isMsdf: 0x3f else: 0xfffd
        if codeCountdown == 0:
          self.currentColor.a = 0.5
          codeCountdown = -1
        elif codeCountdown > 0:
          dec codeCountdown
        pos += n
        if text.len - pos > 0 and cp == 0xa7:
          if self.applyFormatCode(text[pos], color):
            self.currentColor.a = 0.5
            codeCountdown = 0
          else:
            self.currentColor.a = result.color.a
      else:
        while true:
          n = iter(text, pos, cp)
          if n < 1:
            break scan
          if cp >= 0xffff:
            cp = if self.isMsdf: 0x3f else: 0xfffd
          if codeCountdown == 0:
            self.currentColor.a = 0.5
            codeCountdown = -1
          elif codeCountdown > 0:
            dec codeCountdown
          pos += n
          if text.len - pos < 1 or cp != 0xa7:
            break
          discard self.applyFormatCode(text[pos], color)
          self.currentColor.a = result.color.a
          pos += iter(text, pos, cp)
      let original = cp
      var page: int32
      var scan = false
      if cp == 0xa0 or cp == 0:
        cp = 0x20
        page = 0
        scan = unicode
      elif unicode:
        page = cp div 256
        scan = true
      else:
        if not self.unk34:
          let index = Font.asciiGlyphs.find(cp)
          if index >= 0:
            cp = int32(index)
        else:
          let width = self.getCharWidth(cp, false)
          var pick = 0'u32
          while true:
            let count = uint32(Font.asciiGlyphs.len)
            pick = 0
            if count != 0:
              pick = self.random.genrand_int32() mod count
            let other = self.getCharWidth(cast[int32](pick), false)
            if not (width < other or width > other):
              break
          cp = cast[int32](pick)
        page = cp div 256
        scan = cast[uint32](cp + 0xff) > 0x1fe'u32
      if scan:
        self.scanUnicodeCharacterWidth(original, cp, page, unicode)
        if not self.unicodeWidths.contains(cp):
          cp = if self.isMsdf: 0x3f else: 0xfffd
          page = cp shr 8
      if page >= maxPage:
        maxPage = page
      var advance = 0'f32
      if original == 10:
        y = y + (if self.isMsdf: 7.5'f32 else: 10.0'f32)
        x = 0
      else:
        let wide = page != 0 or unicode
        let italic = (self.formatFlags and 0xff'u32) != 0
        advance = self.buildChar(Font.glyphQuadPages[page], cp, self.currentColor, italic, x, y, wide)
        if (self.formatFlags and 0xff00'u32) != 0:
          let bold = if wide: 0.5'f32 else: 1.0'f32
          discard self.buildChar(Font.glyphQuadPages[page], cp, self.currentColor, italic, x + bold, y, wide)
          advance = advance + bold
      x = advance + x
      self.currentColor.a = result.color.a
      dec countdown
      if countdown == 0:
        caretX = x + -1.0'f32
        caretY = y
  if countdown == 1:
    caretX = x + -1.0'f32
  if a3 != -1 and countdown <= 0:
    y = caretY
    discard self.buildChar(Font.glyphQuadPages[0], 0x7c, Color.GREEN, false, (if 0'f32 > caretX: 0'f32 else: caretX), y, unicode)
  if maxPage < 0:
    return
  let tessellator = Tessellator.instance
  for page in 0'i32 .. maxPage:
    if Font.glyphQuadPages[page].len == 0:
      continue
    tessellator.begin(int32(Font.glyphQuadPages[page].len * 4))
    for quad in Font.glyphQuadPages[page]:
      quad.append(tessellator)
    Font.glyphQuadPages[page].setLen(0)
    if not tessellator.forceTessellateIntercept():
      var built = FontTextObjectPage(texture: newMceTexturePtr())
      construct(built.mesh)
      let texture = self.textureGroup.getTexture(self.getFontSheetLocation(page, unicode), false)
      built.texture.assign(texture)
      texture.destruct()
      var mesh = tessellator.`end`(nil, false)
      built.mesh.assign(mesh)
      mesh.destruct()
      result.pages.add built
    else:
      let scale = GuiData.getGuiScale()
      let texture = self.textureGroup.getTexture(self.getFontSheetLocation(page, unicode), false)
      let material = newMceMaterialPtr()
      var named: MceMaterialPtr
      if self.isMsdf:
        named = newMceMaterialPtr(MceRenderMaterialGroup.common, "ui_text_msdf")
      elif trunc32(scale) mod 2 == 1 and result.isUnicode:
        named = newMceMaterialPtr(MceRenderMaterialGroup.common, "ui_text_smooth")
      else:
        named = newMceMaterialPtr(MceRenderMaterialGroup.common, "ui_text")
      material.assign(named)
      named.destruct()
      tessellator.triggerIntercept(material, texture)
      material.destruct()
      texture.destruct()

proc makeTextObject(self: Font, text: string, color: Color, a2: bool, a3: int32, a4: bool): FontTextObject {.impl: "font_makeTextObject".} =
  self.makeTextObjectRef(text, unsafeAddr color, a2, a3, a4)

proc buildChar(self: Font, quads: var seq[FontGlyphQuad], codepoint: int32, color: Color, a3: bool, a4: float32, a5: float32, a6: bool): float32 {.impl: "font_buildChar".} =
  if codepoint == 0x20:
    return self.getCharWidth(0x20, a6)
  result = self.getCharWidth(codepoint, a6)
  var offset = 0'f32
  if a6 or (codepoint > 0xff and cast[uint32](codepoint) < 0x10000'u32):
    if self.unicodeOffsets.contains(codepoint):
      offset = self.unicodeOffsets.getOrDefault(codepoint)
  quads.add FontGlyphQuad(x: offset + a4, y: a5, unk8: 8.0, unkc: cast[float32](0x417fd70a'u32),
    u: float32((codepoint and 0xf) shl 4), v: float32(codepoint and 0xf0), unk18: int32(a3), color: color)

proc getFormattingCodes(T: typedesc[Font], text: string): string {.impl: "font_getFormattingCodes".} =
  var pos = 0
  var cp = 0'i32
  while true:
    let n = iter(text, pos, cp)
    if n < 1:
      return
    if text.len - pos > n and cp == 0xa7:

      result = text.substr(pos, min(text.len, pos + n + 1) - 1)
    pos += n

proc render(self: FontTextObject, font: Font, material: ptr MceMaterialPtr) {.impl: "font_render".} =
  if Tessellator.instance.forceTessellateIntercept():
    return
  template f1(c: untyped, value: float32) =
    cast[ptr float32](c.data)[] = value
    c.dirty = true
  var used: MceMaterialPtr
  if not font.isMsdf:
    let scale = GuiData.getGuiScale()
    used = font.material
    if material == nil:
      if (self.isUnicode or font.unkf) and font.unke:
        if trunc32(scale) mod 2 == 1:
          used = font.materialSmooth
    else:
      used = material[]
  else:
    let top = MatrixStack.World.getTop()
    let size = (top.m[5] + top.m[0]) * 0.5'f32
    let constants = MceGlobalConstantBuffers.instance.textConstants
    f1(constants.glyphSmoothRadius, 1.0'f32 / (size * GuiData.getGuiScale()))
    f1(constants.glyphCutoff, 0.5'f32)
    let scale = trunc32(GuiData.getGuiScale())
    var cutoff = cast[float32](0x3ee66666'u32)
    if scale == 1:
      cutoff = cast[float32](0x3c23d700'u32)
    if scale == 2:
      cutoff = 0.25'f32
    f1(constants.outlineCutoff, cutoff)
    let outline = cast[ptr array[4, float32]](constants.outlineColor.data)
    outline[0] = self.color.r
    outline[1] = self.color.g
    outline[2] = self.color.b
    outline[3] = self.color.a
    constants.outlineColor.dirty = true
    let offset = cast[ptr array[2, float32]](constants.shadowOffset.data)
    if not self.unk1d:
      f1(constants.shadowSmoothRadius, 0'f32)
      offset[0] = 0
      offset[1] = 0
    else:
      f1(constants.shadowSmoothRadius, 0.125'f32)
      let shadow = cast[ptr array[4, float32]](constants.shadowColor.data)
      shadow[0] = self.color.r * 0.25'f32
      shadow[1] = self.color.g * 0.25'f32
      shadow[2] = 0.25'f32 * self.color.b
      shadow[3] = self.color.a
      constants.shadowColor.dirty = true
      offset[0] = 0.00390625'f32
      offset[1] = 0.00390625'f32
    constants.shadowOffset.dirty = true
    constants.sync(MceRenderContextImmediate.get()[])
    used = font.materialMsdf
  for page in self.pages:
    page.mesh.render(used, page.texture, 0, 0)

proc onAppSuspended(self: Font) {.impl: "font_onAppSuspended".} =
  self.eraseCache()

proc getGlyphLocations(T: typedesc[Font]): ptr seq[ResourceLocation] {.impl: "font_getGlyphLocations".} =
  addr Font.glyphLocations
