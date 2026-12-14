import api
import std/strutils

const textSpace = " "

const textHyphen = "-"

const textExtend = "..."

proc construct(self: MinecraftUIMeasureStrategy, client: ClientInstance) {.impl: "minecraftuimeasurestrategy_construct".} = discard

proc destruct(self: MinecraftUIMeasureStrategy) {.impl: "minecraftuimeasurestrategy_destruct".} = discard

proc measureText(self: MinecraftUIMeasureStrategy, font: Font, text: string, a2: int32, a3: int32, a4: bool, a5: bool, a6: float32, a7: bool, a8: int32): MeasureResult {.impl: "minecraftuimeasurestrategy_measureText".} =
  self.measureTextImpl(font, text, a2, a3, a4, a5, a6, a7, a8)

proc measureTextImpl(self: MinecraftUIMeasureStrategy, font: Font, text: string, a2: int32, a3: int32, a4: bool, a5: bool, a6: float32, a7: bool, a8: int32): MeasureResult {.impl: "minecraftuimeasurestrategy_measureTextImpl".} =
  let maxWidth = a2
  let maxHeight = a3
  let scale = a6
  let heightFactor = if a5: 9.0'f32 else: 8.0'f32
  var word = ""
  var line = ""
  var joined = ""
  var lines: seq[string]
  var caretOffsets: seq[int32]
  let spaceLength = font.getLineLength(textSpace, 1.0'f32, false)
  if maxHeight < 8 or maxWidth < ftoi(float32(spaceLength) * scale):
    construct(result, "", GlmVec2(x: float32(maxWidth), y: float32(maxHeight)), @[], 0.0'f32)
    return
  let lineAdvance = 10.0'f32 * scale
  var position = 0'u32
  var caret = 0'i32
  var height = 0'i32
  var finished = false
  while true:
    var wordLength = 0'i32
    var last = position
    if position < uint32(text.len):
      let c = text[int(position)]
      if c != '\n' and c != ' ':
        var found = text.find(' ', int(position))
        if found == -1:
          found = text.len
        last = uint32(found) - 1'u32
        let newline = text.find('\n', int(position))
        if newline != -1:
          if uint32(newline) - 1'u32 < last:
            last = uint32(newline) - 1'u32
      wordLength = cast[int32]((1'u32 - position) + last)
    if maxHeight < height +% ftoi(heightFactor * scale):
      break
    if wordLength < 1:
      if line.len != 0:
        lines.add line
        height = ftoi(float32(height) + lineAdvance)
      finished = true
      break
    word = text.substr(int(position), int(position) + int(wordLength) - 1)
    let candidate = line & word
    if maxWidth < font.getLineLength(candidate, scale, a4):
      if maxWidth < font.getLineLength(word, scale, a4):
        while true:
          if font.getLineLength(word, scale, a4) <= maxWidth:
            break
          let taken = self.fillLineWithHyphenWord(font, line, word, a4, maxWidth, scale)
          if a7 and 1 < taken:
            for i in 0 ..< taken - 1:
              caretOffsets.add caret
          line.add '\n'
          lines.add line
          if word == textSpace:
            word.setLen(0)
            caret = caret +% 1
          else:
            caret = caret +% 2
          line.setLen(0)
          height = ftoi(float32(height) + lineAdvance)
          if not (height +% ftoi(heightFactor * scale) <= maxHeight):
            break
        line = word
        if a7:
          for i in 0 ..< word.len:
            caretOffsets.add caret
      else:
        line.add '\n'
        lines.add line
        var nextCaret = caret +% 1
        if word == textSpace:
          word.setLen(0)
          nextCaret = caret
        line = word
        height = ftoi(float32(height) + lineAdvance)
        if a7:
          for i in 0 ..< word.len:
            caretOffsets.add nextCaret
        caret = nextCaret
    else:
      line = candidate
      if a7:
        for i in 0 ..< word.len:
          caretOffsets.add caret
    if line.len != 0:
      if line[^1] == '\n':
        lines.add line
        line.setLen(0)
        height = ftoi(float32(height) + lineAdvance)
    position = last + 1'u32
  if not finished and lines.len != 0:
    line = lines[^1]
    lines.setLen(lines.len - 1)
    if not a7:
      self.fillLineWithExtend(font, line, a4, maxWidth, scale)
    line.add '\n'
    lines.add line
  var width = 0'i32
  for item in lines:
    joined.add item
    let length = font.getLineLength(item, scale, a4)
    if width < length:
      width = length
  var caretIndex = a8
  if caretIndex == -1 or int32(caretOffsets.len) < caretIndex:
    caretIndex = int32(caretOffsets.len) - 1
  var caretLine = 1'i32
  if 0 < caretIndex and lines.len != 0:
    var remaining = caretIndex +% caretOffsets[caretIndex - 1]
    for item in lines:
      let length = int32(item.len)
      caretLine = caretLine +% int32(0 < remaining -% length)
      if remaining <= length:
        break
      remaining = remaining -% length
  var size = GlmVec2(x: float32(width), y: float32(height))
  if not (size.y >= lineAdvance):
    size.y = lineAdvance
  construct(result, joined, size, caretOffsets, float32(caretLine) * lineAdvance)

proc measureTextHeight(self: MinecraftUIMeasureStrategy, font: Font, text: string, a2: int32, a3: bool, a4: bool, a5: float32, a6: bool, a7: int32): MeasureResult {.impl: "minecraftuimeasurestrategy_measureTextHeight".} =
  self.measureTextImpl(font, text, a2, 0x7fffffff'i32, a3, a4, a5, a6, a7)

proc measureTextWidth(self: MinecraftUIMeasureStrategy, font: Font, text: string, a2: bool, a3: bool, a4: float32, a5: bool, a6: int32): MeasureResult {.impl: "minecraftuimeasurestrategy_measureTextWidth".} =
  self.measureTextImpl(font, text, 0x7fffffff'i32, 0x7fffffff'i32, a2, a3, a4, a5, a6)

proc getSpaceSize(self: MinecraftUIMeasureStrategy, font: Font, scale: float32): int32 {.impl: "minecraftuimeasurestrategy_getSpaceSize".} =
  let length = font.getLineLength(textSpace, 1.0'f32, false)
  result = ftoi(float32(length) * scale)

proc findNextWordPosition(self: MinecraftUIMeasureStrategy, text: string, start: uint32, separator: char, a3: var uint32, a4: var uint32): int32 {.impl: "minecraftuimeasurestrategy_findNextWordPosition".} =
  a3 = start
  a4 = start
  result = 0
  var last = start
  if start < uint32(text.len):
    let c = text[int(start)]
    if c != separator and c != '\n':
      var found = text.find(separator, int(a3))
      if found == -1:
        found = text.len
      a4 = uint32(found) - 1'u32
      let newline = text.find('\n', int(a3))
      last = a4
      if newline != -1:
        let before = uint32(newline) - 1'u32
        if before < a4:
          a4 = before
          last = before
    result = cast[int32]((last + 1'u32) - a3)

proc fillLineWithExtend(self: MinecraftUIMeasureStrategy, font: Font, line: var string, a2: bool, maxWidth: int32, scale: float32) {.impl: "minecraftuimeasurestrategy_fillLineWithExtend".} =
  let extendWidth = font.getLineLength(textExtend, scale, a2)
  var length = line.len
  if maxWidth < extendWidth:
    line.setLen(0)
  else:
    while true:
      doAssert length != 0
      line.setLen(length - 1)
      line.add textExtend
      if font.getLineLength(line, scale, a2) <= maxWidth:
        break
      doAssert line.len >= textExtend.len
      line.setLen(line.len - textExtend.len)
      length = line.len

proc willTextFitOnOneLine(self: MinecraftUIMeasureStrategy, font: Font, text: string, a2: bool, maxWidth: int32, scale: float32): bool {.impl: "minecraftuimeasurestrategy_willTextFitOnOneLine".} =
  result = font.getLineLength(text, scale, a2) <= maxWidth

proc fillCaretOffsets(self: MinecraftUIMeasureStrategy, offsets: var seq[int32], a1: int32, a2: int32) {.impl: "minecraftuimeasurestrategy_fillCaretOffsets".} =
  for i in 0 ..< a1:
    offsets.add a2

proc fillLineWithHyphenWord(self: MinecraftUIMeasureStrategy, font: Font, line: var string, word: var string, a3: bool, maxWidth: int32, scale: float32): int32 {.impl: "minecraftuimeasurestrategy_fillLineWithHyphenWord".} =
  let lineWidth = font.getLineLength(line, scale, a3)
  let hyphenLength = font.getLineLength(textHyphen, 1.0'f32, false)
  var hyphenWidth = 0'i32
  if I18n.languageSupportsHypenSplitting():
    hyphenWidth = ftoi(float32(hyphenLength) * scale)
  var taken = 0'i32
  if hyphenWidth +% lineWidth <= maxWidth:
    let wordLength = Util.utf8len(word, true)
    var keptWord = word
    var keptLine = line
    var rest = Util.utf8substring(word, 0, wordLength + 1)
    var candidate = line & Util.utf8substring(word, 0, 0)
    var reserve = 0'i32
    if I18n.languageSupportsHypenSplitting():
      let length = font.getLineLength(textHyphen, 1.0'f32, false)
      if I18n.languageSupportsHypenSplitting():
        reserve = ftoi(float32(length) * scale)
    var overflowed = false
    while true:
      if maxWidth < font.getLineLength(candidate, scale, a3) +% reserve:
        overflowed = true
        break
      keptWord = rest
      keptLine = candidate
      inc taken
      rest = Util.utf8substring(word, taken, wordLength + 1)
      candidate = line & Util.utf8substring(word, 0, taken)
      if keptWord.len == 0:
        break
    word = keptWord
    line = keptLine
    if overflowed and I18n.languageSupportsHypenSplitting():
      line.add textHyphen
  result = taken

proc getLineLength(self: MinecraftUIMeasureStrategy, font: Font, text: string, a2: bool, scale: float32): int32 {.impl: "minecraftuimeasurestrategy_getLineLength".} =
  result = font.getLineLength(text, scale, a2)

proc getHyphenSize(self: MinecraftUIMeasureStrategy, font: Font, scale: float32): int32 {.impl: "minecraftuimeasurestrategy_getHyphenSize".} =
  let length = font.getLineLength(textHyphen, 1.0'f32, false)
  result = 0
  if I18n.languageSupportsHypenSplitting():
    result = ftoi(float32(length) * scale)

proc getExtendSize(self: MinecraftUIMeasureStrategy, font: Font, scale: float32): int32 {.impl: "minecraftuimeasurestrategy_getExtendSize".} =
  let length = font.getLineLength(textExtend, 1.0'f32, false)
  result = ftoi(float32(length) * scale)
