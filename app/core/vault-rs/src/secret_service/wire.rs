// ArchoeraCX
// Copyright (C) 2026 Archoera && BetaStudio2
// SPDX-License-Identifier: AGPL-3.0-or-later

//! D-Bus 线协议原语：类型签名、按类型对齐、编码器与解码器。
//!
//! 编码与解码都按签名严格进行（不靠字符串启发式）。解码器的 `origin` 用来记录本段缓冲区
//! 在**报文**中的绝对偏移，子解码器继承它，从而与规范的对齐规则一致。

use super::unavailable;
use crate::errors::Result;

pub(crate) fn align_to(len: usize, to: usize) -> usize {
    let rem = len % to;
    if rem == 0 {
        0
    } else {
        to - rem
    }
}

/// 解码出的值（只保留本模块需要的形态）。
#[derive(Debug, Clone, PartialEq)]
pub enum Value {
    Byte(u8),
    Bool(bool),
    U32(u32),
    Str(String),
    Array(Vec<Value>),
    Struct(Vec<Value>),
}

impl Value {
    /// 取字符串（`s` / `o` / `g` 都解成 `Str`）。
    pub(crate) fn as_str(&self) -> Option<&str> {
        match self {
            Value::Str(s) => Some(s),
            _ => None,
        }
    }
    pub(crate) fn as_array(&self) -> Option<&[Value]> {
        match self {
            Value::Array(a) => Some(a),
            _ => None,
        }
    }
    pub(crate) fn as_struct(&self) -> Option<&[Value]> {
        match self {
            Value::Struct(s) => Some(s),
            _ => None,
        }
    }
}

/// 编码器（小端；自动按类型对齐）。
#[derive(Default, Debug)]
pub struct Encoder {
    pub(crate) buf: Vec<u8>,
}

impl Encoder {
    pub fn new() -> Self {
        Self::default()
    }
    pub fn finish(self) -> Vec<u8> {
        self.buf
    }
    pub(crate) fn pad(&mut self, to: usize) {
        let n = align_to(self.buf.len(), to);
        self.buf.extend(std::iter::repeat_n(0u8, n));
    }
    pub(crate) fn byte(&mut self, v: u8) {
        self.buf.push(v);
    }
    pub fn u32(&mut self, v: u32) {
        self.pad(4);
        self.buf.extend_from_slice(&v.to_le_bytes());
    }
    pub fn bool(&mut self, v: bool) {
        self.u32(if v { 1 } else { 0 });
    }
    pub fn str(&mut self, s: &str) {
        self.u32(s.len() as u32);
        self.buf.extend_from_slice(s.as_bytes());
        self.byte(0);
    }
    pub fn signature(&mut self, s: &str) {
        self.byte(s.len() as u8);
        self.buf.extend_from_slice(s.as_bytes());
        self.byte(0);
    }
    /// `ay`（字节数组）：长度**不含**长度字段之后的填充（与线协议实测一致）。
    pub fn byte_array(&mut self, b: &[u8]) {
        self.pad(4);
        let len_pos = self.buf.len();
        self.buf.extend_from_slice(&[0; 4]);
        let elem_start = self.buf.len();
        self.buf.extend_from_slice(b); // 元素类型 y：无需额外对齐
        let len = (self.buf.len() - elem_start) as u32;
        self.buf[len_pos..len_pos + 4].copy_from_slice(&len.to_le_bytes());
    }
    /// `a{ss}`
    pub fn dict_str_str(&mut self, pairs: &[(String, String)]) {
        self.pad(4);
        let len_pos = self.buf.len();
        self.buf.extend_from_slice(&[0; 4]);
        self.pad(8);
        let elem_start = self.buf.len();
        for (k, v) in pairs {
            self.pad(8);
            self.str(k);
            self.str(v);
        }
        let len = (self.buf.len() - elem_start) as u32;
        self.buf[len_pos..len_pos + 4].copy_from_slice(&len.to_le_bytes());
    }
    /// `ao`
    pub fn array_paths(&mut self, paths: &[String]) {
        self.pad(4);
        let len_pos = self.buf.len();
        self.buf.extend_from_slice(&[0; 4]);
        let elem_start = self.buf.len();
        for p in paths {
            self.str(p);
        }
        let len = (self.buf.len() - elem_start) as u32;
        self.buf[len_pos..len_pos + 4].copy_from_slice(&len.to_le_bytes());
    }
    /// 变体：先写内层签名，再写值（闭包负责写值）。
    ///
    /// 内层类型为**结构 / 字典项**时，其值按规范须 8 字节对齐——这里替调用方补齐
    /// （否则 `(oayays)` 这类结构会错位，解码端直接判截断）。
    pub fn variant<F: FnOnce(&mut Self)>(&mut self, inner_sig: &str, body: F) {
        self.signature(inner_sig);
        if inner_sig.starts_with('(') || inner_sig.starts_with('{') {
            self.pad(8);
        }
        body(self);
    }
}

/* ------------------------------------------------------------------ */
/* 线协议：按签名解码                                                   */
/* ------------------------------------------------------------------ */

/// 按签名解码正文（递归；支持 `y b u s o g v a ( ) { }`）。
pub fn decode_body(body: &[u8], sig: &str) -> Result<Vec<Value>> {
    let mut d = Decoder {
        buf: body,
        origin: 0,
        pos: 0,
        sig: sig.as_bytes(),
        si: 0,
    };
    let mut out = Vec::new();
    while d.si < d.sig.len() {
        out.push(d.value()?);
    }
    Ok(out)
}

pub(crate) struct Decoder<'a> {
    pub(crate) buf: &'a [u8],
    /// 本缓冲区起点在**报文**中的绝对偏移（子解码器继承，保证对齐与规范一致）。
    pub(crate) origin: usize,
    pub(crate) pos: usize,
    pub(crate) sig: &'a [u8],
    pub(crate) si: usize,
}

impl<'a> Decoder<'a> {
    fn pad(&mut self, to: usize) -> Result<()> {
        let n = align_to(self.origin + self.pos, to);
        self.pos = self
            .pos
            .checked_add(n)
            .filter(|p| *p <= self.buf.len())
            .ok_or_else(|| unavailable("D-Bus 正文截断（对齐）"))?;
        Ok(())
    }
    fn take(&mut self, n: usize) -> Result<&'a [u8]> {
        let end = self
            .pos
            .checked_add(n)
            .filter(|e| *e <= self.buf.len())
            .ok_or_else(|| unavailable("D-Bus 正文截断"))?;
        let out = &self.buf[self.pos..end];
        self.pos = end;
        Ok(out)
    }
    fn u32(&mut self) -> Result<u32> {
        self.pad(4)?;
        let b = self.take(4)?;
        Ok(u32::from_le_bytes([b[0], b[1], b[2], b[3]]))
    }
    fn cstr(&mut self) -> Result<String> {
        let len = self.u32()? as usize;
        let b = self.take(len)?;
        let s = String::from_utf8_lossy(b).to_string();
        self.take(1)?; // NUL
        Ok(s)
    }
    fn sig_str(&mut self) -> Result<String> {
        let len = self.take(1)?[0] as usize;
        let b = self.take(len)?;
        let s = String::from_utf8_lossy(b).to_string();
        self.take(1)?; // NUL
        Ok(s)
    }
    pub(crate) fn value(&mut self) -> Result<Value> {
        if self.si >= self.sig.len() {
            return Err(unavailable("D-Bus 签名耗尽"));
        }
        let t = self.sig[self.si];
        self.si += 1;
        match t {
            b'y' => Ok(Value::Byte(self.take(1)?[0])),
            b'b' => Ok(Value::Bool(self.u32()? != 0)),
            b'u' => Ok(Value::U32(self.u32()?)),
            b's' | b'o' => Ok(Value::Str(self.cstr()?)),
            b'g' => Ok(Value::Str(self.sig_str()?)),
            b'v' => {
                let inner = self.sig_str()?;
                // 内层值用**子解码器**解析（签名是局部串；origin 继承以保证对齐正确），
                // 再按其消耗字节数推进本解码器。
                let mut sub = Decoder {
                    buf: &self.buf[self.pos..],
                    origin: self.origin + self.pos,
                    pos: 0,
                    sig: inner.as_bytes(),
                    si: 0,
                };
                let v = sub.value()?;
                self.pos += sub.pos;
                Ok(v)
            }
            b'a' => {
                // 元素签名只解析一次（`{...}` / `(...)` 可复用），每个元素按它独立解码。
                let elem_len = type_spec_len(self.sig, self.si)?;
                let elem_sig = self.sig[self.si..self.si + elem_len].to_vec();
                self.si += elem_len;
                let elem_type = self.sig[self.si - elem_len];

                let len = self.u32()? as usize;
                self.pad(align_of_type(elem_type))?;
                let end = self
                    .pos
                    .checked_add(len)
                    .filter(|e| *e <= self.buf.len())
                    .ok_or_else(|| unavailable("D-Bus 数组越界"))?;
                let mut items = Vec::new();
                while self.pos < end {
                    let mut sub = Decoder {
                        buf: &self.buf[self.pos..],
                        origin: self.origin + self.pos,
                        pos: 0,
                        sig: &elem_sig,
                        si: 0,
                    };
                    let v = sub.value()?;
                    if sub.pos == 0 {
                        return Err(unavailable("D-Bus 数组元素未消耗字节"));
                    }
                    self.pos += sub.pos;
                    items.push(v);
                }
                if self.pos != end {
                    return Err(unavailable("D-Bus 数组长度与元素不符"));
                }
                Ok(Value::Array(items))
            }
            b'(' => {
                self.pad(8)?;
                let mut items = Vec::new();
                let mut depth = 1;
                while self.si < self.sig.len() {
                    match self.sig[self.si] {
                        b')' if depth == 1 => {
                            self.si += 1;
                            break;
                        }
                        b'(' | b'{' => depth += 1,
                        b')' | b'}' => depth -= 1,
                        _ => {}
                    }
                    items.push(self.value()?);
                }
                Ok(Value::Struct(items))
            }
            b'{' => {
                self.pad(8)?;
                let k = self.value()?;
                let v = self.value()?;
                // 吃掉 '}'
                if self.sig.get(self.si) == Some(&b'}') {
                    self.si += 1;
                }
                Ok(Value::Struct(vec![k, v]))
            }
            other => Err(unavailable(format!(
                "D-Bus 未支持的类型: {}",
                other as char
            ))),
        }
    }
}

/// 从 `sig[start]` 起一个**完整类型**的字节长度（数组的元素签名需复用同一份）。
fn type_spec_len(sig: &[u8], start: usize) -> Result<usize> {
    let mut i = start;
    let mut depth = 0usize;
    while i < sig.len() {
        match sig[i] {
            b'y' | b'b' | b'u' | b's' | b'o' | b'g' | b'v' => {
                if depth == 0 {
                    return Ok(i + 1 - start);
                }
                i += 1;
            }
            b'a' => {
                if depth == 0 {
                    // 数组：自身 1 字节 + 元素类型
                    return Ok(1 + type_spec_len(sig, start + 1)?);
                }
                i += 1;
            }
            b'(' | b'{' => {
                depth += 1;
                i += 1;
            }
            b')' | b'}' => {
                depth = depth.saturating_sub(1);
                i += 1;
                if depth == 0 {
                    return Ok(i - start);
                }
            }
            _ => return Err(unavailable("D-Bus 签名含未知类型")),
        }
    }
    Err(unavailable("D-Bus 签名不完整"))
}

fn align_of_type(t: u8) -> usize {
    match t {
        b'y' | b'g' | b'v' => 1,
        b'(' | b'{' => 8,
        _ => 4,
    }
}

/* ------------------------------------------------------------------ */

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn roundtrip_a_ss_and_ao() {
        let pairs = vec![
            ("xdg:schema".to_string(), "archoera.vault".to_string()),
            ("account".to_string(), "master-share|/d".to_string()),
        ];
        let mut e = Encoder::new();
        e.dict_str_str(&pairs);
        let vals = decode_body(&e.buf, "a{ss}").unwrap();
        match &vals[0] {
            Value::Array(items) => {
                assert_eq!(items.len(), 2);
                let first = items[0].as_struct().unwrap();
                assert_eq!(first[0].as_str(), Some("xdg:schema"));
                assert_eq!(first[1].as_str(), Some("archoera.vault"));
            }
            other => panic!("期望数组，得到 {other:?}"),
        }

        let paths = vec!["/org/freedesktop/secrets/collection/login".to_string()];
        let mut e = Encoder::new();
        e.array_paths(&paths);
        let vals = decode_body(&e.buf, "ao").unwrap();
        assert_eq!(vals[0].as_array().unwrap().len(), 1);
        assert_eq!(
            vals[0].as_array().unwrap()[0].as_str(),
            Some("/org/freedesktop/secrets/collection/login")
        );
    }

    /// 回归：数组长度**不含**长度字段之后的填充（实测 gdbus `SearchItems` 的 `a{ss}`：L=35，其后 39 字节含 4 字节填充）。
    #[test]
    fn array_length_excludes_padding() {
        let mut e = Encoder::new();
        e.dict_str_str(&[("xdg:schema".to_string(), "archoera.vault".to_string())]);
        let buf = e.finish();
        let l = u32::from_le_bytes([buf[0], buf[1], buf[2], buf[3]]) as usize;
        // 长度字段后：4 字节填充到 8 + 内容（键 15 + 1 填充 + 值 19 = 35）
        assert_eq!(l, 35, "数组长度应为内容字节数（不含填充）");
        assert_eq!(buf.len(), 4 + 4 + 35, "长度字段 + 填充 + 内容");
    }

    #[test]
    fn decoder_rejects_truncated_body() {
        let mut e = Encoder::new();
        e.str("/path");
        let mut buf = e.finish();
        buf.truncate(buf.len() - 3);
        assert!(decode_body(&buf, "o").is_err());
    }
}
