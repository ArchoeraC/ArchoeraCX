// ArchoeraCX
// Copyright (C) 2026 Archoera && BetaStudio2
// SPDX-License-Identifier: AGPL-3.0-or-later

//! 会话总线层：地址解析、`AUTH EXTERNAL` 认证、报文编解码与按 `reply_serial` 匹配。
//!
//! 只支持本地 unix 传输（`unix:path=` / `unix:abstract=`）；任何 I/O 或结构异常都转成
//! `SecretStoreUnavailable`（fail-closed）。

use std::io::{Read, Write};
use std::os::unix::net::UnixStream;
use std::time::Duration;

use super::unavailable;
use super::wire::{align_to, decode_body, Decoder, Encoder, Value};
use crate::errors::Result;

/* ------------------------------------------------------------------ */
/* 地址解析 / 认证                                                      */
/* ------------------------------------------------------------------ */

/// 会话总线地址（只支持本地 unix 传输：`unix:path=` / `unix:abstract=`）。
#[derive(Debug, PartialEq)]
pub enum BusAddress {
    Path(String),
    Abstract(String),
}

/// 解析 `DBUS_SESSION_BUS_ADDRESS`。
pub fn parse_bus_address(raw: &str) -> Result<BusAddress> {
    let trimmed = raw.trim();
    if trimmed.is_empty() {
        return Err(unavailable(
            "Linux Secret Service 不可用（DBUS_SESSION_BUS_ADDRESS 为空）",
        ));
    }
    let body = trimmed
        .strip_prefix("unix:")
        .ok_or_else(|| unavailable("Linux Secret Service 不可用（非 unix 传输的总线地址）"))?;
    for part in body.split(',') {
        let part = part.trim();
        if let Some(path) = part.strip_prefix("path=") {
            return Ok(BusAddress::Path(path.to_string()));
        }
        if let Some(name) = part.strip_prefix("abstract=") {
            return Ok(BusAddress::Abstract(name.to_string()));
        }
    }
    Err(unavailable(
        "Linux Secret Service 不可用（总线地址缺少 path/abstract）",
    ))
}

/// `AUTH EXTERNAL` 初始凭据：`\0` + uid 十进制文本的十六进制 ASCII + CRLF。
pub fn auth_line(uid: u32) -> Vec<u8> {
    let dec = uid.to_string();
    let mut hex = String::with_capacity(dec.len() * 2);
    for b in dec.bytes() {
        hex.push_str(&format!("{b:02x}"));
    }
    let mut line = vec![0u8];
    line.extend_from_slice(format!("AUTH EXTERNAL {hex}\r\n").as_bytes());
    line
}

/* ------------------------------------------------------------------ */
/* 报文层                                                               */
/* ------------------------------------------------------------------ */

/// 报文类型与头部字段编号（D-Bus 规范）。
const MSG_METHOD_CALL: u8 = 1;
const MSG_METHOD_RETURN: u8 = 2;
const MSG_ERROR: u8 = 3;

const FIELD_REPLY_SERIAL: u8 = 5;
const FIELD_ERROR_NAME: u8 = 4;
const FIELD_SIGNATURE: u8 = 8;
const FIELD_PATH: u8 = 1;
const FIELD_INTERFACE: u8 = 2;
const FIELD_MEMBER: u8 = 3;
const FIELD_DESTINATION: u8 = 6;

/// 调用结果：正常回复值，或对端返回的 D-Bus 错误名（区别于传输故障）。
pub enum CallOutcome {
    Reply(Vec<Value>),
    Error(String),
}

#[derive(Debug)]
struct Message {
    kind: u8,
    reply_serial: u32,
    error_name: String,
    body_sig: String,
    body: Vec<u8>,
}

/// 会话总线连接（含认证与 `Hello`）。
pub struct SessionBus {
    stream: UnixStream,
    serial: u32,
}

impl SessionBus {
    pub fn connect() -> Result<Self> {
        let raw = std::env::var("DBUS_SESSION_BUS_ADDRESS").unwrap_or_default();
        let stream = match parse_bus_address(&raw)? {
            BusAddress::Path(p) => UnixStream::connect(p),
            BusAddress::Abstract(name) => {
                use std::os::linux::net::SocketAddrExt;
                let addr = std::os::unix::net::SocketAddr::from_abstract_name(name.as_bytes())
                    .map_err(|e| unavailable(format!("D-Bus 抽象地址构造失败: {e}")))?;
                UnixStream::connect_addr(&addr)
            }
        }
        .map_err(|e| unavailable(format!("D-Bus 连接失败（桌面会话钥匙串不可用？）: {e}")))?;
        stream.set_read_timeout(Some(Duration::from_secs(10))).ok();
        stream.set_write_timeout(Some(Duration::from_secs(10))).ok();
        let mut bus = SessionBus { stream, serial: 0 };
        bus.authenticate()?;
        bus.call(
            "org.freedesktop.DBus",
            "/org/freedesktop/DBus",
            "org.freedesktop.DBus",
            "Hello",
            "",
            Encoder::new(),
        )?;
        Ok(bus)
    }

    fn authenticate(&mut self) -> Result<()> {
        let uid = unsafe { libc::getuid() };
        self.stream
            .write_all(&auth_line(uid))
            .map_err(|e| unavailable(format!("D-Bus 认证写入失败: {e}")))?;
        let reply = self.read_auth_line()?;
        if !reply.starts_with("OK ") {
            return Err(unavailable(format!("D-Bus 认证被拒: {reply}")));
        }
        self.stream
            .write_all(b"BEGIN\r\n")
            .map_err(|e| unavailable(format!("D-Bus BEGIN 失败: {e}")))?;
        Ok(())
    }

    fn read_auth_line(&mut self) -> Result<String> {
        let mut out = Vec::new();
        loop {
            let mut b = [0u8; 1];
            self.stream
                .read_exact(&mut b)
                .map_err(|e| unavailable(format!("D-Bus 认证读取失败: {e}")))?;
            match b[0] {
                b'\n' => break,
                b'\r' => {}
                c => out.push(c),
            }
            if out.len() > 4096 {
                return Err(unavailable("D-Bus 认证响应过长"));
            }
        }
        Ok(String::from_utf8_lossy(&out).to_string())
    }

    /// 发送方法调用并等待**匹配 serial** 的回复；对端返回 D-Bus 错误时转成 `Err`。
    pub fn call(
        &mut self,
        destination: &str,
        path: &str,
        interface: &str,
        member: &str,
        body_sig: &str,
        body: Encoder,
    ) -> Result<Vec<Value>> {
        match self.call_outcome(destination, path, interface, member, body_sig, body)? {
            CallOutcome::Reply(vals) => Ok(vals),
            CallOutcome::Error(name) => Err(unavailable(format!(
                "Secret Service 调用 {member} 失败: {name}"
            ))),
        }
    }

    /// 与 [Self::call] 相同，但**区分**「对端返回 D-Bus 错误」（`CallOutcome::Error`）与传输故障
    /// ——兼容性探测（如 KDE 的 CreateItem 签名差异）需要按错误名分支。
    pub fn call_outcome(
        &mut self,
        destination: &str,
        path: &str,
        interface: &str,
        member: &str,
        body_sig: &str,
        body: Encoder,
    ) -> Result<CallOutcome> {
        self.serial += 1;
        let serial = self.serial;
        let msg = encode_call(
            serial,
            destination,
            path,
            interface,
            member,
            body_sig,
            &body.finish(),
        );
        self.stream
            .write_all(&msg)
            .map_err(|e| unavailable(format!("D-Bus 写入失败: {e}")))?;
        loop {
            let m = self.read_message()?;
            if m.reply_serial != serial {
                continue; // 信号 / 其它调用的回复
            }
            if m.kind == MSG_ERROR {
                return Ok(CallOutcome::Error(m.error_name));
            }
            if m.kind != MSG_METHOD_RETURN {
                continue;
            }
            return Ok(CallOutcome::Reply(decode_body(&m.body, &m.body_sig)?));
        }
    }

    fn read_message(&mut self) -> Result<Message> {
        let mut fixed = [0u8; 16];
        self.stream
            .read_exact(&mut fixed)
            .map_err(|e| unavailable(format!("D-Bus 读取失败: {e}")))?;
        if fixed[0] != b'l' {
            return Err(unavailable("D-Bus 报文非小端（不支持）"));
        }
        let kind = fixed[1];
        let body_len = u32::from_le_bytes([fixed[4], fixed[5], fixed[6], fixed[7]]) as usize;
        let fields_len = u32::from_le_bytes([fixed[12], fixed[13], fixed[14], fixed[15]]) as usize;
        let mut fields = vec![0u8; fields_len];
        self.stream
            .read_exact(&mut fields)
            .map_err(|e| unavailable(format!("D-Bus 头部读取失败: {e}")))?;
        // 头部字段与正文之间按规范有 8 字节对齐填充（FIELDS_LEN 不含填充）
        let gap = align_to(16 + fields_len, 8);
        if gap > 0 {
            let mut skip = vec![0u8; gap];
            self.stream
                .read_exact(&mut skip)
                .map_err(|e| unavailable(format!("D-Bus 对齐填充读取失败: {e}")))?;
        }
        let body = if body_len > 0 {
            let mut b = vec![0u8; body_len];
            self.stream
                .read_exact(&mut b)
                .map_err(|e| unavailable(format!("D-Bus 正文读取失败: {e}")))?;
            b
        } else {
            Vec::new()
        };
        let (reply_serial, error_name, body_sig) = parse_header(&fields);
        Ok(Message {
            kind,
            reply_serial,
            error_name,
            body_sig,
            body,
        })
    }
}

/// 解析头部字段数组——**注意**：其长度在固定头（offset 12），传进来的 `fields` 是数组**内容**，
/// 因此按元素签名 `(yv)` 逐个解析，而不是当 `a(yv)`（那样会去找不存在的长度前缀）。
fn parse_header(fields: &[u8]) -> (u32, String, String) {
    let mut items: Vec<Value> = Vec::new();
    let mut pos = 0usize;
    while pos < fields.len() {
        let mut d = Decoder {
            buf: &fields[pos..],
            origin: pos, // 头部内容起点在报文中 8 字节对齐，用绝对偏移保证对齐正确
            pos: 0,
            sig: b"(yv)",
            si: 0,
        };
        match d.value() {
            Ok(v) => {
                pos += d.pos;
                items.push(v);
            }
            Err(_) => return (0, String::new(), String::new()),
        }
    }
    let (mut reply_serial, mut err, mut body_sig) = (0u32, String::new(), String::new());
    {
        {
            for it in &items {
                if let Value::Struct(kv) = it {
                    if kv.len() != 2 {
                        continue;
                    }
                    let code = match kv[0] {
                        Value::Byte(b) => b,
                        _ => continue,
                    };
                    match code {
                        FIELD_REPLY_SERIAL => {
                            if let Value::U32(v) = kv[1] {
                                reply_serial = v;
                            }
                        }
                        FIELD_ERROR_NAME => {
                            if let Some(s) = kv[1].as_str() {
                                err = s.to_string();
                            }
                        }
                        FIELD_SIGNATURE => {
                            if let Some(s) = kv[1].as_str() {
                                body_sig = s.to_string();
                            }
                        }
                        _ => {}
                    }
                }
            }
        }
    }
    (reply_serial, err, body_sig)
}

fn encode_call(
    serial: u32,
    destination: &str,
    path: &str,
    interface: &str,
    member: &str,
    body_sig: &str,
    body: &[u8],
) -> Vec<u8> {
    let mut fields: Vec<u8> = Vec::new();
    let add = |fields: &mut Vec<u8>, code: u8, vt: &str, value: Vec<u8>| {
        while align_to(fields.len(), 8) != 0 {
            fields.push(0);
        }
        fields.push(code);
        fields.push(vt.len() as u8);
        fields.extend_from_slice(vt.as_bytes());
        fields.push(0);
        fields.extend_from_slice(&value);
    };
    let s = |v: &str| {
        let mut e = Encoder::new();
        e.str(v);
        e.finish()
    };
    add(&mut fields, FIELD_PATH, "o", s(path));
    add(&mut fields, FIELD_INTERFACE, "s", s(interface));
    add(&mut fields, FIELD_MEMBER, "s", s(member));
    add(&mut fields, FIELD_DESTINATION, "s", s(destination));
    if !body_sig.is_empty() {
        let mut e = Encoder::new();
        e.signature(body_sig);
        add(&mut fields, FIELD_SIGNATURE, "g", e.finish());
    }

    let mut e = Encoder::new();
    e.byte(b'l');
    e.byte(MSG_METHOD_CALL);
    e.byte(0);
    e.byte(1);
    e.u32(body.len() as u32);
    e.u32(serial);
    // 头部字段数组 a(yv)：长度**不含**长度字段之后的填充（实测语义，见单测）。
    e.pad(4);
    let len_pos = e.buf.len();
    e.buf.extend_from_slice(&[0; 4]);
    e.pad(8);
    let elem_start = e.buf.len();
    e.buf.extend_from_slice(&fields);
    let len = (e.buf.len() - elem_start) as u32;
    e.buf[len_pos..len_pos + 4].copy_from_slice(&len.to_le_bytes());
    // 正文起点必须与**报文** 8 字节对齐（守护进程按此定位正文；不对齐会一直等字节）。
    e.pad(8);
    e.buf.extend_from_slice(body);
    e.finish()
}

/* ------------------------------------------------------------------ */

#[cfg(test)]
mod tests {
    use super::*;
    use crate::secret_service::{IFACE_SERVICE, SERVICE, SERVICE_PATH};

    #[test]
    fn parse_address_forms() {
        assert_eq!(
            parse_bus_address("unix:path=/run/user/1000/bus").unwrap(),
            BusAddress::Path("/run/user/1000/bus".into())
        );
        assert_eq!(
            parse_bus_address("unix:abstract=/tmp/dbus-X,guid=abc").unwrap(),
            BusAddress::Abstract("/tmp/dbus-X".into())
        );
        assert!(parse_bus_address("").is_err());
        assert!(parse_bus_address("tcp:host=127.0.0.1").is_err());
        assert!(parse_bus_address("unix:guid=abc").is_err());
    }

    #[test]
    fn auth_line_external_uid_hex() {
        assert_eq!(
            String::from_utf8_lossy(&auth_line(1000)[1..]).to_string(),
            "AUTH EXTERNAL 31303030\r\n"
        );
        assert_eq!(
            String::from_utf8_lossy(&auth_line(0)[1..]).to_string(),
            "AUTH EXTERNAL 30\r\n"
        );
    }

    #[test]
    fn header_parse_extracts_reply_serial_and_signature() {
        let mut fields: Vec<u8> = Vec::new();
        let add = |fields: &mut Vec<u8>, code: u8, vt: &str, value: Vec<u8>| {
            while align_to(fields.len(), 8) != 0 {
                fields.push(0);
            }
            fields.push(code);
            fields.push(vt.len() as u8);
            fields.extend_from_slice(vt.as_bytes());
            fields.push(0);
            fields.extend_from_slice(&value);
        };
        let mut u = Encoder::new();
        u.u32(7);
        add(&mut fields, FIELD_REPLY_SERIAL, "u", u.finish());
        let mut g = Encoder::new();
        g.signature("(oayays)");
        add(&mut fields, FIELD_SIGNATURE, "g", g.finish());
        let mut e = Encoder::new();
        e.byte(b'y');
        add(&mut fields, 1, "y", e.finish()); // PATH（解析时被忽略）

        let (reply_serial, err, sig) = parse_header(&fields);
        assert_eq!(reply_serial, 7);
        assert!(err.is_empty());
        assert_eq!(sig, "(oayays)");
    }

    #[test]
    fn call_encodes_signature_field_and_body_length() {
        let mut body = Encoder::new();
        body.str("default");
        let body_bytes = body.finish();
        let msg = encode_call(
            3,
            SERVICE,
            SERVICE_PATH,
            IFACE_SERVICE,
            "ReadAlias",
            "s",
            &body_bytes,
        );
        assert_eq!(msg[0], b'l');
        assert_eq!(msg[1], MSG_METHOD_CALL);
        assert_eq!(
            u32::from_le_bytes([msg[4], msg[5], msg[6], msg[7]]) as usize,
            body_bytes.len()
        );
        let head = String::from_utf8_lossy(&msg[..msg.len() - body_bytes.len()]).to_string();
        assert!(head.contains("ReadAlias"));
        assert!(head.contains("org.freedesktop.Secret.Service"));
        assert!(head.contains("/org/freedesktop/secrets"));
    }

    /// 回归：正文起点与报文 8 字节对齐（gdbus 的空正文 Hello 报文为 128 字节即由此而来）。
    #[test]
    fn method_call_pads_body_start_to_8() {
        let msg = encode_call(
            1,
            "org.freedesktop.DBus",
            "/org/freedesktop/DBus",
            "org.freedesktop.DBus",
            "Hello",
            "",
            &[],
        );
        let fields_len = u32::from_le_bytes([msg[12], msg[13], msg[14], msg[15]]) as usize;
        let body_start = 16 + fields_len + align_to(16 + fields_len, 8);
        assert_eq!(body_start % 8, 0, "正文起点必须 8 字节对齐");
        assert_eq!(msg.len(), body_start, "空正文时报文长度即正文起点");
    }
}
