class CompanyAccount {
  const CompanyAccount({
    required this.id,
    required this.email,
    required this.name,
    required this.city,
    required this.headOffice,
    required this.description,
    required this.website,
    required this.plan,
    required this.verified,
    required this.trades,
    this.logoUrl,
  });

  final String id;
  final String email;
  final String name;
  final String city;
  final String headOffice;
  final String description;
  final String website;
  final String plan;
  final bool verified;
  final List<String> trades;
  final String? logoUrl;

  String get placeLine {
    final bits = <String>[
      if (city.isNotEmpty) city,
      if (verified) 'Verified' else _planLabel,
    ];
    return bits.join(' · ');
  }

  String get _planLabel => plan.toLowerCase() == 'pro' ? 'Pro' : 'Free';

  CompanyAccount copyWith({
    String? name,
    String? city,
    String? headOffice,
    String? description,
    String? website,
  }) {
    return CompanyAccount(
      id: id,
      email: email,
      name: name ?? this.name,
      city: city ?? this.city,
      headOffice: headOffice ?? this.headOffice,
      description: description ?? this.description,
      website: website ?? this.website,
      plan: plan,
      verified: verified,
      trades: trades,
      logoUrl: logoUrl,
    );
  }
}

class SiteJob {
  const SiteJob({
    required this.id,
    required this.title,
    required this.trade,
    required this.city,
    required this.rate,
    required this.status,
    required this.applicants,
    required this.workers,
    required this.duration,
    required this.description,
  });

  final String id;
  final String title;
  final String trade;
  final String city;
  final String rate;
  final String status;
  final int applicants;
  final int workers;
  final String duration;
  final String description;

  bool get isOpen => status == 'open';

  SiteJob copyWith({String? status, int? applicants}) {
    return SiteJob(
      id: id,
      title: title,
      trade: trade,
      city: city,
      rate: rate,
      status: status ?? this.status,
      applicants: applicants ?? this.applicants,
      workers: workers,
      duration: duration,
      description: description,
    );
  }
}

class Person {
  const Person({
    required this.id,
    required this.workerId,
    required this.name,
    required this.trade,
    required this.place,
    required this.jobId,
    required this.jobTitle,
    required this.availability,
    required this.score,
    required this.leader,
    required this.status,
    this.photo,
  });

  final String id;
  final String workerId;
  final String name;
  final String trade;
  final String place;
  final String jobId;
  final String jobTitle;
  final String availability;
  final int score;
  final bool leader;
  final String status;
  final String? photo;
}

class MailLine {
  const MailLine({required this.body, required this.mine, required this.when});

  final String body;
  final bool mine;
  final String when;
}

class MailThread {
  const MailThread({
    required this.id,
    required this.name,
    required this.preview,
    required this.when,
    required this.unread,
    required this.lines,
    this.photo,
  });

  final String id;
  final String name;
  final String preview;
  final String when;
  final int unread;
  final List<MailLine> lines;
  final String? photo;

  MailThread copyWith({String? preview, int? unread, List<MailLine>? lines}) {
    return MailThread(
      id: id,
      name: name,
      preview: preview ?? this.preview,
      when: when,
      unread: unread ?? this.unread,
      lines: lines ?? this.lines,
      photo: photo,
    );
  }
}

class DeskNote {
  const DeskNote({
    required this.id,
    required this.title,
    required this.body,
    required this.when,
    required this.unread,
  });

  final String id;
  final String title;
  final String body;
  final String when;
  final bool unread;
}

class SitePost {
  const SitePost({
    required this.id,
    required this.title,
    required this.caption,
    required this.place,
    required this.when,
    required this.likes,
    required this.comments,
    required this.tone,
    this.views = 0,
    this.saves = 0,
    this.postType = 'work_completed',
    this.projectSize = '',
    this.tags = const [],
    this.image,
  });

  final String id;
  final String title;
  final String caption;
  final String place;
  final String when;
  final int likes;
  final int comments;
  final int views;
  final int saves;
  final int tone;
  final String postType;
  final String projectSize;
  final List<String> tags;
  final String? image;

  int get reactions => likes;

  SitePost copyWith({
    String? title,
    String? caption,
    String? place,
    String? postType,
    String? projectSize,
    List<String>? tags,
    String? image,
  }) {
    return SitePost(
      id: id,
      title: title ?? this.title,
      caption: caption ?? this.caption,
      place: place ?? this.place,
      when: when,
      likes: likes,
      comments: comments,
      views: views,
      saves: saves,
      tone: tone,
      postType: postType ?? this.postType,
      projectSize: projectSize ?? this.projectSize,
      tags: tags ?? this.tags,
      image: image ?? this.image,
    );
  }
}

class SiteStory {
  const SiteStory({
    required this.id,
    required this.caption,
    required this.expires,
    required this.tone,
    this.image,
  });

  final String id;
  final String caption;
  final String expires;
  final int tone;
  final String? image;
}

class DeskData {
  const DeskData({
    required this.jobs,
    required this.waiting,
    required this.crew,
    required this.suggested,
    required this.threads,
    required this.notes,
    required this.posts,
    required this.stories,
  });

  final List<SiteJob> jobs;
  final List<Person> waiting;
  final List<Person> crew;
  final List<Person> suggested;
  final List<MailThread> threads;
  final List<DeskNote> notes;
  final List<SitePost> posts;
  final List<SiteStory> stories;

  int get openJobs => jobs.where((job) => job.isOpen).length;
  int get closedJobs => jobs.length - openJobs;
  int get positions => jobs.where((job) => job.isOpen).fold(0, (sum, job) => sum + job.workers);
  int get leads => crew.where((person) => person.leader).length;
  int get unreadMail => threads.fold(0, (sum, thread) => sum + (thread.unread > 0 ? 1 : 0));
  int get unreadNotes => notes.where((note) => note.unread).length;

  DeskData copyWith({
    List<SiteJob>? jobs,
    List<Person>? waiting,
    List<Person>? crew,
    List<Person>? suggested,
    List<MailThread>? threads,
    List<DeskNote>? notes,
    List<SitePost>? posts,
    List<SiteStory>? stories,
  }) {
    return DeskData(
      jobs: jobs ?? this.jobs,
      waiting: waiting ?? this.waiting,
      crew: crew ?? this.crew,
      suggested: suggested ?? this.suggested,
      threads: threads ?? this.threads,
      notes: notes ?? this.notes,
      posts: posts ?? this.posts,
      stories: stories ?? this.stories,
    );
  }
}
