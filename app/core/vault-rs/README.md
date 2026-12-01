# Archoera vault

ArchoeraCX 的凭据保险库（Rust，AGPL-3.0-or-later），与 ArchoeraMvsync
`app/core/vault-rs` 保持同一实现基线与容器格式。CX 只通过 C#
`VaultCredentialStore` 以子进程 `serve` 会话消费：

- `crypto`：主密钥在 OS 安全存储（DPAPI / Keychain / Secret Service）；
  桌面钥匙串不可用时回退到仅用户可读的 `secret.key`。
- `file`：显式使用仅用户可读的 `secret.key`，适用于无头/开发环境。

口令与设备槽模式（`init-m1/m2a/m2b`）随实现保留，但 CX 的 UI 与 C# store
不启用；保险库只存账号令牌，账号元数据仍在 `accounts.json`。

模块：`secret_service/`（wire/session/prompt/store）为 Linux Secret Service
（D-Bus）实现，拆分为独立文件；其余模块按职责保留单文件。

Build: `app/tool/build-vault.sh`（或 `core/vault-rs/build.sh`）。
Test: `./build-test.sh && ./test.sh`（端到端，含格式黄金夹具与沙箱用例）。