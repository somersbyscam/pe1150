import api

{.push raises: [].}

proc randomSpread*(random: var Random, lo: float32, hi: float32): float32 =
  let first = float32(float64(random.genrand_int32()) * 2.3283064365386963e-10)
  let second = float32(-float64(random.genrand_int32()) * 2.3283064365386963e-10)
  (((hi - lo) * (second + first) + hi) + lo) * 0.5'f32

proc pickBetween*(random: var Random, lo: float32, hi: float32): float32 =
  if lo < hi:
    randomSpread(random, lo, hi)
  else:
    hi

const soundEventNames = [
  "item.use.on", "hit", "step", "jump", "break", "place", "heavy.step", "gallop", "fall", "ambient", "ambient.baby",
  "ambient.in.water", "breathe", "death", "death.in.water", "death.to.zombie", "hurt", "hurt.in.water", "mad", "boost",
  "bow", "squish.big", "squish.small", "fall.big", "fall.small", "splash", "fizz", "flap", "swim", "drink", "eat",
  "takeoff", "shake", "plop", "land", "saddle", "armor", "add.chest", "throw", "attack", "attack.nodamage", "warn",
  "shear", "milk", "thunder", "explode", "fire", "ignite", "fuse", "stare", "spawn", "shoot", "break.block", "remedy",
  "unfect", "levelup", "bow.hit", "bullet.hit", "extinguish.fire", "item.fizz", "chest.open", "chest.closed",
  "shulkerbox.open", "shulkerbox.closed", "power.on", "power.off", "attach", "detach", "deny", "tripod", "pop",
  "drop.slot", "note", "thorns", "piston.in", "piston.out", "portal", "water", "lava.pop", "lava", "burp",
  "bucket.fill.water", "bucket.fill.lava", "bucket.empty.water", "bucket.empty.lava", "guardian.flop",
  "elderguardian.curse", "mob.warning", "mob.warning.baby", "teleport", "shulker.open", "shulker.close", "haggle",
  "haggle.yes", "haggle.no", "haggle.idle", "chorusgrow", "chorusdeath", "glass", "cast.spell", "prepare.attack",
  "prepare.summon", "prepare.wololo", "fang", "charge", "camera.take_picture", "default", "undefined"]

{.pop.}
