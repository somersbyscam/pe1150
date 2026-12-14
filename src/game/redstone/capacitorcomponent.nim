import api

proc getBaseType(self: CapacitorComponent): uint64 {.impl: "capacitorcomponent_getBaseType".} =
  0x43534341'u64

proc construct(self: CapacitorComponent) {.impl: "capacitorcomponent_construct".} =
  construct(ProducerComponent(self))

proc destruct(self: CapacitorComponent) {.impl: "capacitorcomponent_destruct".} =
  BaseCircuitComponent_destruct(self)

proc getInstanceType(self: CapacitorComponent): uint64 {.impl: "capacitorcomponent_getInstanceType".} =
  0x43534341'u64

proc getPoweroutDirection(self: CapacitorComponent): int32 {.impl: "capacitorcomponent_getPoweroutDirection".} =
  6
