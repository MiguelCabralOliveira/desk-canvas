//! Original mathematical wallpaper designs. The same inputs produce the same PNG.
use mac_light_components::Result;
use serde::Serialize;
use std::{
    fs::OpenOptions,
    io::{self, BufWriter, Write},
    path::Path,
};

#[derive(Debug, Clone, Copy, Serialize)]
pub struct Design {
    pub id: &'static str,
    pub name: &'static str,
    pub description: &'static str,
    pub license: &'static str,
    pub background: [u8; 3],
    pub accent: [u8; 3],
}

pub const CATALOG: &[Design] = &[
    Design {
        id: "atlantic",
        name: "Atlantic",
        description: "Deep blue with a quiet cyan horizon",
        license: "MIT",
        background: [7, 17, 32],
        accent: [25, 145, 163],
    },
    Design {
        id: "ember",
        name: "Ember",
        description: "Warm copper light over charcoal",
        license: "MIT",
        background: [24, 15, 23],
        accent: [203, 97, 59],
    },
    Design {
        id: "moss",
        name: "Moss",
        description: "Soft green contours over forest black",
        license: "MIT",
        background: [9, 23, 20],
        accent: [106, 149, 105],
    },
];

pub fn pixel(design: &Design, x: f64, y: f64) -> [u8; 3] {
    let center = 0.66 + 0.12 * (x * 4.0).sin();
    let glow = (-((y - center) / 0.23).powi(2)).exp();
    let ridge = (1.0 - ((y - center - 0.07) / 0.005).abs()).max(0.0) * 0.10;
    let strength = (glow * (0.18 + 0.57 * x) + ridge).clamp(0.0, 1.0);
    std::array::from_fn(|i| {
        (f64::from(design.background[i]) * (1.0 - strength)
            + f64::from(design.accent[i]) * strength)
            .round() as u8
    })
}

/// Stream RGB rows to the PNG encoder. No full-resolution pixel buffer.
/// Refuses overwrites and dimensions above 4096x4096 to bound CPU and memory.
pub fn render(id: &str, width: u32, height: u32, path: &Path) -> Result<()> {
    let design = CATALOG
        .iter()
        .find(|d| d.id == id)
        .ok_or_else(|| io::Error::other("Unknown catalog design"))?;
    if width == 0 || height == 0 || width > 4096 || height > 4096 {
        return Err(io::Error::other("Dimensions must be between 1 and 4096 pixels").into());
    }
    let file = OpenOptions::new().write(true).create_new(true).open(path)?;
    let result = (|| -> Result<()> {
        let mut encoder = png::Encoder::new(BufWriter::new(file), width, height);
        encoder.set_color(png::ColorType::Rgb);
        encoder.set_depth(png::BitDepth::Eight);
        let mut writer = encoder.write_header()?;
        let mut stream = writer.stream_writer()?;
        let mut row = vec![0; width as usize * 3];
        for y in 0..height {
            for x in 0..width {
                let color = pixel(
                    design,
                    f64::from(x) / f64::from(width),
                    f64::from(y) / f64::from(height),
                );
                row[x as usize * 3..x as usize * 3 + 3].copy_from_slice(&color);
            }
            stream.write_all(&row)?;
        }
        stream.finish()?;
        writer.finish()?;
        Ok(())
    })();
    if result.is_err() {
        let _ = std::fs::remove_file(path);
    }
    result
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn catalog_pixels_are_deterministic_and_distinct() {
        assert_eq!(pixel(&CATALOG[0], 0.5, 0.5), pixel(&CATALOG[0], 0.5, 0.5));
        assert_ne!(pixel(&CATALOG[0], 0.5, 0.5), pixel(&CATALOG[1], 0.5, 0.5));
    }
    #[test]
    fn rejects_unbounded_dimensions_before_creating_file() {
        assert!(render("atlantic", 100_000, 1, Path::new("must-not-exist.png")).is_err());
        assert!(render("unknown", 100, 100, Path::new("must-not-exist.png")).is_err());
    }
    #[test]
    fn png_roundtrip_and_overwrite_protection() {
        let path = std::env::temp_dir().join(format!("mac-light-test-{}.png", std::process::id()));
        render("atlantic", 32, 16, &path).unwrap();
        assert!(render("ember", 32, 16, &path).is_err());
        let decoder = png::Decoder::new(std::fs::File::open(&path).unwrap());
        let mut reader = decoder.read_info().unwrap();
        let mut data = vec![0; reader.output_buffer_size()];
        let info = reader.next_frame(&mut data).unwrap();
        assert_eq!((info.width, info.height), (32, 16));
        assert_eq!(&data[..3], &pixel(&CATALOG[0], 0.0, 0.0));
        std::fs::remove_file(path).unwrap();
    }
}
