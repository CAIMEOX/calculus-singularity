///|
priv suberror PlayFrameSubscription {
  WatchPlayFrames(@rabbita.Emit[Double])
}

///|
fn play_animation_frames(emit : @rabbita.Emit[Double]) -> @sub.Sub {
  @sub.custom_sub(
    "play-animation-frame",
    Local,
    WatchPlayFrames(emit),
    load_play_frames,
  )
}

///|
fn load_play_frames(
  payload : Error,
  scheduler : &@cmd.Scheduler,
) -> @sub.RunningSub? {
  guard payload is WatchPlayFrames(emit) else { return None }
  let tagger = Ref(emit)
  let stop = watch_play_frames(timestamp => {
    scheduler.add((tagger.val)(timestamp))
  })
  Some({
    unload: _ => stop(),
    update_tagger: next => {
      if next is WatchPlayFrames(emit) {
        tagger.val = emit
      }
    },
  })
}

///|
#cfg(target="js")
extern "js" fn watch_play_frames(emit : (Double) -> Unit) -> () -> Unit =
  #| emit => {
  #|   let active = true;
  #|   let pending;
  #|   function schedule() {
  #|     if (active) pending = requestAnimationFrame(tick);
  #|   }
  #|   function tick(timestamp) {
  #|     if (!active) return;
  #|     emit(timestamp);
  #|     // Rabbita queues paint from a microtask after the update.
  #|     queueMicrotask(schedule);
  #|   }
  #|   schedule();
  #|   return () => {
  #|     active = false;
  #|     cancelAnimationFrame(pending);
  #|   };
  #| }
