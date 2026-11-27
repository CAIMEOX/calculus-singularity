///|
test "Escape pauses the current replay without changing the run" {
  let initial = cyclic_animation_start()
  let playing = { ..initial, historyIndex: Some(0), isPlaying: true, }
  let paused = handle_play_escape(playing)
  assert_true(paused.pauseMenu == Some(PauseActions))
  assert_false(paused.isPlaying)
  assert_true(paused.historyIndex == playing.historyIndex)
  assert_true(physical_equal(paused.gameModel, playing.gameModel))
  let resumed = handle_play_escape(paused)
  assert_true(resumed.pauseMenu is None)
  assert_true(resumed.historyIndex == paused.historyIndex)
}

///|
test "Escape closes controls before closing their pause menu" {
  let paused = open_pause_menu(cyclic_animation_start(), PauseActions)
  let controls = { ..paused, showHelp: true, }
  let back_to_pause = handle_play_escape(controls)
  assert_false(back_to_pause.showHelp)
  assert_true(back_to_pause.pauseMenu == Some(PauseActions))
  assert_true(handle_play_escape(back_to_pause).pauseMenu is None)
}
