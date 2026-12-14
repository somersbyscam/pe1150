import api

func matIdentity*(): Matrix =
  result.m[0] = 1'f32
  result.m[5] = 1'f32
  result.m[10] = 1'f32
  result.m[15] = 1'f32

func matMul*(a, b: Matrix): Matrix =
  for c in 0 .. 3:
    for r in 0 .. 3:
      let p0 = a.m[r] * b.m[c * 4]
      let p1 = a.m[4 + r] * b.m[c * 4 + 1]
      let p2 = a.m[8 + r] * b.m[c * 4 + 2]
      let p3 = a.m[12 + r] * b.m[c * 4 + 3]
      result.m[c * 4 + r] = (p3 + (p2 + p0)) + p1
