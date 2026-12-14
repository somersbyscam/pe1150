import api
import ../models/gfxmodelstypes

proc construct(self: EnchantingTableRenderer, textures: MceTextureGroup) {.impl: "enchantingtablerenderer_construct".} =
  construct(BaseEntityRenderer(self))
  self.bookTexture = newMceTexturePtr()
  self.bookModel = newEnchantingBookModel()
  var loaded = textures.getTexture(ResourceLocation(path: "textures/entity/enchanting_table_book"), false)
  self.bookTexture.assign(loaded)
  destruct(loaded)
  self.bookModel.activeTexture = addr self.bookTexture

proc pageFraction(value: float32): float32 =
  var whole = if value >= -2147483648.0'f32 and value < 2147483648.0'f32: ftoi(value) else: low(int32)
  if float32(whole) > value:
    whole = whole -% 1
  value - float32(whole)
proc render(self: EnchantingTableRenderer, region: BlockSource, entity: BlockEntity, pos: Vec3, a3: uint8, a4: float32, material: MceMaterialPtr, texture: MceTexturePtr, a7: int32) {.impl: "enchantingtablerenderer_render".} =
  let table = EnchantingTableEntity(entity)
  if table.isInWorld():
    discard region.getData(table.getPosition())
  var mref = MatrixStack.World.push()
  let m = mref.deref()
  let tx = pos.x + 0.5'f32
  let ty = pos.y + 0.75'f32
  let tz = 0.5'f32 + pos.z
  for i in 0 .. 3:
    m.m[12 + i] = tz * m.m[8 + i] + tx * m.m[i] + m.m[12 + i] + ty * m.m[4 + i]
  let time = float32(table.time) + a4
  let lift = mthTable(ftoi(time * 0.1'f32 * Math.mSinScale)) * 0.01'f32 + 0.1'f32
  for i in 0 .. 3:
    m.m[12 + i] = lift * m.m[4 + i] + m.m[12 + i]
  let previous = table.bookRotPrev
  var delta = table.bookRot - previous
  if delta >= Math.PI:
    while true:
      delta = delta - (Math.PI + Math.PI)
      if not (delta >= Math.PI):
        break
  if not (delta >= -Math.PI):
    while true:
      delta = delta + (Math.PI + Math.PI)
      if delta >= -Math.PI:
        break
  glmRotate(m[], -((previous + delta * a4) * Math.RADDEG), 0, 1, 0)
  glmRotate(m[], 80'f32, 0, 0, 1)
  let flip = (table.pageFlip - table.pageFlipPrev) * a4
  var page1 = pageFraction(0.25'f32 + table.pageFlipPrev + flip) * 1.6'f32 + -0.3'f32
  var page2 = pageFraction(flip + 0.75'f32 + table.pageFlipPrev) * 1.6'f32 + -0.3'f32
  if not (page1 >= 0'f32):
    page1 = 0'f32
  if not (page2 >= 0'f32):
    page2 = 0'f32
  if page1 > 1'f32:
    page1 = 1'f32
  if page2 > 1'f32:
    page2 = 1'f32
  let ceiling = region.getDimension2().hasCeiling()
  EntityShaderManager(self).setupShaderParameters(1'f32, Color.NIL, ceiling)
  let open = (table.bookSpread - table.bookSpreadPrev) * a4 + table.bookSpreadPrev
  let model = self.bookModel
  let saved = model.activeMaterial
  var override = material
  if override.material != nil:
    model.activeMaterial = addr override
  model.render(time, page1, page2, open, 0'f32, 0.0625'f32)
  model.activeMaterial = saved
  destruct(mref)
proc destruct(self: EnchantingTableRenderer) {.impl: "enchantingtablerenderer_destruct".} =
  if self.bookModel != nil:
    self.bookModel.destruct()
  self.bookModel = nil
  destruct(self.bookTexture)
  BlockEntityRenderer_destruct(self)
