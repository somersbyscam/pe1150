import ../models/gfxmodelstypes
import api

proc construct(self: PistonBlockEntityRenderer, textures: MceTextureGroup) {.impl: "pistonblockentityrenderer_construct".} =
  construct(BaseEntityRenderer(self))
  self.textures[0] = newMceTexturePtr()
  self.textures[1] = newMceTexturePtr()
  self.armModel = newPistonArmModel()
  var arm = textures.getTexture(ResourceLocation(path: "textures/entity/pistonarm/pistonArm"), false)
  self.textures[0].assign(arm)
  destruct(arm)
  var sticky = textures.getTexture(ResourceLocation(path: "textures/entity/pistonarm/pistonArmSticky"), false)
  self.textures[1].assign(sticky)
  destruct(sticky)

proc render(self: PistonBlockEntityRenderer, region: BlockSource, entity: BlockEntity, pos: Vec3, a3: uint8, a4: float32, material: MceMaterialPtr, texture: MceTexturePtr, a7: int32) {.impl: "pistonblockentityrenderer_render".} =
  let inWorld = entity.isInWorld()
  let piston = PistonBlockEntity(entity)
  let textureIndex = if piston.isSticky(): 1 else: 0
  self.armModel.activeTexture = addr self.textures[textureIndex]
  let state = Block.mPiston.getBlockState(BlockStateBlockStates(15))
  var data = 0'u32
  if inWorld:
    data = uint32(a3)
  var corner: Vec3
  construct(corner, entity.getPosition())
  var mref = worldStack().push()
  matTranslate(mref.deref()[], pos.x + 0.5'f32, pos.y + 0.5'f32, pos.z + 0.5'f32)
  corner.x = corner.x + 0.5'f32
  corner.y = corner.y + 0.5'f32
  corner.z = 0.5'f32 + corner.z
  let progress = piston.getProgress(a4)
  let facing = uint8((data shr ((1'u32 - state.numBits + state.endBit) and 31'u32)) and 0xff'u32) and
    uint8((0xf'u32 shr ((4'u32 - state.numBits) and 31'u32)) and 0xff'u32)
  if facing < 6'u8:
    let offset = progress + 0.375'f32
    case facing
    of 0'u8:
      let m = mref.deref()
      for i in 0 .. 3:
        m.m[12 + i] = -offset * m.m[4 + i] + m.m[12 + i]
      corner.y = corner.y - offset
    of 1'u8:
      let m = mref.deref()
      for i in 0 .. 3:
        m.m[12 + i] = offset * m.m[4 + i] + m.m[12 + i]
      glmRotate(mref.deref()[], 180'f32, 0, 0, 1)
      corner.y = offset + corner.y
    of 2'u8:
      let m = mref.deref()
      for i in 0 .. 3:
        m.m[12 + i] = offset * m.m[8 + i] + m.m[12 + i]
      glmRotate(mref.deref()[], 270'f32, 1, 0, 0)
      corner.z = offset + corner.z
    of 3'u8:
      let m = mref.deref()
      for i in 0 .. 3:
        m.m[12 + i] = -offset * m.m[8 + i] + m.m[12 + i]
      glmRotate(mref.deref()[], 90'f32, 1, 0, 0)
      glmRotate(mref.deref()[], 180'f32, 0, 1, 0)
      corner.z = corner.z - offset
    of 4'u8:
      let m = mref.deref()
      for i in 0 .. 3:
        m.m[12 + i] = offset * m.m[i] + m.m[12 + i]
      glmRotate(mref.deref()[], 90'f32, 0, 0, 1)
      glmRotate(mref.deref()[], 90'f32, 0, 1, 0)
      corner.x = offset + corner.x
    else:
      let m = mref.deref()
      for i in 0 .. 3:
        m.m[12 + i] = -offset * m.m[i] + m.m[12 + i]
      glmRotate(mref.deref()[], 270'f32, 0, 0, 1)
      glmRotate(mref.deref()[], 270'f32, 0, 1, 0)
      corner.x = corner.x - offset
  var lightPos: BlockPos
  construct(lightPos, corner)
  EntityShaderManager(self).setupShaderParameters(region, lightPos, a4, Vec2.ONE)
  let savedMaterial = self.armModel.activeMaterial
  var override = material
  if override.material != nil:
    self.armModel.activeMaterial = addr override
  self.armModel.renderArm(piston.getProgress(a4))
  self.armModel.activeMaterial = savedMaterial
  destruct(mref)

proc destruct(self: PistonBlockEntityRenderer) {.impl: "pistonblockentityrenderer_destruct".} =
  if self.armModel != nil:
    self.armModel.destruct()
  self.armModel = nil
  destruct(self.textures[1])
  destruct(self.textures[0])
  BlockEntityRenderer_destruct(self)
