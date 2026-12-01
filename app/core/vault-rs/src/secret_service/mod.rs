// ArchoeraCX
// Copyright (C) 2026 Archoera && BetaStudio2
// SPDX-License-Identifier: AGPL-3.0-or-later

//! Linux **Secret Service（`org.freedesktop.Secret`）最小 D-Bus 客户端**。
//!
//! 背景（2026-10 补实现）：`LibsecretStore` 曾是 **V1 桩**（`store()` 直接返回「未实现」），
//! 于是 Linux 上 `crypto`（LEGACY）方案无法启用——而 C# 时代的 vault 能用
//! （`SecretStores.cs` 走 libsecret/GLib：schema `archoera.vault`、`account = "{key}|{dataDir}"`）。
//! 本模块把能力补回来，**不引入任何新依赖**（纯 Rust 按线协议收发）：vault-rs 的方针是
//! 「Linux 依赖集保持不变，纯 Rust / 无 OpenSSL」，且它跑在 seccomp 沙箱内——沙箱**已放行 AF_UNIX**
//! （仅按地址族拒 AF_INET/AF_INET6，见 `guard.rs`），而 `execve` 被拒，故「起 `secret-tool`/`gdbus`
//! 子进程」不可能，只能自己走 D-Bus。
//!
//! 安全取向：**编码 / 解码都按 D-Bus 签名严格进行**（不靠字符串启发式），回复按 `reply_serial`
//! 匹配调用；任何异常（需要交互提示、服务拒绝、解析失败）一律 **fail-closed**（返回错误或视为无份额），
//! 绝不静默降级、不误读别的条目。
//!
//! 兼容与隔离：条目标签沿用 `xdg:schema = archoera.vault` + `account = "{key}|{dataDir}"`
//! （与 C# 时代逐字一致 → 老条目可读、不产生"新老各一份"）。注意 Secret Service 对**同会话内的应用
//! 没有客户端侧 ACL**——任何同会话应用都能经 D-Bus 读写该集合（除非钥匙串守护进程自身要求解锁/授权）；
//! 这是平台边界，客户端无法收紧，如实记录于 `docs/vault-scheme-comparison.md`。
//!
//! 分层：`wire` 管类型与编解码，`session` 管总线连接与报文收发，`prompt` 管 label/attributes
//! 以及「是否需要交互」的判定，`store` 管 lookup/store/delete 高层流程。

mod prompt;
mod session;
mod store;
mod wire;

// 原 `secret_service::*` 的可见性保持不变：下面两组里有若干项只在子模块 / 测试内使用，
// 重导出后在本模块外没有引用点，故显式允许未使用（不影响二进制，也不改变路径）。
#[allow(unused_imports)]
pub use session::{auth_line, parse_bus_address, BusAddress, CallOutcome, SessionBus};
pub use store::{delete_secret, lookup_secret, store_secret};
#[allow(unused_imports)]
pub use wire::{decode_body, Encoder, Value};

use crate::errors::VaultError;

/// 老 C# 版（`SecretStores.cs`）使用的 schema 名——保持逐字一致以兼容既有条目。
pub const LEGACY_SCHEMA: &str = "archoera.vault";

/// 数据目录作用域化 account（与 C# `SecretKeyScope.Scoped` 逐字一致：`"{key}|{dataDir}"`）。
pub fn scoped_account(key: &str, data_dir: &str) -> String {
    format!("{key}|{data_dir}")
}

pub(crate) fn unavailable(msg: impl Into<String>) -> VaultError {
    VaultError::SecretStoreUnavailable(msg.into())
}

/* ------------------------------------------------------------------ */
/* Secret Service 坐标                                                  */
/* ------------------------------------------------------------------ */

pub(crate) const SERVICE: &str = "org.freedesktop.secrets";
pub(crate) const SERVICE_PATH: &str = "/org/freedesktop/secrets";
pub(crate) const IFACE_SERVICE: &str = "org.freedesktop.Secret.Service";
pub(crate) const IFACE_COLLECTION: &str = "org.freedesktop.Secret.Collection";
pub(crate) const IFACE_ITEM: &str = "org.freedesktop.Secret.Item";
pub(crate) const CONTENT_TYPE: &str = "application/octet-stream";

/* ------------------------------------------------------------------ */

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn scoped_account_matches_legacy_csharp_format() {
        assert_eq!(
            scoped_account("master-share", "/home/u/.local/share/ArchoeraCX"),
            "master-share|/home/u/.local/share/ArchoeraCX"
        );
    }

    /// 真机端到端（**env 门控**）：需要对活的 Secret Service。
    /// 本地/CI 用 `ARCHOERA_SECRET_SERVICE_E2E=1 cargo test --bin archoera-vault -- --nocapture` 启用；
    /// 无桌面钥匙串的环境自动跳过（不因环境差异红）。
    #[test]
    fn e2e_store_lookup_delete_against_live_secret_service() {
        if std::env::var("ARCHOERA_SECRET_SERVICE_E2E").as_deref() != Ok("1") {
            eprintln!("跳过：未设置 ARCHOERA_SECRET_SERVICE_E2E=1");
            return;
        }
        let mut bus = SessionBus::connect().expect("连接 session bus");
        // 固定目录（非 pid 派生）：即便上一轮在写后崩溃，预清理也能命中残留条目，
        // 不会在用户钥匙串里堆积测试条目。
        let dir = std::env::temp_dir().join("archoera-vault-e2e");
        let _ = std::fs::remove_dir_all(&dir);
        std::fs::create_dir_all(&dir).unwrap();
        let dir = dir.to_string_lossy().to_string();
        let key = "e2e-master-share";

        // 幂等清理（上次残留）
        delete_secret(&mut bus, LEGACY_SCHEMA, key, &dir).expect("预清理");

        let payload = b"e2e-secret-payload-0123456789".to_vec();
        store_secret(&mut bus, LEGACY_SCHEMA, key, &dir, &payload).expect("写入钥匙串");
        let got = lookup_secret(&mut bus, LEGACY_SCHEMA, key, &dir).expect("读取钥匙串");
        assert_eq!(got.as_deref(), Some(payload.as_slice()), "读回应与写入一致");

        // 作用域隔离：换一个数据目录（同 key）不应命中
        let other = format!("{dir}-other");
        std::fs::create_dir_all(&other).unwrap();
        let miss = lookup_secret(&mut bus, LEGACY_SCHEMA, key, &other).expect("跨目录查询");
        assert!(miss.is_none(), "不同数据目录不应串读份额");
        let _ = std::fs::remove_dir_all(&other);

        delete_secret(&mut bus, LEGACY_SCHEMA, key, &dir).expect("删除");
        let after = lookup_secret(&mut bus, LEGACY_SCHEMA, key, &dir).expect("删除后再查");
        assert!(after.is_none(), "删除后应查不到");
        let _ = std::fs::remove_dir_all(&dir);
    }
}
