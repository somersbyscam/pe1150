import api

proc construct(self: SkinInfoData) {.impl: "skininfodata_construct".} =
  self.unk4 = false
  self.geometryName = ""
  self.capeName = ""
  self.skinId = ""
  self.visualModel = nil

proc dropVisualModel(self: SkinInfoData) =
  let old = self.visualModel
  self.visualModel = nil
  if old != nil:
    old.destruct()

proc destruct(self: SkinInfoData) {.impl: "skininfodata_destruct".} =
  self.dropVisualModel()

proc getTexturePair(self: SkinInfoData): ptr TexturePair {.impl: "skininfodata_getTexturePair".} =
  nil

proc updateSkin(self: SkinInfoData, skinId: string, data: seq[uint8]) {.impl: "skininfodata_updateSkin".} =
  self.skinId = skinId

  self.dropVisualModel()

proc mirrorPart(data: var seq[uint8], dstX: int, dstY: int, width: int, height: int, srcLastX: int, srcY: int) =
  for y in 0 ..< height:
    for x in 0 ..< width:
      let d = ((dstX + x) + (dstY + y) * 0x40) * 4
      let s = ((srcLastX - x) + (srcY + y) * 0x40) * 4
      for b in 0 .. 3:
        data[d + b] = data[s + b]

proc validateRegion(data: var seq[uint8], x0: int, y0: int, x1: int, y1: int, threshold: float32, invArea: float32, keep: bool): bool =
  var count: int32 = 0
  for y in y0 ..< y1:
    for x in x0 ..< x1:
      let i = (x + y * 0x40) * 4 + 3
      if data[i] < 0x1a'u8:
        inc count
        data[i] = 0
      else:
        data[i] = 0xff
  if count == 0:
    return false
  if threshold < float32(count) * invArea and not keep:
    for y in y0 ..< y1:
      for x in x0 ..< x1:
        data[(x + y * 0x40) * 4 + 3] = 0xff
    return false
  true

proc validateAndResizeSkinData(self: SkinInfoData, data: var seq[uint8], a1: bool): bool {.impl: "skininfodata_validateAndResizeSkinData".} =
  if data.len == 0x2000:
    data.setLen(0x4000)
    mirrorPart(data, 16, 52, 12, 12, 11, 20)
    mirrorPart(data, 20, 48, 4, 4, 7, 16)
    mirrorPart(data, 24, 48, 4, 4, 11, 16)
    mirrorPart(data, 28, 52, 4, 12, 15, 20)
    mirrorPart(data, 32, 52, 12, 12, 51, 20)
    mirrorPart(data, 36, 48, 4, 4, 47, 16)
    mirrorPart(data, 40, 48, 4, 4, 51, 16)
    mirrorPart(data, 44, 52, 4, 12, 55, 20)
  elif data.len != 0x4000:
    data.setLen(0)
    return false
  let r0 = validateRegion(data, 0, 8, 32, 16, 0.6000000238418579'f32, 0.00390625'f32, a1)
  let r1 = validateRegion(data, 8, 0, 24, 8, 1.0'f32, 0.0078125'f32, a1)
  let r2 = validateRegion(data, 0, 20, 56, 32, 0.6000000238418579'f32, 0.0014880952658131719'f32, a1)
  let r3 = validateRegion(data, 4, 16, 12, 20, 1.0'f32, 0.03125'f32, a1)
  let r4 = validateRegion(data, 20, 16, 36, 20, 1.0'f32, 0.015625'f32, a1)
  let r5 = validateRegion(data, 44, 16, 52, 20, 1.0'f32, 0.03125'f32, a1)
  let r6 = validateRegion(data, 16, 52, 48, 64, 0.6000000238418579'f32, 0.0026041667442768812'f32, a1)
  let r7 = validateRegion(data, 20, 48, 28, 64, 1.0'f32, 0.0078125'f32, a1)
  let r8 = validateRegion(data, 36, 48, 44, 64, 1.0'f32, 0.0078125'f32, a1)
  self.setForceAlpha(data, 32, 0, 64, 32)
  self.setForceAlpha(data, 0, 32, 16, 48)
  self.setForceAlpha(data, 16, 32, 40, 48)
  self.setForceAlpha(data, 40, 32, 56, 48)
  self.setForceAlpha(data, 0, 48, 16, 64)
  self.setForceAlpha(data, 48, 48, 64, 64)
  r0 or r1 or r2 or r3 or r4 or r5 or r6 or r7 or r8

proc copySkinPart(self: SkinInfoData, a0: var seq[uint8], a1: int32, a2: int32, a3: int32, a4: int32, a5: int32, a6: int32, a7: int32, a8: int32) {.impl: "skininfodata_copySkinPart".} =
  let stepSrcX: int32 = if a5 < a7: 1 else: -1
  let stepSrcY: int32 = if a6 < a8: 1 else: -1
  if a1 - a3 == 0:
    return
  let stepX: int32 = if a3 < a1: -1 else: 1
  let stepY: int32 = if a4 < a2: -1 else: 1
  if a2 - a4 == 0:
    return
  let offX = int32(ord(a3 < a1))
  var x = a1 - offX
  var src = a5 + a6 * 0x40
  var dst = a1 - offX + (a2 - int32(ord(a4 < a2))) * 0x40
  while true:
    var s = src
    var d = dst
    var n = a2 - a4
    while true:
      for b in 0 .. 3:
        a0[int(d) * 4 + b] = a0[int(s) * 4 + b]
      s += stepSrcY * 0x40
      d += stepY * 0x40
      n += stepY
      if n == 0:
        break
    x += stepX
    src += stepSrcX
    dst += stepX
    if x == a3 - offX:
      break

proc validateAlpha(self: SkinInfoData, a0: var seq[uint8], a1: int32, a2: int32, a3: int32, a4: int32, a5: float32, a6: bool): bool {.impl: "skininfodata_validateAlpha".} =
  if not (a1 < a3 and a4 - a2 != 0 and a2 <= a4):
    return false
  var count: int32 = 0
  for x in a1 ..< a3:
    for y in a2 ..< a4:
      let i = int(x + y * 0x40) * 4 + 3
      if a0[i] < 0x1a'u8:
        inc count
        a0[i] = 0
      else:
        a0[i] = 0xff
  if count == 0:
    return false
  if not (float32(count) / float32((a3 - 1 - a1) * (a4 - a2) + a4 - a2) > a5):
    return true
  if a6:
    return true
  for x in a1 ..< a3:
    for y in a2 ..< a4:
      a0[int(x + y * 0x40) * 4 + 3] = 0xff
  false

proc setForceAlpha(self: SkinInfoData, a0: var seq[uint8], a1: int32, a2: int32, a3: int32, a4: int32) {.impl: "skininfodata_setForceAlpha".} =
  for x in a1 ..< a3:
    for y in a2 ..< a4:
      let i = int(x + y * 0x40) * 4 + 3
      if a0[i] < 0x1a'u8:
        a0[i] = 0
      else:
        a0[i] = 0xff

proc getSkinId(self: SkinInfoData): string {.impl: "skininfodata_getSkinId".} =
  self.skinId

proc getGeometryName(self: SkinInfoData): string {.impl: "skininfodata_getGeometryName".} =
  self.geometryName

proc getCapeName(self: SkinInfoData): string {.impl: "skininfodata_getCapeName".} =
  self.capeName

proc getVisualModel(self: SkinInfoData): PlayerModel {.impl: "skininfodata_getVisualModel".} =
  self.visualModel

proc setVisualModel(self: SkinInfoData, model: PlayerModel) {.impl: "skininfodata_setVisualModel".} =
  let old = self.visualModel
  self.visualModel = model
  if old != nil and old != model:
    old.destruct()

proc setNoAlpha(self: SkinInfoData, a0: var seq[uint8], a1: int32, a2: int32, a3: int32, a4: int32) {.impl: "skininfodata_setNoAlpha".} =
  for x in a1 ..< a3:
    for y in a2 ..< a4:
      a0[int(x + y * 0x40) * 4 + 3] = 0xff
