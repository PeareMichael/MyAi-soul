/// Small response guards for ordinary chat on compact on-device models.

String? greetingReply(String input) {
  final normalized = input
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[.!?,;:]+$'), '')
      .replaceAll(RegExp(r'\\s+'), ' ');
  if (RegExp(r'^(hi|hello|hey|hiya|howdy)( there)?$').hasMatch(normalized) ||
      RegExp(r'^good (morning|afternoon|evening)$').hasMatch(normalized)) {
    return "Hello! It's good to hear from you. What would you like to talk about?";
  }
  return null;
}

bool isGenericRefusal(String reply) {
  final normalized = reply.trim().toLowerCase().replaceAll(RegExp(r'\\s+'), ' ');
  const refusalStarts = [
    "i can't provide an answer",
    'i cannot provide an answer',
    "i can't help with that request",
    'i cannot help with that request',
    "i can't assist with that",
    'i cannot assist with that',
    'i am unable to help with that request',
  ];
  return refusalStarts.any(normalized.startsWith);
}
