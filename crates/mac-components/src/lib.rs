//! On-demand macOS diagnostics. No daemon, telemetry, shell interpolation, or sudo.
use serde::Serialize;
use std::{io, process::Command};

pub type Result<T> = std::result::Result<T, Box<dyn std::error::Error>>;

/// Execute a fixed program with distinct arguments, never through a shell.
pub fn run(program: &str, args: &[&str]) -> Result<String> {
    if !cfg!(target_os = "macos") {
        return Err(
            io::Error::new(io::ErrorKind::Unsupported, "This operation requires macOS").into(),
        );
    }
    let output = Command::new(program)
        .args(args)
        .env("LC_ALL", "C")
        .output()?;
    if !output.status.success() {
        return Err(io::Error::other(format!(
            "{program}: {}",
            String::from_utf8_lossy(&output.stderr).trim()
        ))
        .into());
    }
    Ok(String::from_utf8(output.stdout)?)
}

#[derive(Debug, Clone, Serialize)]
pub struct Process {
    pub pid: u32,
    pub cpu_percent: f64,
    /// Resident set in bytes. Excludes swapped/compressed pages; not Activity Monitor's footprint.
    pub rss_bytes: u64,
    pub executable: String,
}

pub fn parse_processes(text: &str) -> Vec<Process> {
    text.lines()
        .filter_map(|line| {
            let mut words = line.split_whitespace();
            let pid = words.next()?.parse().ok()?;
            let cpu_percent: f64 = words.next()?.parse().ok()?;
            let rss_kib: u64 = words.next()?.parse().ok()?;
            let executable = words.collect::<Vec<_>>().join(" ");
            if executable.is_empty() || !cpu_percent.is_finite() {
                return None;
            }
            Some(Process {
                pid,
                cpu_percent,
                rss_bytes: rss_kib.checked_mul(1024)?,
                executable,
            })
        })
        .collect()
}

pub fn processes() -> Result<Vec<Process>> {
    Ok(parse_processes(&run(
        "/bin/ps",
        &["-axo", "pid=,pcpu=,rss=,comm="],
    )?))
}

#[derive(Debug, Serialize)]
pub struct Snapshot {
    pub physical_memory_bytes: u64,
    pub swap: String,
    pub processes: Vec<Process>,
    pub memory_note: &'static str,
}

pub fn snapshot() -> Result<Snapshot> {
    let physical_memory_bytes = run("/usr/sbin/sysctl", &["-n", "hw.memsize"])?
        .trim()
        .parse()?;
    let swap = run("/usr/sbin/sysctl", &["vm.swapusage"])?
        .trim()
        .to_owned();
    let mut processes = processes()?;
    processes.sort_by_key(|p| std::cmp::Reverse(p.rss_bytes));
    Ok(Snapshot { physical_memory_bytes, swap, processes,
        memory_note: "RSS excludes compressed/swapped pages. Use native-footprint for the macOS top MEM/CMPRS counters; do not add those counters together." })
}

pub const WALLPAPER_EXTENSION: &str = "/System/Library/ExtensionKit/Extensions/WallpaperImageExtension.appex/Contents/MacOS/WallpaperImageExtension";

/// Restart only the caller's image wallpaper extension. Never target WindowServer.
/// Revalidates the executable immediately before SIGTERM. No SIGKILL or service disabling.
pub fn restart_wallpaper_extension() -> Result<Vec<u32>> {
    let output = run("/bin/ps", &["-xo", "pid=,pcpu=,rss=,comm="])?;
    let candidates = parse_processes(&output);
    let mut restarted = Vec::new();
    for p in candidates
        .iter()
        .filter(|p| p.executable == WALLPAPER_EXTENSION)
    {
        let pid = p.pid.to_string();
        let current = run("/bin/ps", &["-p", &pid, "-o", "comm="])?;
        if current.trim() == WALLPAPER_EXTENSION {
            run("/bin/kill", &["-TERM", &pid])?;
            restarted.push(p.pid);
        }
    }
    Ok(restarted)
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn ps_parser_handles_spaces_and_converts_kib() {
        let p = parse_processes("42 12.5 2048 /Applications/My App.app/Contents/MacOS/My App\n");
        assert_eq!(p[0].rss_bytes, 2_097_152);
        assert_eq!(
            p[0].executable,
            "/Applications/My App.app/Contents/MacOS/My App"
        );
    }
    #[test]
    fn ps_parser_rejects_invalid_and_overflowing_rows() {
        assert!(
            parse_processes("bad\n42 NaN 10 app\n42 0 18446744073709551615 app\n42 0 12\n")
                .is_empty()
        );
    }
}
