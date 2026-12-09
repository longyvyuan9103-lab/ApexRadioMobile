import 'dart:io';

/// The name the application sends with every request.
const apiUserAgent = 'ApexRadio/0.1.0';

/// The time a request waits for the connection of the server.
const apiConnectionTimeout = Duration(seconds: 10);

/// Creates the client that every repository of the application uses.
///
/// The repositories used to repeat the same three lines: the same user
/// agent, the same timeout and the same way to make a client. One
/// factory keeps them the same and still lets a test hand in its own
/// client, so no request of a test ever reaches the network.
HttpClient createApiClient({HttpClient? client}) {
  final result = client ?? HttpClient();
  result.userAgent = apiUserAgent;
  result.connectionTimeout = apiConnectionTimeout;
  return result;
}