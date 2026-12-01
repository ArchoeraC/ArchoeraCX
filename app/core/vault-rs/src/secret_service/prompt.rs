// ArchoeraCX
// Copyright (C) 2026 Archoera && BetaStudio2
// SPDX-License-Identifier: AGPL-3.0-or-later

//! 条目标签与属性：schema/account 属性对、`a{sv}` properties，以及「是否需要交互提示」判定。

use super::scoped_account;
use super::wire::Encoder;
use super::CONTENT_TYPE;

/// 是否需要交互提示：Secret Service 约定未解锁/需要授权时返回 prompt 对象路径，
/// **`/`（或空）表示无需提示**（libsecret 亦按此判断）。
pub(crate) fn needs_prompt(prompt: &str) -> bool {
    !prompt.is_empty() && prompt != "/"
}

pub(crate) fn attributes(schema: &str, key: &str, data_dir: &str) -> Vec<(String, String)> {
    vec![
        ("xdg:schema".to_string(), schema.to_string()),
        ("account".to_string(), scoped_account(key, data_dir)),
    ]
}

/// `a{sv}` properties：Label / Attributes /（可选）Secret。
pub(crate) fn properties(
    label: &str,
    attrs: &[(String, String)],
    secret: Option<(&str, &[u8])>,
) -> Encoder {
    let mut e = Encoder::new();
    e.pad(4);
    let start = e.buf.len();
    e.buf.extend_from_slice(&[0; 4]);
    e.pad(8);
    let elem_start = e.buf.len();
    e.pad(8);
    e.str("org.freedesktop.Secret.Item.Label");
    e.variant("s", |e| e.str(label));
    e.pad(8);
    e.str("org.freedesktop.Secret.Item.Attributes");
    e.variant("a{ss}", |e| e.dict_str_str(attrs));
    if let Some((session, value)) = secret {
        e.pad(8);
        e.str("org.freedesktop.Secret.Item.Secret");
        e.variant("(oayays)", |e| {
            e.str(session);
            e.byte_array(&[]); // 参数（未用）
            e.byte_array(value); // 密文
            e.str(CONTENT_TYPE);
        });
    }
    let len = (e.buf.len() - elem_start) as u32;
    e.buf[start..start + 4].copy_from_slice(&len.to_le_bytes());
    e
}

/* ------------------------------------------------------------------ */

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn needs_prompt_only_for_real_prompt_paths() {
        // Secret Service 约定：`/` 或空 = 无需提示（libsecret 同判）
        assert!(!needs_prompt(""));
        assert!(!needs_prompt("/"));
        assert!(needs_prompt("/org/freedesktop/secrets/prompt/u1"));
    }
}
