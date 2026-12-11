// Moderation hooks. Every final line of the conversation passes through here once.

// ignore_for_file: avoid_positional_boolean_parameters

void onUserTranscript(String transcript, String? sessionId) {
  // call your moderation endpoint here with the user transcript.
  //
  // await http.post(
  //   Uri.parse('https://your-server.example/moderate'),
  //   headers: {'Content-Type': 'application/json'},
  //   body: jsonEncode({'transcript': transcript, 'lemonslice_session_id': sessionId}),
  // );
}

void onAgentTranscript(String transcript, String? sessionId) {
  // call your moderation endpoint here with the agent transcript.
  //
  // await http.post(
  //   Uri.parse('https://your-server.example/moderate'),
  //   headers: {'Content-Type': 'application/json'},
  //   body: jsonEncode({'transcript': transcript, 'lemonslice_session_id': sessionId}),
  // );
}
