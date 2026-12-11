import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'desk_demo.dart';
import 'desk_live.dart';
import 'models.dart';
import 'parse.dart';

class CompanySession extends ChangeNotifier {
  CompanySession({ApiClient? api}) : api = api ?? ApiClient();

  final ApiClient api;
  SharedPreferences? _prefs;
  Timer? _toastTimer;

  bool ready = false;
  bool preview = false;
  bool refreshing = false;
  String? token;
  String? toast;
  CompanyAccount? account;
  DeskData? desk;
  List<Person> found = const [];

  bool get signedIn => account != null && desk != null;

  Future<void> boot() async {
    _prefs ??= await SharedPreferences.getInstance();
    token = _prefs!.getString('sitecrewCompanyToken');
    api.token = token;
    if (token != null && token!.isNotEmpty) {
      try {
        await _loadAccount();
        desk = await LiveDesk.load(api, account!);
        found = List.of(desk!.suggested);
        preview = false;
      } catch (_) {
        await _clear();
      }
    }
    ready = true;
    notifyListeners();
  }

  Future<void> login({required String email, required String password}) async {
    final data = await api.post('/api/auth/login', body: {
      'email': email.trim(),
      'password': password,
    });
    final user = asMap(data['user']);
    if (user['role'] != 'company') {
      throw ApiException('This desk is for company accounts.');
    }
    token = asString(data['token']);
    if (token!.isEmpty) throw ApiException('Sign-in did not return a session.');
    api.token = token;
    await _prefs?.setString('sitecrewCompanyToken', token!);
    try {
      await _loadAccount();
      desk = await LiveDesk.load(api, account!);
      found = List.of(desk!.suggested);
      preview = false;
    } catch (error) {
      await _clear();
      rethrow;
    }
    notifyListeners();
  }

  Future<String> sendReset(String email) async {
    final data = await api.post('/api/auth/forgot-password', body: {'email': email.trim()});
    return asString(data['message'], fallback: 'If the account exists, the link is on its way.');
  }

  void enterPreview() {
    preview = true;
    token = null;
    api.token = null;
    account = demoAccount();
    desk = demoDesk();
    found = List.of(desk!.suggested);
    notifyListeners();
  }

  Future<void> reload() async {
    if (account == null) return;
    refreshing = true;
    notifyListeners();
    try {
      if (preview) {
        account = demoAccount();
        desk = demoDesk();
        found = List.of(desk!.suggested);
      } else {
        await _loadAccount();
        desk = await LiveDesk.load(api, account!);
        found = List.of(desk!.suggested);
      }
    } finally {
      refreshing = false;
      notifyListeners();
    }
  }

  Future<void> saveProfile({
    required String name,
    required String city,
    required String website,
    required String description,
  }) async {
    final current = account;
    if (current == null) return;
    final next = current.copyWith(name: name, city: city, website: website, description: description);
    account = next;
    notifyListeners();
    if (preview) {
      flash('Profile saved on this sample.');
      return;
    }
    try {
      await api.patch('/api/companies/me', body: {
        'companyName': name,
        'city': city,
        'website': website,
        'description': description,
      });
      flash('Profile saved.');
    } catch (error) {
      account = current;
      flash(friendlyError(error));
      notifyListeners();
    }
  }

  Future<bool> decide(Person person, String status) async {
    final current = desk;
    if (current == null) return false;
    final waiting = current.waiting.where((item) => item.id != person.id).toList();
    var crew = current.crew;
    if (status == 'accepted' && crew.every((item) => item.workerId != person.workerId)) {
      crew = [
        Person(
          id: person.workerId,
          workerId: person.workerId,
          name: person.name,
          trade: person.trade,
          place: person.place,
          jobId: person.jobId,
          jobTitle: person.jobTitle,
          availability: 'On the team',
          score: person.score,
          photo: person.photo,
          leader: false,
          status: 'accepted',
        ),
        ...crew,
      ];
    }
    final jobs = current.jobs.map((job) {
      if (job.id != person.jobId) return job;
      final nextCount = job.applicants - 1;
      return job.copyWith(applicants: nextCount < 0 ? 0 : nextCount);
    }).toList();
    desk = current.copyWith(waiting: waiting, crew: crew, jobs: jobs);
    notifyListeners();

    if (!preview) {
      try {
        await api.patch('/api/applications/${person.id}/status', body: {'status': status});
      } catch (error) {
        desk = current;
        flash(friendlyError(error));
        notifyListeners();
        return false;
      }
    }
    flash(status == 'accepted' ? '${person.name} is on the team.' : '${person.name} was passed.');
    return true;
  }

  Future<void> postJob({
    required String title,
    required String trade,
    required String city,
    required String rate,
    required String description,
  }) async {
    final current = desk;
    if (current == null) return;
    if (!preview) {
      final created = await api.post('/api/jobs', body: {
        'title': title,
        'description': description,
        'city': city,
        'tradeRequired': trade,
        'rate': rate,
        'workersRequired': 1,
        'status': 'open',
      });
      final job = asMap(created['job']);
      final siteJob = SiteJob(
        id: asString(job['id'], fallback: '${DateTime.now().millisecondsSinceEpoch}'),
        title: asString(job['title'], fallback: title),
        trade: asString(job['trade_required'], fallback: trade),
        city: asString(job['city'], fallback: city),
        rate: asString(job['rate'], fallback: rate),
        status: 'open',
        applicants: 0,
        workers: asInt(job['workers_required']) == 0 ? 1 : asInt(job['workers_required']),
        duration: '',
        description: description,
      );
      desk = current.copyWith(jobs: [siteJob, ...current.jobs]);
    } else {
      desk = current.copyWith(jobs: [
        SiteJob(
          id: 'local-${DateTime.now().millisecondsSinceEpoch}',
          title: title,
          trade: trade,
          city: city,
          rate: rate.isEmpty ? 'Rate not set' : rate,
          status: 'open',
          applicants: 0,
          workers: 1,
          duration: '',
          description: description,
        ),
        ...current.jobs,
      ]);
    }
    flash('Job is on the board.');
    notifyListeners();
  }

  Future<void> toggleJob(SiteJob job) async {
    final current = desk;
    if (current == null) return;
    final nextStatus = job.isOpen ? 'closed' : 'open';
    desk = current.copyWith(
      jobs: current.jobs.map((item) => item.id == job.id ? item.copyWith(status: nextStatus) : item).toList(),
    );
    notifyListeners();
    if (preview) {
      flash(nextStatus == 'open' ? 'Job reopened.' : 'Job closed.');
      return;
    }
    try {
      await api.patch('/api/jobs/${job.id}', body: {'status': nextStatus});
      flash(nextStatus == 'open' ? 'Job reopened.' : 'Job closed.');
    } catch (error) {
      desk = current;
      flash(friendlyError(error));
      notifyListeners();
    }
  }

  Future<void> searchPeople({required String trade, required String city}) async {
    final current = desk;
    if (current == null) return;
    if (trade.trim().isEmpty && city.trim().isEmpty) {
      found = List.of(current.suggested);
      notifyListeners();
      return;
    }
    if (preview) {
      found = current.suggested.where((person) {
        final tradeOk = trade.trim().isEmpty || person.trade.toLowerCase().contains(trade.trim().toLowerCase());
        final cityOk = city.trim().isEmpty || person.place.toLowerCase().contains(city.trim().toLowerCase());
        return tradeOk && cityOk;
      }).toList();
      notifyListeners();
      return;
    }
    found = await LiveDesk.search(api, trade: trade, city: city);
    notifyListeners();
  }

  Future<void> invite(Person person, SiteJob job) async {
    if (desk == null) return;
    if (!job.isOpen) {
      flash('That job is not open.');
      return;
    }

    var applicationId = 'local-${person.workerId}-${job.id}';
    if (!preview) {
      final workerId = int.tryParse(person.workerId);
      if (workerId == null) {
        flash('This profile cannot be invited yet.');
        return;
      }
      final data = await api.post('/api/jobs/${job.id}/invite', body: {'workerId': workerId});
      final application = asMap(data['application']);
      if (asString(application['status']) == 'accepted') {
        flash('${person.name} is already on that job.');
        return;
      }
      applicationId = asString(application['id'], fallback: applicationId);
    }

    final current = desk;
    if (current == null) return;
    final alreadyWaiting = current.waiting.any((item) => item.workerId == person.workerId && item.jobId == job.id);
    if (!alreadyWaiting) {
      desk = current.copyWith(
        waiting: [
          Person(
            id: applicationId,
            workerId: person.workerId,
            name: person.name,
            trade: person.trade,
            place: person.place,
            jobId: job.id,
            jobTitle: job.title,
            availability: person.availability,
            score: person.score,
            photo: person.photo,
            leader: false,
            status: 'pending',
          ),
          ...current.waiting,
        ],
        jobs: current.jobs.map((item) {
          if (item.id != job.id) return item;
          return item.copyWith(applicants: item.applicants + 1);
        }).toList(),
      );
      notifyListeners();
    }
    flash('Offer sent to ${person.name}.');
  }

  Future<String?> startMessage(Person person) async {
    final current = desk;
    final company = account;
    if (current == null || company == null) return null;

    late final String id;
    if (preview) {
      final existing = current.threads.where((thread) => thread.name == person.name);
      if (existing.isNotEmpty) return existing.first.id;
      id = 'local-${person.workerId}';
    } else {
      final workerId = int.tryParse(person.workerId);
      final companyId = int.tryParse(company.id);
      if (workerId == null || companyId == null) {
        flash('This profile cannot be messaged yet.');
        return null;
      }
      final data = await api.post('/api/conversations', body: {
        'workerId': workerId,
        'companyId': companyId,
      });
      id = asString(asMap(data['conversation'])['id']);
      if (id.isEmpty) {
        flash('Could not open the conversation.');
        return null;
      }
    }

    if (current.threads.every((thread) => thread.id != id)) {
      desk = current.copyWith(threads: [
        MailThread(
          id: id,
          name: person.name,
          preview: 'New conversation',
          when: 'Now',
          unread: 0,
          photo: person.photo,
          lines: const [],
        ),
        ...current.threads,
      ]);
      notifyListeners();
    }
    return id;
  }

  Future<void> publishPost({
    required String postType,
    required String title,
    required String caption,
    String location = '',
    String projectSize = '',
    List<String> tags = const [],
    List<String> photos = const [],
  }) async {
    final current = desk;
    final company = account;
    if (current == null || company == null) return;

    if (preview) {
      desk = current.copyWith(posts: [
        SitePost(
          id: 'local-${DateTime.now().millisecondsSinceEpoch}',
          title: title,
          caption: caption,
          place: location.trim().isEmpty ? company.city : location.trim(),
          when: 'Now',
          likes: 0,
          comments: 0,
          tone: current.posts.length % 3,
          postType: postType,
          projectSize: projectSize.trim(),
          tags: tags,
        ),
        ...current.posts,
      ]);
      notifyListeners();
      flash('Portfolio item published.');
      return;
    }

    var mediaUrls = const <String>[];
    if (photos.isNotEmpty) {
      final uploaded = await api.upload('/api/feed/posts/upload', field: 'media', filePaths: photos);
      mediaUrls = asStrings(uploaded['mediaUrls']);
    }

    final data = await api.post('/api/feed/posts', body: {
      'postType': postType,
      'title': title,
      'caption': caption,
      'tags': tags,
      'mediaUrls': mediaUrls,
      if (location.trim().isNotEmpty) 'location': location.trim(),
      if (projectSize.trim().isNotEmpty) 'projectSize': projectSize.trim(),
    });
    final post = asMap(data['post']);
    final note = asString(asMap(data['moderation'])['message'], fallback: 'Portfolio item published.');
    desk = current.copyWith(posts: [
      SitePost(
        id: asString(post['id'], fallback: 'post-${DateTime.now().millisecondsSinceEpoch}'),
        title: asString(post['title'], fallback: title),
        caption: asString(post['caption'], fallback: caption),
        place: asString(post['location'], fallback: location.trim().isEmpty ? company.city : location.trim()),
        when: 'Now',
        likes: asInt(post['like_count']),
        comments: asInt(post['comment_count']),
        views: asInt(post['view_count']),
        saves: asInt(post['save_count']),
        tone: 0,
        postType: asString(post['post_type'], fallback: postType),
        projectSize: asString(post['project_size'], fallback: projectSize.trim()),
        tags: asStrings(post['tags']).isEmpty ? tags : asStrings(post['tags']),
        image: firstMedia(post['media_urls']),
      ),
      ...current.posts,
    ]);
    notifyListeners();
    flash(note.isEmpty ? 'Portfolio item published.' : note);
  }

  Future<void> updatePost({
    required SitePost existing,
    required String postType,
    required String title,
    required String caption,
    String location = '',
    String projectSize = '',
    List<String> tags = const [],
    List<String> photos = const [],
  }) async {
    final current = desk;
    final company = account;
    if (current == null || company == null) return;
    final place = location.trim().isEmpty ? existing.place : location.trim();

    if (preview) {
      desk = current.copyWith(
        posts: current.posts.map((item) {
          if (item.id != existing.id) return item;
          return item.copyWith(
            title: title,
            caption: caption,
            place: place,
            postType: postType,
            projectSize: projectSize.trim(),
            tags: tags,
          );
        }).toList(),
      );
      notifyListeners();
      flash('Portfolio item updated.');
      return;
    }

    var mediaUrls = const <String>[];
    if (photos.isNotEmpty) {
      final uploaded = await api.upload('/api/feed/posts/upload', field: 'media', filePaths: photos);
      mediaUrls = asStrings(uploaded['mediaUrls']);
    }

    final data = await api.patch('/api/feed/posts/${existing.id}', body: {
      'postType': postType,
      'title': title,
      'caption': caption,
      'tags': tags,
      if (mediaUrls.isNotEmpty) 'mediaUrls': mediaUrls,
      if (location.trim().isNotEmpty) 'location': location.trim(),
      if (projectSize.trim().isNotEmpty) 'projectSize': projectSize.trim(),
    });
    final post = asMap(data['post']);
    final note = asString(asMap(data['moderation'])['message'], fallback: 'Portfolio item updated.');
    final image = mediaUrls.isEmpty ? existing.image : firstMedia(post['media_urls']);
    desk = current.copyWith(
      posts: current.posts.map((item) {
        if (item.id != existing.id) return item;
        return item.copyWith(
          title: asString(post['title'], fallback: title),
          caption: asString(post['caption'], fallback: caption),
          place: asString(post['location'], fallback: place.isEmpty ? company.city : place),
          postType: asString(post['post_type'], fallback: postType),
          projectSize: asString(post['project_size'], fallback: projectSize.trim()),
          tags: asStrings(post['tags']).isEmpty ? tags : asStrings(post['tags']),
          image: image,
        );
      }).toList(),
    );
    notifyListeners();
    flash(note.isEmpty ? 'Portfolio item updated.' : note);
  }

  Future<void> deletePost(SitePost post) async {
    final current = desk;
    if (current == null) return;
    if (!preview) {
      await api.delete('/api/feed/posts/${post.id}');
    }
    desk = current.copyWith(posts: current.posts.where((item) => item.id != post.id).toList());
    notifyListeners();
    flash('Portfolio item deleted.');
  }

  Future<void> openThread(MailThread thread) async {
    final current = desk;
    if (current == null) return;
    var lines = thread.lines;
    if (!preview) {
      lines = await LiveDesk.messages(api, thread.id, account?.id ?? '');
    }
    desk = current.copyWith(
      threads: current.threads.map((item) {
        if (item.id != thread.id) return item;
        return item.copyWith(lines: lines, unread: 0);
      }).toList(),
    );
    notifyListeners();
  }

  Future<void> reply(MailThread thread, String body) async {
    final current = desk;
    final text = body.trim();
    if (current == null || text.isEmpty) return;
    if (!preview) {
      await api.post('/api/conversations/${thread.id}/messages', body: {'body': text});
    }
    final line = MailLine(body: text, mine: true, when: 'Now');
    desk = current.copyWith(
      threads: current.threads.map((item) {
        if (item.id != thread.id) return item;
        return item.copyWith(lines: [...item.lines, line], preview: text, unread: 0);
      }).toList(),
    );
    notifyListeners();
  }

  Future<void> logout() async {
    if (!preview && token != null) {
      try {
        await api.post('/api/auth/logout');
      } catch (_) {}
    }
    await _clear();
    notifyListeners();
  }

  void flash(String message) {
    toast = message;
    notifyListeners();
    _toastTimer?.cancel();
    _toastTimer = Timer(const Duration(milliseconds: 2300), () {
      toast = null;
      notifyListeners();
    });
  }

  Future<void> _loadAccount() async {
    final data = await api.get('/api/auth/me');
    final user = asMap(data['user']);
    if (user['role'] != 'company') {
      throw ApiException('This account is not a company.');
    }
    final profile = asMap(data['profile']);
    if (profile.isEmpty) throw ApiException('Company profile is missing.');
    account = CompanyAccount(
      id: asString(user['id']),
      email: asString(user['email']),
      name: asString(profile['company_name'], fallback: 'Your company'),
      city: asString(profile['city']),
      headOffice: asString(profile['head_office']),
      description: asString(profile['description'], fallback: 'Company profile pending.'),
      website: asString(profile['website']),
      plan: asString(profile['plan'], fallback: 'free'),
      verified: profile['verification_status'] == 'approved',
      trades: asStrings(profile['trades']),
      logoUrl: resolveMedia(asString(profile['logo'])),
    );
  }

  Future<void> _clear() async {
    token = null;
    account = null;
    desk = null;
    found = const [];
    preview = false;
    toast = null;
    api.token = null;
    await _prefs?.remove('sitecrewCompanyToken');
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    super.dispose();
  }
}

class SessionScope extends InheritedNotifier<CompanySession> {
  const SessionScope({required CompanySession session, required super.child, super.key}) : super(notifier: session);

  static CompanySession of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<SessionScope>();
    assert(scope != null, 'SessionScope is missing');
    return scope!.notifier!;
  }
}
