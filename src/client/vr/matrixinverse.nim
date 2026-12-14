import api

proc glmInverse(T: typedesc[GlobalScope], matrix: Matrix): Matrix {.impl: "matrixinverse_glmInverse".} =
  template m(i: int): float32 = matrix.m[i]
  let
    c00 = m(15) * m(10) - m(11) * m(14)
    c02 = m(6) * m(15) - m(7) * m(14)
    c03 = m(6) * m(11) - m(7) * m(10)
    c04 = m(9) * m(15) - m(13) * m(11)
    c06 = m(5) * m(15) - m(13) * m(7)
    c07 = m(5) * m(11) - m(9) * m(7)
    c08 = m(9) * m(14) - m(13) * m(10)
    c10 = m(5) * m(14) - m(13) * m(6)
    c11 = m(5) * m(10) - m(9) * m(6)
    c12 = m(8) * m(15) - m(12) * m(11)
    c14 = m(15) * m(4) - m(12) * m(7)
    c15 = m(11) * m(4) - m(8) * m(7)
    c16 = m(8) * m(14) - m(12) * m(10)
    c18 = m(14) * m(4) - m(12) * m(6)
    c19 = m(10) * m(4) - m(8) * m(6)
    c20 = m(8) * m(13) - m(12) * m(9)
    c22 = m(13) * m(4) - m(12) * m(5)
    c23 = m(9) * m(4) - m(8) * m(5)
  var cofactors: array[16, float32]
  cofactors[0] = (m(5) * c00 - m(6) * c04) + m(7) * c08
  cofactors[1] = -(m(3) * c08 + (m(1) * c00 - m(2) * c04))
  cofactors[2] = (m(1) * c02 - m(2) * c06) + m(3) * c10
  cofactors[3] = -(m(3) * c11 + (m(1) * c03 - m(2) * c07))
  cofactors[4] = -(m(7) * c16 + (m(4) * c00 - m(6) * c12))
  cofactors[5] = m(3) * c16 + (m(0) * c00 - m(2) * c12)
  cofactors[6] = -(m(3) * c18 + (m(0) * c02 - m(2) * c14))
  cofactors[7] = m(3) * c19 + (m(0) * c03 - m(2) * c15)
  cofactors[8] = (m(4) * c04 - m(5) * c12) + m(7) * c20
  cofactors[9] = -(m(3) * c20 + (m(0) * c04 - m(1) * c12))
  cofactors[10] = (m(0) * c06 - m(1) * c14) + m(3) * c22
  cofactors[11] = -(m(3) * c23 + (m(0) * c07 - m(1) * c15))
  cofactors[12] = -(m(6) * c20 + (m(4) * c08 - m(5) * c16))
  cofactors[13] = m(2) * c20 + (m(0) * c08 - m(1) * c16)
  cofactors[14] = -(m(2) * c22 + (m(0) * c10 - m(1) * c18))
  cofactors[15] = m(2) * c23 + (m(0) * c11 - m(1) * c19)
  let determinant = (cofactors[12] * m(3) + (cofactors[8] * m(2) + cofactors[0] * m(0))) + cofactors[4] * m(1)
  let estimate = rcpss(determinant)
  let reciprocal = (1'f32 - determinant * estimate) * estimate + estimate
  for i in 0 ..< 16:
    result.m[i] = cofactors[i] * reciprocal
