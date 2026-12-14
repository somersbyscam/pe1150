import api
import gfxmodelstypes

proc construct(self: var ModelPart, xTexOffs: int32, yTexOffs: int32, texWidth: int32, texHeight: int32) {.impl: "modelpart_construct".} =
  self.scale = 1.0
  self.mirror = false
  self.visible = true
  self.texWidth = float32(texWidth)
  self.texHeight = float32(texHeight)
  self.material = nil
  self.texOffset.x = xTexOffs
  self.texOffset.y = yTexOffs
  self.neverRender = false
  self.compiledScale = 0
  construct(self.mesh)
  self.origin = Vec3()
  self.mesh.reset()

proc construct(self: var ModelPart, other: var ModelPart) {.impl: "modelpart_constructV2".} =
  self.pos = Vec3()
  self.unk0c = Vec3()
  self.offset = Vec3()
  self.rot = Vec3()
  self.cubes = @[]
  self.children = @[]
  self.texWidth = 0
  self.texHeight = 0
  self.material = nil
  self.texOffset = TextureOffset()
  construct(self.mesh)
  self.compiledScale = 0
  self.origin = Vec3()
  discard self.assign(other)

proc assign(self: var ModelPart, other: var ModelPart): var ModelPart {.impl: "modelpart_assign".} =
  self.mirror = false
  self.offset = Vec3.ZERO
  self.cubes.setLen(0)
  self.mesh.reset()
  self.texOffset = other.texOffset
  self.texWidth = other.texWidth
  self.texHeight = other.texHeight
  self.mirror = other.mirror
  self.offset = other.offset
  self.cubes = move(other.cubes)
  other.cubes = @[]
  self.mesh.assign(other.mesh)
  self.material = other.material
  self.pos = other.pos
  self.rot = other.rot
  self.offset = other.offset
  other.mirror = false
  other.offset = Vec3.ZERO
  other.cubes.setLen(0)
  other.mesh.reset()
  self

proc destruct(self: var ModelPart) {.impl: "modelpart_destruct".} =
  self.mirror = false
  self.offset = Vec3.ZERO
  self.cubes.setLen(0)
  self.mesh.reset()
  destruct(self.mesh)
  self.children = @[]
  self.cubes = @[]

proc reset(self: var ModelPart) {.impl: "modelpart_reset".} =
  self.mirror = false
  self.offset = Vec3.ZERO
  self.cubes.setLen(0)
  self.mesh.reset()

proc load(self: var ModelPart, geometry: GeometryPtr, name: string, parent: ptr ModelPart): bool {.impl: "modelpart_load".} =
  self.mirror = false
  self.offset = Vec3.ZERO
  self.cubes.setLen(0)
  self.mesh.reset()
  let node = geometry.geometry.getNode(name)
  if node == nil:
    return false
  let px = node.pivot.x
  let py = node.pivot.y
  let pz = node.pivot.z
  self.pos = node.pivot
  let f = Math.PI * 0.0055555557'f32
  self.rot.x = node.rotation.x * f
  self.rot.y = node.rotation.y * f
  self.rot.z = f * node.rotation.z
  self.mirror = node.mirror
  self.visible = true
  self.texWidth = geometry.geometry.texWidth
  self.texHeight = geometry.geometry.texHeight
  self.neverRender = node.neverRender
  let y = 24.0'f32 - py
  self.pos.y = y
  self.origin = Vec3(x: px, y: y, z: pz)
  self.unk0c = Vec3(x: px, y: y, z: pz)
  if parent != nil:
    self.pos.x = px - parent.unk0c.x
    self.pos.y = y - parent.unk0c.y
    self.pos.z = pz - parent.unk0c.z
    parent.children.add(addr self)
  for box in node.boxes:
    let p = Vec3(x: box.origin.x - px, y: py - (box.origin.y + box.size.y), z: box.origin.z - pz)
    self.texOffset = box.uv
    self.addBox(p, box.size, box.mirror, box.inflate)
  true

proc addChild(self: var ModelPart, child: ptr ModelPart) {.impl: "modelpart_addChild".} =
  self.children.add(child)

proc addBoxMapTex(self: var ModelPart, pos: Vec3, size: Vec3, tex: TextureOffset, mirror: bool, inflate: float32): var ModelPart {.impl: "modelpart_addBoxMapTex".} =
  self.texOffset = tex
  self.addBox(pos, size, mirror, inflate)
  self

proc expandAABB(self: ModelPart, aabb: var AABB) {.impl: "modelpart_expandAABB".} =
  for cube in self.cubes:
    cube.expandAABB(aabb)

proc addBoxMapTex(self: var ModelPart, pos: Vec3, size: Vec3, tex: TextureOffset, inflate: float32): var ModelPart {.impl: "modelpart_addBoxMapTexV2".} =
  self.texOffset = tex
  self.addBox(pos, size, inflate)
  self

proc addBox(self: var ModelPart, pos: Vec3, size: Vec3, inflate: float32) {.impl: "modelpart_addBox".} =
  var cube: Cube
  construct(cube, pos, size, inflate, self.mirror, Vec2(x: self.texWidth, y: self.texHeight), self.texOffset)
  self.cubes.add(cube)

proc addBox(self: var ModelPart, pos: Vec3, size: Vec3, mirror: bool, inflate: float32) {.impl: "modelpart_addBoxV2".} =
  var cube: Cube
  construct(cube, pos, size, inflate, mirror, Vec2(x: self.texWidth, y: self.texHeight), self.texOffset)
  self.cubes.add(cube)

proc getOrigin(self: ModelPart): Vec3 {.impl: "modelpart_getOrigin".} =
  self.origin

proc setOrigin(self: var ModelPart, origin: Vec3) {.impl: "modelpart_setOrigin".} =
  self.origin = origin

proc setPos(self: var ModelPart, pos: Vec3) {.impl: "modelpart_setPos".} =
  self.pos = pos

proc draw(self: var ModelPart, model: Model, scale: float32) {.impl: "modelpart_draw".} =
  if not self.mesh.isValid() or fne(scale, self.compiledScale):
    self.compile(scale)
    self.compiledScale = scale
  let t = Tessellator.instance
  var material = self.material
  if not t.forceTessellateIntercept():
    if material == nil:
      material = model.activeMaterial
    self.mesh.render(material[], model.activeTexture[], 0, 0)
  else:
    t.begin(int32(self.cubes.len) * 24)
    for cube in self.cubes.mitems:
      cube.compile(t, scale)
    if material == nil:
      material = model.activeMaterial
    t.triggerIntercept(material[], model.activeTexture[])

proc compile(self: var ModelPart, scale: float32) {.impl: "modelpart_compile".} =
  let t = Tessellator.instance
  t.begin(int32(self.cubes.len) * 24)
  for cube in self.cubes.mitems:
    cube.compile(t, scale)
  var mesh = t.`end`(nil, false)
  self.mesh.assign(mesh)
  destruct(mesh)

proc tessellate(self: var ModelPart, tessellator: Tessellator, scale: float32) {.impl: "modelpart_tessellate".} =
  tessellator.begin(int32(self.cubes.len) * 24)
  for cube in self.cubes.mitems:
    cube.compile(tessellator, scale)

proc setOffset(self: var ModelPart, offset: Vec3) {.impl: "modelpart_setOffset".} =
  self.offset = offset

proc render(self: var ModelPart, model: Model, scale: float32, a2: bool) {.impl: "modelpart_render".} =
  if self.neverRender or not self.visible:
    return
  var mref = MatrixStack.World.push()
  if feq(self.rot.x, 0.0) and feq(self.rot.y, 0.0) and feq(self.rot.z, 0.0):
    if not (feq(self.pos.x, 0.0) and feq(self.pos.y, 0.0) and feq(self.pos.z, 0.0)):
      matTranslate(mref.deref()[], self.pos.x * scale, self.pos.y * scale, self.pos.z * scale)
  else:
    matTranslate(mref.deref()[], self.pos.x * scale, self.pos.y * scale, self.pos.z * scale)
    let rd = Math.RADDEG
    if fne(self.rot.z, 0.0):
      glmRotate(mref.deref()[], self.rot.z * rd, 0, 0, 1)
    if fne(self.rot.y, 0.0):
      glmRotate(mref.deref()[], self.rot.y * rd, 0, 1, 0)
    if fne(self.rot.x, 0.0):
      glmRotate(mref.deref()[], rd * self.rot.x, 1, 0, 0)
  matScale(mref.deref()[], self.scale)
  matTranslate(mref.deref()[], self.offset.x * scale, self.offset.y * scale, self.offset.z * scale)
  if not a2:
    self.draw(model, scale)
  var i = 0
  while i < self.children.len:
    self.children[i][].render(model, scale, false)
    inc i
  destruct(mref)

proc translateTo(self: var ModelPart, matrix: var Matrix, scale: float32) {.impl: "modelpart_translateTo".} =
  if feq(self.rot.x, 0.0) and feq(self.rot.y, 0.0) and feq(self.rot.z, 0.0):
    if feq(self.pos.y, 0.0) and feq(self.pos.x, 0.0) and feq(self.pos.z, 0.0):
      return
    matTranslate(matrix, self.pos.x * scale, self.pos.y * scale, scale * self.pos.z)
  else:
    matTranslate(matrix, self.pos.x * scale, self.pos.y * scale, scale * self.pos.z)
    let rd = Math.RADDEG
    if fne(self.rot.z, 0.0):
      glmRotate(matrix, self.rot.z * rd, 0, 0, 1)
    if fne(self.rot.y, 0.0):
      glmRotate(matrix, self.rot.y * rd, 0, 1, 0)
    if fne(self.rot.x, 0.0):
      glmRotate(matrix, self.rot.x * rd, 1, 0, 0)

proc setTexSize(self: var ModelPart, width: int32, height: int32) {.impl: "modelpart_setTexSize".} =
  self.texWidth = float32(width)
  self.texHeight = float32(height)

proc texOffs(self: var ModelPart, x: int32, y: int32) {.impl: "modelpart_texOffs".} =
  self.texOffset.x = x
  self.texOffset.y = y

proc mimic(self: var ModelPart, other: ModelPart) {.impl: "modelpart_mimic".} =
  self.pos = other.pos
  self.rot = other.rot
  self.offset = other.offset

proc setNeverRender(self: var ModelPart, neverRender: bool) {.impl: "modelpart_setNeverRender".} =
  self.neverRender = neverRender
