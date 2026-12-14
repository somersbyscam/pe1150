import api
import game/components/componentstypes

proc parseData(self: RideableDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "rideabledescription_parseData".} =
  parser.parse(doc, json, self.seatCount, "seat_count", 1, "The number of entities that can ride this entity at the same time")
  parser.parse(doc, json, self.crouchingSkipInteract, "crouching_skip_interact", true, "If true, this entity can't be interacted with if the entity interacting with it is crouching")
  parser.parse(doc, json, self.interactText, "interact_text", "", "The text to display when the player can interact with the entity")
  parser.parse(doc, json, self.familyTypes, "family_types", "List of entities that can ride this entity")
  parser.parse(doc, json, self.controllingSeat, "controlling_seat", 0, "The seat that designates the driver of the entity")
  var seats = JsonValue(kind: jvNull)
  parser.parse(doc, json, seats, "seats", "The list of positions and number of riders for each position for entities riding this entity")
  if not seats.isNull and seats.isArray:
    for v in seats:
      var entry = v
      self.parseSeatDescription(entry, parser, doc)
  elif not seats.isNull and seats.isObject:
    self.parseSeatDescription(seats, parser, doc)

proc parseSeatDescription(self: RideableDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "rideabledescription_parseSeatDescription".} =
  var seat = SeatDescription()
  seat.lockRiderRotationDegrees = cast[float32](0x43350000'u32)
  var noOffset = Vec3()
  parser.parse(doc, json, seat.position, "position", noOffset, "Position of this seat relative to this entity's position")
  parser.parse(doc, json, seat.minRiderCount, "min_rider_count", 0, "Defines the minimum number of riders that need to be riding this entity before this seat can be used")
  parser.parse(doc, json, seat.maxRiderCount, "max_rider_count", 0, "Defines the maximum number of riders that can be riding this entity for this seat to be valid")
  parser.parse(doc, json, seat.rotateRiderBy, "rotate_rider_by", 0.0'f32, "Offset to rotate riders by")
  seat.lockRiderRotation = not json["lock_rider_rotation"].isNull
  parser.parse(doc, json, seat.lockRiderRotationDegrees, "lock_rider_rotation", cast[float32](0x43350000'u32), "Angle in degrees that a rider is allowed to rotate while riding this entity")
  self.seats.add(seat)

proc destruct(self: RideableDescription) {.impl: "rideabledescription_destruct".} = discard
