import 'api.dart';
import 'models.dart';
import 'parse.dart';

class LiveDesk {
  static Future<DeskData> load(ApiClient api, CompanyAccount company) async {
    final jobsPayload = await api.get('/api/jobs', query: {'status': ''});
    final rawJobs = asList(jobsPayload['jobs'])
        .map(asMap)
        .where((job) => sameId(job['company_id'], company.id))
        .toList();

    final applicationGroups = await Future.wait(rawJobs.map((job) async {
      try {
        final payload = await api.get('/api/jobs/${job['id']}/applications');
        return asList(payload['applications']).map(asMap).toList();
      } catch (_) {
        return <Map<String, dynamic>>[];
      }
    }));

    final jobs = <SiteJob>[];
    final waiting = <Person>[];
    final hired = <Person>[];

    for (var index = 0; index < rawJobs.length; index++) {
      final job = rawJobs[index];
      final applications = applicationGroups[index].where((item) => item['status'] != 'unhired').toList();
      final active = applications.where((item) => item['status'] != 'withdrawn').length;
      jobs.add(SiteJob(
        id: asString(job['id']),
        title: asString(job['title'], fallback: 'Untitled job'),
        trade: asString(job['trade_required'], fallback: 'Trade'),
        city: asString(job['city'], fallback: asString(job['postcode'], fallback: 'Location not set')),
        rate: asString(job['rate'], fallback: 'Rate not set'),
        status: asString(job['status'], fallback: 'open'),
        applicants: active,
        workers: asInt(job['workers_required']) == 0 ? 1 : asInt(job['workers_required']),
        duration: asString(job['duration']),
        description: asString(job['description']),
      ));

      for (final application in applications) {
        final person = _personFromApplication(job, application);
        if (person.status == 'pending') waiting.add(person);
        if (person.status == 'accepted') hired.add(person);
      }
    }

    final crew = await _crew(api, hired);
    final suggested = await _suggested(api, jobs);
    final threads = await _threads(api);
    final notes = await _notes(api);
    final studio = await _studio(api, company);

    return DeskData(
      jobs: jobs,
      waiting: waiting,
      crew: crew,
      suggested: suggested,
      threads: threads,
      notes: notes,
      posts: studio.$1,
      stories: studio.$2,
    );
  }

  static Future<List<Person>> search(ApiClient api, {String trade = '', String city = ''}) async {
    final payload = await api.get('/api/workers/search', query: {
      if (trade.trim().isNotEmpty) 'trade': trade.trim(),
      if (city.trim().isNotEmpty) 'location': city.trim(),
    });
    return asList(payload['workers']).map(asMap).map(_personFromWorker).take(12).toList();
  }

  static Future<List<MailLine>> messages(ApiClient api, String threadId, String companyId) async {
    final payload = await api.get('/api/conversations/$threadId/messages');
    return asList(payload['messages']).map(asMap).map((message) {
      return MailLine(
        body: asString(message['body']),
        mine: sameId(message['sender_id'], companyId),
        when: timeAgo(message['created_at']),
      );
    }).toList();
  }

  static Person _personFromApplication(Map<String, dynamic> job, Map<String, dynamic> application) {
    final trades = asStrings(application['trades']);
    return Person(
      id: asString(application['id']),
      workerId: asString(application['worker_id']),
      name: asString(application['full_name'], fallback: 'Worker'),
      trade: trades.isEmpty ? 'Trade not set' : trades.first,
      place: asString(application['city'], fallback: asString(job['city'])),
      jobId: asString(job['id']),
      jobTitle: asString(job['title'], fallback: 'Job'),
      availability: asString(application['availability_status'], fallback: 'Availability not set'),
      score: asInt(asMap(application['match'])['score']),
      photo: resolveMedia(asString(application['profile_photo'])),
      leader: false,
      status: asString(application['status'], fallback: 'pending'),
    );
  }

  static Person _personFromWorker(Map<String, dynamic> worker) {
    final trades = asStrings(worker['trades']);
    final score = asInt(worker['match_score']);
    return Person(
      id: asString(worker['user_id']),
      workerId: asString(worker['user_id']),
      name: asString(worker['full_name'], fallback: 'Worker'),
      trade: trades.isEmpty ? 'Trade not set' : trades.first,
      place: asString(worker['city'], fallback: asString(worker['postcode'], fallback: 'Location not set')),
      jobId: '',
      jobTitle: 'Open to offers',
      availability: asString(worker['availability_status'], fallback: 'Availability not set'),
      score: score,
      photo: resolveMedia(asString(worker['profile_photo'])),
      leader: false,
      status: 'suggested',
    );
  }

  static Future<List<Person>> _crew(ApiClient api, List<Person> hired) async {
    final byWorker = <String, Person>{};
    try {
      final payload = await api.get('/api/companies/team');
      for (final raw in asList(payload['members']).map(asMap)) {
        final trades = asStrings(raw['trades']);
        final leader = asBool(raw['can_post_jobs']) || asBool(raw['can_post_company_posts']);
        final person = Person(
          id: asString(raw['worker_id']),
          workerId: asString(raw['worker_id']),
          name: asString(raw['full_name'], fallback: 'Worker'),
          trade: trades.isEmpty ? 'Trade not set' : trades.join(', '),
          place: asString(raw['city'], fallback: 'Location not set'),
          jobId: '',
          jobTitle: asString(raw['occupation'], fallback: 'On the team'),
          availability: asString(raw['availability_status'], fallback: 'On the team'),
          score: 0,
          photo: resolveMedia(asString(raw['profile_photo'])),
          leader: leader,
          status: 'accepted',
        );
        byWorker[person.workerId] = person;
      }
    } catch (_) {}

    for (final person in hired) {
      byWorker.putIfAbsent(person.workerId, () => person);
    }
    final crew = byWorker.values.toList();
    crew.sort((a, b) {
      if (a.leader == b.leader) return a.name.compareTo(b.name);
      return a.leader ? -1 : 1;
    });
    return crew;
  }

  static Future<List<Person>> _suggested(ApiClient api, List<SiteJob> jobs) async {
    final open = jobs.where((job) => job.isOpen);
    if (open.isEmpty) return const [];
    try {
      final payload = await api.get('/api/jobs/${open.first.id}/matches');
      return asList(payload['matches']).map(asMap).map((item) {
        final worker = asMap(item['worker']);
        final person = _personFromWorker(worker);
        final score = asInt(asMap(item['match'])['score']);
        return Person(
          id: person.id,
          workerId: person.workerId,
          name: person.name,
          trade: person.trade,
          place: person.place,
          jobId: open.first.id,
          jobTitle: open.first.title,
          availability: person.availability,
          score: score,
          photo: person.photo,
          leader: false,
          status: 'suggested',
        );
      }).where((person) => person.score > 0).take(8).toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<List<MailThread>> _threads(ApiClient api) async {
    try {
      final payload = await api.get('/api/conversations');
      return asList(payload['conversations']).map(asMap).map((thread) {
        final name = asString(
          thread['worker_name'],
          fallback: asString(thread['direct_worker_name'], fallback: 'Conversation'),
        );
        return MailThread(
          id: asString(thread['id']),
          name: name,
          preview: asString(thread['job_title'], fallback: 'Open the thread'),
          when: timeAgo(thread['updated_at'] ?? thread['created_at']),
          unread: asInt(thread['unread_count']) > 0 ? 1 : 0,
          photo: resolveMedia(asString(thread['worker_photo'])),
          lines: const [],
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<List<DeskNote>> _notes(ApiClient api) async {
    try {
      final payload = await api.get('/api/notifications');
      return asList(payload['notifications']).map(asMap).take(12).map((note) {
        return DeskNote(
          id: asString(note['id']),
          title: asString(note['title'], fallback: 'Update'),
          body: asString(note['body']),
          when: timeAgo(note['created_at']),
          unread: note['read_at'] == null,
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<(List<SitePost>, List<SiteStory>)> _studio(ApiClient api, CompanyAccount company) async {
    var posts = <SitePost>[];
    var stories = <SiteStory>[];
    try {
      final payload = await api.get('/api/feed', query: {'authorId': company.id});
      posts = asList(payload['posts']).map(asMap).take(40).toList().asMap().entries.map((entry) {
        final post = entry.value;
        return SitePost(
          id: asString(post['id']),
          title: asString(post['title'], fallback: 'Site update'),
          caption: asString(post['caption']),
          place: asString(post['location'], fallback: company.city),
          when: timeAgo(post['created_at']),
          likes: asInt(post['like_count']),
          comments: asInt(post['comment_count']),
          views: asInt(post['view_count'] ?? post['views_total']),
          saves: asInt(post['save_count'] ?? post['saves_total']),
          tone: entry.key % 3,
          postType: asString(post['post_type'], fallback: 'work_completed'),
          projectSize: asString(post['project_size']),
          tags: asStrings(post['tags']),
          image: firstMedia(post['media_urls']),
        );
      }).toList();
    } catch (_) {}

    try {
      final payload = await api.get('/api/stories/mine');
      stories = asList(payload['stories']).map(asMap).take(8).toList().asMap().entries.map((entry) {
        final story = entry.value;
        return SiteStory(
          id: asString(story['id']),
          caption: asString(story['caption'], fallback: 'Site story'),
          expires: timeAgo(story['expires_at']).isEmpty ? 'Live' : 'Until ${timeAgo(story['expires_at'])}',
          tone: entry.key % 3,
          image: resolveMedia(asString(story['media_url'])),
        );
      }).toList();
    } catch (_) {}

    return (posts, stories);
  }
}
