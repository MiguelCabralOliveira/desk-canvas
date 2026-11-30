//! Read-only inspection of Apple's undocumented wallpaper store.
//! Unreferenced records are candidates, not proof of a leak. Never edit this store.
use desk_canvas_components::{run, Result};
use plist::Value;
use serde::Serialize;
use std::{collections::BTreeSet, io::Cursor, path::Path};

#[derive(Debug, Serialize)]
pub struct StoreAudit {
    pub wallpaper_space_records: usize,
    pub referenced_space_ids: usize,
    pub matching_space_records: usize,
    pub unreferenced_space_records: usize,
    pub note: &'static str,
}

fn collect_ids(value: &Value, ids: &mut BTreeSet<String>) {
    match value {
        Value::Dictionary(d) => {
            for (key, value) in d {
                if ["uuid", "fromSpace", "name"].contains(&key.as_str()) {
                    if let Some(id) = value.as_string().filter(|x| x.len() == 36) {
                        ids.insert(id.to_ascii_uppercase());
                    }
                }
                if key == "ManagedSpaceIDs" {
                    if let Some(items) = value.as_array() {
                        for item in items {
                            if let Some(id) = item.as_string() {
                                ids.insert(id.to_ascii_uppercase());
                            }
                        }
                    }
                }
                collect_ids(value, ids);
            }
        }
        Value::Array(items) => {
            for item in items {
                collect_ids(item, ids)
            }
        }
        _ => {}
    }
}

pub fn compare(store: &Value, spaces: &Value) -> StoreAudit {
    let mut ids = BTreeSet::new();
    collect_ids(spaces, &mut ids);
    let records = store
        .as_dictionary()
        .and_then(|d| d.get("Spaces"))
        .and_then(Value::as_dictionary);
    let total = records.map_or(0, |d| d.len());
    let matching = records.map_or(0, |d| {
        d.keys()
            .filter(|k| ids.contains(&k.to_ascii_uppercase()))
            .count()
    });
    StoreAudit {
        wallpaper_space_records:total,
        referenced_space_ids:ids.len(),
        matching_space_records:matching,
        unreferenced_space_records:total-matching,
        note:"Read-only comparison of undocumented macOS stores. Unreferenced records may belong to disconnected displays or historical desktops; this does not establish a memory leak.",
    }
}

pub fn audit(path: &Path) -> Result<StoreAudit> {
    let store = Value::from_file(path)?;
    let spaces = run("/usr/bin/defaults", &["export", "com.apple.spaces", "-"])?;
    let spaces = Value::from_reader(Cursor::new(spaces.as_bytes()))?;
    Ok(compare(&store, &spaces))
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn counts_matches_without_deleting_or_disclosing_ids() {
        let store:Value=plist::from_bytes(br#"<?xml version="1.0"?><plist version="1.0"><dict><key>Spaces</key><dict><key>11111111-1111-1111-1111-111111111111</key><dict/><key>22222222-2222-2222-2222-222222222222</key><dict/></dict></dict></plist>"#).unwrap();
        let spaces:Value=plist::from_bytes(br#"<?xml version="1.0"?><plist version="1.0"><dict><key>uuid</key><string>11111111-1111-1111-1111-111111111111</string></dict></plist>"#).unwrap();
        let report = compare(&store, &spaces);
        assert_eq!(report.wallpaper_space_records, 2);
        assert_eq!(report.matching_space_records, 1);
        assert_eq!(report.unreferenced_space_records, 1);
    }
}
