// The game itself is the static web app embedded from dist/; Rust is only the native shell.
#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    tauri::Builder::default()
        .run(tauri::generate_context!())
        .expect("error while running Murdoku");
}
