///|
test "signature timestamps use the UTC day and fixed-width components" {
  assert_eq(amz_date_from_unix_seconds(0L), "19700101T000000Z")
  assert_eq(amz_date_from_unix_seconds(86400L + 3723L), "19700102T010203Z")
}

///|
async test "AWS SigV4 GET Object example" {
  // Public credentials and reference signature from the AWS S3 SigV4 example.
  let config = S3Config::new(
    endpoint="https://examplebucket.s3.amazonaws.com",
    bucket="examplebucket",
    region="us-east-1",
    access_key_id="AKIAIOSFODNN7EXAMPLE",
    secret_access_key="wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY",
  )
  let date = "20130524T000000Z"
  let authorization = sign_request(
    config,
    "GET",
    "/test.txt",
    "",
    [
      ("host", "examplebucket.s3.amazonaws.com"),
      ("range", "bytes=0-9"),
      ("x-amz-content-sha256", empty_sha256),
      ("x-amz-date", date),
    ],
    empty_sha256,
    date,
  )
  assert_true(
    authorization.has_suffix(
      "Signature=f0e8bdb87c964420e857bd35b5d6ed310bd44f0170aba48dd91039c6036bdb41",
    ),
    msg=authorization,
  )
}
