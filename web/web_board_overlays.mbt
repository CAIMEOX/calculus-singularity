///|
fn notice_view(model : AppModel) -> @html.Html {
  match model.notice {
    None => @html.nothing
    Some(notice) => {
      let shell_class = match notice.tone {
        Success =>
          "pointer-events-none fixed right-4 top-4 z-50 w-[min(26rem,calc(100vw-2rem))] border border-emerald-200 bg-emerald-50 px-4 py-3 text-sm text-emerald-800 shadow-lg shadow-emerald-900/10"
        Error =>
          "pointer-events-none fixed right-4 top-4 z-50 w-[min(26rem,calc(100vw-2rem))] border border-rose-200 bg-rose-50 px-4 py-3 text-sm text-rose-800 shadow-lg shadow-rose-900/10"
      }
      @html.div(class=shell_class, @html.p(class="leading-6", notice.text))
    }
  }
}

///|
fn backup_overlay(
  model : AppModel,
  dispatch : @rabbita.Emit[AppMsg],
) -> @html.Html {
  guard model.showBackups else { return @html.nothing }
  let backups = rev_backup(model.gameModel)
  @html.div(
    class="fixed inset-0 z-40 flex items-center justify-center bg-stone-950/60 px-4",
    [
      @html.div(
        id="play-backups-dialog",
        class="play-secondary-dialog w-full max-w-2xl rounded-2xl bg-white p-6 shadow-2xl dark:bg-stone-900",
        attrs=@html.Attrs::build()
          .attribute("role", "dialog")
          .aria_modal("true")
          .aria_label("Backups"),
        [
          @html.div(class="mb-4 flex items-center justify-between", [
            @html.p(
              class="text-lg font-semibold text-stone-900 dark:text-stone-100",
              "Backups",
            ),
            @html.div(class="flex flex-wrap gap-2", [
              play_panel_button(
                dispatch,
                CreateBackup,
                "Save backup",
                primary=true,
              ),
              play_panel_button(dispatch, CloseBackups, "Close"),
            ]),
          ]),
          if backups.length() == 0 {
            @html.div(
              class="rounded-xl border border-dashed border-stone-300 px-4 py-6 text-sm text-stone-500",
              "No backups available.",
            )
          } else {
            @html.div(
              class="space-y-3",
              backups.map(backup => {
                @html.div(
                  class="rounded-xl border border-stone-200 bg-stone-50 px-4 py-3 dark:border-stone-800 dark:bg-stone-950",
                  [
                    @html.div(class="flex items-center justify-between gap-3", [
                      @html.div(class="space-y-1", [
                        @html.p(
                          class="text-sm font-semibold text-stone-900 dark:text-stone-100",
                          "Backup #\{backup_timestamp(backup)}",
                        ),
                        @html.p(
                          class="text-xs text-stone-500",
                          "Moves: \{backup_move_count(backup)} | Size: \{backup_width(backup)}x\{backup_height(backup)}",
                        ),
                      ]),
                      @html.button(
                        class="rounded-lg bg-stone-900 px-3 py-2 text-sm font-semibold text-white dark:bg-stone-100 dark:text-stone-900",
                        on_click=dispatch(
                          RestoreBackup(backup_timestamp(backup)),
                        ),
                        "Restore",
                      ),
                    ]),
                  ],
                )
              }),
            )
          },
        ],
      ),
    ],
  )
}

///|
fn completion_overlay(
  model : AppModel,
  dispatch : @rabbita.Emit[AppMsg],
) -> @html.Html {
  guard model.showLevelComplete else { return @html.nothing }
  let next_level = next_campaign_level(model)
  @html.div(
    class="fixed inset-0 z-50 flex items-center justify-center bg-stone-950/60 px-4",
    [
      @html.div(
        id="play-completion-dialog",
        class="play-secondary-dialog w-full max-w-md border border-stone-300 bg-white p-6 shadow-xl dark:border-stone-700 dark:bg-stone-900",
        attrs=@html.Attrs::build()
          .attribute("role", "dialog")
          .aria_modal("true")
          .aria_label("Level complete"),
        [
          @html.div(class="space-y-2", [
            @html.p(
              class="hud-label text-[11px] uppercase tracking-[0.22em] text-stone-500",
              "Level Complete",
            ),
            @html.h2(
              class="display-font text-3xl text-stone-900 dark:text-stone-100",
              current_level_name(model),
            ),
            @html.p(
              class="text-sm leading-7 text-stone-600 dark:text-stone-300",
              "Solved in \{model_move_count(model.gameModel)} moves.",
            ),
            match next_level {
              Some(level) =>
                @html.p(
                  class="text-sm leading-7 text-stone-500 dark:text-stone-400",
                  "Next: \{level.id}. \{level.name}",
                )
              None =>
                @html.p(
                  class="text-sm leading-7 text-stone-500 dark:text-stone-400",
                  "This run is complete.",
                )
            },
          ]),
          @html.div(class="mt-6 flex flex-wrap gap-2", [
            match next_level {
              Some(_) =>
                @html.button(
                  class="border border-stone-900 bg-stone-900 px-4 py-3 text-sm font-semibold text-white dark:border-stone-100 dark:bg-stone-100 dark:text-stone-900",
                  on_click=dispatch(AdvanceToNextLevel),
                  "Next Level",
                )
              None =>
                @html.button(
                  class="border border-stone-900 bg-stone-900 px-4 py-3 text-sm font-semibold text-white dark:border-stone-100 dark:bg-stone-100 dark:text-stone-900",
                  on_click=dispatch(OpenMenu),
                  "Back To Menu",
                )
            },
            @html.button(
              class="border border-stone-300/70 bg-white/60 px-4 py-3 text-sm font-semibold text-stone-700 dark:border-stone-700 dark:bg-stone-900/40 dark:text-stone-200",
              on_click=dispatch(CloseLevelComplete),
              "Stay Here",
            ),
          ]),
        ],
      ),
    ],
  )
}

///|
fn help_overlay(
  model : AppModel,
  dispatch : @rabbita.Emit[AppMsg],
) -> @html.Html {
  guard model.showHelp else { return @html.nothing }
  @html.div(
    class="fixed inset-0 z-40 flex items-center justify-center bg-stone-950/60 px-4",
    [
      @html.div(
        id="play-help-dialog",
        class="play-secondary-dialog w-full max-w-xl border border-stone-300 bg-white p-6 shadow-xl dark:border-stone-700 dark:bg-stone-900",
        attrs=@html.Attrs::build()
          .attribute("role", "dialog")
          .aria_modal("true")
          .aria_label("How to play"),
        [
          @html.div(class="mb-5 flex items-center justify-between gap-4", [
            @html.div(class="space-y-1", [
              @html.h2(
                class="display-font text-3xl text-stone-900 dark:text-stone-100",
                "How To Play",
              ),
              @html.p(
                class="text-sm text-stone-500 dark:text-stone-400",
                "Build the target formulas by pushing logic pieces around the board.",
              ),
            ]),
            @html.button(
              class="border border-stone-300/70 bg-white/60 px-3 py-2 text-sm font-semibold text-stone-700 dark:border-stone-700 dark:bg-stone-900/40 dark:text-stone-200",
              on_click=dispatch(CloseHelp),
              "Close",
            ),
          ]),
          @html.div(
            class="space-y-4 text-sm leading-7 text-stone-700 dark:text-stone-200",
            [
              @html.p(
                class="font-medium",
                "1. Move λ with WASD or the arrow keys.",
              ),
              @html.p(
                class="font-medium",
                "2. Push boxes together to combine formulas and tokens.",
              ),
              @html.p(
                class="font-medium",
                "3. A with A -> B produces B. Two formulas can always pair into A & B.",
              ),
              @html.p(
                class="font-medium",
                "4. Use π₁ and π₂ to extract the left or right side of a conjunction.",
              ),
              @html.p(
                class="font-medium",
                "5. A can fill ? ∨ B to make A ∨ B, and B can fill A ∨ ? to make A ∨ B.",
              ),
              @html.p(
                class="font-medium",
                "6. If A -> Q and B -> Q meet, they combine into (A ∨ B) -> Q.",
              ),
              @html.p(
                class="font-medium",
                "7. Place the required formula onto each highlighted target to clear the level.",
              ),
            ],
          ),
        ],
      ),
    ],
  )
}
