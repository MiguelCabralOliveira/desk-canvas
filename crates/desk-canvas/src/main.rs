use desk_canvas_components::{run, Result};
use desk_canvas_wallpaper as wallpaper;
use std::{
    env, fs, io,
    path::{Path, PathBuf},
};

const HELP: &str = "desk-canvas: on-demand macOS diagnostics and static wallpapers

  desk-canvas status [--json]            Top processes by resident memory (RSS)
  desk-canvas native-footprint           Native top MEM/CMPRS counters, two samples
  desk-canvas wallpaper current          Current wallpaper paths per connected screen
  desk-canvas wallpaper list DIR         List local static images without decoding them
  desk-canvas wallpaper catalog [DIR]    List your local artwork (default ~/Pictures/Paintings)
  desk-canvas wallpaper choose N [DIR]   Apply artwork number N from the catalog
  desk-canvas wallpaper next [DIR]       Apply the next artwork, then exit
  desk-canvas wallpaper set FILE          Apply static image to connected screens; save backup
  desk-canvas wallpaper restore           Restore the last saved images on matching screens
  desk-canvas wallpaper audit             Read-only inspection of desktop wallpaper records
  desk-canvas wallpaper restart [--apply] Preview, or SIGTERM only the image extension

No background service. No telemetry. No automatic cache deletion or process killing.
set/restore affect connected screens, not every Mission Control Space.
Restart can briefly affect the desktop background; macOS controls its relaunch.";

fn home() -> Result<PathBuf> {
    env::var_os("HOME")
        .map(PathBuf::from)
        .ok_or_else(|| io::Error::other("HOME is unset").into())
}

fn backup_path() -> Result<PathBuf> {
    Ok(home()?.join("Library/Application Support/desk-canvas/previous-wallpapers.json"))
}

fn read_backup() -> Result<Vec<u8>> {
    match fs::read(backup_path()?) {
        Err(error) if error.kind() == io::ErrorKind::NotFound => Ok(fs::read(
            home()?.join("Library/Application Support/mac-light/previous-wallpapers.json"),
        )?),
        result => Ok(result?),
    }
}

fn save_backup(images: &[wallpaper::DesktopImage]) -> Result<()> {
    use std::io::Write;
    use std::os::unix::fs::{OpenOptionsExt, PermissionsExt};
    let path = backup_path()?;
    let parent = path.parent().unwrap();
    fs::create_dir_all(parent)?;
    fs::set_permissions(parent, fs::Permissions::from_mode(0o700))?;
    let temp = parent.join(format!("previous-wallpapers.{}.tmp", std::process::id()));
    let mut file = fs::OpenOptions::new()
        .write(true)
        .create_new(true)
        .mode(0o600)
        .open(&temp)?;
    file.write_all(&serde_json::to_vec_pretty(images)?)?;
    file.sync_all()?;
    fs::rename(temp, path)?;
    Ok(())
}

fn collection_directory(argument: Option<&String>) -> Result<PathBuf> {
    if let Some(path) = argument {
        return Ok(PathBuf::from(path));
    }
    Ok(home()?.join("Pictures/Paintings"))
}

fn apply_with_backup(path: &Path) -> Result<()> {
    let path = wallpaper::validate_image(path)?;
    let images = wallpaper::current()?;
    if images.is_empty() || images.iter().any(|s| s.path.is_empty()) {
        return Err(io::Error::other("Cannot save a complete backup of current wallpapers").into());
    }
    save_backup(&images)?;
    println!(
        "Applied to {} screen(s); backup: {}",
        wallpaper::set(&path, None)?,
        backup_path()?.display()
    );
    Ok(())
}

fn require_len(args: &[String], expected: usize) -> Result<()> {
    if args.len() != expected {
        return Err(io::Error::other("Unexpected arguments; run desk-canvas help").into());
    }
    Ok(())
}

fn execute(args: &[String]) -> Result<()> {
    let Some(command) = args.first().map(String::as_str) else {
        println!("{HELP}");
        return Ok(());
    };
    match command {
        "help" | "--help" | "-h" => println!("{HELP}"),
        "--version" => println!("desk-canvas {}", env!("CARGO_PKG_VERSION")),
        "status" => {
            if args.len() > 2 || (args.len() == 2 && args[1] != "--json") {
                return Err(io::Error::other("Use status [--json]").into());
            }
            let snapshot = desk_canvas_components::snapshot()?;
            if args.get(1).is_some() {
                println!("{}", serde_json::to_string_pretty(&snapshot)?)
            } else {
                println!(
                    "Physical memory: {:.1} GiB",
                    snapshot.physical_memory_bytes as f64 / 1_073_741_824.0
                );
                println!("{}\n{}", snapshot.swap, snapshot.memory_note);
                println!(
                    "\n{:>7} {:>7} {:>10}  EXECUTABLE",
                    "PID", "CPU %", "RSS MiB"
                );
                for p in snapshot.processes.iter().take(15) {
                    println!(
                        "{:>7} {:>7.1} {:>10.1}  {}",
                        p.pid,
                        p.cpu_percent,
                        p.rss_bytes as f64 / 1_048_576.0,
                        p.executable
                    );
                }
            }
        }
        "native-footprint" => {
            require_len(args, 1)?;
            println!(
                "{}",
                run(
                    "/usr/bin/top",
                    &[
                        "-l",
                        "2",
                        "-s",
                        "1",
                        "-n",
                        "15",
                        "-o",
                        "mem",
                        "-stats",
                        "pid,command,cpu,mem,cmprs"
                    ]
                )?
            );
        }
        "wallpaper" => {
            let action = args.get(1).map(String::as_str).unwrap_or("help");
            match action {
                "catalog" => {
                    if args.len() > 3 {
                        return Err(io::Error::other("Use wallpaper catalog [DIR]").into());
                    }
                    let directory = collection_directory(args.get(2))?;
                    let artworks = wallpaper::collection::scan(&directory)?;
                    println!("{}", serde_json::to_string_pretty(&artworks)?);
                }
                "choose" => {
                    if args.len() != 3 && args.len() != 4 {
                        return Err(io::Error::other("Use wallpaper choose NUMBER [DIR]").into());
                    }
                    let number: usize = args[2].parse()?;
                    let artworks =
                        wallpaper::collection::scan(&collection_directory(args.get(3))?)?;
                    let artwork = number
                        .checked_sub(1)
                        .and_then(|n| artworks.get(n))
                        .ok_or_else(|| io::Error::other("Artwork number is outside the catalog"))?;
                    apply_with_backup(&artwork.path)?;
                }
                "next" => {
                    if args.len() > 3 {
                        return Err(io::Error::other("Use wallpaper next [DIR]").into());
                    }
                    let artworks =
                        wallpaper::collection::scan(&collection_directory(args.get(2))?)?;
                    let desktops = wallpaper::current()?;
                    let current = desktops
                        .first()
                        .ok_or_else(|| io::Error::other("No connected screen"))?;
                    let artwork = wallpaper::collection::next(&artworks, Path::new(&current.path))
                        .ok_or_else(|| io::Error::other("Artwork collection is empty"))?;
                    apply_with_backup(&artwork.path)?;
                }
                "current" => {
                    require_len(args, 2)?;
                    println!("{}", serde_json::to_string_pretty(&wallpaper::current()?)?);
                }
                "list" => {
                    require_len(args, 3)?;
                    for path in wallpaper::list_local(Path::new(&args[2]))? {
                        println!("{}", path.display());
                    }
                }
                "set" => {
                    require_len(args, 3)?;
                    apply_with_backup(Path::new(&args[2]))?;
                }
                "restore" => {
                    require_len(args, 2)?;
                    let images: Vec<wallpaper::DesktopImage> =
                        serde_json::from_slice(&read_backup()?)?;
                    let connected = wallpaper::current()?;
                    let mut count = 0;
                    for image in images {
                        if connected.iter().any(|s| s.screen_id == image.screen_id) {
                            count += wallpaper::set(Path::new(&image.path), Some(image.screen_id))?;
                        }
                    }
                    println!("Restored {count} connected screen(s)");
                }
                "audit" => {
                    require_len(args, 2)?;
                    let report = wallpaper::store::audit(&home()?.join(
                        "Library/Application Support/com.apple.wallpaper/Store/Index.plist",
                    ))?;
                    println!("{}", serde_json::to_string_pretty(&report)?);
                }
                "restart" => {
                    if args.len() == 3 && args[2] == "--apply" {
                        println!(
                            "Signalled image extension PIDs: {:?}",
                            desk_canvas_components::restart_wallpaper_extension()?
                        );
                    } else {
                        require_len(args, 2)?;
                        let processes = desk_canvas_components::processes()?;
                        let ids: Vec<_> = processes
                            .iter()
                            .filter(|p| p.executable == desk_canvas_components::WALLPAPER_EXTENSION)
                            .map(|p| p.pid)
                            .collect();
                        println!("Image extension PIDs: {ids:?}\nPreview only. Add --apply to send SIGTERM.");
                    }
                }
                "help" => println!("{HELP}"),
                _ => {
                    return Err(
                        io::Error::other("Unknown wallpaper command; run desk-canvas help").into(),
                    )
                }
            }
        }
        _ => return Err(io::Error::other("Unknown command; run desk-canvas help").into()),
    }
    Ok(())
}

fn main() {
    if let Err(error) = execute(&env::args().skip(1).collect::<Vec<_>>()) {
        eprintln!("desk-canvas: {error}");
        std::process::exit(1);
    }
}
