/// How much of a network request Netra keeps.
enum NetraNetworkCapture {
  /// Method, URL without its query, status, time and size. The fastest and
  /// most private choice.
  summary,

  /// Also the query, headers and bodies, with secrets hidden.
  full,
}
