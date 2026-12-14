import api
import game/components/componentstypes

proc construct(self: TeleportToSubcomponent) {.impl: "teleporttosubcomponent_construct".} = discard

proc destruct(self: TeleportToSubcomponent) {.impl: "teleporttosubcomponent_destruct".} = discard

proc readfromJSON(self: TeleportToSubcomponent, json: var JsonValue) {.impl: "teleporttosubcomponent_readfromJSON".} = discard

proc doOnHitEffect(self: TeleportToSubcomponent, projectile: ProjectileComponent) {.impl: "teleporttosubcomponent_doOnHitEffect".} =
  let entity = projectile.entity
  let region = entity.getRegion()
  let level = region.getLevel2()
  let owner = level.fetchEntity(projectile.ownerId, false)
  let hit = projectile.hitResult
  if hit.entity != nil:
    let source = newEntityDamageByChildEntitySource(entity, owner, EntityDamageCause(3))
    discard hit.entity.hurt(source, 0, true, false)
  level.broadcastLevelEvent(LevelEvent(0x7dd), entity.getPos(), 0, nil)
  let client = level.isClientSide()
  if owner == nil or client:
    return
  if owner.getDimensionId() != entity.getDimensionId():
    return
  if owner.isRiding():
    owner.stopRiding(true, false)
  let target = hit.pos
  let previous = owner.getPos()
  owner.teleportTo(target, 1, int32(entity.getEntityTypeId()))
  if not Player(owner).isLocalPlayer():
    let packet = MovePlayerPacket(unk4: 2, unk8: 1, runtimeId: owner.getRuntimeID(), pos: owner.getPos(),
      rot: owner.rot, yHeadRot: Mob(owner).yHeadRot, mode: 2'u8, onGround: owner.onGround,
      ridingId: (if owner.ride != nil: owner.ride.getRuntimeID() else: EntityRuntimeID(id: 0)),
      unk38: 1, unk3c: entity.getEntityTypeId())
    level.getPacketSender().send(packet)
  level.broadcastDimensionEvent(region, LevelEvent(0x408), previous, 0, nil)
  level.broadcastDimensionEvent(region, LevelEvent(0x408), owner.getPos(), 0, nil)
  if not Player(owner).abilities.getBool(Abilities.INSTABUILD):
    let source = newEntityDamageSource(EntityDamageCause(5))
    discard owner.hurt(source, 5, true, false)
