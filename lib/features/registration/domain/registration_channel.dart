/// How the verification code reaches a new account's owner, matching the
/// backend's StartRegistration operation.
enum RegistrationChannel {
  /// A code sent by WhatsApp to a mobile number in E.164 form.
  whatsApp,

  /// A code sent to an email address.
  email,
}
