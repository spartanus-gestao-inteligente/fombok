/// Kind of phone number accepted by the `@Phone` rule (decision 0078).
///
/// The values map to the vendored `PhoneNumberType` of phone_numbers_parser:
/// [mobile] to `PhoneNumberType.mobile` and [landline] to
/// `PhoneNumberType.fixedLine`. A null type on the annotation accepts both.
enum FombokPhoneType {
  /// Mobile (cellular) number, for example the Brazilian 9 digit subscriber.
  mobile,

  /// Fixed line (landline) number, for example the Brazilian 8 digit
  /// subscriber starting with 2 to 5.
  landline,
}
