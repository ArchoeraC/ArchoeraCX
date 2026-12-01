// ArchoeraCX
// Copyright (C) 2026 Archoera && BetaStudio2
// SPDX-License-Identifier: AGPL-3.0-or-later

//! Secret Service 高层读写流程：查条目 / 写入覆盖 / 删除（幂等）。
//!
//! 所有异常路径都 fail-closed：需要交互解锁、服务拒绝、结构不符 → 返回错误或视为无份额，
//! 绝不静默降级、不误读别的条目。

use super::prompt::{attributes, needs_prompt, properties};
use super::session::{CallOutcome, SessionBus};
use super::unavailable;
use super::wire::{Encoder, Value};
use super::{CONTENT_TYPE, IFACE_COLLECTION, IFACE_ITEM, IFACE_SERVICE, SERVICE, SERVICE_PATH};
use crate::errors::Result;

/// 查条目并取密文；不存在 → `None`；需要交互解锁 / 服务异常 → 明确报错（fail-closed）。
pub fn lookup_secret(
    bus: &mut SessionBus,
    schema: &str,
    key: &str,
    data_dir: &str,
) -> Result<Option<Vec<u8>>> {
    let mut e = Encoder::new();
    e.dict_str_str(&attributes(schema, key, data_dir));
    let items = object_paths(bus.call(
        SERVICE,
        SERVICE_PATH,
        IFACE_SERVICE,
        "SearchItems",
        "a{ss}",
        e,
    )?)?;
    if items.is_empty() {
        return Ok(None);
    }
    let session = open_plain_session(bus)?;
    let unlocked = unlock(bus, &items)?;
    if unlocked.is_empty() {
        return Err(unavailable(
            "系统钥匙串处于锁定状态（需要交互解锁）：请先解锁桌面钥匙串后重试",
        ));
    }
    let mut e = Encoder::new();
    e.str(&session);
    let vals = bus.call(SERVICE, &unlocked[0], IFACE_ITEM, "GetSecret", "o", e)?;
    secret_of(&vals)
        .map(Some)
        .ok_or_else(|| unavailable("Secret Service 返回的条目结构不符合 (oayays)"))
}

/// 写入 / 覆盖条目（默认集合）。
///
/// 先用**规范**签名 `CreateItem(a{sv} properties, a{ss} attributes, o replace, b replace)`；
/// 若对端报 `UnknownMethod`/`InvalidArgs`（KDE 的 ksecretd/kwalletd 用的是偏离规范的
/// `CreateItem(a{sv} properties, (oayays) secret, b replace)`），再按 KDE 形态重试
/// —— libsecret 同样有这层兼容，C# 时代的 vault 走 libsecret 才能在 KDE 上可用。
pub fn store_secret(
    bus: &mut SessionBus,
    schema: &str,
    key: &str,
    data_dir: &str,
    value: &[u8],
) -> Result<()> {
    let session = open_plain_session(bus)?;
    let collection = default_collection(bus)?;
    let attrs = attributes(schema, key, data_dir);
    let label = format!("ArchoeraCX {key}");

    let mut standard = properties(&label, &attrs, Some((&session, value)));
    standard.dict_str_str(&attrs);
    standard.str("/"); // replace：object path 不能为空（libsecret 亦用 "/"）
    standard.bool(true);

    let outcome = bus.call_outcome(
        SERVICE,
        &collection,
        IFACE_COLLECTION,
        "CreateItem",
        "a{sv}a{ss}ob",
        standard,
    )?;
    let vals = match outcome {
        CallOutcome::Reply(vals) => vals,
        CallOutcome::Error(name) => {
            if !name.ends_with("UnknownMethod") && !name.ends_with("InvalidArgs") {
                return Err(unavailable(format!(
                    "Secret Service CreateItem 失败: {name}"
                )));
            }
            // KDE 形态：secret 作为独立参数（类型即 `(oayays)`，不是变体）、无 attributes/replace path
            let mut kde = properties(&label, &attrs, None);
            kde.pad(8);
            kde.str(&session);
            kde.byte_array(&[]);
            kde.byte_array(value);
            kde.str(CONTENT_TYPE);
            kde.bool(true);
            bus.call(
                SERVICE,
                &collection,
                IFACE_COLLECTION,
                "CreateItem",
                "a{sv}(oayays)b",
                kde,
            )?
        }
    };
    // 回复 `(o item, o prompt)` → 正文签名 "oo"（两个顶层值），标准与 KDE 形态一致
    let item = vals
        .first()
        .and_then(|v| v.as_str())
        .unwrap_or_default()
        .to_string();
    let prompt = vals
        .get(1)
        .and_then(|v| v.as_str())
        .unwrap_or_default()
        .to_string();
    if needs_prompt(&prompt) {
        return Err(unavailable(format!(
            "系统钥匙串需要交互确认才能写入（prompt={prompt}）：请在桌面会话解锁后重试"
        )));
    }
    if item.is_empty() {
        return Err(unavailable("Secret Service 未返回条目路径"));
    }
    Ok(())
}

/// 删除条目（幂等）。
pub fn delete_secret(bus: &mut SessionBus, schema: &str, key: &str, data_dir: &str) -> Result<()> {
    let mut e = Encoder::new();
    e.dict_str_str(&attributes(schema, key, data_dir));
    let items = object_paths(bus.call(
        SERVICE,
        SERVICE_PATH,
        IFACE_SERVICE,
        "SearchItems",
        "a{ss}",
        e,
    )?)?;
    for path in items {
        bus.call(SERVICE, &path, IFACE_ITEM, "Delete", "", Encoder::new())?;
    }
    Ok(())
}

fn open_plain_session(bus: &mut SessionBus) -> Result<String> {
    let mut e = Encoder::new();
    e.str("plain");
    e.variant("s", |e| e.str(""));
    let vals = bus.call(SERVICE, SERVICE_PATH, IFACE_SERVICE, "OpenSession", "sv", e)?;
    vals.iter()
        .find_map(|v| {
            v.as_str()
                .filter(|s| s.starts_with('/'))
                .map(str::to_string)
        })
        .ok_or_else(|| unavailable("Secret Service 未返回会话路径"))
}

/// `Unlock(ao)` → 已解锁路径（prompt 非空 = 需要交互 → 返回空集合）。
fn unlock(bus: &mut SessionBus, items: &[String]) -> Result<Vec<String>> {
    let mut e = Encoder::new();
    e.array_paths(items);
    let vals = bus.call(SERVICE, SERVICE_PATH, IFACE_SERVICE, "Unlock", "ao", e)?;
    // (ao unlocked, o prompt)
    let unlocked = vals
        .first()
        .and_then(|v| v.as_array())
        .map(|a| {
            a.iter()
                .filter_map(|x| x.as_str().map(str::to_string))
                .collect()
        })
        .unwrap_or_else(Vec::new);
    let prompt = vals
        .get(1)
        .and_then(|v| v.as_str())
        .unwrap_or_default()
        .to_string();
    if needs_prompt(&prompt) {
        return Ok(Vec::new());
    }
    Ok(unlocked)
}

fn default_collection(bus: &mut SessionBus) -> Result<String> {
    let mut e = Encoder::new();
    e.str("default");
    let vals = bus.call(SERVICE, SERVICE_PATH, IFACE_SERVICE, "ReadAlias", "s", e)?;
    vals.iter()
        .find_map(|v| {
            v.as_str()
                .filter(|s| s.starts_with('/'))
                .map(str::to_string)
        })
        .ok_or_else(|| unavailable("找不到默认密钥集合"))
}

/// `ao` 返回值 → 路径列表。
fn object_paths(vals: Vec<Value>) -> Result<Vec<String>> {
    let arr = vals
        .first()
        .and_then(|v| v.as_array())
        .ok_or_else(|| unavailable("Secret Service 返回值不是对象路径数组"))?;
    Ok(arr
        .iter()
        .filter_map(|v| v.as_str().map(str::to_string))
        .collect())
}

/// `(oayays)` 返回值 → 密文。
fn secret_of(vals: &[Value]) -> Option<Vec<u8>> {
    let st = vals.first()?.as_struct()?;
    match st.get(2)? {
        Value::Array(items) => Some(
            items
                .iter()
                .filter_map(|v| match v {
                    Value::Byte(b) => Some(*b),
                    _ => None,
                })
                .collect(),
        ),
        _ => None,
    }
}

/* ------------------------------------------------------------------ */

#[cfg(test)]
mod tests {
    use super::*;
    use crate::secret_service::decode_body;

    #[test]
    fn roundtrip_secret_struct_with_variant() {
        // a{sv} 里塞 (oayays)：模拟 CreateItem 的 properties
        let mut e = Encoder::new();
        e.pad(4);
        let start = e.buf.len();
        e.buf.extend_from_slice(&[0; 4]);
        e.pad(8);
        let elem = e.buf.len();
        e.pad(8);
        e.str("org.freedesktop.Secret.Item.Secret");
        e.signature("(oayays)"); // 手写 variant（不经过 Encoder::variant 的对齐补齐）
        e.pad(8);
        e.str("/session");
        e.byte_array(&[]);
        e.byte_array(&[1, 2, 3, 4]);
        e.str("application/octet-stream");
        let len = (e.buf.len() - elem) as u32;
        e.buf[start..start + 4].copy_from_slice(&len.to_le_bytes());

        let vals = decode_body(&e.buf, "a{sv}").unwrap();
        let arr = vals[0].as_array().unwrap();
        let entry = arr[0].as_struct().unwrap();
        assert_eq!(
            entry[0].as_str(),
            Some("org.freedesktop.Secret.Item.Secret")
        );
        // 变体折叠为内值 → 期望 (oayays) 结构
        let st = entry[1].as_struct().unwrap();
        assert_eq!(st[0].as_str(), Some("/session"));
        let secret = secret_of(&[entry[1].clone()]).unwrap();
        assert_eq!(secret, vec![1, 2, 3, 4]);
    }
}
