import gfxentitytypes
import ../models/gfxmodelstypes
import api

proc construct(self: LightningBoltRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup) {.impl: "lightningboltrenderer_construct".} =
  construct(EntityRenderer(self), dispatcher, textures, false)
  self.material = newMceMaterialPtr(MceRenderMaterialGroup.common, "lightning")

proc render(self: LightningBoltRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "lightningboltrenderer_render".} =
  let seed = cast[uint32](LightningBolt(entity).unkce4)
  var random = seededRandom(seed)
  var offsetX: array[9, float32]
  var offsetZ: array[9, float32]
  var sumX = 0'f32
  var sumZ = 0'f32
  for i in countdown(8, 1):
    offsetX[i] = sumX
    offsetZ[i] = sumZ
    sumX = float32(int32(random.genrand_int32() mod 11) - 5) + sumX
    sumZ = float32(int32(random.genrand_int32() mod 11) - 5) + sumZ
  for layer in 0 ..< 4:
    random = seededRandom(seed)
    let width = float32(layer) * 0.2'f32 + 0.1'f32
    for branch in 0 ..< 3:
      let lowest = if branch < 1: 0 else: 5 - branch
      if lowest > 7 - branch:
        continue
      var segment = 7 - branch
      var x = offsetX[8 - branch] - sumX
      var z = offsetZ[8 - branch] - sumZ
      while true:
        var dx: int32
        var dz: int32
        if branch == 0:
          dx = int32(random.genrand_int32() mod 11) - 5
          dz = int32(random.genrand_int32() mod 11) - 5
        else:
          dx = int32(random.genrand_int32() mod 31) - 15
          dz = int32(random.genrand_int32() mod 31) - 15
        let tessellator = tessInstance()
        tessellator.begin(McePrimitiveMode(3), 0'i32)
        tessellator.color(0.45'f32, 0.45'f32, 0.5'f32, 0.3'f32)
        var upper = width
        var lower = width
        if branch == 0:
          lower = (float32(segment) * 0.1'f32 + 1'f32) * width
          upper = (float32(segment - 1) * 0.1'f32 + 1'f32) * width
        for corner in 0 ..< 5:
          let farX = corner == 1 or corner == 2
          let farZ = corner == 2 or corner == 3
          var lowerX = pos.x + 0.5'f32 - lower
          var baseZ = 0.5'f32 + pos.z
          if farX:
            lowerX = lowerX + (lower + lower)
          var upperX = pos.x + 0.5'f32 - upper
          if farX:
            upperX = upperX + (upper + upper)
          var lowerZ = baseZ - lower
          if farZ:
            lowerZ = lowerZ + (lower + lower)
          var upperZ = baseZ - upper
          if farZ:
            upperZ = upperZ + (upper + upper)
          tessellator.vertex(upperX + (float32(dx) + x), pos.y + float32(segment * 16), upperZ + (float32(dz) + z))
          tessellator.vertex(lowerX + x, pos.y + float32(segment * 16 + 16), lowerZ + z)
        if not BaseEntityRenderer(self).forceTessellateIntercept():
          tessellator.draw(self.material)
        else:
          tessellator.triggerIntercept(self.material, MceTexturePtr.NONE)
        let more = lowest < segment
        segment -= 1
        x = float32(dx) + x
        z = float32(dz) + z
        if not more:
          break

proc destruct(self: LightningBoltRenderer) {.impl: "lightningboltrenderer_destruct".} =
  destruct(self.material)
  EntityRenderer_destruct(self)
