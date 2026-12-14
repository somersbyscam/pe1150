import api

proc construct(self: StructureBlockRenderer, textures: MceTextureGroup, blockTessellator: BlockTessellator, dispatcher: var BlockEntityRenderDispatcher) {.impl: "structureblockrenderer_construct".} =
  construct(BaseEntityRenderer(self))
  self.blockTessellator = blockTessellator
  self.texture = newMceTexturePtr(textures, ResourceLocation(path: "atlas.terrain"), false)
  self.material = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "entity_alphablend")
  self.vertices = @[]
  self.dispatcher = addr dispatcher

proc render(self: StructureBlockRenderer, region: BlockSource, entity: BlockEntity, pos: Vec3, a3: uint8, a4: float32, material: MceMaterialPtr, texture: MceTexturePtr, a7: int32) {.impl: "structureblockrenderer_render".} =
  let structure = StructureBlockEntity(entity)
  let size = structure.getStructureSize()
  var sx = size.x
  let sy = size.y
  var sz = size.z
  if sx < 1 or sy < 1 or sz < 1:
    return
  let at = structure.getPosition()
  var mref = MatrixStack.World.push()
  let m = mref.deref()
  var origin: Vec3
  construct(origin, at)
  let dx = pos.x - origin.x
  let dy = pos.y - origin.y
  let dz = pos.z - origin.z
  for i in 0 .. 3:
    m.m[12 + i] = dz * m.m[8 + i] + dx * m.m[i] + m.m[12 + i] + dy * m.m[4 + i]
  template sign31(v: int32): int32 = v shr 31
  template usign31(v: int32): int32 = int32(uint32(v) shr 31)
  if structure.getShowAir() and structure.getData() == 1:
    let off = structure.getStructureOffset()
    var hi = BlockPos(x: off.x +% at.x, y: off.y +% at.y, z: off.z +% at.z)
    let ex = (sx -% 1) +% hi.x
    let ey = (sy -% 1) +% hi.y
    let ez = (sz -% 1) +% hi.z
    let lo = BlockPos(x: min(hi.x, ex), y: min(hi.y, ey), z: min(hi.z, ez))
    hi = BlockPos(x: max(hi.x, ex), y: max(hi.y, ey), z: max(hi.z, ez))
    self.renderVoid(region, structure, lo, hi)
  if structure.getShowBoundingBox() or structure.getData() == 1:
    let settings = structure.getStructureSettings()
    let mirror = settings.getMirror()
    let rotation = settings.getRotation()
    let off = structure.getStructureOffset()
    let offX = off.x
    let offZ = off.z
    var y0 = at.y +% structure.getStructureOffset().y
    if int32(mirror) == 2:
      sx = 0 -% sx
    elif int32(mirror) == 1:
      sz = 0 -% sz
    let y1 = sy +% y0
    var x0, z0, x1, z1: int32
    let turn = int16(rotation)
    if turn == 3:
      x0 = (offX -% sign31(sz)) +% at.x
      z0 = (usign31(sx) xor 1) +% offZ +% at.z
      x1 = sz +% x0
      z1 = z0 -% sx
    elif turn == 2:
      x0 = (usign31(sx) xor 1) +% offX +% at.x
      z0 = (usign31(sz) xor 1) +% offZ +% at.z
      x1 = x0 -% sx
      z1 = z0 -% sz
    elif turn == 1:
      x0 = (usign31(sz) xor 1) +% offX +% at.x
      z0 = (offZ -% sign31(sx)) +% at.z
      x1 = x0 -% sz
      z1 = sx +% z0
    else:
      x0 = (offX -% sign31(sx)) +% at.x
      z0 = (offZ -% sign31(sz)) +% at.z
      x1 = sx +% x0
      z1 = sz +% z0
    let lo = BlockPos(x: min(x0, x1), y: min(y0, y1), z: min(z0, z1))
    let hi = BlockPos(x: max(x0, x1), y: max(y0, y1), z: max(z0, z1))
    var lowVec: Vec3
    construct(lowVec, lo)
    var highVec: Vec3
    construct(highVec, hi)
    var box: AABB
    construct(box, lowVec, highVec)
    let grown = box.grow(Vec3(x: 0.025'f32, y: 0.025'f32, z: 0.025'f32))
    self.drawBox(grown.min, grown.max, rotation, mirror)
  destruct(mref)

proc renderVoid(self: StructureBlockRenderer, region: BlockSource, entity: StructureBlockEntity, a2: BlockPos, a3: BlockPos) {.impl: "structureblockrenderer_renderVoid".} =
  let voidBlock = Block.mStructureVoid
  if voidBlock == nil:
    return
  let tessellator = self.blockTessellator.getTessellator()
  tessellator.begin(primQuadList, 0x18'i32)
  tessellator.normal(0'f32, 1'f32, 0'f32)
  var origin: Vec3
  construct(origin, a2)
  tessellator.setOffset(origin)
  var range: BlockPosIterator
  construct(range, a2, a3)
  var cursor = range.begin()
  let finish = range.`end`()
  while cursor != finish:
    var current = `*`(cursor)
    let id = region.getBlockAndData(current).getBlock().blockId.value
    var data = 0'i32
    var draw = id == voidBlock.blockId.value
    if not draw:
      data = 1
      draw = id == Block.mAir.blockId.value
    if draw:
      let relative = BlockPos(x: current.x - a2.x, y: current.y - a2.y, z: current.z - a2.z)
      discard self.blockTessellator.tessellateStructureVoidInWorld(voidBlock, relative, data, true)
    cursor.incr()
  tessellator.setOffset(Vec3())
  var mesh = self.blockTessellator.getTessellator().`end`(nil, false)
  mesh.render(self.material, 0'u32, 0'u32)
  destruct(mesh)

proc renderBoundingBox(self: StructureBlockRenderer, region: BlockSource, a1: BlockPos, a2: BlockPos, rotation: Rotation, mirror: Mirror) {.impl: "structureblockrenderer_renderBoundingBox".} =
  var low: Vec3
  construct(low, a1)
  var high: Vec3
  construct(high, a2)
  var box: AABB
  construct(box, low, high)
  let grown = box.grow(Vec3(x: 0.025'f32, y: 0.025'f32, z: 0.025'f32))
  self.drawBox(grown.min, grown.max, rotation, mirror)

proc drawBox(self: StructureBlockRenderer, a0: Vec3, a1: Vec3, rotation: Rotation, mirror: Mirror) {.impl: "structureblockrenderer_drawBox".} =
  self.vertices.setLen(0)
  let blue = Color.BLUE.toABGR()
  let green = Color.GREEN.toABGR()
  let red = Color.RED.toABGR()
  let white = Color.WHITE.toABGR()
  var flipA = 0'u8
  var flipB = 0'u8
  if int32(mirror) == 2:
    flipA = 1
  elif int32(mirror) == 1:
    flipB = 1
  let turn = int16(rotation)
  if turn == 3:
    flipA = flipA xor 1
  elif turn == 2:
    flipA = flipA xor 1
    flipB = flipB xor 1
  elif turn == 1:
    flipB = flipB xor 1
  var greenOrWhite = green
  var whiteOrGreen = white
  if flipA == 0:
    greenOrWhite = white
    whiteOrGreen = green
  var uBlue = blue
  var uWhite6 = white
  var uWhite5 = white
  var uWhite8 = white
  var edge1 = whiteOrGreen
  var edge4 = greenOrWhite
  if flipB != 0:
    uBlue = white
    uWhite8 = blue
    uWhite5 = greenOrWhite
    edge4 = white
    uWhite6 = whiteOrGreen
    edge1 = white
  var edge5 = red
  var edge7 = white
  if flipA != 0:
    edge5 = white
    edge7 = red
  template edge(ax, ay, az, bx, by, bz: float32, col: int32) =
    self.vertices.add(StructureBlockRendererVertex(a: Vec3(x: ax, y: ay, z: az), b: Vec3(x: bx, y: by, z: bz), color: col))
  edge(a0.x, a0.y, a0.z, a0.x, a1.y, a0.z, edge1)
  edge(a1.x, a0.y, a0.z, a1.x, a1.y, a0.z, uWhite6)
  edge(a1.x, a0.y, a1.z, a1.x, a1.y, a1.z, uWhite5)
  edge(a0.x, a0.y, a1.z, a0.x, a1.y, a1.z, edge4)
  edge(a0.x, a0.y, a0.z, a1.x, a0.y, a0.z, edge5)
  edge(a1.x, a0.y, a0.z, a1.x, a0.y, a1.z, uWhite8)
  edge(a1.x, a0.y, a1.z, a0.x, a0.y, a1.z, edge7)
  edge(a0.x, a0.y, a1.z, a0.x, a0.y, a0.z, uBlue)
  edge(a0.x, a1.y, a0.z, a1.x, a1.y, a0.z, white)
  edge(a1.x, a1.y, a0.z, a1.x, a1.y, a1.z, white)
  edge(a1.x, a1.y, a1.z, a0.x, a1.y, a1.z, white)
  edge(a0.x, a1.y, a1.z, a0.x, a1.y, a0.z, white)
  let tessellator = self.blockTessellator.getTessellator()
  for v in self.vertices:
    tessellator.begin(McePrimitiveMode(5), 2'i32)
    tessellator.colorABGR(v.color)
    tessellator.vertex(v.a)
    tessellator.vertex(v.b)
    var material = MceRenderMaterialGroup.common.getMaterial("debug")
    tessellator.draw(material)
    destruct(material)

proc getFont(self: StructureBlockRenderer): Font {.impl: "structureblockrenderer_getFont".} =
  self.dispatcher[].getMinecraftGame().getFont()

proc isRealityFullVRMode(self: StructureBlockRenderer): bool {.impl: "structureblockrenderer_isRealityFullVRMode".} =
  self.dispatcher[].getClientInstance().isRealityFullVRMode()

proc destruct(self: StructureBlockRenderer) {.impl: "structureblockrenderer_destruct".} =
  destruct(self.material)
  destruct(self.texture)
  BlockEntityRenderer_destruct(self)
