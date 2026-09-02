class ParticipantModel {
  String userId;
  String name;
  String profileImageURL;

  ParticipantModel({
    required this.userId,
    required this.name,
    required this.profileImageURL,
  });

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'name': name,
      'profileImageURL': profileImageURL,
    };
  }

  static ParticipantModel fromJson(Map<String, dynamic> data) {
    return ParticipantModel(
      userId: (data['UserId'] ?? data['userId'] ?? '').toString(),
      name: (data['Name'] ?? data['name'] ?? 'Unknown').toString(),
      profileImageURL: (data['ProfileImageUrl'] ?? data['profileImageUrl'] ?? 
                        data['ProfileImageURL'] ?? data['profileimageurl'] ?? '').toString(),
    );
  }
}
