import gfxentitytypes
import ../models/gfxmodelstypes
import api

proc construct(self: LeashKnotRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: Model) {.impl: "leashknotrenderer_construct".} =
  construct(EntityRenderer(self), dispatcher, textures, false)
  self.texture = newMceTexturePtr()
  self.model = a2
  var loaded = textures.getTexture(ResourceLocation(path: "textures/entity/lead_knot"), false)
  self.texture.assign(loaded)
  destruct(loaded)

proc destruct(self: LeashKnotRenderer) {.impl: "leashknotrenderer_destruct".} =
  destruct(self.texture)
  if self.model != nil:
    self.model.destruct()
  self.model = nil
  EntityRenderer_destruct(self)

proc render(self: LeashKnotRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "leashknotrenderer_render".} =
  var mref = worldStack().push()
  translatePos(mref.deref()[], pos.x, pos.y, pos.z)
  EntityShaderManager(self).setupShaderParameters(entity, partialTicks)
  self.model.activeTexture = addr self.texture
  self.model.render(entity, partialTicks, 0'f32, 0'f32, 0'f32, 0'f32, 0.0625'f32)
  destruct(mref)
