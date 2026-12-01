///|
fn amz_date_from_unix_seconds(seconds : Int64) -> String raise {
  let date = @time.unix(seconds, zone=@time.utc_zone)
  let year = date.year().to_string().pad_start(4, '0')
  let month = date.month().to_string().pad_start(2, '0')
  let day = date.day().to_string().pad_start(2, '0')
  let hour = date.hour().to_string().pad_start(2, '0')
  let minute = date.minute().to_string().pad_start(2, '0')
  let second = date.second().to_string().pad_start(2, '0')
  "\{year}\{month}\{day}T\{hour}\{minute}\{second}Z"
}

///|
fn date_stamp(date : String) -> String {
  date[:8].to_string()
}

///|
async fn derive_signing_key(
  secret : String,
  date_stamp : String,
  region : String,
  service : String,
) -> Bytes {
  let k_secret = @utf8.encode("AWS4" + secret)
  let k_date = hmac_sha256(k_secret, @utf8.encode(date_stamp))
  let k_region = hmac_sha256(k_date, @utf8.encode(region))
  let k_service = hmac_sha256(k_region, @utf8.encode(service))
  hmac_sha256(k_service, @utf8.encode("aws4_request"))
}

///|
fn bytes_to_hex(b : Bytes) -> String {
  let sb = StringBuilder::new()
  let hex_chars = "0123456789abcdef"
  for i in 0..<b.length() {
    let byte_val = b[i].to_int()
    let hi = (byte_val.reinterpret_as_uint() >> 4)
      .land(0xf)
      .reinterpret_as_int()
    let lo = byte_val.land(0xf)
    sb.write_char(hex_chars.get_char(hi).unwrap())
    sb.write_char(hex_chars.get_char(lo).unwrap())
  }
  sb.to_string()
}

///|
pub async fn sign_request(
  config : S3Config,
  meth : String,
  path : String,
  query : String,
  headers : Array[(String, String)],
  payload_hash : String,
  amz_date : String,
) -> String {
  let ds = date_stamp(amz_date)
  let credential_scope = "\{ds}/\{config.region}/s3/aws4_request"
  let sorted_headers = headers.copy()
  sorted_headers.sort_by(fn(a, b) { a.0.lexical_compare(b.0) })
  let canonical_headers = StringBuilder::new()
  let signed_header_names : Array[String] = []
  for pair in sorted_headers {
    let (k, v) = pair
    canonical_headers.write_string("\{k}:\{v}\n")
    signed_header_names.push(k)
  }
  let signed_headers = signed_header_names.join(";")
  let canonical_request = [
    meth,
    path,
    query,
    canonical_headers.to_string(),
    signed_headers,
    payload_hash,
  ].join("\n")
  let canonical_request_hash = sha256_hex(@utf8.encode(canonical_request))
  let string_to_sign = [
    "AWS4-HMAC-SHA256", amz_date, credential_scope, canonical_request_hash,
  ].join("\n")
  let signing_key = derive_signing_key(
    config.secret_access_key,
    ds,
    config.region,
    "s3",
  )
  let signature_bytes = hmac_sha256(signing_key, @utf8.encode(string_to_sign))
  let signature = bytes_to_hex(signature_bytes)
  "AWS4-HMAC-SHA256 Credential=\{config.access_key_id}/\{credential_scope}, SignedHeaders=\{signed_headers}, Signature=\{signature}"
}
