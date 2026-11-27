///|
priv suberror BoardViewportSubscription {
  ObserveBoard(@rabbita.Emit[ViewportSize])
}

///|
fn observe_board_viewport(emit : @rabbita.Emit[ViewportSize]) -> @sub.Sub {
  @sub.custom_sub(
    "play-board-viewport",
    Local,
    ObserveBoard(emit),
    load_board_viewport,
  )
}

///|
fn load_board_viewport(
  payload : Error,
  scheduler : &@cmd.Scheduler,
) -> @sub.RunningSub? {
  guard payload is ObserveBoard(emit) else { return None }
  let tagger = Ref(emit)
  let stop = watch_board_size((width, height) => {
    scheduler.add((tagger.val)({ width, height, }))
  })
  Some({
    unload: _ => stop(),
    update_tagger: next => if next is ObserveBoard(emit) { tagger.val = emit },
  })
}

///|
#cfg(target="js")
extern "js" fn watch_board_size(resized : (Int32, Int32) -> Unit) -> () -> Unit =
  #| resized => {
  #|   let pending = 0;
  #|   const attach = () => {
  #|     const board = document.querySelector(".play-world");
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
  #|     const control = event.target?.closest?.("input, textarea, select, [contenteditable], dialog, [role=dialog]");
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
