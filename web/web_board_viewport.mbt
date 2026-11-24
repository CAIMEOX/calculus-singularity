///|
priv suberror BoardViewportSubscription {
  ObserveBoard(String, @rabbita.Emit[ViewportSize])
}

///|
fn board_viewport_class(mode : PlayLayoutMode) -> String {
  match mode {
    Wide => "play-world--wide"
    Compact => "play-world--compact"
  }
}

///|
fn observe_board_viewport(
  mode : PlayLayoutMode,
  emit : @rabbita.Emit[ViewportSize],
) -> @sub.Sub {
  let class_name = board_viewport_class(mode)
  @sub.custom_sub(
    class_name,
    Local,
    ObserveBoard(class_name, emit),
    load_board_viewport,
  )
}

///|
fn load_board_viewport(
  payload : Error,
  scheduler : &@cmd.Scheduler,
) -> @sub.RunningSub? {
  guard payload is ObserveBoard(class_name, emit) else { return None }
  let tagger = Ref(emit)
  let stop = watch_board_size(class_name, (width, height) => {
    scheduler.add((tagger.val)({ width, height, }))
  })
  Some({
    unload: _ => stop(),
    update_tagger: next => {
      if next is ObserveBoard(_, emit) {
        tagger.val = emit
      }
    },
  })
}

///|
#cfg(target="js")
extern "js" fn watch_board_size(
  class_name : String,
  resized : (Int32, Int32) -> Unit,
) -> () -> Unit =
  #| (className, resized) => {
  #|   let pending = 0;
  #|   const attach = () => {
  #|     const board = document.getElementsByClassName(className)[0];
  #|     if (board) observer.observe(board);
  #|     else pending = requestAnimationFrame(attach);
  #|   };
  #|   const observer = new ResizeObserver(entries => {
  #|     for (const { target, contentRect: { width, height } } of entries) {
  #|       if (!target.isConnected) {
  #|         observer.unobserve(target);
  #|         pending = requestAnimationFrame(attach);
  #|       } else if (width >= 1 && height >= 1) {
  #|         resized(Math.floor(width), Math.floor(height));
  #|       }
  #|     }
  #|   });
  #|   const keepBoardInView = event => {
  #|     const arrow = ["ArrowUp", "ArrowDown", "ArrowLeft", "ArrowRight"].includes(event.key);
  #|     const control = event.target.closest?.("input, textarea, select, [contenteditable]");
  #|     if (arrow && !control && !event.ctrlKey && !event.metaKey && !event.altKey) {
  #|       event.preventDefault();
  #|     }
  #|   };
  #|   document.addEventListener("keydown", keepBoardInView);
  #|   pending = requestAnimationFrame(attach);
  #|   return () => {
  #|     cancelAnimationFrame(pending);
  #|     observer.disconnect();
  #|     document.removeEventListener("keydown", keepBoardInView);
  #|   };
  #| }
