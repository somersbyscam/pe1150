import gamemath
import api

from core/libm import exp2f

func trunc32(x: float32): int32 =
  if x >= -2147483648'f32 and x < 2147483648'f32: ftoi(x) else: int32.low

proc msin(x: float32): float32 =
  Math.mSin[int(cast[uint32](trunc32(x)) and 0xffff'u32)]

proc easeLinear(a, b, t: float32): float32 =
  (b - a) * t + a

proc easeSpring(a, b, t: float32): float32 =
  let lo = if 0'f32 > t: 0'f32 else: t
  let v = if 1'f32 < t: 1'f32 else: lo
  let wave = msin(((((v * v) * 2.5'f32) * v + 0.2'f32) * v) * Math.PI * Math.mSinScale)
  let rest = 1'f32 - v
  let s = pow(rest, 2.2'f32) * wave + v
  let k = rest * 1.2'f32 + 1'f32
  ((b - a) * s) * k + a

proc easeInQuad(a, b, t: float32): float32 =
  ((b - a) * t) * t + a

proc easeOutQuad(a, b, t: float32): float32 =
  ((-2'f32 + t) * t) * (a - b) + a

proc easeInOutQuad(a, b, t: float32): float32 =
  let t2 = t + t
  var d = b - a
  var x: float32
  if not (t2 >= 1'f32):
    d = d * 0.5'f32
    x = t2 * t2
  else:
    let u = t2 + -1'f32
    d = d * -0.5'f32
    x = (t2 + -3'f32) * u + -1'f32
  x * d + a

proc easeInCubic(a, b, t: float32): float32 =
  (((b - a) * t) * t) * t + a

proc easeOutCubic(a, b, t: float32): float32 =
  let u = t + -1'f32
  ((u * u) * u + 1'f32) * (b - a) + a

proc easeInOutCubic(a, b, t: float32): float32 =
  let t2 = t + t
  let d = (b - a) * 0.5'f32
  if not (t2 >= 1'f32):
    ((t2 * t2) * d) * t2 + a
  else:
    let u = t2 + -2'f32
    ((u * u) * u + 2'f32) * d + a

proc easeInQuart(a, b, t: float32): float32 =
  let tt = t * t
  ((b - a) * tt) * tt + a

proc easeOutQuart(a, b, t: float32): float32 =
  var u = t + -1'f32
  u = u * u
  u = u * u
  (u + -1'f32) * (a - b) + a

proc easeInOutQuart(a, b, t: float32): float32 =
  var t2 = t + t
  var d = b - a
  if not (t2 >= 1'f32):
    t2 = t2 * t2
    d = (d * 0.5'f32) * t2
  else:
    t2 = t2 + -2'f32
    d = d * -0.5'f32
    t2 = t2 * t2
    t2 = t2 * t2
    t2 = t2 + -2'f32
  d * t2 + a

proc easeInQuint(a, b, t: float32): float32 =
  let tt = t * t
  (((b - a) * t) * tt) * tt + a

proc easeOutQuint(a, b, t: float32): float32 =
  let u = t + -1'f32
  let uu = u * u
  ((u * uu) * uu + 1'f32) * (b - a) + a

proc easeInOutQuint(a, b, t: float32): float32 =
  var t2 = t + t
  var d = b - a
  if not (t2 >= 1'f32):
    d = (d * 0.5'f32) * t2
    t2 = t2 * t2
    d = d * t2
  else:
    t2 = t2 + -2'f32
    d = d * 0.5'f32
    let uu = t2 * t2
    t2 = (t2 * uu) * uu + 2'f32
  d * t2 + a

proc easeInSine(a, b, t: float32): float32 =
  (a - b) * msin((t * 0.5'f32) * Math.PI * Math.mSinScale + 16384'f32) + b

proc easeOutSine(a, b, t: float32): float32 =
  (b - a) * msin((t * 0.5'f32) * Math.PI * Math.mSinScale) + a

proc easeInOutSine(a, b, t: float32): float32 =
  let d = (b - a) * -0.5'f32
  (msin((Math.PI * t) * Math.mSinScale + 16384'f32) + -1'f32) * d + a

proc easeInExpo(a, b, t: float32): float32 =
  let d = b - a
  d * exp2f((t + -1'f32) * 10'f32) + a

proc easeOutExpo(a, b, t: float32): float32 =
  let d = b - a
  (1'f32 - exp2f(t * -10'f32)) * d + a

proc easeInOutExpo(a, b, t: float32): float32 =
  let t2 = t + t
  let d = (b - a) * 0.5'f32
  let x = t * 20'f32
  let e = if not (t2 >= 1'f32): exp2f(x + -10'f32) else: 2'f32 - exp2f(10'f32 - x)
  d * e + a

proc easeInCirc(a, b, t: float32): float32 =
  let d = b - a
  (1'f32 - sqrt(1'f32 - t * t)) * d + a

proc easeOutCirc(a, b, t: float32): float32 =
  let u = t + -1'f32
  sqrt(1'f32 - u * u) * (b - a) + a

proc easeInOutCirc(a, b, t: float32): float32 =
  var t2 = t + t
  var d = b - a
  if not (t2 >= 1'f32):
    d = d * -0.5'f32
    t2 = sqrt(1'f32 - t2 * t2) + -1'f32
  else:
    t2 = t2 + -2'f32
    d = d * 0.5'f32
    t2 = sqrt(1'f32 - t2 * t2) + 1'f32
  t2 * d + a

const
  bounce1 = 0.36363637'f32
  bounce2 = 0.72727275'f32
  bounce3 = 0.9090909090909091
  bounceK = 7.5625'f32

proc easeInBounce(a, b, t: float32): float32 =
  var x = 1'f32 - t
  if not (x >= bounce1):
    x = (x * x) * bounceK
  elif not (x >= bounce2):
    x = 0.45454544'f32 - t
    x = (x * x) * bounceK + 0.75'f32
  elif not (float64(x) >= bounce3):
    x = 0.18181819'f32 - t
    x = (x * x) * bounceK + 0.9375'f32
  else:
    x = 0.04545456'f32 - t
    x = (x * x) * bounceK + 0.984375'f32
  b - (b - a) * x

proc easeOutBounce(a, b, t: float32): float32 =
  var x = t
  if bounce1 > t:
    x = (x * x) * bounceK
  elif not (t >= bounce2):
    x = t + -0.54545456'f32
    x = (x * x) * bounceK + 0.75'f32
  elif not (float64(t) >= bounce3):
    x = t + -0.8181818'f32
    x = (x * x) * bounceK + 0.9375'f32
  else:
    x = t + -0.95454544'f32
    x = (x * x) * bounceK + 0.984375'f32
  (b - a) * x + a

proc easeInOutBounce(a, b, t: float32): float32 =
  let d = b - a
  var t2 = t + t
  var x: float32
  var r: float32
  if 0.5'f32 > t:
    var u = 1'f32 - t2
    if not (u >= bounce1):
      x = (t * -15.125'f32 + bounceK) * u
    elif not (u >= bounce2):
      u = 0.45454544'f32 - t2
      x = (t * -15.125'f32 + 3.4374998'f32) * u + 0.75'f32
    elif not (float64(u) >= bounce3):
      u = 0.18181819'f32 - t2
      x = (t * -15.125'f32 + 1.375'f32) * u + 0.9375'f32
    else:
      u = 0.04545456'f32 - t2
      x = (t * -15.125'f32 + 0.34375012'f32) * u + 0.984375'f32
    r = d - x * d
  else:
    let u = -1'f32 + t2
    if not (u >= bounce1):
      x = (t * 15.125'f32 + -7.5625'f32) * u
    elif not (u >= bounce2):
      t2 = t2 + -1.5454545'f32
      x = (t * 15.125'f32 + -11.6875'f32) * t2 + 0.75'f32
    elif not (float64(u) >= bounce3):
      t2 = t2 + -1.8181818'f32
      x = (t * 15.125'f32 + -13.749999'f32) * t2 + 0.9375'f32
    else:
      t2 = t2 + -1.9545455'f32
      x = (t * 15.125'f32 + -14.78125'f32) * t2 + 0.984375'f32
    r = d + x * d
  r * 0.5'f32 + a

proc easeInBack(a, b, t: float32): float32 =
  let d = (b - a) * t
  ((2.70158'f32 * t + -1.70158'f32) * d) * t + a

proc easeOutBack(a, b, t: float32): float32 =
  let u = t + -1'f32
  (((2.70158'f32 * u + 1.70158'f32) * u) * u + 1'f32) * (b - a) + a

proc easeInOutBack(a, b, t: float32): float32 =
  var d = b - a
  var t2 = t + t
  if not (t2 >= 1'f32):
    let k = t * 7.189819'f32 + -2.5949094'f32
    d = d * 0.5'f32
    t2 = t2 * t2
    d = (d * k) * t2
  else:
    t2 = t2 + -2'f32
    d = d * 0.5'f32
    let k = ((t * 7.189819'f32 + -4.5949097'f32) * t2) * t2 + 2'f32
    d = d * k
  d + a

proc easeInElastic(a, b, t: float32): float32 =
  if 0'f32 == t or t != t:
    return a
  if t == 1'f32:
    return b
  let d = b - a
  let e = exp2f((-1'f32 + t) * 10'f32)
  a - (d * e) * msin((t + -1.075'f32) * 6.6666665'f32 * Math.PI * Math.mSinScale)

proc easeOutElastic(a, b, t: float32): float32 =
  if 0'f32 == t or t != t:
    return a
  if t == 1'f32:
    return b
  let d = b - a
  let e = exp2f(-10'f32 * t)
  (d * e) * msin((t + -0.075'f32) * 6.6666665'f32 * Math.PI * Math.mSinScale) + b

proc easeInOutElastic(a, b, t: float32): float32 =
  if 0'f32 == t or t != t:
    return a
  let t2 = t + t
  if t2 == 2'f32:
    return b
  let d = b - a
  let x = 20'f32 * t
  if not (t2 >= 1'f32):
    let e = exp2f(x + -10'f32)
    let s = msin((t * 13.333333'f32 + -7.166667'f32) * Math.PI * Math.mSinScale)
    a + ((d * -0.5'f32) * e) * s
  else:
    let e = exp2f(10'f32 - x)
    let s = msin((t * 13.333333'f32 + -7.166667'f32) * Math.PI * Math.mSinScale)
    ((d * 0.5'f32) * e) * s + b

staticinit 815:
  template fn(p: untyped): EasingFunc =
    (proc (a, b, t: float32): float32 {.closure, raises: [].} = p(a, b, t))
  Easing.mEasingFuncs = @[
    fn(easeLinear), fn(easeSpring), fn(easeInQuad), fn(easeOutQuad), fn(easeInOutQuad),
    fn(easeInCubic), fn(easeOutCubic), fn(easeInOutCubic), fn(easeInQuart), fn(easeOutQuart),
    fn(easeInOutQuart), fn(easeInQuint), fn(easeOutQuint), fn(easeInOutQuint), fn(easeInSine),
    fn(easeOutSine), fn(easeInOutSine), fn(easeInExpo), fn(easeOutExpo), fn(easeInOutExpo),
    fn(easeInCirc), fn(easeOutCirc), fn(easeInOutCirc), fn(easeInBounce), fn(easeOutBounce),
    fn(easeInOutBounce), fn(easeInBack), fn(easeOutBack), fn(easeInOutBack), fn(easeInElastic),
    fn(easeOutElastic), fn(easeInOutElastic)]

proc getEasingFunc(T: typedesc[Easing], a0: EasingType): EasingFunc {.impl: "easing_getEasingFunc".} =
  Easing.mEasingFuncs[int32(a0)]
