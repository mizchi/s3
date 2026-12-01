///|
pub async fn sha256_hex(data : Bytes) -> String {
  @crypto.bytes_to_hex_string(@crypto.sha256(data))
}

///|
pub async fn hmac_sha256(key : Bytes, data : Bytes) -> Bytes {
  Bytes::from_array(@crypto.hmac(@crypto.SHA256::new(), key[:], data[:]))
}
