from std/math import floor

{.localPassC: "-ffp-contract=off -fno-fast-math".}
when defined(i386):
  {.localPassC: "-msse2 -mfpmath=sse".}

{.push checks: off, raises: [], tags: [].}

const
  M_PI_2 = 1.5707963267948966

func getFloatWord(x: float32): int32 {.inline.} =
  cast[int32](x)

func setFloatWord(w: uint32): float32 {.inline.} =
  cast[float32](w)

func setFloatWord(w: int32): float32 {.inline.} =
  cast[float32](w)

func getHighWord(x: float64): int32 {.inline.} =
  cast[int32](uint32(cast[uint64](x) shr 32))

func getLowWord(x: float64): uint32 {.inline.} =
  uint32(cast[uint64](x) and 0xffffffff'u64)

func setHighWord(x: float64, w: uint32): float64 {.inline.} =
  cast[float64]((cast[uint64](x) and 0xffffffff'u64) or (uint64(w) shl 32))

func setHighWord(x: float64, w: int32): float64 {.inline.} =
  setHighWord(x, cast[uint32](w))

func setLowWord(x: float64, w: uint32): float64 {.inline.} =
  cast[float64]((cast[uint64](x) and 0xffffffff00000000'u64) or uint64(w))

func insertWords(hi: uint32, lo: uint32): float64 {.inline.} =
  cast[float64]((uint64(hi) shl 32) or uint64(lo))

func insertWords(hi: int32, lo: uint32): float64 {.inline.} =
  insertWords(cast[uint32](hi), lo)

func fabsf(x: float32): float32 {.inline.} =
  setFloatWord(cast[uint32](x) and 0x7fffffff'u32)

func fabs(x: float64): float64 {.inline.} =
  cast[float64](cast[uint64](x) and 0x7fffffffffffffff'u64)

func copysignf(x: float32, y: float32): float32 {.inline.} =
  setFloatWord((cast[uint32](x) and 0x7fffffff'u32) or (cast[uint32](y) and 0x80000000'u32))

func copysign(x: float64, y: float64): float64 {.inline.} =
  setHighWord(x, (cast[uint32](getHighWord(x)) and 0x7fffffff'u32) or
    (cast[uint32](getHighWord(y)) and 0x80000000'u32))

func scalbnf(x: float32, n: int32): float32 =
  const
    two25 = 33554432.0'f32
    twom25 = 2.9802322e-08'f32
  let huge = 1.0e+30'f32
  let tiny = 1.0e-30'f32
  var x = x
  var ix = getFloatWord(x)
  var k = (ix and 0x7f800000) shr 23
  if k == 0:
    if (ix and 0x7fffffff) == 0:
      return x
    x = x * two25
    ix = getFloatWord(x)
    k = ((ix and 0x7f800000) shr 23) - 25
    if n < -50000:
      return tiny * x
  if k == 0xff:
    return x + x
  k = k + n
  if k > 0xfe:
    return huge * copysignf(huge, x)
  if k > 0:
    return setFloatWord((cast[uint32](ix) and 0x807fffff'u32) or cast[uint32](k shl 23))
  if k <= -25:
    if n > 50000:
      return huge * copysignf(huge, x)
    else:
      return tiny * copysignf(tiny, x)
  k += 25
  x = setFloatWord((cast[uint32](ix) and 0x807fffff'u32) or cast[uint32](k shl 23))
  x * twom25

func scalbn(x: float64, n: int32): float64 =
  const
    two54 = 1.8014398509481984e+16
    twom54 = 5.551115123125783e-17
  let huge = 1.0e+300
  let tiny = 1.0e-300
  var x = x
  var hx = getHighWord(x)
  let lx = getLowWord(x)
  var k = (hx and 0x7ff00000) shr 20
  if k == 0:
    if (lx or cast[uint32](hx and 0x7fffffff)) == 0:
      return x
    x = x * two54
    hx = getHighWord(x)
    k = ((hx and 0x7ff00000) shr 20) - 54
    if n < -50000:
      return tiny * x
  if k == 0x7ff:
    return x + x
  k = k + n
  if k > 0x7fe:
    return huge * copysign(huge, x)
  if k > 0:
    return setHighWord(x, (cast[uint32](hx) and 0x800fffff'u32) or cast[uint32](k shl 20))
  if k <= -54:
    if n > 50000:
      return huge * copysign(huge, x)
    else:
      return tiny * copysign(tiny, x)
  k += 54
  x = setHighWord(x, (cast[uint32](hx) and 0x800fffff'u32) or cast[uint32](k shl 20))
  x * twom54

func sqrtf(x: float32): float32 =
  const
    one = 1.0'f32
    tiny = 1.0e-30'f32
  let sign = int32.low
  var z: float32
  var ix = getFloatWord(x)
  var s, q, m, t, i, r: int32
  if (ix and 0x7f800000) == 0x7f800000:
    return x * x + x
  if ix <= 0:
    if (ix and not sign) == 0:
      return x
    elif ix < 0:
      return (x - x) / (x - x)
  m = ix shr 23
  if m == 0:
    i = 0
    while (ix and 0x00800000) == 0:
      ix = ix shl 1
      i += 1
    m -= i - 1
  m -= 127
  ix = (ix and 0x007fffff) or 0x00800000
  if (m and 1) != 0:
    ix += ix
  m = m shr 1
  ix += ix
  q = 0
  s = 0
  r = 0x01000000
  while r != 0:
    t = s + r
    if t <= ix:
      s = t + r
      ix -= t
      q += r
    ix += ix
    r = r shr 1
  if ix != 0:
    z = one - tiny
    if z >= one:
      z = one + tiny
      if z > one:
        q += 2
      else:
        q += q and 1
  ix = (q shr 1) + 0x3f000000
  ix += m shl 23
  setFloatWord(ix)

func sqrt(x: float64): float64 =
  const
    one = 1.0
    tiny = 1.0e-300
  const sign32 = 0x80000000'u32
  let sign = int32.low
  var z: float64
  var ix0 = getHighWord(x)
  var ix1 = getLowWord(x)
  var s0, q, m, t, i: int32
  var r, t1, s1, q1: uint32
  if (ix0 and 0x7ff00000) == 0x7ff00000:
    return x * x + x
  if ix0 <= 0:
    if (cast[uint32](ix0 and not sign) or ix1) == 0:
      return x
    elif ix0 < 0:
      return (x - x) / (x - x)
  m = ix0 shr 20
  if m == 0:
    while ix0 == 0:
      m -= 21
      ix0 = ix0 or cast[int32](ix1 shr 11)
      ix1 = ix1 shl 21
    i = 0
    while (ix0 and 0x00100000) == 0:
      ix0 = ix0 shl 1
      i += 1
    m -= i - 1
    ix0 = ix0 or cast[int32](ix1 shr (32 - i))
    ix1 = ix1 shl i
  m -= 1023
  ix0 = (ix0 and 0x000fffff) or 0x00100000
  if (m and 1) != 0:
    ix0 += ix0 + cast[int32]((ix1 and sign32) shr 31)
    ix1 += ix1
  m = m shr 1
  ix0 += ix0 + cast[int32]((ix1 and sign32) shr 31)
  ix1 += ix1
  q = 0
  q1 = 0
  s0 = 0
  s1 = 0
  r = 0x00200000'u32
  while r != 0:
    t = s0 + cast[int32](r)
    if t <= ix0:
      s0 = t + cast[int32](r)
      ix0 -= t
      q += cast[int32](r)
    ix0 += ix0 + cast[int32]((ix1 and sign32) shr 31)
    ix1 += ix1
    r = r shr 1
  r = sign32
  while r != 0:
    t1 = s1 + r
    t = s0
    if t < ix0 or (t == ix0 and t1 <= ix1):
      s1 = t1 + r
      if (t1 and sign32) == sign32 and (s1 and sign32) == 0:
        s0 += 1
      ix0 -= t
      if ix1 < t1:
        ix0 -= 1
      ix1 -= t1
      q1 += r
    ix0 += ix0 + cast[int32]((ix1 and sign32) shr 31)
    ix1 += ix1
    r = r shr 1
  if (cast[uint32](ix0) or ix1) != 0:
    z = one - tiny
    if z >= one:
      z = one + tiny
      if q1 == 0xffffffff'u32:
        q1 = 0
        q += 1
      elif z > one:
        if q1 == 0xfffffffe'u32:
          q += 1
        q1 += 2
      else:
        q1 += q1 and 1
  ix0 = (q shr 1) + 0x3fe00000
  ix1 = q1 shr 1
  if (q and 1) == 1:
    ix1 = ix1 or sign32
  ix0 += m shl 20
  insertWords(ix0, ix1)

const
  ipio2 = [
      0xA2F983, 0x6E4E44, 0x1529FC, 0x2757D1, 0xF534DD, 0xC0DB62, 0x95993C, 0x439041, 0xFE5163,
      0xABDEBB, 0xC561B7, 0x246E3A, 0x424DD2, 0xE00649, 0x2EEA09, 0xD1921C, 0xFE1DEB, 0x1CB129,
      0xA73EE8, 0x8235F5, 0x2EBB44, 0x84E99C, 0x7026B4, 0x5F7E41, 0x3991D6, 0x398353, 0x39F49C,
      0x845F8B, 0xBDF928, 0x3B1FF8, 0x97FFDE, 0x05980F, 0xEF2F11, 0x8B5A0A, 0x6D1F6D, 0x367ECF,
      0x27CB09, 0xB74F46, 0x3F669E, 0x5FEA2D, 0x7527BA, 0xC7EBE5, 0xF17B3D, 0x0739F7, 0x8A5292,
      0xEA6BFB, 0x5FB11F, 0x8D5D08, 0x560330, 0x46FC7B, 0x6BABF0, 0xCFBC20, 0x9AF436, 0x1DA9E3,
      0x91615E, 0xE61B08, 0x659985, 0x5F14A0, 0x68408D, 0xFFD880, 0x4D7327, 0x310606, 0x1556CA,
      0x73A8C9, 0x60E27B, 0xC08C6B, 0x47C419, 0xC367CD, 0xDCE809, 0x2A8359, 0xC4768B, 0x961CA6,
      0xDDAF44, 0xD15719, 0x053EA5, 0xFF0705, 0x3F7E33, 0xE832C2, 0xDE4F98, 0x327DBB, 0xC33D26,
      0xEF6B1E, 0x5EF89F, 0x3A1F35, 0xCAF27F, 0x1D87F1, 0x21907C, 0x7C246A, 0xFA6ED5, 0x772D30,
      0x433B15, 0xC614B5, 0x9D19C3, 0xC2C4AD, 0x414D2C, 0x5D000C, 0x467D86, 0x2D71E3, 0x9AC69B,
      0x006233, 0x7CD2B4, 0x97A7B4, 0xD55537, 0xF63ED7, 0x1810A3, 0xFC764D, 0x2A9D64, 0xABD770,
      0xF87C63, 0x57B07A, 0xE71517, 0x5649C0, 0xD9D63B, 0x3884A7, 0xCB2324, 0x778AD6, 0x23545A,
      0xB91F00, 0x1B0AF1, 0xDFCE19, 0xFF319F, 0x6A1E66, 0x615799, 0x47FBAC, 0xD87F7E, 0xB76522,
      0x89E832, 0x60BFE6, 0xCDC4EF, 0x09366C, 0xD43F5D, 0xD7DE16, 0xDE3B58, 0x929BDE, 0x2822D2,
      0xE88628, 0x4D58E2, 0x32CAC6, 0x16E308, 0xCB7DE0, 0x50C017, 0xA71DF3, 0x5BE018, 0x34132E,
      0x621283, 0x014883, 0x5B8EF5, 0x7FB0AD, 0xF2E91E, 0x434A48, 0xD36710, 0xD8DDAA, 0x425FAE,
      0xCE616A, 0xA4280A, 0xB499D3, 0xF2A606, 0x7F775C, 0x83C2A3, 0x883C61, 0x78738A, 0x5A8CAF,
      0xBDD76F, 0x63A62D, 0xCBBFF4, 0xEF818D, 0x67C126, 0x45CA55, 0x36D9CA, 0xD2A828, 0x8D61C2,
      0x77C912, 0x142604, 0x9B4612, 0xC459C4, 0x44C5C8, 0x91B24D, 0xF31700, 0xAD43D4, 0xE54929,
      0x10D5FD, 0xFCBE00, 0xCC941E, 0xEECE70, 0xF53E13, 0x80F1EC, 0xC3E7B3, 0x28F8C7, 0x940593,
      0x3E71C1, 0xB3092E, 0xF3450B, 0x9C1288, 0x7B20AB, 0x9FB52E, 0xC29247, 0x2F327B, 0x6D550C,
      0x90A772, 0x1FE76B, 0x96CB31, 0x4A1679, 0xE27941, 0x89DFF4, 0x9794E8, 0x84E6E2, 0x973199,
      0x6BED88, 0x365F5F, 0x0EFDBB, 0xB49A48, 0x6CA467, 0x427271, 0x325D8D, 0xB8159F, 0x09E5BC,
      0x25318D, 0x3974F7, 0x1C0530, 0x010C0D, 0x68084B, 0x58EE2C, 0x90AA47, 0x02E774, 0x24D6BD,
      0xA67DF7, 0x72486E, 0xEF169F, 0xA6948E, 0xF691B4, 0x5153D1, 0xF20ACF, 0x339820, 0x7E4BF5,
      0x6863B2, 0x5F3EDD, 0x035D40, 0x7F8985, 0x295255, 0xC06437, 0x10D86D, 0x324832, 0x754C5B,
      0xD4714E, 0x6E5445, 0xC1090B, 0x69F52A, 0xD56614, 0x9D0727, 0x50045D, 0xDB3BB4, 0xC576EA,
      0x17F987, 0x7D6B49, 0xBA271D, 0x296996, 0xACCCC6, 0x5414AD, 0x6AE290, 0x89D988, 0x50722C,
      0xBEA404, 0x940777, 0x7030F3, 0x27FC00, 0xA871EA, 0x49C266, 0x3DE064, 0x83DD97, 0x973FA3,
      0xFD9443, 0x8C860D, 0xDE4131, 0x9D3992, 0x8C70DD, 0xE7B717, 0x3BDF08, 0x2B3715, 0xA0805C,
      0x93805A, 0x921110, 0xD8E80F, 0xAF806C, 0x4BFFDB, 0x0F9038, 0x761859, 0x15A562, 0xBBCB61,
      0xB989C7, 0xBD4010, 0x04F2D2, 0x277549, 0xF6B6EB, 0xBB22DB, 0xAA140A, 0x2F2689, 0x768364,
      0x333B09, 0x1A940E, 0xAA3A51, 0xC2A31D, 0xAEEDAF, 0x12265C, 0x4DC26D, 0x9C7A2D, 0x9756C0,
      0x833F03, 0xF6F009, 0x8C402B, 0x99316D, 0x07B439, 0x15200C, 0x5BC3D8, 0xC492F5, 0x4BADC6,
      0xA5CA4E, 0xCD37A7, 0x36A9E6, 0x9492AB, 0x6842DD, 0xDE6319, 0xEF8C76, 0x528B68, 0x37DBFC,
      0xABA1AE, 0x3115DF, 0xA1AE00, 0xDAFB0C, 0x664D64, 0xB705ED, 0x306529, 0xBF5657, 0x3AFF47,
      0xB9F96A, 0xF3BE75, 0xDF9328, 0x3080AB, 0xF68C66, 0x15CB04, 0x0622FA, 0x1DE4D9, 0xA4B33D,
      0x8F1B57, 0x09CD36, 0xE9424E, 0xA4BE13, 0xB52333, 0x1AAAF0, 0xA8654F, 0xA5C1D2, 0x0F3F0B,
      0xCD785B, 0x76F923, 0x048B7B, 0x721789, 0x53A6C6, 0xE26E6F, 0x00EBEF, 0x584A9B, 0xB7DAC4,
      0xBA66AA, 0xCFCF76, 0x1D02D1, 0x2DF1B1, 0xC1998C, 0x77ADC3, 0xDA4886, 0xA05DF7, 0xF480C6,
      0x2FF0AC, 0x9AECDD, 0xBC5C3F, 0x6DDED0, 0x1FC790, 0xB6DB2A, 0x3A25A3, 0x9AAF00, 0x9353AD,
      0x0457B6, 0xB42D29, 0x7E804B, 0xA707DA, 0x0EAA76, 0xA1597B, 0x2A1216, 0x2DB7DC, 0xFDE5FA,
      0xFEDB89, 0xFDBE89, 0x6C76E4, 0xFCA906, 0x70803E, 0x156E85, 0xFF87FD, 0x073E28, 0x336761,
      0x86182A, 0xEABD4D, 0xAFE7B3, 0x6E6D8F, 0x396795, 0x5BBF31, 0x48D784, 0x16DF30, 0x432DC7,
      0x356125, 0xCE70C9, 0xB8CB30, 0xFD6CBF, 0xA200A4, 0xE46C05, 0xA0DD5A, 0x476F21, 0xD21262,
      0x845CB9, 0x496170, 0xE0566B, 0x015299, 0x375550, 0xB7D51E, 0xC4F133, 0x5F6E13, 0xE4305D,
      0xA92E85, 0xC3B21D, 0x3632A1, 0xA4B708, 0xD4B1EA, 0x21F716, 0xE4698F, 0x77FF27, 0x80030C,
      0x2D408D, 0xA0CD4F, 0x99A520, 0xD3A2B3, 0x0A5D2F, 0x42F9B4, 0xCBDA11, 0xD0BE7D, 0xC1DB9B,
      0xBD17AB, 0x81A2CA, 0x5C6A08, 0x17552E, 0x550027, 0xF0147F, 0x8607E1, 0x640B14, 0x8D4196,
      0xDEBE87, 0x2AFDDA, 0xB6256B, 0x34897B, 0xFEF305, 0x9EBFB9, 0x4F6A68, 0xA82A4A, 0x5AC44F,
      0xBCF82D, 0x985AD7, 0x95C7F4, 0x8D4D0D, 0xA63A20, 0x5F57A4, 0xB13F14, 0x953880, 0x0120CC,
      0x86DD71, 0xB6DEC9, 0xF560BF, 0x11654D, 0x6B0701, 0xACB08C, 0xD0C0B2, 0x485551, 0x0EFB1E,
      0xC37295, 0x3B06A3, 0x3540C0, 0x7BDC06, 0xCC45E0, 0xFA294E, 0xC8CAD6, 0x41F3E8, 0xDE647C,
      0xD8649B, 0x31BED9, 0xC397A4, 0xD45877, 0xC5E369, 0x13DAF0, 0x3C3ABA, 0x461846, 0x5F7555,
      0xF5BDD2, 0xC6926E, 0x5D2EAC, 0xED440E, 0x423E1C, 0x87C461, 0xE9FD29, 0xF3D6E7, 0xCA7C22,
      0x35916F, 0xC5E008, 0x8DD7FF, 0xE26A6E, 0xC6FDB0, 0xC10893, 0x745D7C, 0xB2AD6B, 0x9D6ECD,
      0x7B723E, 0x6A11C6, 0xA9CFF7, 0xDF7329, 0xBAC9B5, 0x5100B7, 0x0DB2E2, 0x24BA74, 0x607DE5,
      0x8AD874, 0x2C150D, 0x0C1881, 0x94667E, 0x162901, 0x767A9F, 0xBEFDFD, 0xEF4556, 0x367ED9,
      0x13D9EC, 0xB9BA8B, 0xFC97C4, 0x27A831, 0xC36EF1, 0x36C594, 0x56A8D8, 0xB5A8B4, 0x0ECCCF,
      0x2D8912, 0x34576F, 0x89562C, 0xE3CE99, 0xB920D6, 0xAA5E6B, 0x9C2A3E, 0xCC5F11, 0x4A0BFD,
      0xFBF4E1, 0x6D3B8E, 0x2C86E2, 0x84D4E9, 0xA9B4FC, 0xD1EEEF, 0xC9352E, 0x61392F, 0x442138,
      0xC8D91B, 0x0AFC81, 0x6A4AFB, 0xD81C2F, 0x84B453, 0x8C994E, 0xCC2254, 0xDC552A, 0xD6C6C0,
      0x96190B, 0xB8701A, 0x649569, 0x605A26, 0xEE523F, 0x0F117F, 0x11B5F4, 0xF5CBFC, 0x2DBC34,
      0xEEBC34, 0xCC5DE8, 0x605EDD, 0x9B8E67, 0xEF3392, 0xB817C9, 0x9B5861, 0xBC57E1, 0xC68351,
      0x103ED8, 0x4871DD, 0xDD1C2D, 0xA118AF, 0x462C21, 0xD7F359, 0x987AD9, 0xC0549E, 0xFA864F,
      0xFC0656, 0xAE79E5, 0x362289, 0x22AD38, 0xDC9367, 0xAAE855, 0x382682, 0x9BE7CA, 0xA40D51,
      0xB13399, 0x0ED7A9, 0x480569, 0xF0B265, 0xA7887F, 0x974C88, 0x36D1F9, 0xB39221, 0x4A827B,
      0x21CF98, 0xDC9F40, 0x5547DC, 0x3A74E1, 0x42EB67, 0xDF9DFE, 0x5FD45E, 0xA4677B, 0x7AACBA,
      0xA2F655, 0x23882B, 0x55BA41, 0x086E59, 0x862A21, 0x834739, 0xE6E389, 0xD49EE5, 0x40FB49,
      0xE956FF, 0xCA0F1C, 0x8A59C5, 0x2BFA94, 0xC5C1D3, 0xCFC50F, 0xAE5ADB, 0x86C547, 0x624385,
      0x3B8621, 0x94792C, 0x876110, 0x7B4C2A, 0x1A2C80, 0x12BF43, 0x902688, 0x893C78, 0xE4C4A8,
      0x7BDBE5, 0xC23AC4, 0xEAF426, 0x8A67F7, 0xBF920D, 0x2BA365, 0xB1933D, 0x0B7CBD, 0xDC51A4,
      0x63DD27, 0xDDE169, 0x19949A, 0x9529A8, 0x28CE68, 0xB4ED09, 0x209F44, 0xCA984E, 0x638270,
      0x237C7E, 0x32B90F, 0x8EF5A7, 0xE75614, 0x08F121, 0x2A9DB5, 0x4D7E6F, 0x5119A5, 0xABF9B5,
      0xD6DF82, 0x61DD96, 0x023616, 0x9F3AC4, 0xA1A283, 0x6DED72, 0x7A8D39, 0xA9B882, 0x5C326B,
      0x5B2746, 0xED3400, 0x7700D2, 0x55F4FC, 0x4D5901, 0x8071E0
  ]
  PIo2 = [
      1.570796251296997, 7.549789415861596e-08, 5.390302529957765e-15, 3.282003415807913e-22,
      1.270655753080676e-29, 1.2293330898111133e-36, 2.7337005381646456e-44,
      2.1674168387780482e-51
  ]

func kernel_rem_pio2(x: openArray[float64], y: var openArray[float64], e0: int32, nx: int32,
    prec: int32): int32 =

  const
    initJk = [3'i32, 4, 4, 6]
    zero = 0.0
    one = 1.0
    two24 = 1.6777216e+07
    twon24 = 5.960464477539063e-08
  var
    jz, jx, jv, jp, jk, carry, n, i, j, k, m, q0, ih: int32
    iq: array[20, int32]
    z, fw: float64
    f, fq, q: array[20, float64]
  jk = initJk[prec]
  jp = jk
  jx = nx - 1
  jv = (e0 - 3) div 24
  if jv < 0:
    jv = 0
  q0 = e0 - 24 * (jv + 1)
  j = jv - jx
  m = jx + jk
  i = 0
  while i <= m:
    f[i] = if j < 0: zero else: float64(ipio2[j])
    i += 1
    j += 1
  i = 0
  while i <= jk:
    j = 0
    fw = 0.0
    while j <= jx:
      fw += x[j] * f[jx + i - j]
      j += 1
    q[i] = fw
    i += 1
  jz = jk
  while true:

    i = 0
    j = jz
    z = q[jz]
    while j > 0:
      fw = float64(int32(twon24 * z))
      iq[i] = int32(z - two24 * fw)
      z = q[j - 1] + fw
      i += 1
      j -= 1
    z = scalbn(z, q0)
    z -= 8.0 * floor(z * 0.125)
    n = int32(z)
    z -= float64(n)
    ih = 0
    if q0 > 0:
      i = iq[jz - 1] shr (24 - q0)
      n += i
      iq[jz - 1] -= i shl (24 - q0)
      ih = iq[jz - 1] shr (23 - q0)
    elif q0 == 0:
      ih = iq[jz - 1] shr 23
    elif z >= 0.5:
      ih = 2
    if ih > 0:
      n += 1
      carry = 0
      i = 0
      while i < jz:
        j = iq[i]
        if carry == 0:
          if j != 0:
            carry = 1
            iq[i] = 0x1000000 - j
        else:
          iq[i] = 0xffffff - j
        i += 1
      if q0 > 0:
        case q0
        of 1:
          iq[jz - 1] = iq[jz - 1] and 0x7fffff
        of 2:
          iq[jz - 1] = iq[jz - 1] and 0x3fffff
        else:
          discard
      if ih == 2:
        z = one - z
        if carry != 0:
          z -= scalbn(one, q0)
    if z == zero:
      j = 0
      i = jz - 1
      while i >= jk:
        j = j or iq[i]
        i -= 1
      if j == 0:
        k = 1
        while iq[jk - k] == 0:
          k += 1
        i = jz + 1
        while i <= jz + k:
          f[jx + i] = float64(ipio2[jv + i])
          j = 0
          fw = 0.0
          while j <= jx:
            fw += x[j] * f[jx + i - j]
            j += 1
          q[i] = fw
          i += 1
        jz += k
        continue
    break
  if z == 0.0:
    jz -= 1
    q0 -= 24
    while iq[jz] == 0:
      jz -= 1
      q0 -= 24
  else:
    z = scalbn(z, -q0)
    if z >= two24:
      fw = float64(int32(twon24 * z))
      iq[jz] = int32(z - two24 * fw)
      jz += 1
      q0 += 24
      iq[jz] = int32(fw)
    else:
      iq[jz] = int32(z)
  fw = scalbn(one, q0)
  i = jz
  while i >= 0:
    q[i] = fw * float64(iq[i])
    fw *= twon24
    i -= 1
  i = jz
  while i >= 0:
    fw = 0.0
    k = 0
    while k <= jp and k <= jz - i:
      fw += PIo2[k] * q[i + k]
      k += 1
    fq[jz - i] = fw
    i -= 1
  case prec
  of 0:
    fw = 0.0
    i = jz
    while i >= 0:
      fw += fq[i]
      i -= 1
    y[0] = if ih == 0: fw else: -fw
  else:
    fw = 0.0
    i = jz
    while i >= 0:
      fw += fq[i]
      i -= 1
    y[0] = if ih == 0: fw else: -fw
    fw = fq[0] - fw
    i = 1
    while i <= jz:
      fw += fq[i]
      i += 1
    y[1] = if ih == 0: fw else: -fw
  n and 7

func ieee754_rem_pio2f(x: float32, y: var float64): int32 =
  const
    invpio2 = 6.366197723675814e-01
    pio2_1 = 1.5707963109016418e+00
    pio2_1t = 1.5893254773528196e-08
  let hx = getFloatWord(x)
  let ix = hx and 0x7fffffff
  if ix < 0x4dc90fdb:
    let fn0 = float64(x) * invpio2 + 6755399441055744.0
    let fn = fn0 - 6755399441055744.0
    let n = int32(fn)
    let r = float64(x) - fn * pio2_1
    let w = fn * pio2_1t
    y = r - w
    return n
  if ix >= 0x7f800000:
    y = float64(x - x)
    return 0
  let e0 = (ix shr 23) - 150
  let z = setFloatWord(ix - (e0 shl 23))
  var tx = [float64(z)]
  var ty = [0.0]
  let n = kernel_rem_pio2(tx, ty, e0, 1, 0)
  if hx < 0:
    y = -ty[0]
    return -n
  y = ty[0]
  n

func ieee754_rem_pio2(x: float64, y: var array[2, float64]): int32 =
  const
    zero = 0.0
    two24 = 1.6777216e+07
    invpio2 = 6.366197723675814e-01
    pio2_1 = 1.5707963267341256e+00
    pio2_1t = 6.077100506506192e-11
    pio2_2 = 6.077100506303966e-11
    pio2_2t = 2.0222662487959506e-21
    pio2_3 = 2.0222662487111665e-21
    pio2_3t = 8.4784276603689e-32
  var z, w, t, r, fn: float64
  var tx: array[3, float64]
  var ty: array[2, float64]
  var e0, i, j, nx, n: int32
  let hx = getHighWord(x)
  let ix = hx and 0x7fffffff
  var medium = false
  if ix <= 0x400f6a7a:
    if (ix and 0xfffff) == 0x921fb:
      medium = true
    elif ix <= 0x4002d97c:
      if hx > 0:
        z = x - pio2_1
        y[0] = z - pio2_1t
        y[1] = (z - y[0]) - pio2_1t
        return 1
      else:
        z = x + pio2_1
        y[0] = z + pio2_1t
        y[1] = (z - y[0]) + pio2_1t
        return -1
    else:
      if hx > 0:
        z = x - 2.0 * pio2_1
        y[0] = z - 2.0 * pio2_1t
        y[1] = (z - y[0]) - 2.0 * pio2_1t
        return 2
      else:
        z = x + 2.0 * pio2_1
        y[0] = z + 2.0 * pio2_1t
        y[1] = (z - y[0]) + 2.0 * pio2_1t
        return -2
  elif ix <= 0x401c463b:
    if ix <= 0x4015fdbc:
      if ix == 0x4012d97c:
        medium = true
      elif hx > 0:
        z = x - 3.0 * pio2_1
        y[0] = z - 3.0 * pio2_1t
        y[1] = (z - y[0]) - 3.0 * pio2_1t
        return 3
      else:
        z = x + 3.0 * pio2_1
        y[0] = z + 3.0 * pio2_1t
        y[1] = (z - y[0]) + 3.0 * pio2_1t
        return -3
    else:
      if ix == 0x401921fb:
        medium = true
      elif hx > 0:
        z = x - 4.0 * pio2_1
        y[0] = z - 4.0 * pio2_1t
        y[1] = (z - y[0]) - 4.0 * pio2_1t
        return 4
      else:
        z = x + 4.0 * pio2_1
        y[0] = z + 4.0 * pio2_1t
        y[1] = (z - y[0]) + 4.0 * pio2_1t
        return -4
  if medium or ix < 0x413921fb:

    let fn0 = x * invpio2 + 6755399441055744.0
    fn = fn0 - 6755399441055744.0
    n = int32(fn)
    r = x - fn * pio2_1
    w = fn * pio2_1t
    j = ix shr 20
    y[0] = r - w
    var high = cast[uint32](getHighWord(y[0]))
    i = j - cast[int32]((high shr 20) and 0x7ff'u32)
    if i > 16:
      t = r
      w = fn * pio2_2
      r = t - w
      w = fn * pio2_2t - ((t - r) - w)
      y[0] = r - w
      high = cast[uint32](getHighWord(y[0]))
      i = j - cast[int32]((high shr 20) and 0x7ff'u32)
      if i > 49:
        t = r
        w = fn * pio2_3
        r = t - w
        w = fn * pio2_3t - ((t - r) - w)
        y[0] = r - w
    y[1] = (r - y[0]) - w
    return n
  if ix >= 0x7ff00000:
    y[0] = x - x
    y[1] = y[0]
    return 0

  let low = getLowWord(x)
  e0 = (ix shr 20) - 1046
  z = insertWords(ix - (e0 shl 20), low)
  i = 0
  while i < 2:
    tx[i] = float64(int32(z))
    z = (z - tx[i]) * two24
    i += 1
  tx[2] = z
  nx = 3
  while tx[nx - 1] == zero:
    nx -= 1
  n = kernel_rem_pio2(tx, ty, e0, nx, 1)
  if hx < 0:
    y[0] = -ty[0]
    y[1] = -ty[1]
    return -n
  y[0] = ty[0]
  y[1] = ty[1]
  n

func kernel_sindf(x: float64): float32 =
  const
    S1 = -0.16666666641626524
    S2 = 0.008333329385889463
    S3 = -0.00019839334836096632
    S4 = 2.718311493989822e-06
  let z = x * x
  let w = z * z
  let r = S3 + z * S4
  let s = z * x
  float32((x + s * (S1 + z * S2)) + s * w * r)

func kernel_cosdf(x: float64): float32 =
  const
    one = 1.0
    C0 = -0.499999997251031
    C1 = 0.04166662332373906
    C2 = -0.001388676377460993
    C3 = 2.439044879627741e-05
  let z = x * x
  let w = z * z
  let r = C2 + z * C3
  float32(((one + z * C0) + w * C1) + (w * z) * r)

func kernel_tandf(x: float64, iy: int32): float32 =
  const
    T = [0.3333313950307914, 0.13339200271297674, 0.05338123784456704, 0.024528318116654728,
      0.002974357433599673, 0.009465647849436732]
  let z = x * x
  var r = T[4] + z * T[5]
  let t = T[2] + z * T[3]
  let w = z * z
  let s = z * x
  let u = T[0] + z * T[1]
  r = (x + s * u) + (s * w) * (t + w * r)
  if iy == 1:
    float32(r)
  else:
    float32(-1.0 / r)

func sinf*(x: float32): float32 =
  const
    s1pio2 = 1.0 * M_PI_2
    s2pio2 = 2.0 * M_PI_2
    s3pio2 = 3.0 * M_PI_2
    s4pio2 = 4.0 * M_PI_2
  let hx = getFloatWord(x)
  let ix = hx and 0x7fffffff
  if ix <= 0x3f490fda:
    if ix < 0x39800000:
      if int32(x) == 0:
        return x
    return kernel_sindf(float64(x))
  if ix <= 0x407b53d1:
    if ix <= 0x4016cbe3:
      if hx > 0:
        return kernel_cosdf(float64(x) - s1pio2)
      else:
        return -kernel_cosdf(float64(x) + s1pio2)
    else:
      return kernel_sindf((if hx > 0: s2pio2 else: -s2pio2) - float64(x))
  if ix <= 0x40e231d5:
    if ix <= 0x40afeddf:
      if hx > 0:
        return -kernel_cosdf(float64(x) - s3pio2)
      else:
        return kernel_cosdf(float64(x) + s3pio2)
    else:
      return kernel_sindf(float64(x) + (if hx > 0: -s4pio2 else: s4pio2))
  elif ix >= 0x7f800000:
    return x - x
  else:
    var y = 0.0
    let n = ieee754_rem_pio2f(x, y)
    case n and 3
    of 0:
      return kernel_sindf(y)
    of 1:
      return kernel_cosdf(y)
    of 2:
      return kernel_sindf(-y)
    else:
      return -kernel_cosdf(y)

func cosf*(x: float32): float32 =
  const
    c1pio2 = 1.0 * M_PI_2
    c2pio2 = 2.0 * M_PI_2
    c3pio2 = 3.0 * M_PI_2
    c4pio2 = 4.0 * M_PI_2
  let hx = getFloatWord(x)
  let ix = hx and 0x7fffffff
  if ix <= 0x3f490fda:
    if ix < 0x39800000:
      if int32(x) == 0:
        return 1.0'f32
    return kernel_cosdf(float64(x))
  if ix <= 0x407b53d1:
    if ix > 0x4016cbe3:
      return -kernel_cosdf(float64(x) + (if hx > 0: -c2pio2 else: c2pio2))
    else:
      if hx > 0:
        return kernel_sindf(c1pio2 - float64(x))
      else:
        return kernel_sindf(float64(x) + c1pio2)
  if ix <= 0x40e231d5:
    if ix > 0x40afeddf:
      return kernel_cosdf(float64(x) + (if hx > 0: -c4pio2 else: c4pio2))
    else:
      if hx > 0:
        return kernel_sindf(float64(x) - c3pio2)
      else:
        return kernel_sindf(-c3pio2 - float64(x))
  elif ix >= 0x7f800000:
    return x - x
  else:
    var y = 0.0
    let n = ieee754_rem_pio2f(x, y)
    case n and 3
    of 0:
      return kernel_cosdf(y)
    of 1:
      return kernel_sindf(-y)
    of 2:
      return -kernel_cosdf(y)
    else:
      return kernel_sindf(y)

func tanf*(x: float32): float32 =
  const
    t1pio2 = 1.0 * M_PI_2
    t2pio2 = 2.0 * M_PI_2
    t3pio2 = 3.0 * M_PI_2
    t4pio2 = 4.0 * M_PI_2
  let hx = getFloatWord(x)
  let ix = hx and 0x7fffffff
  if ix <= 0x3f490fda:
    if ix < 0x39800000:
      if int32(x) == 0:
        return x
    return kernel_tandf(float64(x), 1)
  if ix <= 0x407b53d1:
    if ix <= 0x4016cbe3:
      return kernel_tandf(float64(x) + (if hx > 0: -t1pio2 else: t1pio2), -1)
    else:
      return kernel_tandf(float64(x) + (if hx > 0: -t2pio2 else: t2pio2), 1)
  if ix <= 0x40e231d5:
    if ix <= 0x40afeddf:
      return kernel_tandf(float64(x) + (if hx > 0: -t3pio2 else: t3pio2), -1)
    else:
      return kernel_tandf(float64(x) + (if hx > 0: -t4pio2 else: t4pio2), 1)
  elif ix >= 0x7f800000:
    return x - x
  else:
    var y = 0.0
    let n = ieee754_rem_pio2f(x, y)
    return kernel_tandf(y, 1 - ((n and 1) shl 1))

func asinf*(x: float32): float32 =
  const
    one = 1.0'f32
    pS0 = 0.16666587'f32
    pS1 = -0.042743422'f32
    pS2 = -0.008656363'f32
    qS1 = -0.70662963'f32
    pio2 = 1.5707963267948966
  let huge = 1.0e+30'f32
  let hx = getFloatWord(x)
  let ix = hx and 0x7fffffff
  if ix >= 0x3f800000:
    if ix == 0x3f800000:
      return float32(float64(x) * pio2)
    return (x - x) / (x - x)
  elif ix < 0x3f000000:
    if ix < 0x39800000:
      if huge + x > one:
        return x
    let t = x * x
    let p = t * (pS0 + t * (pS1 + t * pS2))
    let q = one + t * qS1
    let w = p / q
    return x + x * w
  var w = one - fabsf(x)
  var t = w * 0.5'f32
  let p = t * (pS0 + t * (pS1 + t * pS2))
  let q = one + t * qS1
  let s = sqrt(float64(t))
  w = p / q
  t = float32(pio2 - 2.0 * (s + s * float64(w)))
  if hx > 0:
    t
  else:
    -t

func acosf*(x: float32): float32 =
  const
    one = 1.0'f32
    pi = 3.1415925'f32
    pio2_hi = 1.5707963'f32
    pio2_lo = 7.5497894e-08'f32
    pS0 = 0.16666587'f32
    pS1 = -0.042743422'f32
    pS2 = -0.008656363'f32
    qS1 = -0.70662963'f32
  let hx = getFloatWord(x)
  let ix = hx and 0x7fffffff
  if ix >= 0x3f800000:
    if ix == 0x3f800000:
      if hx > 0:
        return 0.0'f32
      else:
        return pi + 2.0'f32 * pio2_lo
    return (x - x) / (x - x)
  if ix < 0x3f000000:
    if ix <= 0x32800000:
      return pio2_hi + pio2_lo
    let z = x * x
    let p = z * (pS0 + z * (pS1 + z * pS2))
    let q = one + z * qS1
    let r = p / q
    return pio2_hi - (x - (pio2_lo - x * r))
  elif hx < 0:
    let z = (one + x) * 0.5'f32
    let p = z * (pS0 + z * (pS1 + z * pS2))
    let q = one + z * qS1
    let s = sqrtf(z)
    let r = p / q
    let w = r * s - pio2_lo
    return pi - 2.0'f32 * (s + w)
  else:
    let z = (one - x) * 0.5'f32
    let s = sqrtf(z)
    var df = s
    let idf = getFloatWord(df)
    df = setFloatWord(cast[uint32](idf) and 0xfffff000'u32)
    let c = (z - df * df) / (s + df)
    let p = z * (pS0 + z * (pS1 + z * pS2))
    let q = one + z * qS1
    let r = p / q
    let w = r * s + c
    return 2.0'f32 * (df + w)

func atanf*(x: float32): float32 =
  const
    atanhi = [0.4636476'f32, 0.7853981'f32, 0.9827937'f32, 1.5707963'f32]
    atanlo = [5.0121582e-09'f32, 3.7748947e-08'f32, 3.4473217e-08'f32, 7.5497894e-08'f32]
    aT = [0.33333328'f32, -0.19999158'f32, 0.14253636'f32, -0.106480174'f32, 0.061687607'f32]
    one = 1.0'f32
  let huge = 1.0e+30'f32
  var x = x
  var id: int32
  let hx = getFloatWord(x)
  let ix = hx and 0x7fffffff
  if ix >= 0x4c800000:
    if ix > 0x7f800000:
      return x + x
    if hx > 0:
      return atanhi[3] + atanlo[3]
    else:
      return -atanhi[3] - atanlo[3]
  if ix < 0x3ee00000:
    if ix < 0x39800000:
      if huge + x > one:
        return x
    id = -1
  else:
    x = fabsf(x)
    if ix < 0x3f980000:
      if ix < 0x3f300000:
        id = 0
        x = (2.0'f32 * x - one) / (2.0'f32 + x)
      else:
        id = 1
        x = (x - one) / (x + one)
    else:
      if ix < 0x401c0000:
        id = 2
        x = (x - 1.5'f32) / (one + 1.5'f32 * x)
      else:
        id = 3
        x = -1.0'f32 / x
  var z = x * x
  let w = z * z
  let s1 = z * (aT[0] + w * (aT[2] + w * aT[4]))
  let s2 = w * (aT[1] + w * aT[3])
  if id < 0:
    return x - x * (s1 + s2)
  else:
    z = atanhi[id] - ((x * (s1 + s2) - atanlo[id]) - x)
    return if hx < 0: -z else: z

func atan2f*(y: float32, x: float32): float32 =
  const
    zero = 0.0'f32
    pi_o_4 = 0.7853982'f32
    pi_o_2 = 1.5707964'f32
    pi = 3.1415927'f32
    pi_lo = -8.742278e-08'f32
  let tiny = 1.0e-30'f32
  var z: float32
  let hx = getFloatWord(x)
  let ix = hx and 0x7fffffff
  let hy = getFloatWord(y)
  let iy = hy and 0x7fffffff
  if ix > 0x7f800000 or iy > 0x7f800000:
    return x + y
  if hx == 0x3f800000:
    return atanf(y)
  var m = ((hy shr 31) and 1) or ((hx shr 30) and 2)
  if iy == 0:
    case m
    of 0, 1:
      return y
    of 2:
      return pi + tiny
    else:
      return -pi - tiny
  if ix == 0:
    return if hy < 0: -pi_o_2 - tiny else: pi_o_2 + tiny
  if ix == 0x7f800000:
    if iy == 0x7f800000:
      case m
      of 0:
        return pi_o_4 + tiny
      of 1:
        return -pi_o_4 - tiny
      of 2:
        return 3.0'f32 * pi_o_4 + tiny
      else:
        return -3.0'f32 * pi_o_4 - tiny
    else:
      case m
      of 0:
        return zero
      of 1:
        return -zero
      of 2:
        return pi + tiny
      else:
        return -pi - tiny
  if iy == 0x7f800000:
    return if hy < 0: -pi_o_2 - tiny else: pi_o_2 + tiny
  let k = (iy - ix) shr 23
  if k > 26:
    z = pi_o_2 + 0.5'f32 * pi_lo
    m = m and 1
  elif k < -26 and hx < 0:
    z = 0.0'f32
  else:
    z = atanf(fabsf(y / x))
  case m
  of 0:
    return z
  of 1:
    return -z
  of 2:
    return pi - (z - pi_lo)
  else:
    return (z - pi_lo) - pi

func logf*(x: float32): float32 =
  const
    ln2_hi = 0.6931381'f32
    ln2_lo = 9.058001e-06'f32
    two25 = 33554432.0'f32
    Lg1 = 0.6666666'f32
    Lg2 = 0.40000972'f32
    Lg3 = 0.28498787'f32
    Lg4 = 0.24279079'f32
    zero = 0.0'f32
  let vzero = 0.0'f32
  var x = x
  var hfsq, f, s, z, R, w, t1, t2, dk: float32
  var k, i, j: int32
  var ix = getFloatWord(x)
  k = 0
  if ix < 0x00800000:
    if (ix and 0x7fffffff) == 0:
      return -two25 / vzero
    if ix < 0:
      return (x - x) / zero
    k -= 25
    x *= two25
    ix = getFloatWord(x)
  if ix >= 0x7f800000:
    return x + x
  k += (ix shr 23) - 127
  ix = ix and 0x007fffff
  i = (ix + (0x95f64 shl 3)) and 0x800000
  x = setFloatWord(ix or (i xor 0x3f800000))
  k += i shr 23
  f = x - 1.0'f32
  if (0x007fffff and (0x8000 + ix)) < 0xc000:
    if f == zero:
      if k == 0:
        return zero
      else:
        dk = float32(k)
        return dk * ln2_hi + dk * ln2_lo
    R = f * f * (0.5'f32 - 0.33333333333333333'f32 * f)
    if k == 0:
      return f - R
    else:
      dk = float32(k)
      return dk * ln2_hi - ((R - dk * ln2_lo) - f)
  s = f / (2.0'f32 + f)
  dk = float32(k)
  z = s * s
  i = ix - (0x6147a shl 3)
  w = z * z
  j = (0x6b851 shl 3) - ix
  t1 = w * (Lg2 + w * Lg4)
  t2 = z * (Lg1 + w * Lg3)
  i = i or j
  R = t2 + t1
  if i > 0:
    hfsq = 0.5'f32 * f * f
    if k == 0:
      return f - (hfsq - s * (hfsq + R))
    else:
      return dk * ln2_hi - ((hfsq - (s * (hfsq + R) + dk * ln2_lo)) - f)
  else:
    if k == 0:
      return f - s * (f - R)
    else:
      return dk * ln2_hi - ((s * (f - R) - dk * ln2_lo) - f)

func expf*(x: float32): float32 =
  const
    one = 1.0'f32
    halF = [0.5'f32, -0.5'f32]
    o_threshold = 88.72168'f32
    u_threshold = -103.972084'f32
    ln2HI = [0.69314575'f32, -0.69314575'f32]
    ln2LO = [1.4286068e-06'f32, -1.4286068e-06'f32]
    invln2 = 1.442695'f32
    P1 = 0.16666625'f32
    P2 = -0.0027667333'f32
    two127 = 1.7014118346046923e+38'f32
  let huge = 1.0e+30'f32
  let twom100 = 7.888609e-31'f32
  var x = x
  var y, c, t, twopk: float32
  var hi = 0.0'f32
  var lo = 0.0'f32
  var k = 0'i32
  var hx = cast[uint32](x)
  let xsb = cast[int32]((hx shr 31) and 1)
  hx = hx and 0x7fffffff'u32
  if hx >= 0x42b17218'u32:
    if hx > 0x7f800000'u32:
      return x + x
    if hx == 0x7f800000'u32:
      return if xsb == 0: x else: 0.0'f32
    if x > o_threshold:
      return huge * huge
    if x < u_threshold:
      return twom100 * twom100
  if hx > 0x3eb17218'u32:
    if hx < 0x3F851592'u32:
      hi = x - ln2HI[xsb]
      lo = ln2LO[xsb]
      k = 1 - xsb - xsb
    else:
      k = int32(invln2 * x + halF[xsb])
      t = float32(k)
      hi = x - t * ln2HI[0]
      lo = t * ln2LO[0]
    x = hi - lo
  elif hx < 0x39000000'u32:
    if huge + x > one:
      return one + x
  else:
    k = 0
  t = x * x
  if k >= -125:
    twopk = setFloatWord(cast[uint32](0x3f800000'i32 + (k shl 23)))
  else:
    twopk = setFloatWord(cast[uint32](0x3f800000'i32 + ((k + 100) shl 23)))
  c = x - t * (P1 + t * P2)
  if k == 0:
    return one - ((x * c) / (c - 2.0'f32) - x)
  else:
    y = one - ((lo - (x * c) / (2.0'f32 - c)) - hi)
  if k >= -125:
    if k == 128:
      return y * 2.0'f32 * two127
    return y * twopk
  else:
    return y * twopk * twom100

func exp2f*(x: float32): float32 =
  const
    TBLBITS = 4
    TBLSIZE = 16
    redux = 786432.0'f32
    P1 = 0.6931472'f32
    P2 = 0.2402265'f32
    P3 = 0.05550541'f32
    P4 = 0.009618355'f32
    exp2ft = [0.7071067811865476, 0.7384130729697497, 0.7711054127039704, 0.8052451659746271,
      0.8408964152537145, 0.8781260801866497, 0.9170040432046712, 0.9576032806985737, 1.0,
      1.0442737824274138, 1.0905077326652577, 1.1387886347566916, 1.189207115002721,
      1.241857812073484, 1.2968395546510096, 1.3542555469368927]
  let huge = 1.2676506e+30'f32
  let twom100 = 7.888609e-31'f32
  let hx = cast[uint32](x)
  let ix = hx and 0x7fffffff'u32
  if ix >= 0x43000000'u32:
    if ix >= 0x7f800000'u32:
      if (ix and 0x7fffff'u32) != 0 or (hx and 0x80000000'u32) == 0:
        return x + x
      else:
        return 0.0'f32
    if x >= 128.0'f32:
      return huge * huge
    if x <= -150.0'f32:
      return twom100 * twom100
  elif ix <= 0x33000000'u32:
    return 1.0'f32 + x
  var t = x + redux
  var i0 = cast[uint32](t)
  i0 += TBLSIZE div 2
  let k = cast[int32]((i0 shr TBLBITS) shl 20)
  i0 = i0 and (TBLSIZE - 1)
  t -= redux
  let z = float64(x - t)
  let twopk = insertWords(0x3ff00000'u32 + cast[uint32](k), 0'u32)
  var tv = exp2ft[i0]
  let u = tv * z
  tv = tv + u * (float64(P1) + z * float64(P2)) + u * (z * z) * (float64(P3) + z * float64(P4))
  float32(tv * twopk)

func powf*(x: float32, y: float32): float32 =
  const
    bp = [1.0'f32, 1.5'f32]
    dp_h = [0.0'f32, 0.58496094'f32]
    dp_l = [0.0'f32, 1.5632208e-06'f32]
    zero = 0.0'f32
    one = 1.0'f32
    two = 2.0'f32
    two24 = 16777216.0'f32
    L1 = 0.6'f32
    L2 = 0.42857143'f32
    L3 = 0.33333334'f32
    L4 = 0.27272812'f32
    L5 = 0.23066075'f32
    L6 = 0.20697501'f32
    P1 = 0.16666667'f32
    P2 = -0.0027777778'f32
    P3 = 6.613756e-05'f32
    P4 = -1.6533902e-06'f32
    P5 = 4.138137e-08'f32
    lg2 = 0.6931472'f32
    lg2_h = 0.69314575'f32
    lg2_l = 1.4286065e-06'f32
    ovt = 4.2995666e-08'f32
    cp = 0.9617967'f32
    cp_h = 0.96191406'f32
    cp_l = -0.000117368574'f32
    ivln2 = 1.442695'f32
    ivln2_h = 1.442688'f32
    ivln2_l = 7.0526075e-06'f32
    mask12 = cast[int32](0xfffff000'u32)
  let huge = 1.0e+30'f32
  let tiny = 1.0e-30'f32
  var z, ax, z_h, z_l, p_h, p_l: float32
  var y1, t1, t2, r, s, sn, t, u, v, w: float32
  var i, j, k, yisint, n, `is`: int32
  let hx = getFloatWord(x)
  let hy = getFloatWord(y)
  var ix = hx and 0x7fffffff
  let iy = hy and 0x7fffffff
  if iy == 0:
    return one
  if hx == 0x3f800000:
    return one
  if ix > 0x7f800000 or iy > 0x7f800000:

    return if ix > 0x7f800000: x + 0.0'f32 else: y + 0.0'f32
  yisint = 0
  if hx < 0:
    if iy >= 0x4b800000:
      yisint = 2
    elif iy >= 0x3f800000:
      k = (iy shr 23) - 0x7f
      j = iy shr (23 - k)
      if (j shl (23 - k)) == iy:
        yisint = 2 - (j and 1)
  if iy == 0x7f800000:
    if ix == 0x3f800000:
      return one
    elif ix > 0x3f800000:
      return if hy >= 0: y else: zero
    else:
      return if hy < 0: -y else: zero
  if iy == 0x3f800000:
    if hy < 0:
      return one / x
    else:
      return x
  if hy == 0x40000000:
    return x * x
  if hy == 0x3f000000:
    if hx >= 0:
      return sqrtf(x)
  ax = fabsf(x)
  if ix == 0x7f800000 or ix == 0 or ix == 0x3f800000:
    z = ax
    if hy < 0:
      z = one / z
    if hx < 0:
      if ((ix - 0x3f800000) or yisint) == 0:
        z = (z - z) / (z - z)
      elif yisint == 1:
        z = -z
    return z
  n = cast[int32]((cast[uint32](hx) shr 31) - 1'u32)
  if (n or yisint) == 0:
    return (x - x) / (x - x)
  sn = one
  if (n or (yisint - 1)) == 0:
    sn = -one
  if iy > 0x4d000000:
    if ix < 0x3f7ffff8:
      return if hy < 0: sn * huge * huge else: sn * tiny * tiny
    if ix > 0x3f800007:
      return if hy > 0: sn * huge * huge else: sn * tiny * tiny
    t = ax - 1.0'f32
    w = (t * t) * (0.5'f32 - t * (0.333333333333'f32 - t * 0.25'f32))
    u = ivln2_h * t
    v = t * ivln2_l - w * ivln2
    t1 = u + v
    `is` = getFloatWord(t1)
    t1 = setFloatWord(`is` and mask12)
    t2 = v - (t1 - u)
  else:
    var s2, s_h, s_l, t_h, t_l: float32
    n = 0
    if ix < 0x00800000:
      ax *= two24
      n -= 24
      ix = getFloatWord(ax)
    n += (ix shr 23) - 0x7f
    j = ix and 0x007fffff
    ix = j or 0x3f800000
    if j <= 0x1cc471:
      k = 0
    elif j < 0x5db3d7:
      k = 1
    else:
      k = 0
      n += 1
      ix -= 0x00800000
    ax = setFloatWord(ix)
    u = ax - bp[k]
    v = one / (ax + bp[k])
    s = u * v
    s_h = s
    `is` = getFloatWord(s_h)
    s_h = setFloatWord(`is` and mask12)
    `is` = ((ix shr 1) and mask12) or 0x20000000
    t_h = setFloatWord(`is` + 0x00400000 + (k shl 21))
    t_l = ax - (t_h - bp[k])
    s_l = v * ((u - s_h * t_h) - s_h * t_l)
    s2 = s * s
    r = s2 * s2 * (L1 + s2 * (L2 + s2 * (L3 + s2 * (L4 + s2 * (L5 + s2 * L6)))))
    r += s_l * (s_h + s)
    s2 = s_h * s_h
    t_h = 3.0'f32 + s2 + r
    `is` = getFloatWord(t_h)
    t_h = setFloatWord(`is` and mask12)
    t_l = r - ((t_h - 3.0'f32) - s2)
    u = s_h * t_h
    v = s_l * t_h + t_l * s
    p_h = u + v
    `is` = getFloatWord(p_h)
    p_h = setFloatWord(`is` and mask12)
    p_l = v - (p_h - u)
    z_h = cp_h * p_h
    z_l = cp_l * p_h + p_l * cp + dp_l[k]
    t = float32(n)
    t1 = ((z_h + z_l) + dp_h[k]) + t
    `is` = getFloatWord(t1)
    t1 = setFloatWord(`is` and mask12)
    t2 = z_l - (((t1 - t) - dp_h[k]) - z_h)
  `is` = getFloatWord(y)
  y1 = setFloatWord(`is` and mask12)
  p_l = (y - y1) * t1 + y * t2
  p_h = y1 * t1
  z = p_l + p_h
  j = getFloatWord(z)
  if j > 0x43000000:
    return sn * huge * huge
  elif j == 0x43000000:
    if p_l + ovt > z - p_h:
      return sn * huge * huge
  elif (j and 0x7fffffff) > 0x43160000:
    return sn * tiny * tiny
  elif cast[uint32](j) == 0xc3160000'u32:
    if p_l <= z - p_h:
      return sn * tiny * tiny
  i = j and 0x7fffffff
  k = (i shr 23) - 0x7f
  n = 0
  if i > 0x3f000000:
    n = j + (0x00800000'i32 shr (k + 1))
    k = ((n and 0x7fffffff) shr 23) - 0x7f
    t = setFloatWord(n and not (0x007fffff'i32 shr k))
    n = ((n and 0x007fffff) or 0x00800000) shr (23 - k)
    if j < 0:
      n = -n
    p_h -= t
  t = p_l + p_h
  `is` = getFloatWord(t)
  t = setFloatWord(cast[uint32](`is`) and 0xffff8000'u32)
  u = t * lg2_h
  v = (p_l - (t - p_h)) * lg2 + t * lg2_l
  z = u + v
  w = v - (z - u)
  t = z * z
  t1 = z - t * (P1 + t * (P2 + t * (P3 + t * (P4 + t * P5))))
  r = (z * t1) / (t1 - two) - (w + z * w)
  z = one - (r - z)
  j = getFloatWord(z)
  j += n shl 23
  if (j shr 23) <= 0:
    z = scalbnf(z, n)
  else:
    z = setFloatWord(j)
  sn * z

func kernel_sin(x: float64, y: float64, iy: int32): float64 =
  const
    half = 0.5
    S1 = -0.16666666666666632
    S2 = 0.00833333333332249
    S3 = -0.0001984126982985795
    S4 = 2.7557313707070068e-06
    S5 = -2.5050760253406863e-08
    S6 = 1.58969099521155e-10
  let z = x * x
  let w = z * z
  let r = S2 + z * (S3 + z * S4) + z * w * (S5 + z * S6)
  let v = z * x
  if iy == 0:
    x + v * (S1 + z * r)
  else:
    x - ((z * (half * y - v * r) - y) - v * S1)

func kernel_cos(x: float64, y: float64): float64 =
  const
    one = 1.0
    C1 = 0.0416666666666666
    C2 = -0.001388888888887411
    C3 = 2.480158728947673e-05
    C4 = -2.7557314351390663e-07
    C5 = 2.087572321298175e-09
    C6 = -1.1359647557788195e-11
  let z = x * x
  var w = z * z
  let r = z * (C1 + z * (C2 + z * C3)) + w * w * (C4 + z * (C5 + z * C6))
  let hz = 0.5 * z
  w = one - hz
  w + (((one - w) - hz) + (z * r - x * y))

func sin*(x: float64): float64 =
  var y: array[2, float64]
  let z = 0.0
  let ix = getHighWord(x) and 0x7fffffff
  if ix <= 0x3fe921fb:
    if ix < 0x3e500000:
      if int32(x) == 0:
        return x
    return kernel_sin(x, z, 0)
  elif ix >= 0x7ff00000:
    return x - x
  else:
    let n = ieee754_rem_pio2(x, y)
    case n and 3
    of 0:
      return kernel_sin(y[0], y[1], 1)
    of 1:
      return kernel_cos(y[0], y[1])
    of 2:
      return -kernel_sin(y[0], y[1], 1)
    else:
      return -kernel_cos(y[0], y[1])

func cos*(x: float64): float64 =
  var y: array[2, float64]
  let z = 0.0
  let ix = getHighWord(x) and 0x7fffffff
  if ix <= 0x3fe921fb:
    if ix < 0x3e46a09e:
      if int32(x) == 0:
        return 1.0
    return kernel_cos(x, z)
  elif ix >= 0x7ff00000:
    return x - x
  else:
    let n = ieee754_rem_pio2(x, y)
    case n and 3
    of 0:
      return kernel_cos(y[0], y[1])
    of 1:
      return -kernel_sin(y[0], y[1], 1)
    of 2:
      return -kernel_cos(y[0], y[1])
    else:
      return kernel_sin(y[0], y[1], 1)

func atan(x: float64): float64 =
  const
    atanhi = [0.4636476090008061, 0.7853981633974483, 0.982793723247329, 1.5707963267948966]
    atanlo = [2.2698777452961687e-17, 3.061616997868383e-17, 1.3903311031230998e-17,
      6.123233995736766e-17]
    aT = [0.3333333333333293, -0.19999999999876483, 0.14285714272503466, -0.11111110405462356,
      0.09090887133436507, -0.0769187620504483, 0.06661073137387531, -0.058335701337905735,
      0.049768779946159324, -0.036531572744216916, 0.016285820115365782]
    one = 1.0
  let huge = 1.0e+300
  var x = x
  var id: int32
  let hx = getHighWord(x)
  let ix = hx and 0x7fffffff
  if ix >= 0x44100000:
    let low = getLowWord(x)
    if ix > 0x7ff00000 or (ix == 0x7ff00000 and low != 0):
      return x + x
    if hx > 0:
      return atanhi[3] + atanlo[3]
    else:
      return -atanhi[3] - atanlo[3]
  if ix < 0x3fdc0000:
    if ix < 0x3e400000:
      if huge + x > one:
        return x
    id = -1
  else:
    x = fabs(x)
    if ix < 0x3ff30000:
      if ix < 0x3fe60000:
        id = 0
        x = (2.0 * x - one) / (2.0 + x)
      else:
        id = 1
        x = (x - one) / (x + one)
    else:
      if ix < 0x40038000:
        id = 2
        x = (x - 1.5) / (one + 1.5 * x)
      else:
        id = 3
        x = -1.0 / x
  var z = x * x
  let w = z * z
  let s1 = z * (aT[0] + w * (aT[2] + w * (aT[4] + w * (aT[6] + w * (aT[8] + w * aT[10])))))
  let s2 = w * (aT[1] + w * (aT[3] + w * (aT[5] + w * (aT[7] + w * aT[9]))))
  if id < 0:
    return x - x * (s1 + s2)
  else:
    z = atanhi[id] - ((x * (s1 + s2) - atanlo[id]) - x)
    return if hx < 0: -z else: z

func atan2*(y: float64, x: float64): float64 =
  const
    zero = 0.0
    pi_o_4 = 0.7853981633974483
    pi_o_2 = 1.5707963267948966
    pi = 3.141592653589793
    pi_lo = 1.2246467991473532e-16
  let tiny = 1.0e-300
  var z: float64
  let hx = getHighWord(x)
  let lx = getLowWord(x)
  let ix = hx and 0x7fffffff
  let hy = getHighWord(y)
  let ly = getLowWord(y)
  let iy = hy and 0x7fffffff
  if (cast[uint32](ix) or ((lx or (0'u32 - lx)) shr 31)) > 0x7ff00000'u32 or
      (cast[uint32](iy) or ((ly or (0'u32 - ly)) shr 31)) > 0x7ff00000'u32:
    return x + y
  if (cast[uint32](hx - 0x3ff00000) or lx) == 0:
    return atan(y)
  var m = ((hy shr 31) and 1) or ((hx shr 30) and 2)
  if (cast[uint32](iy) or ly) == 0:
    case m
    of 0, 1:
      return y
    of 2:
      return pi + tiny
    else:
      return -pi - tiny
  if (cast[uint32](ix) or lx) == 0:
    return if hy < 0: -pi_o_2 - tiny else: pi_o_2 + tiny
  if ix == 0x7ff00000:
    if iy == 0x7ff00000:
      case m
      of 0:
        return pi_o_4 + tiny
      of 1:
        return -pi_o_4 - tiny
      of 2:
        return 3.0 * pi_o_4 + tiny
      else:
        return -3.0 * pi_o_4 - tiny
    else:
      case m
      of 0:
        return zero
      of 1:
        return -zero
      of 2:
        return pi + tiny
      else:
        return -pi - tiny
  if iy == 0x7ff00000:
    return if hy < 0: -pi_o_2 - tiny else: pi_o_2 + tiny
  let k = (iy - ix) shr 20
  if k > 60:
    z = pi_o_2 + 0.5 * pi_lo
    m = m and 1
  elif hx < 0 and k < -60:
    z = 0.0
  else:
    z = atan(fabs(y / x))
  case m
  of 0:
    return z
  of 1:
    return -z
  of 2:
    return pi - (z - pi_lo)
  else:
    return (z - pi_lo) - pi

func acos*(x: float64): float64 =
  const
    one = 1.0
    pi = 3.141592653589793
    pio2_hi = 1.5707963267948966
    pio2_lo = 6.123233995736766e-17
    pS0 = 0.16666666666666666
    pS1 = -0.3255658186224009
    pS2 = 0.20121253213486293
    pS3 = -0.04005553450067941
    pS4 = 0.0007915349942898145
    pS5 = 3.479331075960212e-05
    qS1 = -2.403394911734414
    qS2 = 2.0209457602335057
    qS3 = -0.6882839716054533
    qS4 = 0.07703815055590194
  let hx = getHighWord(x)
  let ix = hx and 0x7fffffff
  if ix >= 0x3ff00000:
    let lx = getLowWord(x)
    if (cast[uint32](ix - 0x3ff00000) or lx) == 0:
      if hx > 0:
        return 0.0
      else:
        return pi + 2.0 * pio2_lo
    return (x - x) / (x - x)
  if ix < 0x3fe00000:
    if ix <= 0x3c600000:
      return pio2_hi + pio2_lo
    let z = x * x
    let p = z * (pS0 + z * (pS1 + z * (pS2 + z * (pS3 + z * (pS4 + z * pS5)))))
    let q = one + z * (qS1 + z * (qS2 + z * (qS3 + z * qS4)))
    let r = p / q
    return pio2_hi - (x - (pio2_lo - x * r))
  elif hx < 0:
    let z = (one + x) * 0.5
    let p = z * (pS0 + z * (pS1 + z * (pS2 + z * (pS3 + z * (pS4 + z * pS5)))))
    let q = one + z * (qS1 + z * (qS2 + z * (qS3 + z * qS4)))
    let s = sqrt(z)
    let r = p / q
    let w = r * s - pio2_lo
    return pi - 2.0 * (s + w)
  else:
    let z = (one - x) * 0.5
    let s = sqrt(z)
    let df = setLowWord(s, 0'u32)
    let c = (z - df * df) / (s + df)
    let p = z * (pS0 + z * (pS1 + z * (pS2 + z * (pS3 + z * (pS4 + z * pS5)))))
    let q = one + z * (qS1 + z * (qS2 + z * (qS3 + z * qS4)))
    let r = p / q
    let w = r * s + c
    return 2.0 * (df + w)

const
  exp2Tbl = [
      0.707106781186592, 9.070522111187529e-14, 0.7090239421602083, 1.3322676295501878e-15,
      0.7109463010845614, -4.346523141407488e-14, 0.7128738720527606, 2.731148640577885e-14,
      0.7148066691959843, -1.3322676295501878e-15, 0.7167447066838942, -3.885780586188048e-16,
      0.718687998724463, -5.6565863104651726e-14, 0.7206365595642875, -5.0681681074138396e-14,
      0.7225904034885321, 1.7541523789077473e-14, 0.7245495448209743, -8.593126210598712e-14,
      0.7265139979245225, -7.438494264988549e-15, 0.7284837772007502, 5.601075159233915e-14,
      0.730458897090328, 8.826273045769994e-15, 0.7324393720731814, -4.2299497238218464e-14,
      0.7344252166684901, -1.609823385706477e-15, 0.7364164454346849, 2.1094237467877974e-15,
      0.738413072969748, -3.219646771412954e-15, 0.7404151139112507, 2.886579864025407e-14,
      0.7424225829363763, 1.1102230246251565e-16, 0.7444354947621779, -4.007905118896815e-14,
      0.7464538641456281, -8.382183835919932e-15, 0.748477705883599, -3.6137759451548845e-14,
      0.7505070348132479, 6.750155989720952e-14, 0.7525418658117105, 1.3766765505351941e-14,
      0.7545822137966949, -3.1530333899354446e-14, 0.756628093726329, 4.5852210917018965e-14,
      0.7586795205991935, 1.638689184346731e-13, 0.7607365094544245, 3.26405569239796e-14,
      0.7627990753722339, -6.666889262874065e-14, 0.7648672334736256, -3.375077994860476e-14,
      0.766940998920453, -4.707345624410664e-14, 0.7690203869158267, -3.219646771412954e-15,
      0.7711054127040068, 6.80566714095221e-14, 0.773196091570582, 1.3289369604763124e-13,
      0.7752924388424706, -5.473399511402022e-14, 0.7773944698885287, -2.8976820942716586e-14,
      0.7795022001189417, 4.29101199017623e-14, 0.781615644985665, -2.5479618415147343e-14,
      0.7837348199827712, -9.71445146547012e-15, 0.7858597406461733, 4.718447854656915e-15,
      0.7879904225539545, 2.0539125955565396e-14, 0.7901268813264062, -1.1102230246251565e-14,
      0.7922691326262677, 3.802513859341161e-14, 0.7944171921585373, -8.104628079763643e-14,
      0.7965710756711293, -7.549516567451064e-15, 0.7987307989543421, 5.1514348342607263e-14,
      0.8008963778412981, -8.754108549169359e-14, 0.8030678282084277, 7.588374373312945e-14,
      0.8052451659746497, 4.035660694512444e-14, 0.8074284071024286, -3.1086244689504383e-15,
      0.8096175675974437, 2.1149748619109232e-14, 0.8118126635086755, 1.9761969838327786e-14,
      0.8140137109286713, -4.6629367034256575e-15, 0.816220725993644, 1.149080830487037e-14,
      0.8184337248835093, 4.7684078907650473e-14, 0.8206527238219895, -2.3925306180672123e-14,
      0.8228777390769894, 1.2156942119645464e-14, 0.8251087869603587, 8.715250743307479e-14,
      0.8273458838281059, 1.5210055437364645e-14, 0.8295890460808139, 1.0103029524088925e-14,
      0.8318382901633419, -4.568567746332519e-14, 0.8340936325653194, 4.873879078104437e-14,
      0.8363550898207991, 1.3877787807814457e-15, 0.8386226785089406, 2.220446049250313e-15,
      0.840896415253685, -5.0737192225369654e-14, 0.8431763167242082, 1.9817480989559044e-14,
      0.8454623996346857, 5.6538107529036097e-14, 0.847754680744676, 1.637578961322106e-14,
      0.8500531768593843, 2.080280392391387e-13, 0.8523579048289748, -8.604228440844963e-14,
      0.8546688815502315, 8.326672684688674e-17, 0.8569861239649701, 1.1907141939104804e-14,
      0.85930964906124, 1.6930901125533637e-15, 0.8616394738731314, -9.2148511043888e-15,
      0.863975615480911, -1.3072876114961218e-14, 0.8663180910111634, 1.3128387266192476e-14,
      0.8686669176368581, 8.271161533457416e-15, 0.8710221125775613, -2.7949864644938316e-14,
      0.8733836930995755, -1.4765966227514582e-14, 0.8757516765159298, -1.532107773982716e-14,
      0.8781260801866573, 1.2378986724570495e-14, 0.8805069215187851, -1.1213252548714081e-14,
      0.882894217966628, -1.3683498778505054e-14, 0.8852879870318328, 9.02333763264096e-14,
      0.8876882462632464, -2.3148150063434514e-14, 0.8900950132574994, -3.449185381754205e-13,
      0.892508305659453, -2.3342439092743916e-14, 0.894928141160701, 7.494005416219807e-16,
      0.8973545375015584, 7.66053886991358e-15, 0.8997875124702698, 3.58046925441613e-15,
      0.9022270839033146, 4.3021142204224816e-15, 0.9046732696855097, -1.0019762797242038e-14,
      0.9071260877502065, 1.1379786002407855e-14, 0.909585556079292, -1.942890293094024e-14,
      0.912051692703543, 2.5895952049381776e-14, 0.9145245157024536, 7.827072323607354e-15,
      0.9170040432046723, 1.7208456881689926e-15, 0.9194902933879413, -8.715250743307479e-15,
      0.9219832844793048, -1.2809198146612744e-14, 0.9244830347552284, 4.6074255521944e-15,
      0.9269895625416973, 7.008282842946301e-15, 0.929502886214412, 2.831068712794149e-15,
      0.9320230241988915, -4.690692279041286e-15, 0.9345499949706023, -2.6145752229922437e-14,
      0.9370838170551372, -1.9609314172441827e-14, 0.939624509028288, 1.211530875622202e-14,
      0.9421720895162452, 1.1940448629843559e-13, 0.9447265771954778, 1.2614909117303341e-14,
      0.9472879907934755, -1.1185496973098452e-14, 0.9498563490882761, -2.3314683517128287e-15,
      0.9524316709088301, -1.0644263248593688e-14, 0.955013975135192, -4.315992008230296e-15,
      0.9576032806985753, 2.4216739724636227e-15, 0.9601996065815368, 1.963013085415355e-14,
      0.9628029718180656, 4.73232564246473e-15, 0.965413395493814, 6.175615574477433e-16,
      0.968030896746145, -3.3861802251067274e-15, 0.9706554947643162, -5.891120924417237e-15,
      0.9732872087895824, -5.0737192225369654e-14, 0.9759260581154893, 1.8041124150158794e-16,
      0.978572062087697, -4.649058915617843e-15, 0.9812252401044642, 7.355227538141662e-16,
      0.9838856116165919, 5.936223734792634e-15, 0.9865531961276164, -1.1310397063368782e-15,
      0.9892280131939672, -1.2011225347663412e-14, 0.9919100824251094, -4.683753385137379e-16,
      0.9945994234836228, -1.4982806662011683e-14, 0.9972960560854724, 3.359725692098081e-15,
      1.0, 0.0, 1.0027112750502023, -2.671474153004283e-16,
      1.0054299011127916, -1.6067008834497187e-14, 1.0081558981184178, 3.642919299551295e-16,
      1.010889286051703, 3.507610868425104e-15, 1.013630084951489, -6.453171330633722e-16,
      1.016378314910954, 1.3426759704060487e-15, 1.0191339960777215, -2.3311214070176334e-14,
      1.0218971486541109, -8.222589276130066e-15, 1.0246677928971384, 3.858025010572419e-15,
      1.027445949118777, 1.877664690397296e-14, 1.030231637686039, -2.8449465006019636e-15,
      1.0330248790212302, 2.4702462297909733e-15, 1.0358256936019519, -7.313594174718219e-15,
      1.0386341019613787, -8.326672684688674e-17, 1.0414501246883212, 7.022160630754115e-15,
      1.0442737824274095, -5.946632075648495e-15, 1.047105095879291, 1.429412144204889e-15,
      1.049944085800694, 9.381384558082573e-15, 1.052790773004622, -5.953570969552402e-15,
      1.0556451783605751, 2.4577562207639403e-14, 1.0585073227945059, -9.284240043427872e-15,
      1.0613772272892525, -1.2961853812498703e-14, 1.0642549128844674, 3.8441472227646045e-15,
      1.067140400676826, 3.1086244689504383e-15, 1.0700337118202567, 2.0192181260370035e-14,
      1.0729348675259776, 2.6922908347160046e-15, 1.0758438890627808, -1.3683498778505054e-14,
      1.0787607977571219, 2.761679773755077e-15, 1.0816856149932175, 3.0253577421035516e-15,
      1.0846183622133163, 9.409140133698202e-15, 1.087559060917776, 8.534839501805891e-15,
      1.090507732665291, 4.4103609653234344e-14, 1.0934643990728785, -9.686695889854491e-15,
      1.0964290818163576, -2.5340840537069198e-14, 1.0994018026302341, 1.5931700403370996e-14,
      1.102382583307852, 1.4460654895742664e-14, 1.1053714457016148, -1.650068970349139e-13,
      1.1083684117237071, 3.710920459809586e-14, 1.1113735033448087, -1.1601830607332886e-14,
      1.1143867425958942, 2.1649348980190553e-15, 1.1174081515673715, 2.9698465908722937e-15,
      1.1204377524096127, 7.799316747991725e-15, 1.1234755673330008, -2.4397150966137815e-14,
      1.126521618608283, 5.2541304640385533e-14, 1.1295759285662892, 1.3322676295501878e-15,
      1.1326385195987572, 4.832245714680994e-14, 1.1357094141578237, 2.3064883336587627e-14,
      1.1387886347566736, -2.2898349882893854e-14, 1.141876203969568, 8.076872504148014e-15,
      1.1449721444317906, -1.712519015484304e-14, 1.148076478840192, 1.637578961322106e-14,
      1.1511892299529953, 1.582067810090848e-14, 1.154310420590267, 6.369904603786836e-14,
      1.1574400736337362, -1.84297022087776e-14, 1.1605782120274846, -1.762479051592436e-14,
      1.1637248587775864, 1.0963452368173421e-14, 1.166880036952455, -3.2834845953289005e-14,
      1.170043769683288, 4.654610030740969e-14, 1.1732160801636253, -1.4654943925052066e-14,
      1.1763969916502701, -1.3683498778505054e-14, 1.1795865274628723, -4.468647674116255e-15,
      1.182784710984311, -3.658184866139891e-14, 1.1859915656609776, -1.970645868709653e-14,
      1.1892071150026677, -6.4698246760031e-14, 1.1924313825823585, -9.591216709736727e-13,
      1.1956643920398005, -3.247402347028583e-14, 1.1989061670743486, -3.835820550079916e-14,
      1.202156731452726, 2.736699755701011e-14, 1.2054161090051225, -1.5543122344752192e-15,
      1.2086843236265314, -5.984102102729594e-14, 1.2119613992768292, 3.3362201889985954e-14,
      1.2152473599804934, 2.90878432451791e-14, 1.2185422298273916, -1.9872992140790302e-14,
      1.2218460329727474, -1.1934897514720433e-14, 1.225158793637022, -1.4527268277220173e-13,
      1.2284805361068791, 1.071365218763276e-14, 1.2318112847341685, 1.0835776720341528e-13,
      1.2351510639369363, 3.497202527569243e-15, 1.2384998981997986, -2.098321516541546e-14,
      1.241857812073518, 3.941291737419306e-14, 1.2452248301751068, -1.7513768213461844e-13,
      1.248600977189116, -1.0252909632413321e-13, 1.2519862778663498, 3.858025010572419e-14,
      1.2553807570247149, 2.731148640577885e-14, 1.2587844395497014, -1.7208456881689926e-14,
      1.2621973503942812, 3.480549182199866e-14, 1.2656195145788114, 5.773159728050814e-15,
      1.2690509571917288, -5.051514762044462e-15, 1.2724917033893919, -1.2323475573339238e-14,
      1.2759417783963776, -1.6431300764452317e-14, 1.2794012075057224, 5.995204332975845e-14,
      1.282870016078732, -5.1958437552457326e-14, 1.2863482295460367, 1.2490009027033011e-14,
      1.2898358734066417, -2.6922908347160046e-14, 1.2933329732290988, 1.0436096431476471e-14,
      1.296839554650994, -1.7319479184152442e-14, 1.3003556433796573, 7.327471962526033e-15,
      1.3038812651919816, 5.051514762044462e-14, 1.307416445934654, -2.5646151868841116e-14,
      1.3109612115247846, 2.2315482794965646e-14, 1.3145155879493446, -1.099120794378905e-14,
      1.3180796012660587, -5.773159728050814e-15, 1.321653277603327, 1.8496315590255108e-13,
      1.325236643159704, -4.057865155004947e-14, 1.3288297242058946, -6.48925357893404e-14,
      1.3324325470833205, 1.7219559111936178e-13, 1.3360451382041798, 3.674838211509268e-14,
      1.3396675240534175, 1.2329026688462363e-13, 1.3432997311867925, -4.596323321948148e-14,
      1.3469417862329143, -3.3806291099836017e-14, 1.3505937158922334, 2.1260770921571748e-13,
      1.3542555469368922, -5.551115123125783e-16, 1.3579273062129547, 5.695444116327053e-14,
      1.3616090206381866, -4.0467629247586956e-14, 1.3653007172041638, 1.605937605120289e-13,
      1.3690024229745676, -2.4202861936828413e-14, 1.3727141650876882, 2.0816681711721685e-14,
      1.376435970754569, 4.08006961549745e-14, 1.3801678672602453, 7.549516567451064e-15,
      1.3839098819638134, -1.9373391779708982e-14, 1.387662042298513, -1.6708856520608606e-14,
      1.3914243757719233, -2.942091015256665e-15, 1.3951969099661583, -4.3298697960381105e-14,
      1.3989796725393029, 1.0227374502846942e-12, 1.4027726912201248, -8.215650382226158e-14,
      1.4065759938190179, 2.4980018054066022e-15, 1.4103896082172265, -4.524158825347513e-14
  ]

func exp2*(x: float64): float64 =
  const
    TBLBITS = 8
    TBLSIZE = 256
    redux = 26388279066624.0
    P1 = 0.6931471805599453
    P2 = 0.2402265069591
    P3 = 0.0555041086648214
    P4 = 0.009618129842126066
    P5 = 0.0013333559164630223
  let huge = 1.0715086071862673e+301
  let twom1000 = 9.332636185032189e-302
  var r, t, twopk, twopkp1000, z: float64
  var k: int32
  let hx = cast[uint32](getHighWord(x))
  let ix = hx and 0x7fffffff'u32
  if ix >= 0x40900000'u32:
    if ix >= 0x7ff00000'u32:
      let lx = getLowWord(x)
      if ((ix and 0xfffff'u32) or lx) != 0 or (hx and 0x80000000'u32) == 0:
        return x + x
      else:
        return 0.0
    if x >= 1024.0:
      return huge * huge
    if x <= -1075.0:
      return twom1000 * twom1000
  elif ix < 0x3c900000'u32:
    return 1.0 + x
  t = x + redux
  var i0 = getLowWord(t)
  i0 += TBLSIZE div 2
  k = cast[int32]((i0 shr TBLBITS) shl 20)
  i0 = (i0 and (TBLSIZE - 1)) shl 1
  t -= redux
  z = x - t
  t = exp2Tbl[i0]
  z -= exp2Tbl[i0 + 1]
  if k >= -(1021 shl 20):
    twopk = insertWords(cast[uint32](0x3ff00000'i32 + k), 0'u32)
  else:
    twopkp1000 = insertWords(cast[uint32](0x3ff00000'i32 + k + (1000 shl 20)), 0'u32)
  r = t + t * z * (P1 + z * (P2 + z * (P3 + z * (P4 + z * P5))))
  if k >= -(1021 shl 20):
    if k == 1024 shl 20:
      return r * 2.0 * 8.98846567431158e+307
    return r * twopk
  else:
    return r * twopkp1000 * twom1000

func pow*(x: float64, y: float64): float64 =
  const
    bp = [1.0, 1.5]
    dp_h = [0.0, 0.5849624872207642]
    dp_l = [0.0, 1.350039202129749e-08]
    zero = 0.0
    one = 1.0
    two = 2.0
    two53 = 9007199254740992.0
    L1 = 0.5999999999999946
    L2 = 0.4285714285785502
    L3 = 0.33333332981837743
    L4 = 0.272728123808534
    L5 = 0.23066074577556175
    L6 = 0.20697501780033842
    P1 = 0.16666666666666602
    P2 = -0.0027777777777015593
    P3 = 6.613756321437934e-05
    P4 = -1.6533902205465252e-06
    P5 = 4.1381367970572385e-08
    lg2 = 0.6931471805599453
    lg2_h = 0.6931471824645996
    lg2_l = -1.904654299957768e-09
    ovt = 8.008566259537294e-17
    cp = 0.9617966939259756
    cp_h = 0.9617967009544373
    cp_l = -7.028461650952758e-09
    ivln2 = 1.4426950408889634
    ivln2_h = 1.4426950216293335
    ivln2_l = 1.9259629911266175e-08
  let huge = 1.0e+300
  let tiny = 1.0e-300
  var z, ax, z_h, z_l, p_h, p_l: float64
  var y1, t1, t2, r, s, t, u, v, w: float64
  var i, j, k, yisint, n: int32
  let hx = getHighWord(x)
  let lx = getLowWord(x)
  let hy = getHighWord(y)
  let ly = getLowWord(y)
  var ix = hx and 0x7fffffff
  let iy = hy and 0x7fffffff
  if (cast[uint32](iy) or ly) == 0:
    return one
  if hx == 0x3ff00000 and lx == 0:
    return one
  if ix > 0x7ff00000 or (ix == 0x7ff00000 and lx != 0) or iy > 0x7ff00000 or
      (iy == 0x7ff00000 and ly != 0):

    return if ix > 0x7ff00000 or (ix == 0x7ff00000 and lx != 0): x + 0.0 else: y + 0.0
  yisint = 0
  if hx < 0:
    if iy >= 0x43400000:
      yisint = 2
    elif iy >= 0x3ff00000:
      k = (iy shr 20) - 0x3ff
      if k > 20:
        j = cast[int32](ly shr (52 - k))
        if cast[uint32](j shl (52 - k)) == ly:
          yisint = 2 - (j and 1)
      elif ly == 0:
        j = iy shr (20 - k)
        if (j shl (20 - k)) == iy:
          yisint = 2 - (j and 1)
  if ly == 0:
    if iy == 0x7ff00000:
      if (cast[uint32](ix - 0x3ff00000) or lx) == 0:
        return one
      elif ix >= 0x3ff00000:
        return if hy >= 0: y else: zero
      else:
        return if hy < 0: -y else: zero
    if iy == 0x3ff00000:
      if hy < 0:
        return one / x
      else:
        return x
    if hy == 0x40000000:
      return x * x
    if hy == 0x3fe00000:
      if hx >= 0:
        return sqrt(x)
  ax = fabs(x)
  if lx == 0:
    if ix == 0x7ff00000 or ix == 0 or ix == 0x3ff00000:
      z = ax
      if hy < 0:
        z = one / z
      if hx < 0:
        if ((ix - 0x3ff00000) or yisint) == 0:
          z = (z - z) / (z - z)
        elif yisint == 1:
          z = -z
      return z
  n = cast[int32]((cast[uint32](hx) shr 31) - 1'u32)
  if (n or yisint) == 0:
    return (x - x) / (x - x)
  s = one
  if (n or (yisint - 1)) == 0:
    s = -one
  if iy > 0x41e00000:
    if iy > 0x43f00000:
      if ix <= 0x3fefffff:
        return if hy < 0: huge * huge else: tiny * tiny
      if ix >= 0x3ff00000:
        return if hy > 0: huge * huge else: tiny * tiny
    if ix < 0x3fefffff:
      return if hy < 0: s * huge * huge else: s * tiny * tiny
    if ix > 0x3ff00000:
      return if hy > 0: s * huge * huge else: s * tiny * tiny
    t = ax - one
    w = (t * t) * (0.5 - t * (0.3333333333333333333333 - t * 0.25))
    u = ivln2_h * t
    v = t * ivln2_l - w * ivln2
    t1 = u + v
    t1 = setLowWord(t1, 0'u32)
    t2 = v - (t1 - u)
  else:
    var ss, s2, s_h, s_l, t_h, t_l: float64
    n = 0
    if ix < 0x00100000:
      ax *= two53
      n -= 53
      ix = getHighWord(ax)
    n += (ix shr 20) - 0x3ff
    j = ix and 0x000fffff
    ix = j or 0x3ff00000
    if j <= 0x3988e:
      k = 0
    elif j < 0xbb67a:
      k = 1
    else:
      k = 0
      n += 1
      ix -= 0x00100000
    ax = setHighWord(ax, ix)
    u = ax - bp[k]
    v = one / (ax + bp[k])
    ss = u * v
    s_h = ss
    s_h = setLowWord(s_h, 0'u32)
    t_h = zero
    t_h = setHighWord(t_h, ((ix shr 1) or 0x20000000) + 0x00080000 + (k shl 18))
    t_l = ax - (t_h - bp[k])
    s_l = v * ((u - s_h * t_h) - s_h * t_l)
    s2 = ss * ss
    r = s2 * s2 * (L1 + s2 * (L2 + s2 * (L3 + s2 * (L4 + s2 * (L5 + s2 * L6)))))
    r += s_l * (s_h + ss)
    s2 = s_h * s_h
    t_h = 3.0 + s2 + r
    t_h = setLowWord(t_h, 0'u32)
    t_l = r - ((t_h - 3.0) - s2)
    u = s_h * t_h
    v = s_l * t_h + t_l * ss
    p_h = u + v
    p_h = setLowWord(p_h, 0'u32)
    p_l = v - (p_h - u)
    z_h = cp_h * p_h
    z_l = cp_l * p_h + p_l * cp + dp_l[k]
    t = float64(n)
    t1 = ((z_h + z_l) + dp_h[k]) + t
    t1 = setLowWord(t1, 0'u32)
    t2 = z_l - (((t1 - t) - dp_h[k]) - z_h)
  y1 = y
  y1 = setLowWord(y1, 0'u32)
  p_l = (y - y1) * t1 + y * t2
  p_h = y1 * t1
  z = p_l + p_h
  j = getHighWord(z)
  i = cast[int32](getLowWord(z))
  if j >= 0x40900000:
    if ((j - 0x40900000) or i) != 0:
      return s * huge * huge
    else:
      if p_l + ovt > z - p_h:
        return s * huge * huge
  elif (j and 0x7fffffff) >= 0x4090cc00:
    if ((cast[uint32](j) - 0xc090cc00'u32) or cast[uint32](i)) != 0:
      return s * tiny * tiny
    else:
      if p_l <= z - p_h:
        return s * tiny * tiny
  i = j and 0x7fffffff
  k = (i shr 20) - 0x3ff
  n = 0
  if i > 0x3fe00000:
    n = j + (0x00100000'i32 shr (k + 1))
    k = ((n and 0x7fffffff) shr 20) - 0x3ff
    t = zero
    t = setHighWord(t, n and not (0x000fffff'i32 shr k))
    n = ((n and 0x000fffff) or 0x00100000) shr (20 - k)
    if j < 0:
      n = -n
    p_h -= t
  t = p_l + p_h
  t = setLowWord(t, 0'u32)
  u = t * lg2_h
  v = (p_l - (t - p_h)) * lg2 + t * lg2_l
  z = u + v
  w = v - (z - u)
  t = z * z
  t1 = z - t * (P1 + t * (P2 + t * (P3 + t * (P4 + t * P5))))
  r = (z * t1) / (t1 - two) - (w + z * w)
  z = one - (r - z)
  j = getHighWord(z)
  j += n shl 20
  if (j shr 20) <= 0:
    z = scalbn(z, n)
  else:
    z = setHighWord(z, j)
  s * z

{.pop.}
