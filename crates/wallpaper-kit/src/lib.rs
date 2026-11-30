//! The user's existing artwork, a local catalog, and native macOS AppKit integration.
//! No animation loop, browser runtime, network access, or resident background process.
pub mod collection;
pub mod store;

use desk_canvas_components::Result;
use objc2::{rc::autoreleasepool, runtime::AnyObject, MainThreadMarker};
use objc2_app_kit::{NSScreen, NSWorkspace};
use objc2_foundation::{ns_string, NSDictionary, NSNumber, NSString, NSURL};
use serde::{Deserialize, Serialize};
use std::{
    fs, io,
    path::{Path, PathBuf},
};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct DesktopImage {
    pub screen_id: u64,
    pub path: String,
}

fn screen_id(screen: &NSScreen) -> Result<u64> {
    let description = screen.deviceDescription();
    let number = description
        .objectForKey(ns_string!("NSScreenNumber"))
        .ok_or_else(|| io::Error::other("Screen has no display identifier"))?
        .downcast::<NSNumber>()
        .map_err(|_| io::Error::other("Unexpected display identifier type"))?;
    Ok(number.unsignedLongLongValue())
}

/// Read connected screens on the main thread through native AppKit bindings.
pub fn current() -> Result<Vec<DesktopImage>> {
    autoreleasepool(|_| {
        let mtm = MainThreadMarker::new()
            .ok_or_else(|| io::Error::other("AppKit must run on the main thread"))?;
        let screens = NSScreen::screens(mtm);
        let workspace = NSWorkspace::sharedWorkspace();
        let mut images = Vec::new();
        for screen in screens.iter() {
            let path = workspace
                .desktopImageURLForScreen(&screen)
                .and_then(|url| url.path())
                .map(|p| p.to_string())
                .unwrap_or_default();
            images.push(DesktopImage {
                screen_id: screen_id(&screen)?,
                path,
            });
        }
        Ok(images)
    })
}

pub fn validate_image(path: &Path) -> Result<PathBuf> {
    let path = path.canonicalize()?;
    if !path.is_file() {
        return Err(io::Error::other("Wallpaper must be a regular file").into());
    }
    let extension = path
        .extension()
        .and_then(|s| s.to_str())
        .unwrap_or("")
        .to_ascii_lowercase();
    if !["png", "jpg", "jpeg", "heic", "tif", "tiff"].contains(&extension.as_str()) {
        return Err(io::Error::other("Use a static PNG, JPEG, HEIC or TIFF image").into());
    }
    Ok(path)
}

pub fn set(path: &Path, target_screen_id: Option<u64>) -> Result<usize> {
    let path = validate_image(path)?;
    let path = path
        .to_str()
        .ok_or_else(|| io::Error::other("Path must be UTF-8"))?;
    autoreleasepool(|_| {
        let mtm = MainThreadMarker::new()
            .ok_or_else(|| io::Error::other("AppKit must run on the main thread"))?;
        let screens = NSScreen::screens(mtm);
        let workspace = NSWorkspace::sharedWorkspace();
        let url = NSURL::fileURLWithPath(&NSString::from_str(path));
        let options = NSDictionary::<NSString, AnyObject>::new();
        let mut count = 0;
        for screen in screens.iter() {
            if target_screen_id
                .is_some_and(|id| screen_id(&screen).map_or(true, |actual| actual != id))
            {
                continue;
            }
            // SAFETY: an empty, correctly typed options dictionary is accepted by AppKit.
            unsafe {
                workspace.setDesktopImageURL_forScreen_options_error(&url, &screen, &options)
            }
            .map_err(|error| io::Error::other(error.to_string()))?;
            count += 1;
        }
        if count == 0 {
            return Err(io::Error::other("No matching connected screen").into());
        }
        Ok(count)
    })
}

/// Non-recursive inventory; no symlink traversal or loading image pixels.
pub fn list_local(directory: &Path) -> Result<Vec<PathBuf>> {
    let mut files = Vec::new();
    for entry in fs::read_dir(directory)? {
        let entry = entry?;
        if !entry.file_type()?.is_file() {
            continue;
        }
        let path = entry.path();
        let ext = path
            .extension()
            .and_then(|x| x.to_str())
            .unwrap_or("")
            .to_ascii_lowercase();
        if ["png", "jpg", "jpeg", "heic", "tif", "tiff"].contains(&ext.as_str()) {
            files.push(path);
        }
    }
    files.sort();
    Ok(files)
}
