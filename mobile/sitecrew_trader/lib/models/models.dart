import '../core/parsing.dart';

class WorkerProfile {
  const WorkerProfile({
    required this.userId,
    required this.fullName,
    required this.trades,
    required this.tradeInterests,
    required this.certificates,
    required this.qualifications,
    required this.workLocations,
    required this.availability,
    required this.verificationStatus,
    this.phone,
    this.photo,
    this.experience,
    this.city,
    this.postcode,
    this.workingRadius,
    this.expectedRate,
    this.bio,
    this.yearsExperience,
    this.hasUkWorkPermit = false,
    this.isEnglishNative = false,
    this.nativeLanguage,
    this.englishLevel,
    this.hasCar = false,
    this.canUseCarForWork = false,
    this.languagePreference,
    this.verificationRequestedAt,
  });

  final int userId;
  final String fullName;
  final String? phone;
  final String? photo;
  final List<String> trades;
  final List<String> tradeInterests;
  final String? experience;
  final List<String> certificates;
  final String? city;
  final String? postcode;
  final String? workingRadius;
  final String availability;
  final String? expectedRate;
  final String? bio;
  final List<String> workLocations;
  final int? yearsExperience;
  final List<String> qualifications;
  final bool hasUkWorkPermit;
  final bool isEnglishNative;
  final String? nativeLanguage;
  final String? englishLevel;
  final bool hasCar;
  final bool canUseCarForWork;
  final String? languagePreference;
  final String verificationStatus;
  final String? verificationRequestedAt;

  bool get verified => verificationStatus == 'approved';
  String get tradeLabel => trades.isEmpty ? 'Tradesperson' : trades.join(', ');
  bool get verificationPending => verificationRequestedAt != null && !verified;

  factory WorkerProfile.fromJson(Map<String, dynamic> json) {
    return WorkerProfile(
      userId: asInt(json['user_id']),
      fullName: '${json['full_name'] ?? 'Worker'}',
      phone: json['phone']?.toString(),
      photo: json['profile_photo']?.toString(),
      trades: asStringList(json['trades']),
      tradeInterests: asStringList(json['trade_interests']),
      experience: json['experience']?.toString(),
      certificates: asStringList(json['certificates']),
      city: json['city']?.toString(),
      postcode: json['postcode']?.toString(),
      workingRadius: json['working_radius']?.toString(),
      availability: '${json['availability_status'] ?? 'Available Now'}',
      expectedRate: json['expected_rate']?.toString(),
      bio: json['bio']?.toString(),
      workLocations: asStringList(json['work_locations']),
      yearsExperience: asIntOrNull(json['years_experience']),
      qualifications: asStringList(json['qualifications']),
      hasUkWorkPermit: asBool(json['has_uk_work_permit']),
      isEnglishNative: asBool(json['is_english_native']),
      nativeLanguage: json['native_language']?.toString(),
      englishLevel: json['english_level']?.toString(),
      hasCar: asBool(json['has_car']),
      canUseCarForWork: asBool(json['can_use_car_for_work']),
      languagePreference: json['language_preference']?.toString(),
      verificationStatus: '${json['verification_status'] ?? 'pending'}',
      verificationRequestedAt: json['verification_requested_at']?.toString(),
    );
  }
}

class FeedPost {
  const FeedPost({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.postType,
    required this.caption,
    required this.mediaUrls,
    required this.likeCount,
    required this.commentCount,
    required this.saveCount,
    required this.likedByMe,
    required this.savedByMe,
    this.authorRole,
    this.authorAvatar,
    this.authorVerification,
    this.title,
    this.location,
    this.createdAt,
  });

  final int id;
  final int authorId;
  final String? authorRole;
  final String authorName;
  final String? authorAvatar;
  final String? authorVerification;
  final String postType;
  final String? title;
  final String caption;
  final List<String> mediaUrls;
  final String? location;
  final int likeCount;
  final int commentCount;
  final int saveCount;
  final bool likedByMe;
  final bool savedByMe;
  final String? createdAt;

  bool get authorVerified => authorVerification == 'approved';

  FeedPost copyWith({
    int? likeCount,
    int? commentCount,
    int? saveCount,
    bool? likedByMe,
    bool? savedByMe,
  }) {
    return FeedPost(
      id: id,
      authorId: authorId,
      authorRole: authorRole,
      authorName: authorName,
      authorAvatar: authorAvatar,
      authorVerification: authorVerification,
      postType: postType,
      title: title,
      caption: caption,
      mediaUrls: mediaUrls,
      location: location,
      likeCount: likeCount ?? this.likeCount,
      commentCount: commentCount ?? this.commentCount,
      saveCount: saveCount ?? this.saveCount,
      likedByMe: likedByMe ?? this.likedByMe,
      savedByMe: savedByMe ?? this.savedByMe,
      createdAt: createdAt,
    );
  }

  factory FeedPost.fromJson(Map<String, dynamic> json) {
    return FeedPost(
      id: asInt(json['id']),
      authorId: asInt(json['author_id']),
      authorRole: json['author_role']?.toString(),
      authorName: '${json['author_name'] ?? 'SiteCrew'}',
      authorAvatar: json['author_avatar']?.toString(),
      authorVerification: json['author_verification_status']?.toString(),
      postType: '${json['post_type'] ?? 'work_completed'}',
      title: json['title']?.toString(),
      caption: '${json['caption'] ?? ''}',
      mediaUrls: asStringList(json['media_urls']),
      location: json['location']?.toString(),
      likeCount: asInt(json['like_count']),
      commentCount: asInt(json['comment_count']),
      saveCount: asInt(json['save_count']),
      likedByMe: asBool(json['liked_by_me']),
      savedByMe: asBool(json['saved_by_me']),
      createdAt: json['created_at']?.toString(),
    );
  }
}

class Job {
  const Job({
    required this.id,
    required this.title,
    required this.trade,
    this.description,
    this.city,
    this.postcode,
    this.rate,
    this.duration,
    this.experience,
    this.certificates = const [],
    this.startDate,
    this.workersRequired,
    this.status,
    this.companyId,
    this.companyName,
    this.logo,
    this.createdAt,
  });

  final int id;
  final String title;
  final String trade;
  final String? description;
  final String? city;
  final String? postcode;
  final String? rate;
  final String? duration;
  final String? experience;
  final List<String> certificates;
  final String? startDate;
  final int? workersRequired;
  final String? status;
  final int? companyId;
  final String? companyName;
  final String? logo;
  final String? createdAt;

  String get place {
    final parts = [city, postcode].whereType<String>().where((part) => part.isNotEmpty);
    return parts.join(' ');
  }

  factory Job.fromJson(Map<String, dynamic> json) {
    return Job(
      id: asInt(json['id']),
      title: '${json['title'] ?? 'Job'}',
      trade: '${json['trade_required'] ?? json['tradeRequired'] ?? ''}',
      description: json['description']?.toString(),
      city: json['city']?.toString(),
      postcode: json['postcode']?.toString(),
      rate: json['rate']?.toString(),
      duration: json['duration']?.toString(),
      experience: (json['experience_required'] ?? json['experienceRequired'])?.toString(),
      certificates: asStringList(json['certificates_required'] ?? json['certificatesRequired']),
      startDate: (json['start_date'] ?? json['startDate'])?.toString(),
      workersRequired: asIntOrNull(json['workers_required'] ?? json['workersRequired']),
      status: json['status']?.toString(),
      companyId: asIntOrNull(json['company_id'] ?? json['companyId']),
      companyName: json['company_name']?.toString(),
      logo: json['logo']?.toString(),
      createdAt: json['created_at']?.toString(),
    );
  }
}

class JobApplication {
  const JobApplication({
    required this.id,
    required this.jobId,
    required this.status,
    this.coverNote,
    this.title,
    this.trade,
    this.city,
    this.rate,
    this.companyName,
    this.logo,
    this.createdAt,
  });

  final int id;
  final int jobId;
  final String status;
  final String? coverNote;
  final String? title;
  final String? trade;
  final String? city;
  final String? rate;
  final String? companyName;
  final String? logo;
  final String? createdAt;

  factory JobApplication.fromJson(Map<String, dynamic> json) {
    return JobApplication(
      id: asInt(json['id']),
      jobId: asInt(json['job_id']),
      status: '${json['status'] ?? 'pending'}',
      coverNote: json['cover_note']?.toString(),
      title: json['title']?.toString(),
      trade: json['trade_required']?.toString(),
      city: json['city']?.toString(),
      rate: json['rate']?.toString(),
      companyName: json['company_name']?.toString(),
      logo: json['logo']?.toString(),
      createdAt: json['created_at']?.toString(),
    );
  }
}

class Conversation {
  const Conversation({
    required this.id,
    required this.workerId,
    required this.otherId,
    required this.type,
    required this.unreadCount,
    this.jobTitle,
    this.workerName,
    this.workerPhoto,
    this.companyName,
    this.logo,
    this.directWorkerName,
    this.directWorkerPhoto,
  });

  final int id;
  final int workerId;
  final int otherId;
  final String type;
  final int unreadCount;
  final String? jobTitle;
  final String? workerName;
  final String? workerPhoto;
  final String? companyName;
  final String? logo;
  final String? directWorkerName;
  final String? directWorkerPhoto;

  String titleFor(int myId) {
    if (type == 'worker') {
      if (myId == workerId) return directWorkerName ?? 'Worker';
      return workerName ?? 'Worker';
    }
    return companyName ?? workerName ?? 'Conversation';
  }

  String? avatarFor(int myId) {
    if (type == 'worker') {
      if (myId == workerId) return directWorkerPhoto;
      return workerPhoto;
    }
    return logo ?? workerPhoto;
  }

  factory Conversation.fromJson(Map<String, dynamic> json) {
    return Conversation(
      id: asInt(json['id']),
      workerId: asInt(json['worker_id']),
      otherId: asInt(json['company_id']),
      type: '${json['conversation_type'] ?? 'company'}',
      unreadCount: asInt(json['unread_count']),
      jobTitle: json['job_title']?.toString(),
      workerName: json['worker_name']?.toString(),
      workerPhoto: json['worker_photo']?.toString(),
      companyName: json['company_name']?.toString(),
      logo: json['logo']?.toString(),
      directWorkerName: json['direct_worker_name']?.toString(),
      directWorkerPhoto: json['direct_worker_photo']?.toString(),
    );
  }
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.body,
    this.senderName,
    this.senderAvatar,
    this.createdAt,
    this.moderationStatus,
  });

  final int id;
  final int senderId;
  final String body;
  final String? senderName;
  final String? senderAvatar;
  final String? createdAt;
  final String? moderationStatus;

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: asInt(json['id']),
      senderId: asInt(json['sender_id']),
      body: '${json['body'] ?? ''}',
      senderName: json['sender_name']?.toString(),
      senderAvatar: json['sender_avatar']?.toString(),
      createdAt: json['created_at']?.toString(),
      moderationStatus: json['moderation_status']?.toString(),
    );
  }
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    this.body,
    this.relatedType,
    this.relatedId,
    this.readAt,
    this.createdAt,
  });

  final int id;
  final String type;
  final String title;
  final String? body;
  final String? relatedType;
  final int? relatedId;
  final String? readAt;
  final String? createdAt;

  bool get unread => readAt == null;

  AppNotification copyWith({String? readAt}) {
    return AppNotification(
      id: id,
      type: type,
      title: title,
      body: body,
      relatedType: relatedType,
      relatedId: relatedId,
      readAt: readAt ?? this.readAt,
      createdAt: createdAt,
    );
  }

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: asInt(json['id']),
      type: '${json['type'] ?? 'general'}',
      title: '${json['title'] ?? 'Notification'}',
      body: json['body']?.toString(),
      relatedType: json['related_type']?.toString(),
      relatedId: asIntOrNull(json['related_id']),
      readAt: json['read_at']?.toString(),
      createdAt: json['created_at']?.toString(),
    );
  }
}

class CompanySummary {
  const CompanySummary({
    required this.id,
    required this.name,
    required this.openJobs,
    this.logo,
    this.city,
    this.verificationStatus,
    this.openJobCount = 0,
    this.rating,
    this.reviewCount = 0,
    this.description,
  });

  final int id;
  final String name;
  final String? logo;
  final String? city;
  final String? verificationStatus;
  final int openJobCount;
  final double? rating;
  final int reviewCount;
  final String? description;
  final List<Job> openJobs;

  bool get verified => verificationStatus == 'approved';

  factory CompanySummary.fromJson(Map<String, dynamic> json) {
    return CompanySummary(
      id: asInt(json['user_id'] ?? json['id']),
      name: '${json['company_name'] ?? 'Company'}',
      logo: json['logo']?.toString(),
      city: json['city']?.toString(),
      verificationStatus: json['verification_status']?.toString(),
      openJobCount: asInt(json['open_job_count']),
      rating: asDouble(json['average_rating']),
      reviewCount: asInt(json['review_count']),
      description: json['description']?.toString(),
      openJobs: asMapList(json['open_jobs']).map(Job.fromJson).toList(),
    );
  }
}

class DirectoryWorker {
  const DirectoryWorker({
    required this.id,
    required this.name,
    required this.trades,
    required this.availability,
    this.photo,
    this.city,
    this.verificationStatus,
  });

  final int id;
  final String name;
  final String? photo;
  final List<String> trades;
  final String? city;
  final String availability;
  final String? verificationStatus;

  bool get verified => verificationStatus == 'approved';

  factory DirectoryWorker.fromJson(Map<String, dynamic> json) {
    return DirectoryWorker(
      id: asInt(json['user_id']),
      name: '${json['full_name'] ?? 'Worker'}',
      photo: json['profile_photo']?.toString(),
      trades: asStringList(json['trades']),
      city: json['city']?.toString(),
      availability: '${json['availability_status'] ?? ''}',
      verificationStatus: json['verification_status']?.toString(),
    );
  }
}

class FollowRow {
  const FollowRow({
    required this.userId,
    required this.role,
    required this.name,
    this.avatar,
  });

  final int userId;
  final String role;
  final String name;
  final String? avatar;

  factory FollowRow.following(Map<String, dynamic> json) {
    return FollowRow._from(json, asInt(json['following_id']));
  }

  factory FollowRow.follower(Map<String, dynamic> json) {
    return FollowRow._from(json, asInt(json['follower_id']));
  }

  factory FollowRow._from(Map<String, dynamic> json, int userId) {
    return FollowRow(
      userId: userId,
      role: '${json['role'] ?? ''}',
      name: '${json['name'] ?? json['company_name'] ?? json['full_name'] ?? 'SiteCrew'}',
      avatar: (json['avatar'] ?? json['logo'] ?? json['profile_photo'])?.toString(),
    );
  }
}

class StoryItem {
  const StoryItem({
    required this.id,
    required this.name,
    this.companyId,
    this.mediaUrl,
    this.caption,
    this.avatar,
  });

  final int id;
  final int? companyId;
  final String? mediaUrl;
  final String? caption;
  final String name;
  final String? avatar;

  factory StoryItem.fromJson(Map<String, dynamic> json) {
    return StoryItem(
      id: asInt(json['id']),
      companyId: asIntOrNull(json['company_id']),
      mediaUrl: json['media_url']?.toString(),
      caption: json['caption']?.toString(),
      name: '${json['story_author_name'] ?? json['company_name'] ?? 'Story'}',
      avatar: (json['story_author_avatar'] ?? json['logo'])?.toString(),
    );
  }
}

class RateInsight {
  const RateInsight({required this.tradeName, this.hourly, this.day, this.sqm});

  final String tradeName;
  final double? hourly;
  final double? day;
  final double? sqm;

  factory RateInsight.fromJson(Map<String, dynamic> json) {
    return RateInsight(
      tradeName: '${json['trade_name'] ?? 'Trade'}',
      hourly: asDouble(json['hourly_rate']),
      day: asDouble(json['day_rate']),
      sqm: asDouble(json['sqm_rate']),
    );
  }
}

class TradeSuggestion {
  const TradeSuggestion({required this.id, required this.name, this.category});

  final int id;
  final String name;
  final String? category;

  factory TradeSuggestion.fromJson(Map<String, dynamic> json) {
    return TradeSuggestion(
      id: asInt(json['id']),
      name: '${json['name'] ?? ''}',
      category: json['category']?.toString(),
    );
  }
}

class FeedComment {
  const FeedComment({
    required this.id,
    required this.body,
    this.authorName,
    this.createdAt,
  });

  final int id;
  final String body;
  final String? authorName;
  final String? createdAt;

  factory FeedComment.fromJson(Map<String, dynamic> json) {
    return FeedComment(
      id: asInt(json['id']),
      body: '${json['body'] ?? ''}',
      authorName: json['author_name']?.toString(),
      createdAt: json['created_at']?.toString(),
    );
  }
}
