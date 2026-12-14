import api
import game/components/componentstypes

proc construct(self: EntityDefinition, name: string) {.impl: "entitydefinition_construct".} =
  construct(self.descriptor)
  self.identifier = IdentifierDescription(id: name)
  self.attack = AttackDescription()
  self.spellEffects = MobEffectChangeDescription()
  self.ambientSoundInterval = AmbientSoundIntervalDescription()
  self.burnsInDaylight = PropertyDescription()
  self.canClimb = PropertyDescription()
  self.canFly = PropertyDescription()
  self.canPowerJump = PropertyDescription()
  self.collisionBox = CollisionBoxDescription()
  self.color = ColorDescription()
  self.defaultLookAngle = DefaultLookAngleDescription()
  self.dyeable = DyeableDescription()
  self.equipment = EquipmentTableDescription()
  self.fireImmune = PropertyDescription()
  self.typeFamily = FamilyTypeDescription()
  self.floatsInLiquid = PropertyDescription()
  self.flyingSpeed = FlyingSpeedDescription()
  self.footSize = FootSizeDescription()
  self.frictionModifier = FrictionModifierDescription()
  self.hurtWhenWet = PropertyDescription()
  self.groundOffset = GroundOffsetDescription()
  self.isBaby = PropertyDescription()
  self.isCharged = PropertyDescription()
  self.isChested = PropertyDescription()
  self.isIgnited = PropertyDescription()
  self.isSaddled = PropertyDescription()
  self.isShaking = PropertyDescription()
  self.isSheared = PropertyDescription()
  self.isStackable = PropertyDescription()
  self.isTamed = PropertyDescription()
  self.itemControllable = ItemControlDescription()
  self.loot = LootTableDescription()
  self.pushThrough = PushThroughDescription()
  self.scale = ScaleDescription()
  self.soundVolume = SoundVolumeDescription()
  self.walkAnimationSpeed = WalkAnimationSpeedDescription()
  self.wantsJockey = PropertyDescription()
  self.inputGroundControlled = PropertyDescription()
  self.onDeath = newTriggerDescription()
  self.onFriendlyAnger = newTriggerDescription()
  self.onHurt = newTriggerDescription()
  self.onHurtByPlayer = newTriggerDescription()
  self.onIgnite = newTriggerDescription()
  self.onStartLanding = newTriggerDescription()
  self.onStartTakeoff = newTriggerDescription()
  self.onTargetAcquired = newTriggerDescription()
  self.onTargetEscape = newTriggerDescription()
  self.addRider = AddRiderDescription(entityType: initEntityDefinitionIdentifier(EntityType(0x100)))
  self.ageable = newAgeableDescription()
  self.angry = newAngryDescription()
  self.boostable = BoostableDescription()
  self.breathable = BreatheableDescription()
  self.strength = StrengthDescription()
  self.breedable = BreedableDescription()
  self.commandBlock = CommandBlockDescription()
  self.inventory = ContainerDescription()
  self.damageSensor = DamageSensorDescription()
  self.environmentSensor = EnvironmentSensorDescription()
  self.equippable = EquippableDescription()
  self.explode = ExplodableDescription()
  self.navigationFloat = NavigationDescription()
  self.healable = HealableDescription()
  self.interact = InteractDescription()
  self.leashable = newLeashableDescription()
  self.lookAt = newLookAtDescription()
  self.tameMount = newMountTameableDescription()
  self.movementSway = MoveControlDescription()
  self.movementSkip = MoveControlDescription()
  self.nameable = newNameableDescription()
  self.navigationWalk = NavigationDescription()
  self.peek = newPeekDescription()
  self.projectile = newProjectileDescription()
  self.railSensor = newRailActivatorDescription()
  self.railMovement = RailMovementDescription()
  self.rideable = RideableDescription()
  self.scaleByAge = ScaleByAgeDescription()
  self.sittable = newSittableDescription()
  self.movementJump = SlimeMoveControlDescription()
  self.movementBasic = MoveControlDescription()
  self.spawnEntity = SpawnEntityDescription()
  self.shareables = ShareableDescription()
  self.shooter = ShooterDescription()
  self.tameable = newTameableDescription()
  self.targetNearbySensor = newTargetNearbyDescription()
  self.teleport = TeleportDescription()
  self.timer = newTimerDescription()
  self.tradeTable = TradeableDescription()
  self.transformation = TransformationDescription()
  self.variant = VariantDescription()
  self.markVariant = MarkVariantDescription()
  self.movementFly = MoveControlDescription()
  self.navigationClimb = NavigationDescription()
  self.navigationSwim = NavigationDescription()
  self.behaviorTree = BehaviorTreeDescription()
  self.agentCommand = ComponentDescription()
  self.caster = ComponentDescription()
  self.jumpDynamic = ComponentDescription()
  self.itemHopper = ComponentDescription()
  self.jumpStatic = ComponentDescription()
  self.npc = ComponentDescription()
  self.unk1468 = ComponentDescription()
  self.boostable.duration = 3.0
  self.boostable.speedMultiplier = 1.0
  self.boostable.unk18 = 1.2
  self.breathable.totalSupply = 300
  self.breathable.suffocateTime = -20
  self.breathable.breathesAir = true
  self.breathable.generatesBubbles = true
  self.strength.value = 1
  self.strength.max = 5
  self.breedable.requireTame = true
  self.breedable.breedCooldown = 60.0
  self.breedable.inheritTamed = true
  self.commandBlock.ticksPerCommand = 1
  self.inventory.inventorySize = 5
  self.inventory.containerType = ContainerType(-9)
  self.explode.fuseLength = FloatRange(min: -1'f32, max: -1'f32)
  self.explode.power = 3.0
  self.explode.maxResistance = 3.4028235e38
  self.explode.breaksBlocks = true
  self.navigationFloat.unk4 = "pathfinder"
  self.navigationFloat.canPassDoors = true
  self.navigationWalk.unk4 = "pathfinder"
  self.navigationWalk.canPassDoors = true
  self.navigationClimb.unk4 = "pathfinder"
  self.navigationClimb.canPassDoors = true
  self.navigationSwim.unk4 = "pathfinder"
  self.navigationSwim.canPassDoors = true
  self.movementSway.maxTurn = 30.0
  self.movementSkip.maxTurn = 30.0
  self.movementJump.maxTurn = 30.0
  self.movementBasic.maxTurn = 30.0
  self.movementFly.maxTurn = 30.0
  self.railMovement.maxSpeed = 0.4
  self.rideable.seatCount = 1
  self.rideable.crouchingSkipInteract = true
  self.scaleByAge.startScale = 1.0
  self.scaleByAge.endScale = 1.0
  self.shooter.auxVal = -1
  self.teleport.randomTeleports = true
  self.teleport.maxRandomTeleportTime = 20.0
  self.teleport.targetDistance = 16.0
  self.teleport.targetTeleportChance = 1.0
  self.teleport.lightTeleportChance = 0.01
  self.teleport.randomTeleportCube = Vec3(x: 32'f32, y: 16'f32, z: 32'f32)

proc parseAttributes(self: EntityDefinition, json: var JsonValue, descriptor: var EntityDefinitionDescriptor) {.impl: "entitydefinition_parseAttributes".} =
  if json.isNull:
    return
  if not json.isObject:
    return
  for name in json.getMemberNames():
    if AttributeCollection.hasAttribute(name):
      var marker = initJsonUtilScopeMarker(name)
      if not json.isNull and json.isMember(name):
        let v = json[name]
        var a = EntityDefinitionAttribute(name: name, min: 1.17549435e-38'f32, max: 3.40282347e+38'f32, value: FloatRange(min: 3.40282347e+38'f32, max: 3.40282347e+38'f32))
        if v.isObject:
          a.min = v["min"].asFloat(1.17549435e-38'f32)
          a.max = v["max"].asFloat(3.40282347e+38'f32)
          if not a.value.parseJson(v["value"]):
            a.value.max = a.max
            a.value.min = a.max
          elif not (a.max >= a.value.max):
            a.max = a.value.max
        self.attributes.add a
        descriptor.attributes.add a
      destruct(marker)
      json.removeMember(name)

proc parse(self: EntityDefinition, json: JsonValue, descriptor: var EntityDefinitionDescriptor, parser: ParserInterface) {.impl: "entitydefinition_parse".} =
  var js = json
  var names: SortedSet[string]
  for n in js.getMemberNames():
    names.incl n
  for removed in removedComponents:
    if js.isMember(removed):
      JsonUtil.warningMessage("Component " & removed & " no longer exists.")
  let ident = IdentifierDescription_parseProperty(self.identifier, js, "minecraft:identifier", "Sets the name for this entity's description.", parser)
  descriptor.identifier.id = ident.id
  if descriptor.identifier.id == "minecraft:vex":
    descriptor.movementFly = self.movementFly
  block:
    let r = PropertyDescription_parseProperty(self.canClimb, js, "minecraft:can_climb", "Allows this entity to climb up ladders.", parser)
    descriptor.canClimb = if r == nil: nil else: PropertyDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.canFly, js, "minecraft:can_fly", "Marks the entity as being able to fly, the pathfinder won't be restricted to paths where a solid block is required underneath it.", parser)
    descriptor.canFly = if r == nil: nil else: PropertyDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.canPowerJump, js, "minecraft:can_power_jump", "Allows the entity to power jump like the horse does in vanilla.", parser)
    descriptor.canPowerJump = if r == nil: nil else: PropertyDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.collisionBox, js, "minecraft:collision_box", "Sets the width and height of the Entity's collision box.", parser)
    descriptor.collisionBox = if r == nil: nil else: CollisionBoxDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.color, js, "minecraft:color", "Defines the entity's color", parser)
    descriptor.color = if r == nil: nil else: ColorDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.dyeable, js, "minecraft:is_dyeable", "Allows dyes to be used on this entity to change its color.", parser)
    descriptor.dyeable = if r == nil: nil else: DyeableDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.equipment, js, "minecraft:equipment", "Sets the Equipment table to use for this Entity", parser)
    descriptor.equipment = if r == nil: nil else: EquipmentTableDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.footSize, js, "minecraft:foot_size", "Sets the number of blocks the entity can step without jumping.", parser)
    descriptor.footSize = if r == nil: nil else: FootSizeDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.isStackable, js, "minecraft:is_stackable", "Sets that this entity can be stacked.", parser)
    descriptor.isStackable = if r == nil: nil else: PropertyDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.itemControllable, js, "minecraft:item_controllable", "Defines what items can be used to control this entity while ridden", parser)
    descriptor.itemControllable = if r == nil: nil else: ItemControlDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.loot, js, "minecraft:loot", "Sets the loot table for what items this entity drops upon death.", parser)
    descriptor.loot = if r == nil: nil else: LootTableDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.pushThrough, js, "minecraft:push_through", "Sets the distance through which the entity can push through.", parser)
    descriptor.pushThrough = if r == nil: nil else: PushThroughDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.scale, js, "minecraft:scale", "Sets the entity's visual size.", parser)
    descriptor.scale = if r == nil: nil else: ScaleDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.soundVolume, js, "minecraft:sound_volume", "Sets the entity's base volume for sound effects.", parser)
    descriptor.soundVolume = if r == nil: nil else: SoundVolumeDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.groundOffset, js, "minecraft:ground_offset", "Sets the offset from the ground that the entity is actually at.", parser)
    descriptor.groundOffset = if r == nil: nil else: GroundOffsetDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.variant, js, "minecraft:variant", "Used to differentiate the component group of a variant of an entity from others (e.g. ocelot, villager)", parser)
    descriptor.variant = if r == nil: nil else: VariantDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.markVariant, js, "minecraft:mark_variant", "Additional variant value. Can be used to further differentiate variants.", parser)
    descriptor.markVariant = if r == nil: nil else: MarkVariantDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.inputGroundControlled, js, "minecraft:input_ground_controlled", "When configured as a rideable entity, the entity will be controlled using WASD controls.", parser)
    descriptor.inputGroundControlled = if r == nil: nil else: PropertyDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.ambientSoundInterval, js, "minecraft:ambient_sound_interval", "Sets the entity's delay between playing its ambient sound.", parser)
    descriptor.ambientSoundInterval = if r == nil: nil else: AmbientSoundIntervalDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.burnsInDaylight, js, "minecraft:burns_in_daylight", "Sets that this entity burns if exposed to daylight.", parser)
    descriptor.burnsInDaylight = if r == nil: nil else: PropertyDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.defaultLookAngle, js, "minecraft:default_look_angle", "Sets this entity's default head rotation angle.", parser)
    descriptor.defaultLookAngle = if r == nil: nil else: DefaultLookAngleDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.typeFamily, js, "minecraft:type_family", "Defines the families this entity belongs to.", parser)
    descriptor.typeFamily = if r == nil: nil else: FamilyTypeDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.fireImmune, js, "minecraft:fire_immune", "Sets that this entity doesn't take damage from fire.", parser)
    descriptor.fireImmune = if r == nil: nil else: PropertyDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.floatsInLiquid, js, "minecraft:floats_in_liquid", "Sets that this entity can float in liquid blocks.", parser)
    descriptor.floatsInLiquid = if r == nil: nil else: PropertyDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.flyingSpeed, js, "minecraft:flying_speed", "Speed in Blocks that this entity flies at.", parser)
    descriptor.flyingSpeed = if r == nil: nil else: FlyingSpeedDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.frictionModifier, js, "minecraft:friction_modifier", "Defines how much does friction affect this entity.", parser)
    descriptor.frictionModifier = if r == nil: nil else: FrictionModifierDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.hurtWhenWet, js, "minecraft:hurt_when_wet", "Sets that this entity will take damage when it is wet.", parser)
    descriptor.hurtWhenWet = if r == nil: nil else: PropertyDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.isBaby, js, "minecraft:is_baby", "Sets that this entity is a baby.", parser)
    descriptor.isBaby = if r == nil: nil else: PropertyDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.isCharged, js, "minecraft:is_charged", "Sets that this entity is charged.", parser)
    descriptor.isCharged = if r == nil: nil else: PropertyDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.isChested, js, "minecraft:is_chested", "Sets that this entity is currently carrying a chest.", parser)
    descriptor.isChested = if r == nil: nil else: PropertyDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.isIgnited, js, "minecraft:is_ignited", "Sets that this entity is currently on fire.", parser)
    descriptor.isIgnited = if r == nil: nil else: PropertyDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.isSaddled, js, "minecraft:is_saddled", "Sets that this entity is currently saddled.", parser)
    descriptor.isSaddled = if r == nil: nil else: PropertyDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.isShaking, js, "minecraft:is_shaking", "Sets that this entity is currently shaking.", parser)
    descriptor.isShaking = if r == nil: nil else: PropertyDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.isSheared, js, "minecraft:is_sheared", "Sets that this entity is currently sheared.", parser)
    descriptor.isSheared = if r == nil: nil else: PropertyDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.isTamed, js, "minecraft:is_tamed", "Sets that this entity is currently tamed.", parser)
    descriptor.isTamed = if r == nil: nil else: PropertyDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.walkAnimationSpeed, js, "minecraft:walk_animation_speed", "Sets the speed multiplier for this entity's walk animation speed.", parser)
    descriptor.walkAnimationSpeed = if r == nil: nil else: WalkAnimationSpeedDescription(r)
  block:
    let r = PropertyDescription_parseProperty(self.wantsJockey, js, "minecraft:wants_jockey", "Sets that this entity wants to become a jockey.", parser)
    descriptor.wantsJockey = if r == nil: nil else: PropertyDescription(r)
  block:
    let r = self.attack.parseAttribute(js, "minecraft:attack", "Defines an entity's melee attack and any additional effects on it.", parser)
    descriptor.attack = if r == nil: nil else: AttackDescription(r)
  block:
    let r = self.spellEffects.parseAttribute(js, "minecraft:spell_effects", "Defines what mob effects to add and remove to the entity when adding this component.", parser)
    descriptor.spellEffects = if r == nil: nil else: MobEffectChangeDescription(r)
  block:
    let r = self.strength.parseAttribute(js, "minecraft:strength", "Defines the entity's strength to carry items", parser)
    descriptor.strength = if r == nil: nil else: StrengthDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.addRider, js, "minecraft:addrider", "Adds a rider to the entity. Requires minecraft:rideable.", parser)
    descriptor.addRider = if r == nil: nil else: AddRiderDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.ageable, js, "minecraft:ageable", "Adds a timer for the entity to grow up. It can be accelerated by giving the entity the items it likes as defined by feedItems.", parser)
    descriptor.ageable = if r == nil: nil else: AgeableDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.agentCommand, js, "minecraft:agent_command", "[EDU]", parser)
    descriptor.agentCommand = if r == nil: nil else: ComponentDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.angry, js, "minecraft:angry", "Defines the entity's 'angry' state using a timer.", parser)
    descriptor.angry = if r == nil: nil else: AngryDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.boostable, js, "minecraft:boostable", "Defines the conditions and behavior of a rideable entity's boost", parser)
    descriptor.boostable = if r == nil: nil else: BoostableDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.breathable, js, "minecraft:breathable", "Defines what blocks this entity can breathe in and gives them the ability to suffocate", parser)
    descriptor.breathable = if r == nil: nil else: BreatheableDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.breedable, js, "minecraft:breedable", "Defines the way an entity can get into the 'love' state.", parser)
    descriptor.breedable = if r == nil: nil else: BreedableDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.caster, js, "minecraft:caster", "[NEEDS DESCRIPTION]", parser)
    descriptor.caster = if r == nil: nil else: ComponentDescription(r)
  descriptor.commandBlock = self.commandBlock
  block:
    let r = ComponentDescription_parseComponent(self.inventory, js, "minecraft:inventory", "Defines this entity's inventory properties.", parser)
    descriptor.inventory = if r == nil: nil else: ContainerDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.damageSensor, js, "minecraft:damage_sensor", "Defines what events to call when this entity is damaged by specific entities or items", parser)
    descriptor.damageSensor = if r == nil: nil else: DamageSensorDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.jumpDynamic, js, "minecraft:jump.dynamic", "Defines a dynamic type jump control that will change jump properties based on the speed modifier of the mob.", parser)
    descriptor.jumpDynamic = if r == nil: nil else: ComponentDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.environmentSensor, js, "minecraft:environment_sensor", "Creates a trigger based on environment conditions.", parser)
    descriptor.environmentSensor = if r == nil: nil else: EnvironmentSensorDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.equippable, js, "minecraft:equippable", "Defines an entity's behavior for having items equipped to it", parser)
    descriptor.equippable = if r == nil: nil else: EquippableDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.explode, js, "minecraft:explode", "Defines how the entity explodes.", parser)
    descriptor.explode = if r == nil: nil else: ExplodableDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.navigationFloat, js, "minecraft:navigation.float", "Describes to the mobs pathfinder how it can generate paths.", parser)
    descriptor.navigationFloat = if r == nil: nil else: NavigationDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.healable, js, "minecraft:healable", "Defines the interactions with this entity for healing it.", parser)
    descriptor.healable = if r == nil: nil else: HealableDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.itemHopper, js, "minecraft:item_hopper", "Determines that this entity is an item hopper", parser)
    descriptor.itemHopper = if r == nil: nil else: ComponentDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.interact, js, "minecraft:interact", "Defines interactions with this entity.", parser)
    descriptor.interact = if r == nil: nil else: InteractDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.jumpStatic, js, "minecraft:jump.static", "Gives the entity the ability to jump.", parser)
    descriptor.jumpStatic = if r == nil: nil else: ComponentDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.leashable, js, "minecraft:leashable", "Allows this entity to be leashed and Defines the conditions and events for this entity when is leashed.", parser)
    descriptor.leashable = if r == nil: nil else: LeashableDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.lookAt, js, "minecraft:lookat", "Defines the behavior when another entity looks at this entity.", parser)
    descriptor.lookAt = if r == nil: nil else: LookAtDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.tameMount, js, "minecraft:tamemount", "Allows the Entity to be tamed by mounting it.", parser)
    descriptor.tameMount = if r == nil: nil else: MountTameableDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.movementBasic, js, "minecraft:movement.basic", "This component accents the movement of an entity.", parser)
    descriptor.movementBasic = if r == nil: nil else: MoveControlDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.movementSway, js, "minecraft:movement.sway", "This move control causes the mob to sway side to side giving the impression it is swimming.", parser)
    descriptor.movementSway = if r == nil: nil else: MoveControlDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.movementSkip, js, "minecraft:movement.skip", "This move control causes the mob to hop as it moves.", parser)
    descriptor.movementSkip = if r == nil: nil else: MoveControlDescription(r)
  block:
    let r = NameableDescription_parseComponent(self.nameable, js, "minecraft:nameable", "Allows this entity to be named (e.g. using a name tag)", parser)
    descriptor.nameable = if r == nil: nil else: NameableDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.navigationWalk, js, "minecraft:navigation.walk", "Describes to the mobs pathfinder how it can generate paths.", parser)
    descriptor.navigationWalk = if r == nil: nil else: NavigationDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.npc, js, "minecraft:npc", "[EDU]", parser)
    descriptor.npc = if r == nil: nil else: ComponentDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.peek, js, "minecraft:peek", "Defines the entity's 'peek' behavior, defining the events that should be called during it", parser)
    descriptor.peek = if r == nil: nil else: PeekDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.projectile, js, "minecraft:projectile", "Allows the entity to be a thrown entity.", parser)
    descriptor.projectile = if r == nil: nil else: ProjectileDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.railSensor, js, "minecraft:rail_sensor", "Defines the behavior of the entity when the rail gets activated or deactivated.", parser)
    descriptor.railSensor = if r == nil: nil else: RailActivatorDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.railMovement, js, "minecraft:rail_movement", "Defines the entity's movement on the rails. An entity with this component is only allowed to move on the rail.", parser)
    descriptor.railMovement = if r == nil: nil else: RailMovementDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.rideable, js, "minecraft:rideable", "Determines whether this entity can be ridden. Allows specifying the different seat positions and quantity.", parser)
    descriptor.rideable = if r == nil: nil else: RideableDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.scaleByAge, js, "minecraft:scale_by_age", "Defines the entity's size interpolation based on the entity's age.", parser)
    descriptor.scaleByAge = if r == nil: nil else: ScaleByAgeDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.shooter, js, "minecraft:shooter", "Defines the entity's ranged attack behavior.", parser)
    descriptor.shooter = if r == nil: nil else: ShooterDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.sittable, js, "minecraft:sittable", "Defines the entity's 'sit' state.", parser)
    descriptor.sittable = if r == nil: nil else: SittableDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.movementJump, js, "minecraft:movement.jump", "Move control that causes the mob to jump as it moves with a specified delay between jumps.", parser)
    descriptor.movementJump = if r == nil: nil else: SlimeMoveControlDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.spawnEntity, js, "minecraft:spawn_entity", "Adds a timer after which this entity will spawn another entity or item (similar to vanilla's chicken's egg-laying behavior.", parser)
    descriptor.spawnEntity = if r == nil: nil else: SpawnEntityDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.tameable, js, "minecraft:tameable", "Defines the rules for a mob to be tamed by the player.", parser)
    descriptor.tameable = if r == nil: nil else: TameableDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.targetNearbySensor, js, "minecraft:target_nearby_sensor", "Defines the entity's range within which it can see or sense other entities to target them.", parser)
    descriptor.targetNearbySensor = if r == nil: nil else: TargetNearbyDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.teleport, js, "minecraft:teleport", "Defines an entity's teleporting behavior.", parser)
    descriptor.teleport = if r == nil: nil else: TeleportDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.timer, js, "minecraft:timer", "Adds a timer after which an event will fire.", parser)
    descriptor.timer = if r == nil: nil else: TimerDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.tradeTable, js, "minecraft:trade_table", "Defines this entity's ability to trade with players.", parser)
    descriptor.tradeTable = if r == nil: nil else: TradeableDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.transformation, js, "minecraft:transformation", "Defines an entity's transformation from the current definition into another", parser)
    descriptor.transformation = if r == nil: nil else: TransformationDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.navigationClimb, js, "minecraft:navigation.climb", "Describes to the mobs pathfinder how it can generate paths.", parser)
    descriptor.navigationClimb = if r == nil: nil else: NavigationDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.navigationSwim, js, "minecraft:navigation.swim", "Describes to the mobs pathfinder how it can generate paths.", parser)
    descriptor.navigationSwim = if r == nil: nil else: NavigationDescription(r)
  block:
    let r = ComponentDescription_parseComponent(self.shareables, js, "minecraft:shareables", "Defines a list of items the mob wants to share.", parser)
    descriptor.shareables = if r == nil: nil else: ShareableDescription(r)
  block:
    let r = self.onDeath.parseTrigger(js, "minecraft:on_death", "Adds a trigger to call on this entity's death.", parser)
    descriptor.onDeath = if r == nil: nil else: TriggerDescription(r)
  block:
    let r = self.onFriendlyAnger.parseTrigger(js, "minecraft:on_friendly_anger", "Adds the On Friendly Anger trigger to this entity.", parser)
    descriptor.onFriendlyAnger = if r == nil: nil else: TriggerDescription(r)
  block:
    let r = self.onHurt.parseTrigger(js, "minecraft:on_hurt", "Adds a trigger to call when this entity takes damage.", parser)
    descriptor.onHurt = if r == nil: nil else: TriggerDescription(r)
  block:
    let r = self.onHurtByPlayer.parseTrigger(js, "minecraft:on_hurt_by_player", "Adds a trigger to call when this entity is attacked by the player.", parser)
    descriptor.onHurtByPlayer = if r == nil: nil else: TriggerDescription(r)
  block:
    let r = self.onIgnite.parseTrigger(js, "minecraft:on_ignite", "Adds a trigger to call when this entity is set on fire.", parser)
    descriptor.onIgnite = if r == nil: nil else: TriggerDescription(r)
  block:
    let r = self.onStartLanding.parseTrigger(js, "minecraft:on_start_landing", "Adds a trigger to call when this entity lands.", parser)
    descriptor.onStartLanding = if r == nil: nil else: TriggerDescription(r)
  block:
    let r = self.onStartTakeoff.parseTrigger(js, "minecraft:on_start_takeoff", "Adds a trigger to call when this entity starts flying.", parser)
    descriptor.onStartTakeoff = if r == nil: nil else: TriggerDescription(r)
  block:
    let r = self.onTargetAcquired.parseTrigger(js, "minecraft:on_target_acquired", "Adds a trigger to call when this entity finds a target.", parser)
    descriptor.onTargetAcquired = if r == nil: nil else: TriggerDescription(r)
  block:
    let r = self.onTargetEscape.parseTrigger(js, "minecraft:on_target_escape", "Adds a trigger to call when this entity loses the target it currently has.", parser)
    descriptor.onTargetEscape = if r == nil: nil else: TriggerDescription(r)
  self.parseAttributes(js, descriptor)
  for name in js.getMemberNames():
    let lower = Util.toLower(name)
    if lower != "minecraft:behavior.vex_random_move" and lower != "minecraft:behavior.vex_copy_owner_target" and GoalDefinition.GoalExists(name):
      var marker = initJsonUtilScopeMarker(name)
      if not js.isNull and js.isMember(name):
        var g: GoalDefinition
        construct(g)
        g.name = name
        discard g.parse(js[name], 0)
        self.goals.add g
        descriptor.goals.add g
      destruct(marker)
      js.removeMember(name)
  let unparsed = js.getMemberNames()
  if unparsed.len != 0:
    let idName = descriptor.identifier.id
    for n in unparsed:
      JsonUtil.logMessage(idName & "'s Component " & n & " was not parsed.")
      names.excl n
  for n in names:
    descriptor.componentNames.incl n

proc destruct(self: EntityDefinition) {.impl: "entitydefinition_destruct".} = discard
