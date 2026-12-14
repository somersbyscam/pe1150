import api
import ../models/gfxmodelstypes

proc poseCrossedArmsItem*(m: var Matrix, mob: Mob, item: ptr ItemInstance) =
  if mob.isBaby():
    for i in 0 .. 3:
      m.m[12 + i] = m.m[4 + i] * 0.625'f32 + m.m[12 + i]
    glmRotate(m, -20'f32, -1, 0, 0)
    matScale(m, 0.5'f32)
  if item.blockObj != nil:
    for i in 0 .. 3:
      m.m[12 + i] = m.m[4 + i] * 0.0625'f32 + m.m[12 + i] + m.m[8 + i] * -0.25'f32
    glmRotate(m, 30'f32, 1, 0, 0)
    glmRotate(m, -5'f32, 0, 1, 0)
    matScale(m, 0.375'f32, -0.375'f32, 0.375'f32)
  elif item.item == Item(Item.mBow):
    for i in 0 .. 3:
      m.m[12 + i] = (m.m[4 + i] - m.m[8 + i]) * 0.125'f32 + m.m[12 + i]
    glmRotate(m, -45'f32, 0, 1, 0)
    matScale(m, 0.625'f32, -0.625'f32, 0.625'f32)
    glmRotate(m, -100'f32, 1, 0, 0)
    glmRotate(m, -20'f32, 0, 1, 0)
  else:
    for i in 0 .. 3:
      m.m[12 + i] = m.m[8 + i] * -0.5'f32 + m.m[i] * 0.1875'f32 + m.m[12 + i] + m.m[4 + i] * 0.3125'f32
    matScale(m, 0.375'f32, -0.375'f32, 0.375'f32)
    glmRotate(m, 20'f32, 0, 0, 1)
