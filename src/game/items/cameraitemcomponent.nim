import api
import game/components/componentstypes

proc construct(self: CameraItemComponent, item: Item) {.impl: "cameraitemcomponent_construct".} =
  self.blackBarsDuration = 5.0
  self.blackBarsScreenRatio = 0.08
  self.unk0c = 0.5
  self.shutterDuration = 3.33
  self.pictureDuration = 20.0
  self.placed = false
  self.callbacks = nil

proc destruct(self: CameraItemComponent) {.impl: "cameraitemcomponent_destruct".} = discard

proc init(self: CameraItemComponent, data: var JsonValue): bool {.impl: "cameraitemcomponent_init".} =
  self.blackBarsDuration = data["black_bars_duration"].asFloat(5.0'f32)
  self.blackBarsScreenRatio = data["black_bars_screen_ratio"].asFloat(0.08'f32)
  self.shutterDuration = data["shutter_duration"].asFloat(3.33'f32)
  self.pictureDuration = data["picture_duration"].asFloat(20.0'f32)
  self.slideAwayDuration = data["slide_away_duration"].asFloat(5.0'f32)
  true

proc takePictureNow(self: CameraItemComponent, player: Player, a: Entity, b: Entity) {.impl: "cameraitemcomponent_takePictureNow".} =
  if self.callbacks != nil:
    self.callbacks.takePicture(player, a, b)

proc use(self: CameraItemComponent, inst: var ItemInstance, player: Player) {.impl: "cameraitemcomponent_use".} =
  if not self.placed:
    player.startUsingItem(inst, inst.getMaxUseDuration())
    if self.callbacks != nil:
      self.callbacks.startUsing(player)
      player.getEventing().fireEventCameraUsed(false)
  self.placed = false

proc releaseUsing(self: CameraItemComponent, inst: var ItemInstance, player: Player, durationLeft: int32) {.impl: "cameraitemcomponent_releaseUsing".} =
  if not player.isLocalPlayer():
    return
  if not self.placed:
    if self.callbacks != nil:
      self.callbacks.stopUsing(player)
    inst.setAuxValue(cast[int16](uint16((inst.getAuxValue() + 1) and 0xffff)))
    player.useItem(inst)
    var at = player.getPos()
    at.y = at.y + player.getHeadHeight()
    player.getLevel().playSynchronizedSound(player.getRegion(), LevelSoundEvent(0x69), at, -1, EntityType(1), false, false)
  self.placed = false

proc useOn(self: CameraItemComponent, inst: var ItemInstance, entity: Entity, pos: BlockPos, face: int8, clickPos: Vec3): bool {.impl: "cameraitemcomponent_useOn".} =
  if not entity.hasCategory(EntityCategory(1)):
    return false
  let player = Player(entity)
  let sneaking = entity.isSneaking()
  let busy = player.isUsingItem()
  if sneaking:
    if not busy:
      if not self.placed:
        player.startUsingItem(inst, inst.getMaxUseDuration())
        if self.callbacks != nil:
          self.callbacks.startUsing(player)
          player.getEventing().fireEventCameraUsed(false)
      self.placed = false
    return false
  if busy:
    return false
  self.placed = true
  if cast[uint8](face) != 1:
    return false
  let region = entity.getRegion()
  let blk = region.getBlock(pos)
  var target = pos
  var at = initVec3(pos)
  if not blk.canBeBuiltOver(region, target):
    target.y = target.y + 1
    if not region.isEmptyBlock(target):
      return false
    at.x = float32(target.x)
    at.z = float32(target.z)
  at.x = at.x + 0.5'f32
  at.z = at.z + 0.5'f32
  if not Block.mCameraBlock.mayPlace(region, target):
    return false
  if not Block.mCameraBlock.mayPlace(region, BlockPos(x: target.x, y: target.y + 1, z: target.z)):
    return false
  let lo = Vec3(x: float32(target.x), y: float32(target.y), z: float32(target.z))
  let hi = Vec3(x: lo.x + 1.0'f32, y: lo.y + 2.0'f32, z: lo.z + 1.0'f32)
  if region.getEntities2(EntityType(0x100), initAABB(lo, hi), false)[].len != 0:
    return false

  at.y = at.y + 1.0'f32
  let level = entity.getLevel()
  level.broadcastSoundEvent(region, LevelSoundEvent(0x45), at, -1, EntityType(1), false, false)
  if not level.isClientSide():
    let ident = initEntityDefinitionIdentifier(EntityType(0x13e))
    let made = EntityFactory.createSpawnedEntity(ident, entity, at, Vec2(x: 0.0'f32, y: 0.0'f32))
    if not made.isNil:
      let camera = level.addEntity(entity.getRegion(), made)
      if not camera.isNil:
        TripodCamera(camera).setPlayerOwner(player)
      return not camera.isNil
  true
