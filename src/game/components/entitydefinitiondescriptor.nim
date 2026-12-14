import api
import game/components/componentstypes

proc destruct(self: var EntityDefinitionDescriptor) {.impl: "entitydefinitiondescriptor_destruct".} = discard

proc construct(self: var EntityDefinitionDescriptor) {.impl: "entitydefinitiondescriptor_construct".} =
  self = EntityDefinitionDescriptor()
  self.identifier = IdentifierDescription(id: "")

proc combine(self: var EntityDefinitionDescriptor, other: EntityDefinitionDescriptor): var EntityDefinitionDescriptor {.impl: "entitydefinitiondescriptor_combine".} =
  var otherGoals = other.goals
  var i = 0
  while i < self.goals.len:
    for j in 0 ..< otherGoals.len:
      if otherGoals[j].name == self.goals[i].name:
        self.goals[i] = otherGoals[j]
        otherGoals.delete(j)
        break
    inc i
  self.goals.add otherGoals
  var otherAttrs = other.attributes
  for k in 0 ..< self.attributes.len:
    for j in 0 ..< otherAttrs.len:
      if otherAttrs[j].name == self.attributes[k].name:
        self.attributes[k] = otherAttrs[j]
        otherAttrs.delete(j)
        break
  self.attributes.add otherAttrs
  for name, ev in other.events:
    self.events[name] = ev
  if other.attack != nil:
    self.attack = other.attack
  if other.spellEffects != nil:
    self.spellEffects = other.spellEffects
  if other.ambientSoundInterval != nil:
    self.ambientSoundInterval = other.ambientSoundInterval
  if other.burnsInDaylight != nil:
    self.burnsInDaylight = other.burnsInDaylight
  if other.canClimb != nil:
    self.canClimb = other.canClimb
  if other.canFly != nil:
    self.canFly = other.canFly
  if other.canPowerJump != nil:
    self.canPowerJump = other.canPowerJump
  if other.collisionBox != nil:
    self.collisionBox = other.collisionBox
  if other.color != nil:
    self.color = other.color
  if other.defaultLookAngle != nil:
    self.defaultLookAngle = other.defaultLookAngle
  if other.dyeable != nil:
    self.dyeable = other.dyeable
  if other.equipment != nil:
    self.equipment = other.equipment
  if other.fireImmune != nil:
    self.fireImmune = other.fireImmune
  if other.typeFamily != nil:
    self.typeFamily = other.typeFamily
  if other.floatsInLiquid != nil:
    self.floatsInLiquid = other.floatsInLiquid
  if other.flyingSpeed != nil:
    self.flyingSpeed = other.flyingSpeed
  if other.footSize != nil:
    self.footSize = other.footSize
  if other.frictionModifier != nil:
    self.frictionModifier = other.frictionModifier
  if other.hurtWhenWet != nil:
    self.hurtWhenWet = other.hurtWhenWet
  if other.groundOffset != nil:
    self.groundOffset = other.groundOffset
  if other.isBaby != nil:
    self.isBaby = other.isBaby
  if other.isCharged != nil:
    self.isCharged = other.isCharged
  if other.isChested != nil:
    self.isChested = other.isChested
  if other.isIgnited != nil:
    self.isIgnited = other.isIgnited
  if other.isSaddled != nil:
    self.isSaddled = other.isSaddled
  if other.isShaking != nil:
    self.isShaking = other.isShaking
  if other.isSheared != nil:
    self.isSheared = other.isSheared
  if other.isStackable != nil:
    self.isStackable = other.isStackable
  if other.isTamed != nil:
    self.isTamed = other.isTamed
  if other.itemControllable != nil:
    self.itemControllable = other.itemControllable
  if other.loot != nil:
    self.loot = other.loot
  if other.pushThrough != nil:
    self.pushThrough = other.pushThrough
  if other.scale != nil:
    self.scale = other.scale
  if other.soundVolume != nil:
    self.soundVolume = other.soundVolume
  if other.walkAnimationSpeed != nil:
    self.walkAnimationSpeed = other.walkAnimationSpeed
  if other.wantsJockey != nil:
    self.wantsJockey = other.wantsJockey
  if other.inputGroundControlled != nil:
    self.inputGroundControlled = other.inputGroundControlled
  if other.onDeath != nil:
    self.onDeath = other.onDeath
  if other.onFriendlyAnger != nil:
    self.onFriendlyAnger = other.onFriendlyAnger
  if other.onHurt != nil:
    self.onHurt = other.onHurt
  if other.onHurtByPlayer != nil:
    self.onHurtByPlayer = other.onHurtByPlayer
  if other.onIgnite != nil:
    self.onIgnite = other.onIgnite
  if other.onStartLanding != nil:
    self.onStartLanding = other.onStartLanding
  if other.onStartTakeoff != nil:
    self.onStartTakeoff = other.onStartTakeoff
  if other.onTargetAcquired != nil:
    self.onTargetAcquired = other.onTargetAcquired
  if other.onTargetEscape != nil:
    self.onTargetEscape = other.onTargetEscape
  if other.addRider != nil:
    self.addRider = other.addRider
  if other.ageable != nil:
    self.ageable = other.ageable
  if other.angry != nil:
    self.angry = other.angry
  if other.boostable != nil:
    self.boostable = other.boostable
  if other.breathable != nil:
    self.breathable = other.breathable
  if other.strength != nil:
    self.strength = other.strength
  if other.breedable != nil:
    self.breedable = other.breedable
  if other.commandBlock != nil:
    self.commandBlock = other.commandBlock
  if other.inventory != nil:
    self.inventory = other.inventory
  if other.damageSensor != nil:
    self.damageSensor = other.damageSensor
  if other.environmentSensor != nil:
    self.environmentSensor = other.environmentSensor
  if other.equippable != nil:
    self.equippable = other.equippable
  if other.explode != nil:
    self.explode = other.explode
  if other.navigationFloat != nil:
    self.navigationFloat = other.navigationFloat
  if other.healable != nil:
    self.healable = other.healable
  if other.interact != nil:
    self.interact = other.interact
  if other.leashable != nil:
    self.leashable = other.leashable
  if other.lookAt != nil:
    self.lookAt = other.lookAt
  if other.tameMount != nil:
    self.tameMount = other.tameMount
  if other.movementSway != nil:
    self.movementSway = other.movementSway
  if other.movementSkip != nil:
    self.movementSkip = other.movementSkip
  if other.nameable != nil:
    self.nameable = other.nameable
  if other.navigationWalk != nil:
    self.navigationWalk = other.navigationWalk
  if other.peek != nil:
    self.peek = other.peek
  if other.projectile != nil:
    self.projectile = other.projectile
  if other.railSensor != nil:
    self.railSensor = other.railSensor
  if other.railMovement != nil:
    self.railMovement = other.railMovement
  if other.rideable != nil:
    self.rideable = other.rideable
  if other.scaleByAge != nil:
    self.scaleByAge = other.scaleByAge
  if other.sittable != nil:
    self.sittable = other.sittable
  if other.movementJump != nil:
    self.movementJump = other.movementJump
  if other.movementBasic != nil:
    self.movementBasic = other.movementBasic
  if other.spawnEntity != nil:
    self.spawnEntity = other.spawnEntity
  if other.shareables != nil:
    self.shareables = other.shareables
  if other.shooter != nil:
    self.shooter = other.shooter
  if other.tameable != nil:
    self.tameable = other.tameable
  if other.targetNearbySensor != nil:
    self.targetNearbySensor = other.targetNearbySensor
  if other.teleport != nil:
    self.teleport = other.teleport
  if other.timer != nil:
    self.timer = other.timer
  if other.tradeTable != nil:
    self.tradeTable = other.tradeTable
  if other.transformation != nil:
    self.transformation = other.transformation
  if other.variant != nil:
    self.variant = other.variant
  if other.markVariant != nil:
    self.markVariant = other.markVariant
  if other.movementFly != nil:
    self.movementFly = other.movementFly
  if other.navigationClimb != nil:
    self.navigationClimb = other.navigationClimb
  if other.navigationSwim != nil:
    self.navigationSwim = other.navigationSwim
  if other.behaviorTree != nil:
    self.behaviorTree = other.behaviorTree
  if other.agentCommand != nil:
    self.agentCommand = other.agentCommand
  if other.caster != nil:
    self.caster = other.caster
  if other.jumpDynamic != nil:
    self.jumpDynamic = other.jumpDynamic
  if other.itemHopper != nil:
    self.itemHopper = other.itemHopper
  if other.jumpStatic != nil:
    self.jumpStatic = other.jumpStatic
  if other.npc != nil:
    self.npc = other.npc
  if other.unk1e4 != nil:
    self.unk1e4 = other.unk1e4
  for name in other.componentNames:
    self.componentNames.incl name
  self

proc subtract(self: var EntityDefinitionDescriptor, other: EntityDefinitionDescriptor): var EntityDefinitionDescriptor {.impl: "entitydefinitiondescriptor_subtract".} =
  let otherGoals = other.goals
  for g in otherGoals:
    for i in 0 ..< self.goals.len:
      if self.goals[i].name == g.name:
        self.goals.delete(i)
        break
  let otherAttrs = other.attributes
  for a in otherAttrs:
    for i in 0 ..< self.attributes.len:
      if self.attributes[i].name == a.name:
        self.attributes.delete(i)
        break
  for name, ev in other.events:
    self.events.del(name)
  if other.attack != nil:
    self.attack = nil
  if other.spellEffects != nil:
    self.spellEffects = nil
  if other.ambientSoundInterval != nil:
    self.ambientSoundInterval = nil
  if other.burnsInDaylight != nil:
    self.burnsInDaylight = nil
  if other.canClimb != nil:
    self.canClimb = nil
  if other.canFly != nil:
    self.canFly = nil
  if other.canPowerJump != nil:
    self.canPowerJump = nil
  if other.collisionBox != nil:
    self.collisionBox = nil
  if other.color != nil:
    self.color = nil
  if other.defaultLookAngle != nil:
    self.defaultLookAngle = nil
  if other.dyeable != nil:
    self.dyeable = nil
  if other.equipment != nil:
    self.equipment = nil
  if other.fireImmune != nil:
    self.fireImmune = nil
  if other.typeFamily != nil:
    self.typeFamily = nil
  if other.floatsInLiquid != nil:
    self.floatsInLiquid = nil
  if other.flyingSpeed != nil:
    self.flyingSpeed = nil
  if other.footSize != nil:
    self.footSize = nil
  if other.frictionModifier != nil:
    self.frictionModifier = nil
  if other.hurtWhenWet != nil:
    self.hurtWhenWet = nil
  if other.groundOffset != nil:
    self.groundOffset = nil
  if other.isBaby != nil:
    self.isBaby = nil
  if other.isCharged != nil:
    self.isCharged = nil
  if other.isChested != nil:
    self.isChested = nil
  if other.isIgnited != nil:
    self.isIgnited = nil
  if other.isSaddled != nil:
    self.isSaddled = nil
  if other.isShaking != nil:
    self.isShaking = nil
  if other.isSheared != nil:
    self.isSheared = nil
  if other.isStackable != nil:
    self.isStackable = nil
  if other.isTamed != nil:
    self.isTamed = nil
  if other.itemControllable != nil:
    self.itemControllable = nil
  if other.loot != nil:
    self.loot = nil
  if other.pushThrough != nil:
    self.pushThrough = nil
  if other.scale != nil:
    self.scale = nil
  if other.soundVolume != nil:
    self.soundVolume = nil
  if other.walkAnimationSpeed != nil:
    self.walkAnimationSpeed = nil
  if other.wantsJockey != nil:
    self.wantsJockey = nil
  if other.inputGroundControlled != nil:
    self.inputGroundControlled = nil
  if other.onDeath != nil:
    self.onDeath = nil
  if other.onFriendlyAnger != nil:
    self.onFriendlyAnger = nil
  if other.onHurt != nil:
    self.onHurt = nil
  if other.onHurtByPlayer != nil:
    self.onHurtByPlayer = nil
  if other.onIgnite != nil:
    self.onIgnite = nil
  if other.onStartLanding != nil:
    self.onStartLanding = nil
  if other.onStartTakeoff != nil:
    self.onStartTakeoff = nil
  if other.onTargetAcquired != nil:
    self.onTargetAcquired = nil
  if other.onTargetEscape != nil:
    self.onTargetEscape = nil
  if other.addRider != nil:
    self.addRider = nil
  if other.ageable != nil:
    self.ageable = nil
  if other.angry != nil:
    self.angry = nil
  if other.boostable != nil:
    self.boostable = nil
  if other.breathable != nil:
    self.breathable = nil
  if other.strength != nil:
    self.strength = nil
  if other.breedable != nil:
    self.breedable = nil
  if other.commandBlock != nil:
    self.commandBlock = nil
  if other.inventory != nil:
    self.inventory = nil
  if other.damageSensor != nil:
    self.damageSensor = nil
  if other.environmentSensor != nil:
    self.environmentSensor = nil
  if other.equippable != nil:
    self.equippable = nil
  if other.explode != nil:
    self.explode = nil
  if other.navigationFloat != nil:
    self.navigationFloat = nil
  if other.healable != nil:
    self.healable = nil
  if other.interact != nil:
    self.interact = nil
  if other.leashable != nil:
    self.leashable = nil
  if other.lookAt != nil:
    self.lookAt = nil
  if other.tameMount != nil:
    self.tameMount = nil
  if other.movementSway != nil:
    self.movementSway = nil
  if other.movementSkip != nil:
    self.movementSkip = nil
  if other.nameable != nil:
    self.nameable = nil
  if other.navigationWalk != nil:
    self.navigationWalk = nil
  if other.peek != nil:
    self.peek = nil
  if other.projectile != nil:
    self.projectile = nil
  if other.railSensor != nil:
    self.railSensor = nil
  if other.railMovement != nil:
    self.railMovement = nil
  if other.rideable != nil:
    self.rideable = nil
  if other.scaleByAge != nil:
    self.scaleByAge = nil
  if other.sittable != nil:
    self.sittable = nil
  if other.movementJump != nil:
    self.movementJump = nil
  if other.movementBasic != nil:
    self.movementBasic = nil
  if other.spawnEntity != nil:
    self.spawnEntity = nil
  if other.shareables != nil:
    self.shareables = nil
  if other.shooter != nil:
    self.shooter = nil
  if other.tameable != nil:
    self.tameable = nil
  if other.targetNearbySensor != nil:
    self.targetNearbySensor = nil
  if other.teleport != nil:
    self.teleport = nil
  if other.timer != nil:
    self.timer = nil
  if other.tradeTable != nil:
    self.tradeTable = nil
  if other.transformation != nil:
    self.transformation = nil
  if other.variant != nil:
    self.variant = nil
  if other.markVariant != nil:
    self.markVariant = nil
  if other.movementFly != nil:
    self.movementFly = nil
  if other.navigationClimb != nil:
    self.navigationClimb = nil
  if other.navigationSwim != nil:
    self.navigationSwim = nil
  if other.behaviorTree != nil:
    self.behaviorTree = nil
  if other.agentCommand != nil:
    self.agentCommand = nil
  if other.caster != nil:
    self.caster = nil
  if other.jumpDynamic != nil:
    self.jumpDynamic = nil
  if other.itemHopper != nil:
    self.itemHopper = nil
  if other.jumpStatic != nil:
    self.jumpStatic = nil
  if other.npc != nil:
    self.npc = nil
  if other.unk1e4 != nil:
    self.unk1e4 = nil
  for name in other.componentNames:
    self.componentNames.excl name
  self

proc contains(self: EntityDefinitionDescriptor, other: EntityDefinitionDescriptor): bool {.impl: "entitydefinitiondescriptor_contains".} =
  for g in other.goals:
    var found = false
    for mine in self.goals:
      if mine.name == g.name:
        found = true
        break
    if not found:
      return false
  for a in other.attributes:
    var found = false
    for mine in self.attributes:
      if mine.name == a.name:
        found = true
        break
    if not found:
      return false
  for name, ev in other.events:
    if name notin self.events:
      return false
  if other.attack != nil and self.attack == nil:
    return false
  if other.spellEffects != nil and self.spellEffects == nil:
    return false
  if other.ambientSoundInterval != nil and self.ambientSoundInterval == nil:
    return false
  if other.burnsInDaylight != nil and self.burnsInDaylight == nil:
    return false
  if other.canClimb != nil and self.canClimb == nil:
    return false
  if other.canFly != nil and self.canFly == nil:
    return false
  if other.canPowerJump != nil and self.canPowerJump == nil:
    return false
  if other.collisionBox != nil and self.collisionBox == nil:
    return false
  if other.color != nil and self.color == nil:
    return false
  if other.defaultLookAngle != nil and self.defaultLookAngle == nil:
    return false
  if other.dyeable != nil and self.dyeable == nil:
    return false
  if other.equipment != nil and self.equipment == nil:
    return false
  if other.fireImmune != nil and self.fireImmune == nil:
    return false
  if other.typeFamily != nil and self.typeFamily == nil:
    return false
  if other.floatsInLiquid != nil and self.floatsInLiquid == nil:
    return false
  if other.flyingSpeed != nil and self.flyingSpeed == nil:
    return false
  if other.footSize != nil and self.footSize == nil:
    return false
  if other.frictionModifier != nil and self.frictionModifier == nil:
    return false
  if other.hurtWhenWet != nil and self.hurtWhenWet == nil:
    return false
  if other.groundOffset != nil and self.groundOffset == nil:
    return false
  if other.isBaby != nil and self.isBaby == nil:
    return false
  if other.isCharged != nil and self.isCharged == nil:
    return false
  if other.isChested != nil and self.isChested == nil:
    return false
  if other.isIgnited != nil and self.isIgnited == nil:
    return false
  if other.isSaddled != nil and self.isSaddled == nil:
    return false
  if other.isShaking != nil and self.isShaking == nil:
    return false
  if other.isSheared != nil and self.isSheared == nil:
    return false
  if other.isStackable != nil and self.isStackable == nil:
    return false
  if other.isTamed != nil and self.isTamed == nil:
    return false
  if other.itemControllable != nil and self.itemControllable == nil:
    return false
  if other.loot != nil and self.loot == nil:
    return false
  if other.pushThrough != nil and self.pushThrough == nil:
    return false
  if other.scale != nil and self.scale == nil:
    return false
  if other.soundVolume != nil and self.soundVolume == nil:
    return false
  if other.walkAnimationSpeed != nil and self.walkAnimationSpeed == nil:
    return false
  if other.wantsJockey != nil and self.wantsJockey == nil:
    return false
  if other.inputGroundControlled != nil and self.inputGroundControlled == nil:
    return false
  if other.onDeath != nil and self.onDeath == nil:
    return false
  if other.onFriendlyAnger != nil and self.onFriendlyAnger == nil:
    return false
  if other.onHurt != nil and self.onHurt == nil:
    return false
  if other.onHurtByPlayer != nil and self.onHurtByPlayer == nil:
    return false
  if other.onIgnite != nil and self.onIgnite == nil:
    return false
  if other.onStartLanding != nil and self.onStartLanding == nil:
    return false
  if other.onStartTakeoff != nil and self.onStartTakeoff == nil:
    return false
  if other.onTargetAcquired != nil and self.onTargetAcquired == nil:
    return false
  if other.onTargetEscape != nil and self.onTargetEscape == nil:
    return false
  if other.addRider != nil and self.addRider == nil:
    return false
  if other.ageable != nil and self.ageable == nil:
    return false
  if other.angry != nil and self.angry == nil:
    return false
  if other.boostable != nil and self.boostable == nil:
    return false
  if other.breathable != nil and self.breathable == nil:
    return false
  if other.strength != nil and self.strength == nil:
    return false
  if other.breedable != nil and self.breedable == nil:
    return false
  if other.commandBlock != nil and self.commandBlock == nil:
    return false
  if other.inventory != nil and self.inventory == nil:
    return false
  if other.damageSensor != nil and self.damageSensor == nil:
    return false
  if other.environmentSensor != nil and self.environmentSensor == nil:
    return false
  if other.equippable != nil and self.equippable == nil:
    return false
  if other.explode != nil and self.explode == nil:
    return false
  if other.navigationFloat != nil and self.navigationFloat == nil:
    return false
  if other.healable != nil and self.healable == nil:
    return false
  if other.interact != nil and self.interact == nil:
    return false
  if other.leashable != nil and self.leashable == nil:
    return false
  if other.lookAt != nil and self.lookAt == nil:
    return false
  if other.tameMount != nil and self.tameMount == nil:
    return false
  if other.movementSway != nil and self.movementSway == nil:
    return false
  if other.movementSkip != nil and self.movementSkip == nil:
    return false
  if other.nameable != nil and self.nameable == nil:
    return false
  if other.navigationWalk != nil and self.navigationWalk == nil:
    return false
  if other.peek != nil and self.peek == nil:
    return false
  if other.projectile != nil and self.projectile == nil:
    return false
  if other.railSensor != nil and self.railSensor == nil:
    return false
  if other.railMovement != nil and self.railMovement == nil:
    return false
  if other.rideable != nil and self.rideable == nil:
    return false
  if other.scaleByAge != nil and self.scaleByAge == nil:
    return false
  if other.sittable != nil and self.sittable == nil:
    return false
  if other.movementJump != nil and self.movementJump == nil:
    return false
  if other.movementBasic != nil and self.movementBasic == nil:
    return false
  if other.spawnEntity != nil and self.spawnEntity == nil:
    return false
  if other.shareables != nil and self.shareables == nil:
    return false
  if other.shooter != nil and self.shooter == nil:
    return false
  if other.tameable != nil and self.tameable == nil:
    return false
  if other.targetNearbySensor != nil and self.targetNearbySensor == nil:
    return false
  if other.teleport != nil and self.teleport == nil:
    return false
  if other.timer != nil and self.timer == nil:
    return false
  if other.tradeTable != nil and self.tradeTable == nil:
    return false
  if other.transformation != nil and self.transformation == nil:
    return false
  if other.variant != nil and self.variant == nil:
    return false
  if other.markVariant != nil and self.markVariant == nil:
    return false
  if other.movementFly != nil and self.movementFly == nil:
    return false
  if other.navigationClimb != nil and self.navigationClimb == nil:
    return false
  if other.navigationSwim != nil and self.navigationSwim == nil:
    return false
  if other.behaviorTree != nil and self.behaviorTree == nil:
    return false
  if other.agentCommand != nil and self.agentCommand == nil:
    return false
  if other.caster != nil and self.caster == nil:
    return false
  if other.jumpDynamic != nil and self.jumpDynamic == nil:
    return false
  if other.itemHopper != nil and self.itemHopper == nil:
    return false
  if other.jumpStatic != nil and self.jumpStatic == nil:
    return false
  if other.npc != nil and self.npc == nil:
    return false
  if other.unk1e4 != nil and self.unk1e4 == nil:
    return false
  true

proc overlaps(self: EntityDefinitionDescriptor, other: EntityDefinitionDescriptor): bool {.impl: "entitydefinitiondescriptor_overlaps".} =
  for g in other.goals:
    for mine in self.goals:
      if mine.name == g.name:
        return true
  for a in other.attributes:
    for mine in self.attributes:
      if mine.name == a.name:
        return true
  for name, ev in other.events:
    if name in self.events:
      return true
  if other.attack != nil and self.attack != nil:
    return true
  if other.spellEffects != nil and self.spellEffects != nil:
    return true
  if other.ambientSoundInterval != nil and self.ambientSoundInterval != nil:
    return true
  if other.burnsInDaylight != nil and self.burnsInDaylight != nil:
    return true
  if other.canClimb != nil and self.canClimb != nil:
    return true
  if other.canFly != nil and self.canFly != nil:
    return true
  if other.canPowerJump != nil and self.canPowerJump != nil:
    return true
  if other.collisionBox != nil and self.collisionBox != nil:
    return true
  if other.color != nil and self.color != nil:
    return true
  if other.defaultLookAngle != nil and self.defaultLookAngle != nil:
    return true
  if other.dyeable != nil and self.dyeable != nil:
    return true
  if other.equipment != nil and self.equipment != nil:
    return true
  if other.fireImmune != nil and self.fireImmune != nil:
    return true
  if other.typeFamily != nil and self.typeFamily != nil:
    return true
  if other.floatsInLiquid != nil and self.floatsInLiquid != nil:
    return true
  if other.flyingSpeed != nil and self.flyingSpeed != nil:
    return true
  if other.footSize != nil and self.footSize != nil:
    return true
  if other.frictionModifier != nil and self.frictionModifier != nil:
    return true
  if other.hurtWhenWet != nil and self.hurtWhenWet != nil:
    return true
  if other.groundOffset != nil and self.groundOffset != nil:
    return true
  if other.isBaby != nil and self.isBaby != nil:
    return true
  if other.isCharged != nil and self.isCharged != nil:
    return true
  if other.isChested != nil and self.isChested != nil:
    return true
  if other.isIgnited != nil and self.isIgnited != nil:
    return true
  if other.isSaddled != nil and self.isSaddled != nil:
    return true
  if other.isShaking != nil and self.isShaking != nil:
    return true
  if other.isSheared != nil and self.isSheared != nil:
    return true
  if other.isStackable != nil and self.isStackable != nil:
    return true
  if other.isTamed != nil and self.isTamed != nil:
    return true
  if other.itemControllable != nil and self.itemControllable != nil:
    return true
  if other.loot != nil and self.loot != nil:
    return true
  if other.pushThrough != nil and self.pushThrough != nil:
    return true
  if other.scale != nil and self.scale != nil:
    return true
  if other.soundVolume != nil and self.soundVolume != nil:
    return true
  if other.walkAnimationSpeed != nil and self.walkAnimationSpeed != nil:
    return true
  if other.wantsJockey != nil and self.wantsJockey != nil:
    return true
  if other.inputGroundControlled != nil and self.inputGroundControlled != nil:
    return true
  if other.onDeath != nil and self.onDeath != nil:
    return true
  if other.onFriendlyAnger != nil and self.onFriendlyAnger != nil:
    return true
  if other.onHurt != nil and self.onHurt != nil:
    return true
  if other.onHurtByPlayer != nil and self.onHurtByPlayer != nil:
    return true
  if other.onIgnite != nil and self.onIgnite != nil:
    return true
  if other.onStartLanding != nil and self.onStartLanding != nil:
    return true
  if other.onStartTakeoff != nil and self.onStartTakeoff != nil:
    return true
  if other.onTargetAcquired != nil and self.onTargetAcquired != nil:
    return true
  if other.onTargetEscape != nil and self.onTargetEscape != nil:
    return true
  if other.addRider != nil and self.addRider != nil:
    return true
  if other.ageable != nil and self.ageable != nil:
    return true
  if other.angry != nil and self.angry != nil:
    return true
  if other.boostable != nil and self.boostable != nil:
    return true
  if other.breathable != nil and self.breathable != nil:
    return true
  if other.strength != nil and self.strength != nil:
    return true
  if other.breedable != nil and self.breedable != nil:
    return true
  if other.commandBlock != nil and self.commandBlock != nil:
    return true
  if other.inventory != nil and self.inventory != nil:
    return true
  if other.damageSensor != nil and self.damageSensor != nil:
    return true
  if other.environmentSensor != nil and self.environmentSensor != nil:
    return true
  if other.equippable != nil and self.equippable != nil:
    return true
  if other.explode != nil and self.explode != nil:
    return true
  if other.navigationFloat != nil and self.navigationFloat != nil:
    return true
  if other.healable != nil and self.healable != nil:
    return true
  if other.interact != nil and self.interact != nil:
    return true
  if other.leashable != nil and self.leashable != nil:
    return true
  if other.lookAt != nil and self.lookAt != nil:
    return true
  if other.tameMount != nil and self.tameMount != nil:
    return true
  if other.movementSway != nil and self.movementSway != nil:
    return true
  if other.movementSkip != nil and self.movementSkip != nil:
    return true
  if other.nameable != nil and self.nameable != nil:
    return true
  if other.navigationWalk != nil and self.navigationWalk != nil:
    return true
  if other.peek != nil and self.peek != nil:
    return true
  if other.projectile != nil and self.projectile != nil:
    return true
  if other.railSensor != nil and self.railSensor != nil:
    return true
  if other.railMovement != nil and self.railMovement != nil:
    return true
  if other.rideable != nil and self.rideable != nil:
    return true
  if other.scaleByAge != nil and self.scaleByAge != nil:
    return true
  if other.sittable != nil and self.sittable != nil:
    return true
  if other.movementJump != nil and self.movementJump != nil:
    return true
  if other.movementBasic != nil and self.movementBasic != nil:
    return true
  if other.spawnEntity != nil and self.spawnEntity != nil:
    return true
  if other.shareables != nil and self.shareables != nil:
    return true
  if other.shooter != nil and self.shooter != nil:
    return true
  if other.tameable != nil and self.tameable != nil:
    return true
  if other.targetNearbySensor != nil and self.targetNearbySensor != nil:
    return true
  if other.teleport != nil and self.teleport != nil:
    return true
  if other.timer != nil and self.timer != nil:
    return true
  if other.tradeTable != nil and self.tradeTable != nil:
    return true
  if other.transformation != nil and self.transformation != nil:
    return true
  if other.variant != nil and self.variant != nil:
    return true
  if other.markVariant != nil and self.markVariant != nil:
    return true
  if other.movementFly != nil and self.movementFly != nil:
    return true
  if other.navigationClimb != nil and self.navigationClimb != nil:
    return true
  if other.navigationSwim != nil and self.navigationSwim != nil:
    return true
  if other.behaviorTree != nil and self.behaviorTree != nil:
    return true
  if other.agentCommand != nil and self.agentCommand != nil:
    return true
  if other.caster != nil and self.caster != nil:
    return true
  if other.jumpDynamic != nil and self.jumpDynamic != nil:
    return true
  if other.itemHopper != nil and self.itemHopper != nil:
    return true
  if other.jumpStatic != nil and self.jumpStatic != nil:
    return true
  if other.npc != nil and self.npc != nil:
    return true
  if other.unk1e4 != nil and self.unk1e4 != nil:
    return true
  false

proc empty(self: EntityDefinitionDescriptor): bool {.impl: "entitydefinitiondescriptor_empty".} =
  if self.goals.len != 0:
    return false
  if self.attributes.len != 0:
    return false
  if self.events.len != 0:
    return false
  if self.attack != nil:
    return false
  if self.spellEffects != nil:
    return false
  if self.ambientSoundInterval != nil:
    return false
  if self.burnsInDaylight != nil:
    return false
  if self.canClimb != nil:
    return false
  if self.canFly != nil:
    return false
  if self.canPowerJump != nil:
    return false
  if self.collisionBox != nil:
    return false
  if self.color != nil:
    return false
  if self.defaultLookAngle != nil:
    return false
  if self.dyeable != nil:
    return false
  if self.equipment != nil:
    return false
  if self.fireImmune != nil:
    return false
  if self.typeFamily != nil:
    return false
  if self.floatsInLiquid != nil:
    return false
  if self.flyingSpeed != nil:
    return false
  if self.footSize != nil:
    return false
  if self.frictionModifier != nil:
    return false
  if self.hurtWhenWet != nil:
    return false
  if self.groundOffset != nil:
    return false
  if self.isBaby != nil:
    return false
  if self.isCharged != nil:
    return false
  if self.isChested != nil:
    return false
  if self.isIgnited != nil:
    return false
  if self.isSaddled != nil:
    return false
  if self.isShaking != nil:
    return false
  if self.isSheared != nil:
    return false
  if self.isStackable != nil:
    return false
  if self.isTamed != nil:
    return false
  if self.itemControllable != nil:
    return false
  if self.loot != nil:
    return false
  if self.pushThrough != nil:
    return false
  if self.scale != nil:
    return false
  if self.soundVolume != nil:
    return false
  if self.walkAnimationSpeed != nil:
    return false
  if self.wantsJockey != nil:
    return false
  if self.inputGroundControlled != nil:
    return false
  if self.onDeath != nil:
    return false
  if self.onFriendlyAnger != nil:
    return false
  if self.onHurt != nil:
    return false
  if self.onHurtByPlayer != nil:
    return false
  if self.onIgnite != nil:
    return false
  if self.onStartLanding != nil:
    return false
  if self.onStartTakeoff != nil:
    return false
  if self.onTargetAcquired != nil:
    return false
  if self.onTargetEscape != nil:
    return false
  if self.addRider != nil:
    return false
  if self.ageable != nil:
    return false
  if self.angry != nil:
    return false
  if self.boostable != nil:
    return false
  if self.breathable != nil:
    return false
  if self.strength != nil:
    return false
  if self.breedable != nil:
    return false
  if self.commandBlock != nil:
    return false
  if self.inventory != nil:
    return false
  if self.damageSensor != nil:
    return false
  if self.environmentSensor != nil:
    return false
  if self.equippable != nil:
    return false
  if self.explode != nil:
    return false
  if self.navigationFloat != nil:
    return false
  if self.healable != nil:
    return false
  if self.interact != nil:
    return false
  if self.leashable != nil:
    return false
  if self.lookAt != nil:
    return false
  if self.tameMount != nil:
    return false
  if self.movementSway != nil:
    return false
  if self.movementSkip != nil:
    return false
  if self.nameable != nil:
    return false
  if self.navigationWalk != nil:
    return false
  if self.peek != nil:
    return false
  if self.projectile != nil:
    return false
  if self.railSensor != nil:
    return false
  if self.railMovement != nil:
    return false
  if self.rideable != nil:
    return false
  if self.scaleByAge != nil:
    return false
  if self.sittable != nil:
    return false
  if self.movementJump != nil:
    return false
  if self.movementBasic != nil:
    return false
  if self.spawnEntity != nil:
    return false
  if self.shareables != nil:
    return false
  if self.shooter != nil:
    return false
  if self.tameable != nil:
    return false
  if self.targetNearbySensor != nil:
    return false
  if self.teleport != nil:
    return false
  if self.timer != nil:
    return false
  if self.tradeTable != nil:
    return false
  if self.transformation != nil:
    return false
  if self.variant != nil:
    return false
  if self.markVariant != nil:
    return false
  if self.movementFly != nil:
    return false
  if self.navigationClimb != nil:
    return false
  if self.navigationSwim != nil:
    return false
  if self.behaviorTree != nil:
    return false
  if self.agentCommand != nil:
    return false
  if self.caster != nil:
    return false
  if self.jumpDynamic != nil:
    return false
  if self.itemHopper != nil:
    return false
  if self.jumpStatic != nil:
    return false
  if self.npc != nil:
    return false
  if self.unk1e4 != nil:
    return false
  true

proc hasComponent(self: EntityDefinitionDescriptor, name: string): bool {.impl: "entitydefinitiondescriptor_hasComponent".} = name in self.componentNames

proc executeEvent(self: var EntityDefinitionDescriptor, entity: Entity, name: string, params: VariantParameterList) {.impl: "entitydefinitiondescriptor_executeEvent".} =
  let ev = self.events.getPtr(name)
  if ev != nil:
    var modifiers: seq[DefinitionModifier]
    ev[].evaluateGroups(entity, modifiers, params)
    for m in modifiers:
      for g in m.removeGroups:
        entity.removeDefinitionGroup(g)
      for g in m.addGroups:
        entity.addDefinitionGroup(g)

proc executeTrigger(self: var EntityDefinitionDescriptor, entity: Entity, trigger: DefinitionTrigger, params: VariantParameterList): bool {.impl: "entitydefinitiondescriptor_executeTrigger".} =
  result = trigger.canTrigger(entity, params)
  if result:
    self.forceExecuteTrigger(entity, trigger, params)

proc forceExecuteTrigger(self: var EntityDefinitionDescriptor, entity: Entity, trigger: DefinitionTrigger, params: VariantParameterList) {.impl: "entitydefinitiondescriptor_forceExecuteTrigger".} =
  if trigger.target == "self":
    entity.description[].executeEvent(entity, trigger.event, params)
  elif trigger.target == "baby":
    if not params.hasParameter("baby") or params.getParameterType("baby") != mobClassIdValue():
      return
    let baby = if params.hasParameter("baby"): params.getEntityParameter("baby") else: nil
    var babyParams: VariantParameterList
    babyParams.setMobParameter("self", baby)
    babyParams.setParameter("other", entity)
    if baby.description != nil:
      baby.description[].executeEvent(baby, trigger.event, babyParams)
  elif trigger.target == "target":
    if entity.getTarget() == nil:
      return
    let descriptor = entity.description
    descriptor[].executeEvent(entity.getTarget(), trigger.event, params)

proc assign(self: var EntityDefinitionDescriptor, other: var EntityDefinitionDescriptor): var EntityDefinitionDescriptor {.impl: "entitydefinitiondescriptor_assign".} =
  self.componentNames = move(other.componentNames)
  self.identifier.id = move(other.identifier.id)
  self.goals = move(other.goals)
  self.attributes = move(other.attributes)
  self.events = move(other.events)
  self.attack = other.attack
  self.spellEffects = other.spellEffects
  self.ambientSoundInterval = other.ambientSoundInterval
  self.burnsInDaylight = other.burnsInDaylight
  self.canClimb = other.canClimb
  self.canFly = other.canFly
  self.canPowerJump = other.canPowerJump
  self.collisionBox = other.collisionBox
  self.color = other.color
  self.defaultLookAngle = other.defaultLookAngle
  self.dyeable = other.dyeable
  self.equipment = other.equipment
  self.fireImmune = other.fireImmune
  self.typeFamily = other.typeFamily
  self.floatsInLiquid = other.floatsInLiquid
  self.flyingSpeed = other.flyingSpeed
  self.footSize = other.footSize
  self.frictionModifier = other.frictionModifier
  self.hurtWhenWet = other.hurtWhenWet
  self.groundOffset = other.groundOffset
  self.isBaby = other.isBaby
  self.isCharged = other.isCharged
  self.isChested = other.isChested
  self.isIgnited = other.isIgnited
  self.isSaddled = other.isSaddled
  self.isShaking = other.isShaking
  self.isSheared = other.isSheared
  self.isStackable = other.isStackable
  self.isTamed = other.isTamed
  self.itemControllable = other.itemControllable
  self.loot = other.loot
  self.pushThrough = other.pushThrough
  self.scale = other.scale
  self.soundVolume = other.soundVolume
  self.walkAnimationSpeed = other.walkAnimationSpeed
  self.wantsJockey = other.wantsJockey
  self.inputGroundControlled = other.inputGroundControlled
  self.onDeath = other.onDeath
  self.onFriendlyAnger = other.onFriendlyAnger
  self.onHurt = other.onHurt
  self.onHurtByPlayer = other.onHurtByPlayer
  self.onIgnite = other.onIgnite
  self.onStartLanding = other.onStartLanding
  self.onStartTakeoff = other.onStartTakeoff
  self.onTargetAcquired = other.onTargetAcquired
  self.onTargetEscape = other.onTargetEscape
  self.addRider = other.addRider
  self.ageable = other.ageable
  self.angry = other.angry
  self.boostable = other.boostable
  self.breathable = other.breathable
  self.strength = other.strength
  self.breedable = other.breedable
  self.commandBlock = other.commandBlock
  self.inventory = other.inventory
  self.damageSensor = other.damageSensor
  self.environmentSensor = other.environmentSensor
  self.equippable = other.equippable
  self.explode = other.explode
  self.navigationFloat = other.navigationFloat
  self.healable = other.healable
  self.interact = other.interact
  self.leashable = other.leashable
  self.lookAt = other.lookAt
  self.tameMount = other.tameMount
  self.movementSway = other.movementSway
  self.movementSkip = other.movementSkip
  self.nameable = other.nameable
  self.navigationWalk = other.navigationWalk
  self.peek = other.peek
  self.projectile = other.projectile
  self.railSensor = other.railSensor
  self.railMovement = other.railMovement
  self.rideable = other.rideable
  self.scaleByAge = other.scaleByAge
  self.sittable = other.sittable
  self.movementJump = other.movementJump
  self.movementBasic = other.movementBasic
  self.spawnEntity = other.spawnEntity
  self.shareables = other.shareables
  self.shooter = other.shooter
  self.tameable = other.tameable
  self.targetNearbySensor = other.targetNearbySensor
  self.teleport = other.teleport
  self.timer = other.timer
  self.tradeTable = other.tradeTable
  self.transformation = other.transformation
  self.variant = other.variant
  self.markVariant = other.markVariant
  self.movementFly = other.movementFly
  self.navigationClimb = other.navigationClimb
  self.navigationSwim = other.navigationSwim
  self.behaviorTree = other.behaviorTree
  self.agentCommand = other.agentCommand
  self.caster = other.caster
  self.jumpDynamic = other.jumpDynamic
  self.itemHopper = other.itemHopper
  self.jumpStatic = other.jumpStatic
  self.npc = other.npc
  self.unk1e4 = other.unk1e4
  self

proc construct(self: var EntityDefinitionDescriptor, other: var EntityDefinitionDescriptor) {.impl: "entitydefinitiondescriptor_constructV2".} =
  self.componentNames = move(other.componentNames)
  self.identifier.id = move(other.identifier.id)
  self.goals = move(other.goals)
  self.attributes = move(other.attributes)
  self.events = move(other.events)
  self.attack = other.attack
  self.spellEffects = other.spellEffects
  self.ambientSoundInterval = other.ambientSoundInterval
  self.burnsInDaylight = other.burnsInDaylight
  self.canClimb = other.canClimb
  self.canFly = other.canFly
  self.canPowerJump = other.canPowerJump
  self.collisionBox = other.collisionBox
  self.color = other.color
  self.defaultLookAngle = other.defaultLookAngle
  self.dyeable = other.dyeable
  self.equipment = other.equipment
  self.fireImmune = other.fireImmune
  self.typeFamily = other.typeFamily
  self.floatsInLiquid = other.floatsInLiquid
  self.flyingSpeed = other.flyingSpeed
  self.footSize = other.footSize
  self.frictionModifier = other.frictionModifier
  self.hurtWhenWet = other.hurtWhenWet
  self.groundOffset = other.groundOffset
  self.isBaby = other.isBaby
  self.isCharged = other.isCharged
  self.isChested = other.isChested
  self.isIgnited = other.isIgnited
  self.isSaddled = other.isSaddled
  self.isShaking = other.isShaking
  self.isSheared = other.isSheared
  self.isStackable = other.isStackable
  self.isTamed = other.isTamed
  self.itemControllable = other.itemControllable
  self.loot = other.loot
  self.pushThrough = other.pushThrough
  self.scale = other.scale
  self.soundVolume = other.soundVolume
  self.walkAnimationSpeed = other.walkAnimationSpeed
  self.wantsJockey = other.wantsJockey
  self.inputGroundControlled = other.inputGroundControlled
  self.onDeath = other.onDeath
  self.onFriendlyAnger = other.onFriendlyAnger
  self.onHurt = other.onHurt
  self.onHurtByPlayer = other.onHurtByPlayer
  self.onIgnite = other.onIgnite
  self.onStartLanding = other.onStartLanding
  self.onStartTakeoff = other.onStartTakeoff
  self.onTargetAcquired = other.onTargetAcquired
  self.onTargetEscape = other.onTargetEscape
  self.addRider = other.addRider
  self.ageable = other.ageable
  self.angry = other.angry
  self.boostable = other.boostable
  self.breathable = other.breathable
  self.strength = other.strength
  self.breedable = other.breedable
  self.commandBlock = other.commandBlock
  self.inventory = other.inventory
  self.damageSensor = other.damageSensor
  self.environmentSensor = other.environmentSensor
  self.equippable = other.equippable
  self.explode = other.explode
  self.navigationFloat = other.navigationFloat
  self.healable = other.healable
  self.interact = other.interact
  self.leashable = other.leashable
  self.lookAt = other.lookAt
  self.tameMount = other.tameMount
  self.movementSway = other.movementSway
  self.movementSkip = other.movementSkip
  self.nameable = other.nameable
  self.navigationWalk = other.navigationWalk
  self.peek = other.peek
  self.projectile = other.projectile
  self.railSensor = other.railSensor
  self.railMovement = other.railMovement
  self.rideable = other.rideable
  self.scaleByAge = other.scaleByAge
  self.sittable = other.sittable
  self.movementJump = other.movementJump
  self.movementBasic = other.movementBasic
  self.spawnEntity = other.spawnEntity
  self.shareables = other.shareables
  self.shooter = other.shooter
  self.tameable = other.tameable
  self.targetNearbySensor = other.targetNearbySensor
  self.teleport = other.teleport
  self.timer = other.timer
  self.tradeTable = other.tradeTable
  self.transformation = other.transformation
  self.variant = other.variant
  self.markVariant = other.markVariant
  self.movementFly = other.movementFly
  self.navigationClimb = other.navigationClimb
  self.navigationSwim = other.navigationSwim
  self.behaviorTree = other.behaviorTree
  self.agentCommand = other.agentCommand
  self.caster = other.caster
  self.jumpDynamic = other.jumpDynamic
  self.itemHopper = other.itemHopper
  self.jumpStatic = other.jumpStatic
  self.npc = other.npc
  self.unk1e4 = other.unk1e4
