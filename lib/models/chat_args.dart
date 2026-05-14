class ChatArgs {
  final int receiverId;
  final String otherName;
  final int? apartmentId;
  final String? apartmentTitle;

  ChatArgs({
    required this.receiverId,
    required this.otherName,
    this.apartmentId,
    this.apartmentTitle,
  });
}

