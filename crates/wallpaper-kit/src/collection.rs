//! Catalog the user's existing artwork without decoding or copying image pixels.
use crate::list_local;
use desk_canvas_components::Result;
use serde::Serialize;
use std::path::{Path, PathBuf};

#[derive(Debug, Clone, Serialize)]
pub struct Artwork {
    pub index: usize,
    /// Display label derived from the filename, not verified attribution.
    pub title: String,
    pub path: PathBuf,
    pub bytes: u64,
}

pub fn scan(directory: &Path) -> Result<Vec<Artwork>> {
    let directory = directory.canonicalize()?;
    let files = list_local(&directory)?;
    files
        .into_iter()
        .enumerate()
        .map(|(index, path)| {
            let title = path
                .file_stem()
                .unwrap_or_default()
                .to_string_lossy()
                .replace('_', " ");
            let bytes = path.metadata()?.len();
            Ok(Artwork {
                index: index + 1,
                title,
                path,
                bytes,
            })
        })
        .collect()
}

/// Find the next local artwork without mutating files or starting a timer.
pub fn next<'a>(artworks: &'a [Artwork], current: &Path) -> Option<&'a Artwork> {
    if artworks.is_empty() {
        return None;
    }
    let index = artworks
        .iter()
        .position(|art| art.path == current)
        .map_or(0, |index| (index + 1) % artworks.len());
    artworks.get(index)
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn keeps_images_and_skips_links_and_other_files() {
        let directory =
            std::env::temp_dir().join(format!("desk-canvas-art-{}", std::process::id()));
        std::fs::create_dir(&directory).unwrap();
        std::fs::write(directory.join("A_Painting.jpg"), b"synthetic fixture").unwrap();
        std::fs::write(directory.join("B_Painting.PNG"), b"fixture").unwrap();
        std::fs::write(directory.join("notes.txt"), b"not artwork").unwrap();
        std::os::unix::fs::symlink(directory.join("A_Painting.jpg"), directory.join("link.jpg"))
            .unwrap();
        let artworks = scan(&directory).unwrap();
        assert_eq!(artworks.len(), 2);
        assert_eq!(artworks[0].index, 1);
        assert_eq!(artworks[0].title, "A Painting");
        assert_eq!(artworks[0].bytes, 17);
        assert_eq!(next(&artworks, &artworks[1].path).unwrap().index, 1);
        assert_eq!(
            std::fs::read(directory.join("A_Painting.jpg")).unwrap(),
            b"synthetic fixture"
        );
        std::fs::remove_dir_all(directory).unwrap();
    }
    #[test]
    fn empty_library_has_no_next_artwork() {
        assert!(next(&[], Path::new("image.jpg")).is_none());
    }
}
