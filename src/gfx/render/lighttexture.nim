import api
import gfxrendertypes

proc construct(self: var LightTexture, pair: var TexturePair) {.impl: "lighttexture_construct".} =
  self.lastData = LightTextureData(unk10: 3)
  self.texturePair = addr pair
  let data = cast[ptr UncheckedArray[uint32]](getImageData(pair.textureData, 0, 0))
  for i in 0 ..< 0x100:
    data[i] = 0xffff0000'u32
  pair.sync()

proc refresh(self: var LightTexture, data: LightTextureData, a1: float32, a2: float32, a3: bool) {.impl: "lighttexture_refresh".} =
  const eps = 0.009999999776482582'f32
  template ne(a, b: float32): bool = a < b or a > b
  template lower(a, b: float32): float32 = (if a < b: a else: b)
  template upper(a, b: float32): float32 = (if a > b: a else: b)
  let old = self.lastData
  var changed = (abs(old.unk0[2] - data.unk0[2]) + abs(old.unk0[0] - data.unk0[0])) + abs(old.unk0[1] - data.unk0[1]) >= eps
  if not changed: changed = abs(data.unk18 - old.unk18) >= eps
  if not changed: changed = data.unk10 != old.unk10
  if not changed: changed = ne(data.unk14, old.unk14)
  if not changed: changed = abs(data.unk1c - old.unk1c) >= eps
  if not changed: changed = data.unk20 != old.unk20
  if not changed and data.unk20: changed = ne(data.unk24, old.unk24)
  if not changed: changed = data.unk28 != old.unk28
  if not changed: changed = data.unk2c != old.unk2c
  if not changed:
    return
  let pixels = cast[ptr UncheckedArray[uint32]](getImageData(self.texturePair.textureData, 0, 0))
  let one = 1.0'f32
  let skyScale = 0.949999988079071'f32 * data.unk18 + 0.05000000074505806'f32
  let flashScale = -0.6000000238418579'f32 * a2 + one
  for i in 0 ..< 0x100:
    let sky = data.unk2c[i shr 4]
    let blk = data.unk2c[i and 0xf]
    let t = data.unkc * 0.30000001192092896'f32
    let base = (one - t) * (sky * skyScale)
    var r, g, b: float32
    if data.unk28 > 0:
      r = sky
      g = sky
      b = sky
    else:
      r = base + (t * sky) * data.unk0[0]
      g = base + (t * sky) * data.unk0[1]
      b = (sky * data.unk0[2]) * t + base
    let blk16 = blk * 1.600000023841858'f32
    let dim = data.unk18 * 0.6499999761581421'f32 + 0.3499999940395355'f32
    let blockG = (blk * 0.5760000348091125'f32 + 0.6399999856948853'f32) * blk16
    let blockB = ((blk * 0.9600000381469727'f32) * blk16 + 0.4000000059604645'f32) * blk16
    r = blk16 + r * dim
    g = blockG + g * dim
    b = b + blockB
    if a3:
      r = r * 0.9599999785423279'f32 + 0.029999999329447746'f32
      g = g * 0.9599999785423279'f32 + 0.029999999329447746'f32
      b = b * 0.9599999785423279'f32 + 0.029999999329447746'f32
    if not (0.0'f32 >= data.unk1c):
      let f = (data.unk1c - self.lastData.unk1c) * a1 + self.lastData.unk1c
      let m0 = (one - f) + f * 0.699999988079071'f32
      let m1 = (one - f) + f * 0.6000000238418579'f32
      r = r * m0
      g = g * m1
      b = b * m1
    if data.unk10 != 0:
      r = blk * 1.2000000476837158'f32 + 0.2199999988079071'f32
      g = 0.75'f32 * blockG + 0.2800000011920929'f32
      b = blockB * 0.75'f32 + 0.25'f32
    if a2 > 0.0'f32:
      r = r * flashScale + a2
      g = g * flashScale + a2
      b = b * flashScale + a2
    if data.unk20:
      var m = lower(one / b, one / r)
      m = lower(m, one / g)
      m = m * data.unk24 + (one - data.unk24)
      r = r * m
      g = g * m
      b = b * m
    r = lower(r, one)
    g = lower(g, one)
    b = lower(b, one)
    let u = data.unk14
    var qr = one - r
    qr = qr * qr
    qr = one - qr * qr
    var qg = one - g
    qg = qg * qg
    qg = one - qg * qg
    var qb = one - b
    qb = qb * qb
    qb = one - qb * qb
    let keep = one - u
    var cr = qr * u + r * keep
    var cg = qg * u + g * keep
    var cb = qb * u + keep * b
    if a3:
      cr = cr * 0.9599999785423279'f32 + 0.029999999329447746'f32
      cg = cg * 0.9599999785423279'f32 + 0.029999999329447746'f32
      cb = cb * 0.9599999785423279'f32 + 0.029999999329447746'f32
    cr = upper(lower(cr, one), 0.0'f32)
    cg = upper(lower(cg, one), 0.0'f32)
    cb = upper(lower(cb, one), 0.0'f32)
    pixels[i] = cast[uint32](Color(r: cr, g: cg, b: cb, a: 1.0'f32).toABGR())
  LightTexture.mLastUploadedData = pixels
  self.lastData = data
  self.texturePair[].sync()

proc getColorForUV(T: typedesc[LightTexture], uv: BrightnessPair): Color {.impl: "lighttexture_getColorForUV".} =
  let shift = -0.5'f32
  let colSource = float32(uv.blk.value) + shift
  let rowSource = float32(uv.sky.value) + shift
  var col = 0'f32
  if colSource >= 0'f32:
    col = colSource
    if colSource >= 15'f32:
      col = 14'f32
  var row = 0'f32
  if rowSource >= 0'f32:
    row = rowSource
    if rowSource >= 15'f32:
      row = 14'f32
  var colIndex = cvttss2si32(col)
  if float32(colIndex) > col:
    colIndex -= 1
  var rowIndex = cvttss2si32(row)
  if float32(rowIndex) > row:
    rowIndex -= 1
  let fx = col - float32(colIndex)
  let fy = row - float32(rowIndex)
  let ifx = 1'f32 - fx
  let ify = 1'f32 - fy
  let base = int(rowIndex) * 16 + int(colIndex)
  let data = LightTexture.mLastUploadedData
  let c00 = data[base]
  let c10 = data[base + 0x10]
  let c01 = data[base + 1]
  let c11 = data[base + 0x11]
  template channel(c: uint32, shift: int): float32 = float32(int32((c shr uint32(shift)) and 0xff'u32))
  template mix(shift: int): float32 =
    ((channel(c11, shift) * fx + channel(c10, shift) * ifx) * fy + (channel(c01, shift) * fx + channel(c00, shift) * ifx) * ify) * cast[float32](0x3b808081'u32)
  result.r = mix(0)
  result.g = mix(8)
  result.b = mix(16)
  result.a = mix(24)
