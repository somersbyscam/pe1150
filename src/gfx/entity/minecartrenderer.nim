import gfxentitytypes
import ../models/gfxmodelstypes
import gamemath
import api

proc construct(self: MinecartRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: BlockTessellator) {.impl: "minecartrenderer_construct".} =
  construct(EntityRenderer(self), dispatcher, textures, false)
  self.model = newMinecartModel()
  self.texture = newMceTexturePtr()
  self.blockTessellator = a2
  var loaded = textures.getTexture(ResourceLocation(path: "textures/entity/minecart"), false)
  self.texture.assign(loaded)
  destruct(loaded)
  self.model.activeTexture = addr self.texture

proc render(self: MinecartRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "minecartrenderer_render".} =
  var mref = MatrixStack.World.push()
  let id = cast[uint32](cast[uint64](entity.getUniqueID().id) and 0xffffffff'u64)
  let hash = (id * 0x5cb26d1'u32 + 0x181c9'u32) * id
  let jitterZ = (float32((hash shr 24) and 7) + 0.5'f32) * 0.0005'f32 + -0.002'f32
  let jitterY = (float32((hash shr 20) and 7) + 0.5'f32) * 0.0005'f32 + -0.002'f32
  let jitterX = (0.5'f32 + float32((hash shr 16) and 7)) * 0.0005'f32 + -0.002'f32
  matTranslate(mref.deref()[], jitterX, jitterY, jitterZ)
  let current = entity.getInterpolatedPosition(partialTicks)
  var tilt = entity.getInterpolatedRotation(partialTicks).x
  var onRail = Vec3(x: 0'f32, y: 0'f32, z: 0'f32)
  var tx = pos.x
  var ty = pos.y
  var tz = pos.z
  var heading = yaw
  if RailMovement.getPos(entity, onRail, current):
    var front = Vec3(x: 0'f32, y: 0'f32, z: 0'f32)
    var back = Vec3(x: 0'f32, y: 0'f32, z: 0'f32)
    if not RailMovement.getPosOffs(entity, front, current, 0.3'f32):
      front = onRail
    if not RailMovement.getPosOffs(entity, back, current, -0.3'f32):
      back = onRail
    var dx = back.x - front.x
    var dy = back.y - front.y
    var dz = back.z - front.z
    let length = sqrt(dz * dz + dy * dy + dx * dx)
    tx = (tx + onRail.x) - current.x
    let middle = (back.y + front.y) * 0.5'f32
    tz = (tz + onRail.z) - current.z
    if fne(length, 0'f32):
      if 0.0001'f32 <= length:
        let inv = 1'f32 / length
        dx = dx * inv
        dy = dy * inv
        dz = dz * inv
      else:
        dx = 0'f32
        dy = 0'f32
        dz = 0'f32
      heading = float32(arctan2(float64(dz), float64(dx))) * 180'f32 / Math.PI
      tilt = arctan(dy) * 73'f32
    ty = (ty - current.y) + middle
  matTranslate(mref.deref()[], tx, ty, tz)
  glmRotate(mref.deref()[], 180'f32 - heading, 0, 1, 0)
  glmRotate(mref.deref()[], -tilt, 0, 0, 1)
  let cart = Minecart(entity)
  let hurtTime = cart.getHurtTime()
  let health = cart.getHealth()
  let hurt = float32(hurtTime) - partialTicks
  if 0'f32 < hurt:
    let shaken = mref.deref()
    let wave = mthTable(ftoi(Math.mSinScale * hurt))
    let direction = cart.getHurtDir()
    let remaining = float32(40'i32 - health) - partialTicks

    let damage = maxss(0'f32, remaining)
    glmRotate(shaken[], hurt * 0.1'f32 * damage * wave * float32(direction), 1, 0, 0)
  let offset = cart.getDisplayOffset()
  let displayBlock = cart.getDisplayBlock()
  let displayData = cart.getDisplayData()
  if displayBlock != nil:
    var contents = MatrixStack.World.push()
    matScale(contents.deref()[], 0.75'f32)
    let lifted = contents.deref()
    let height = float32(offset) * 0.0625'f32
    for i in 0 .. 3:
      lifted.m[12 + i] = height * lifted.m[4 + i] + lifted.m[12 + i]
    self.renderMinecartContents(entity, partialTicks, displayBlock, displayData)
    destruct(contents)
  EntityShaderManager(self).setupShaderParameters(entity, Color.NIL, partialTicks, false)
  let flipped = mref.deref()
  for i in 0 .. 7:
    flipped.m[i] = -flipped.m[i]
  if not entity.isInvisible():
    MinecartModel_render(self.model, entity, 0'f32, 0'f32, -0.1'f32, 0'f32, 0'f32, 0.0625'f32)
  destruct(mref)

proc renderMinecartContents(self: MinecartRenderer, entity: Entity, partialTicks: float32, blk: Block, data: int32) {.impl: "minecartrenderer_renderMinecartContents".} =
  var mref = MatrixStack.World.push()
  let fullBlock = FullBlock(id: blk.blockId, data: uint8(data and 0xff))
  let graphics = BlockGraphics.mBlocks[int(blk.blockId.value)]
  if int32(graphics.getBlockShape()) == 0x16:
    EntityBlockRenderer.getInstance()[].render(entity.getRegion(), blk, data, 1'f32)
    destruct(mref)
    return
  var tntBlock = false
  var fuse = 0'i32
  if blk.isType(Block.mTNT):
    tntBlock = true
    fuse = MinecartTNT(entity).getFuse()
    let fz = float32(fuse)
    if fuse >= 0:
      let remaining = (fz - partialTicks) + 1'f32
      if not (remaining >= 10'f32):
        let m = mref.deref()
        let s = remaining * -0.1'f32 + 1'f32
        var c = if 0'f32 > s: 0'f32 else: s
        if 1'f32 < s:
          c = 1'f32
        c = c * c
        c = c * c
        c = c * 0.3'f32 + 1'f32
        for i in 0 .. 11:
          m.m[i] = m.m[i] * c
    let alpha = ((-1'f32 + partialTicks) - fz) * 0.008'f32 + 0.8'f32
    ShaderColor.currentShaderColor.setColor(Color(r: 1'f32, g: 1'f32, b: 1'f32, a: alpha))
    if fuse >= 0 and ((fuse div 5) and 1) == 0:
      EntityShaderManager(self).setupShaderParameters(0.8'f32, Color.WHITE, entity.getDimension().hasCeiling())
    else:
      EntityShaderManager(self).setupShaderParameters(entity, Color.NIL, partialTicks, false)
    let tnt = FullBlock(id: Block.mTNT.blockId, data: 0)
    if self.forceTessellateIntercept():
      self.blockTessellator.appendTessellatedBlock(tnt)
      let tessellator = self.blockTessellator.getTessellator()
      let material = self.getEntityMaterial()
      let texture = self.getAtlasTexture()
      tessellator.triggerIntercept(material, texture)
      destruct(texture)
    else:
      let mesh = self.blockTessellator.getMeshForBlock(tnt)
      let material = self.getEntityMaterial()
      let texture = self.getAtlasTexture()
      mesh[].render(material, texture, 0'u32, 0'u32)
      destruct(texture)
  else:
    EntityShaderManager(self).setupShaderParameters(entity, Color.NIL, partialTicks, false)
    let translucency = Block.mTranslucency[int(blk.blockId.value)]
    let material =
      if int32(blk.getRenderLayer()) == 3 and not (0'f32 < translucency or 0'f32 > translucency):
        self.getStaticMaterial()
      else:
        self.getTransparentEntityMaterial()
    if self.forceTessellateIntercept():
      self.blockTessellator.appendTessellatedBlock(fullBlock)
      let tessellator = self.blockTessellator.getTessellator()
      let texture = self.getAtlasTexture()
      tessellator.triggerIntercept(material, texture)
      destruct(texture)
    else:
      let mesh = self.blockTessellator.getMeshForBlock(fullBlock)
      let texture = self.getAtlasTexture()
      mesh[].render(material, texture, 0'u32, 0'u32)
      destruct(texture)
  destruct(mref)

proc renderDebug(self: MinecartRenderer, entity: Entity, options: Options) {.impl: "minecartrenderer_renderDebug".} =
  discard options.getDevRenderBoundingBoxes()

proc destruct(self: MinecartRenderer) {.impl: "minecartrenderer_destruct".} =
  destruct(self.texture)
  if self.model != nil:
    self.model.destruct()
  self.model = nil
  EntityRenderer_destruct(self)
