import api

func identity(): Matrix =
  result.m[0] = 1'f32
  result.m[5] = 1'f32
  result.m[10] = 1'f32
  result.m[15] = 1'f32

proc drop(self: var MatrixStackMatrixStackRef) =
  if self.stack != nil:
    self.stack.dirty = true
    if self.stack.stack.len > 0:
      self.stack.stack.setLen(self.stack.stack.len - 1)
  self.mat = nil
  self.stack = nil

proc take(self: var MatrixStackMatrixStackRef, other: var MatrixStackMatrixStackRef) =
  if addr(self) != addr(other):
    self.drop()
    self.mat = other.mat
    self.stack = other.stack
    other.stack = nil

proc push(self: var MatrixStack): MatrixStackMatrixStackRef {.impl: "matrixstack_push".} =
  self.dirty = true
  result.stack = addr self
  result.mat = self.push2()

proc push2(self: var MatrixStack): ptr Matrix {.impl: "matrixstack_push2".} =
  if self.stack.len == 0:
    return nil
  let top = self.stack[^1]
  self.stack.add top
  addr self.stack[^1]

proc push(self: var MatrixStack, matrix: Matrix): MatrixStackMatrixStackRef {.impl: "matrixstack_pushV2".} =
  self.dirty = true
  self.stack.add matrix
  result.stack = addr self
  result.mat = addr self.stack[^1]

proc pushIdentity(self: var MatrixStack): MatrixStackMatrixStackRef {.impl: "matrixstack_pushIdentity".} =
  self.dirty = true
  self.stack.add identity()
  result.stack = addr self
  result.mat = addr self.stack[^1]

proc pushIdentity2(self: var MatrixStack): ptr Matrix {.impl: "matrixstack_pushIdentity2".} =
  self.stack.add identity()
  addr self.stack[^1]

proc pop(self: var MatrixStack) {.impl: "matrixstack_pop".} =
  self.dirty = true
  if self.stack.len > 0:
    self.stack.setLen(self.stack.len - 1)

proc empty(self: MatrixStack): bool {.impl: "matrixstack_empty".} =
  self.stack.len == 0

proc size(self: MatrixStack): int32 {.impl: "matrixstack_size".} =
  int32(self.stack.len)

proc isDirty(self: MatrixStack): bool {.impl: "matrixstack_isDirty".} =
  self.dirty

proc makeClean(self: var MatrixStack) {.impl: "matrixstack_makeClean".} =
  self.dirty = false

proc construct(self: var MatrixStack) {.impl: "matrixstack_construct".} =
  self.stack = newSeqOfCap[Matrix](16)
  self.dirty = true
  self.stack.add identity()

proc getTop(self: var MatrixStack): ptr Matrix {.impl: "matrixstack_getTop".} =
  self.dirty = true
  if self.stack.len == 0: nil else: addr self.stack[^1]

proc top(self: MatrixStack): ptr Matrix {.impl: "matrixstack_top".} =
  if self.stack.len == 0: nil else: unsafeAddr self.stack[self.stack.len - 1]

proc move(self: var MatrixStackMatrixStackRef, other: var MatrixStackMatrixStackRef) {.impl: "matrixstack_move".} =
  self.take(other)

proc release(self: var MatrixStackMatrixStackRef) {.impl: "matrixstack_release".} =
  self.drop()

proc construct(self: var MatrixStackMatrixStackRef) {.impl: "matrixstack_constructV2".} =
  self.stack = nil
  self.mat = nil

proc construct(self: var MatrixStackMatrixStackRef, stack: var MatrixStack, mat: var Matrix) {.impl: "matrixstack_constructV3".} =
  self.stack = addr stack
  self.mat = addr mat

proc construct(self: var MatrixStackMatrixStackRef, other: var MatrixStackMatrixStackRef) {.impl: "matrixstack_constructV4".} =
  self.take(other)

proc destruct(self: var MatrixStackMatrixStackRef) {.impl: "matrixstack_destruct".} =
  self.drop()

proc assign(self: var MatrixStackMatrixStackRef, other: var MatrixStackMatrixStackRef) {.impl: "matrixstack_assign".} =
  self.take(other)

proc assign(self: var MatrixStackMatrixStackRef, matrix: Matrix) {.impl: "matrixstack_assignV2".} =
  self.mat[] = matrix

proc deref(self: MatrixStackMatrixStackRef): ptr Matrix {.impl: "matrixstack_deref".} =
  self.mat

proc deref(self: var MatrixStackMatrixStackRef): ptr Matrix {.impl: "matrixstack_derefV2".} =
  self.stack.dirty = true
  self.mat

proc `*`(self: var MatrixStackMatrixStackRef): ptr Matrix {.impl: "matrixstack_operator".} =
  self.stack.dirty = true
  self.mat
