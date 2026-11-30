use std::process::Command;

fn cli(args: &[&str]) -> std::process::Output {
    Command::new(env!("CARGO_BIN_EXE_desk-canvas"))
        .args(args)
        .output()
        .unwrap()
}

#[test]
fn help_exits_without_a_background_process() {
    let output = cli(&["help"]);
    assert!(output.status.success());
    assert!(String::from_utf8(output.stdout)
        .unwrap()
        .contains("No background service"));
}

#[test]
fn catalog_reads_the_requested_artwork_folder() {
    let folder = std::env::temp_dir().join(format!("desk-canvas-cli-art-{}", std::process::id()));
    std::fs::create_dir(&folder).unwrap();
    std::fs::write(folder.join("My_Artwork.jpg"), b"synthetic fixture").unwrap();
    let output = cli(&["wallpaper", "catalog", folder.to_str().unwrap()]);
    assert!(output.status.success());
    let entries: serde_json::Value = serde_json::from_slice(&output.stdout).unwrap();
    assert_eq!(entries.as_array().unwrap().len(), 1);
    assert_eq!(entries[0]["title"], "My Artwork");
    assert_eq!(std::fs::read_dir(&folder).unwrap().count(), 1);
    std::fs::remove_dir_all(folder).unwrap();
}

#[test]
fn invalid_restart_flag_never_signals_processes() {
    assert!(!cli(&["wallpaper", "restart", "--all"]).status.success());
}

#[test]
fn zero_artwork_number_does_not_apply_a_wallpaper() {
    let folder = std::env::temp_dir().join(format!("desk-canvas-cli-empty-{}", std::process::id()));
    std::fs::create_dir(&folder).unwrap();
    let output = cli(&["wallpaper", "choose", "0", folder.to_str().unwrap()]);
    assert!(!output.status.success());
    assert!(String::from_utf8(output.stderr)
        .unwrap()
        .contains("outside the catalog"));
    std::fs::remove_dir_all(folder).unwrap();
}
