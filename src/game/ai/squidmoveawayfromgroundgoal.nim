import api
import aitypes

proc canUse(self: SquidMoveAwayFromGroundGoal): bool {.impl: "squidmoveawayfromgroundgoal_canUse".} =
  self.squid.unkda

proc canContinueToUse(self: SquidMoveAwayFromGroundGoal): bool {.impl: "squidmoveawayfromgroundgoal_canContinueToUse".} =
  self.squid.unkda

proc start(self: SquidMoveAwayFromGroundGoal) {.impl: "squidmoveawayfromgroundgoal_start".} =
  let r1 = nextFloat01(self.squid.random)
  let a = (Math.mSinScale + Math.mSinScale) * Math.PI * r1
  var v: Vec3
  v.x = Math.mSin[ftoi(16384.0'f32 + a) and 0xffff] * 0.2'f32
  let r2 = nextFloat01(self.squid.random)
  v.y = r2 * 0.2'f32 + -0.1'f32
  v.z = 0.2'f32 * Math.mSin[ftoi(a) and 0xffff]
  discard self.squid.checkForSteeringCollision(v, 5.0'f32, v)
  v.y = v.y * 0.0025'f32
  v.z = 0.0025'f32 * v.z
  self.squid.tx = v.x * 0.0025'f32
  self.squid.ty = v.y
  self.squid.tz = v.z

proc stop(self: SquidMoveAwayFromGroundGoal) {.impl: "squidmoveawayfromgroundgoal_stop".} =
  discard

proc tick(self: SquidMoveAwayFromGroundGoal) {.impl: "squidmoveawayfromgroundgoal_tick".} =
  discard

proc appendDebugInfo(self: SquidMoveAwayFromGroundGoal, info: var string) {.impl: "squidmoveawayfromgroundgoal_appendDebugInfo".} =
  info.add "SquidMoveAwayFromGround"

proc destruct(self: SquidMoveAwayFromGroundGoal) {.impl: "squidmoveawayfromgroundgoal_destruct".} =
  Goal_destruct(self)
