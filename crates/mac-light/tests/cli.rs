use std::process::Command;

fn cli(args: &[&str]) -> std::process::Output {
    Command::new(env!("CARGO_BIN_EXE_mac-light"))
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
fn catalog_contains_the_three_distributable_designs() {
    let output = cli(&["wallpaper", "catalog"]);
    assert!(output.status.success());
    let designs: serde_json::Value = serde_json::from_slice(&output.stdout).unwrap();
    assert_eq!(designs.as_array().unwrap().len(), 3);
    assert!(designs
        .as_array()
        .unwrap()
        .iter()
        .all(|d| d["license"] == "MIT"));
}

#[test]
fn invalid_restart_flag_never_signals_processes() {
    assert!(!cli(&["wallpaper", "restart", "--all"]).status.success());
}

#[test]
fn invalid_render_dimensions_return_nonzero() {
    assert!(!cli(&[
        "wallpaper",
        "render",
        "atlantic",
        "unused.png",
        "100000",
        "1"
    ])
    .status
    .success());
}
