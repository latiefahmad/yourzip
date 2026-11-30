use super::*;

/// A check value made by RAR 6.24 for the password "secret", copied from
/// the encryption record of `crates/cli/tests/fixtures/rar/rar5-pw`.
#[test]
fn the_rar5_check_value_tells_right_from_wrong() {
    let record = fixture_record();
    let check = crypt5(&record)
        .unwrap()
        .expect("the fixture has a check value");
    assert!(check.matches("secret"));
    assert!(!check.matches("Secret"));
    assert!(!check.matches(""));
}

fn fixture_record() -> Vec<u8> {
    let path = Path::new(env!("CARGO_MANIFEST_DIR"))
        .join("../cli/tests/fixtures/rar/rar5-pw/set.part1.rar");
    let bytes = std::fs::read(path).unwrap();
    // Find the first file header and return its encryption record.
    let mut pos = 8usize;
    loop {
        let mut at = pos + 4;
        let size = vint(&bytes, &mut at).unwrap() as usize;
        let body = &bytes[at..at + size];
        let mut p = 0;
        let kind = vint(body, &mut p).unwrap();
        let flags = vint(body, &mut p).unwrap();
        let extra = if flags & 1 != 0 {
            vint(body, &mut p).unwrap() as usize
        } else {
            0
        };
        let data = if flags & 2 != 0 {
            vint(body, &mut p).unwrap() as usize
        } else {
            0
        };
        if kind == 2 && extra > 0 {
            let ex = &body[body.len() - extra..];
            let mut e = 0;
            while e < ex.len() {
                let len = vint(ex, &mut e).unwrap() as usize;
                let end = e + len;
                let k = vint(ex, &mut e).unwrap();
                if k == 1 {
                    return ex[e..end].to_vec();
                }
                e = end;
            }
        }
        pos = at + size + data;
    }
}

#[test]
fn rar5_names_keep_backslashes_as_part_of_the_name() {
    assert_eq!(
        clean_name("game/back\\slash.txt", true),
        "game/back_slash.txt"
    );
    assert_eq!(clean_name("game\\file.txt", false), "game\\file.txt");
}

/// An extra record whose type runs past the record's own length is
/// damage, not a panic.
#[test]
fn an_extra_records_type_must_end_inside_it() {
    // Length 0, then a type byte that belongs to no record.
    assert!(crypt_record5(&[0x00, 0x01]).is_err());
    assert!(crypt_record5(&[0x00, 0x05]).is_err());
}

#[test]
fn rar4_unicode_names_decode_as_unrar_reads_them() {
    // Written by RAR 6.24 for Linux: the plain form is UTF-8.
    let mut raw = "game\\naïve résumé\\日本語.txt".as_bytes().to_vec();
    raw.extend([0, 0x65, 0xC0, 0x05, 0xEF, b'v', b'e', 0, b' ', b'r', 0xE9]);
    raw.extend([b's', 0, b'u', b'm', 0xE9, b'\\', 0x68, 0xE5, 0x2C, 0x67]);
    raw.extend([0x9E, 0x8A, b'.', 0, b't', b'x', b't']);
    assert_eq!(decode_name(&raw), "game\\naïve résumé\\日本語.txt");
    // One character given by itself, then a run copied from the plain
    // form at the run's own position, not from where it starts.
    assert_eq!(decode_name(b"?abcd\0\x00\x30\xE9\x02"), "éabcd");
}

#[test]
fn passwords_are_cut_where_unrar_cuts_them() {
    let long = "p".repeat(300);
    assert_eq!(rar_password(&long).len(), MAX_PASSWORD - 1);
    assert_eq!(rar_password("short"), "short");
}
