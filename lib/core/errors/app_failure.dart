/// The kinds of failure the app tells apart when explaining a problem.
enum AppFailure {
  networkUnavailable,
  timeout,
  unauthorized,
  forbidden,
  validation,
  rateLimited,
  notFound,
  server,
  cancelled,
  unexpected,
}
