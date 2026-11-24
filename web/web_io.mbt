///|
pub fn pick_text_file(
  loaded~ : (String) -> @rabbita.Cmd,
  failed? : (String) -> @rabbita.Cmd,
) -> @rabbita.Cmd {
  @cmd.custom_cmd(scheduler => {
    js_pick_text_file(text => scheduler.add(loaded(text)), err => {
      match failed {
        Some(to_cmd) => scheduler.add(to_cmd(err))
        None => ()
      }
    })
  })
}

///|
pub fn download_text(
  filename : String,
  content : String,
  mime~ : String = "application/json",
) -> @rabbita.Cmd {
  @cmd.custom_cmd(_ => js_download_text(filename, mime, content))
}

///|
pub fn sync_dark_mode(enabled : Bool) -> @rabbita.Cmd {
  @cmd.custom_cmd(_ => js_sync_dark_mode(enabled))
}

///|
#cfg(target="js")
extern "js" fn js_pick_text_file(
  loaded : (String) -> Unit,
  failed : (String) -> Unit,
) =
  #| (loaded, failed) => {
  #|   try {
  #|     const input = document.createElement("input");
  #|     input.type = "file";
  #|     input.accept = ".json,application/json,text/plain";
  #|     input.style.display = "none";
  #|     const cleanup = () => {
  #|       if (input.parentNode) input.parentNode.removeChild(input);
  #|     };
  #|     input.addEventListener("change", () => {
  #|       const file = input.files && input.files[0];
  #|       if (!file) {
  #|         cleanup();
  #|         return;
  #|       }
  #|       const reader = new FileReader();
  #|       reader.onload = () => {
  #|         cleanup();
  #|         loaded(String(reader.result ?? ""));
  #|       };
  #|       reader.onerror = () => {
  #|         cleanup();
  #|         failed(reader.error ? String(reader.error) : "Failed to read file.");
  #|       };
  #|       reader.readAsText(file);
  #|     }, { once: true });
  #|     document.body.appendChild(input);
  #|     input.click();
  #|   } catch (err) {
  #|     failed(err instanceof Error ? err.message : String(err));
  #|   }
  #| }

///|
#cfg(target="js")
extern "js" fn js_download_text(
  filename : String,
  mime : String,
  content : String,
) =
  #| (filename, mime, content) => {
  #|   const blob = new Blob([content], { type: mime });
  #|   const url = URL.createObjectURL(blob);
  #|   const anchor = document.createElement("a");
  #|   anchor.href = url;
  #|   anchor.download = filename;
  #|   document.body.appendChild(anchor);
  #|   anchor.click();
  #|   anchor.remove();
  #|   setTimeout(() => URL.revokeObjectURL(url), 0);
  #| }

///|
#cfg(target="js")
extern "js" fn js_sync_dark_mode(enabled : Bool) =
  #| (enabled) => {
  #|   try {
  #|     document.documentElement.classList.toggle("dark", enabled);
  #|     document.body.classList.toggle("dark", enabled);
  #|   } catch (_) {}
  #| }
