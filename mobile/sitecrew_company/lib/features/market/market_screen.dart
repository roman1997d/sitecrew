import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/parse.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/ui.dart';

class MarketScreen extends StatefulWidget {
  const MarketScreen({super.key});

  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends State<MarketScreen> {
  _Insights? _insights;
  String? _error;
  var _loading = false;
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _load();
  }

  Future<void> _load() async {
    final session = SessionScope.of(context);
    if (session.preview) {
      setState(() => _insights = _Insights.sample());
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await session.api.get('/api/market/company-insights');
      if (!mounted) return;
      setState(() {
        _insights = _Insights.fromJson(asMap(data['insights']));
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = friendlyError(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final insights = _insights;
    return Scaffold(
      backgroundColor: Palette.paper,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
          physics: const BouncingScrollPhysics(),
          children: [
            Row(
              children: [
                Pressable(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: Palette.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: Palette.line)),
                    child: const Icon(Icons.arrow_back_rounded, size: 20, color: Palette.ink),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Market statistic', style: AppType.text(12, Palette.mute, weight: FontWeight.w600)),
                      Text('Live SiteCrew hiring demand', style: AppType.display(22, Palette.ink)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              insights == null
                  ? 'Real platform signals from job search, applications, and open roles.'
                  : insights.updatedLine,
              style: AppType.text(13, Palette.mute),
            ),
            const SizedBox(height: 16),
            if (_loading)
              const Padding(
                padding: EdgeInsets.only(top: 24),
                child: Center(child: CircularProgressIndicator(strokeWidth: 2, color: Palette.copper)),
              )
            else if (_error != null)
              EmptyNote(title: 'Market is quiet', body: _error!)
            else if (insights != null) ...[
              _card('Most searched jobs', 'What workers type into SiteCrew search', _Bars(items: insights.jobs, color: Palette.night)),
              _card('Hot trades', 'Trades searched and applied for most', _Bars(items: insights.trades, color: Palette.copper)),
              _card('Search cities', 'Where people look for work', _Bars(items: insights.cities, color: Palette.moss)),
              _card('Rates that attract', 'Pay bands getting the most applications', _Bars(items: insights.rates, color: Palette.copper)),
              _card('Demand vs open jobs', 'Worker interest compared with live vacancies', _Compare(rows: insights.compare)),
              _card('Worker supply', 'Trades most common among active workers', _Chips(items: insights.workerTrades)),
              _card('Worker cities', 'Cities most common among active workers', _Chips(items: insights.workerCities)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _card(String kicker, String title, Widget child) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SoftCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(kicker, style: AppType.text(12, Palette.copper, weight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text(title, style: AppType.text(16, Palette.ink, weight: FontWeight.w600)),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _Rank {
  const _Rank({required this.label, required this.share, required this.intensity});

  final String label;
  final double share;
  final double intensity;

  static _Rank fromJson(dynamic raw) {
    final item = asMap(raw);
    return _Rank(
      label: asString(item['label'], fallback: '—'),
      share: _num(item['share']),
      intensity: _num(item['intensity']) == 0 ? _num(item['share']) : _num(item['intensity']),
    );
  }
}

class _CompareRow {
  const _CompareRow({
    required this.label,
    required this.demand,
    required this.supply,
    required this.demandShare,
    required this.supplyShare,
  });

  final String label;
  final double demand;
  final double supply;
  final double demandShare;
  final double supplyShare;
}

class _Insights {
  const _Insights({
    required this.updatedLine,
    required this.jobs,
    required this.trades,
    required this.cities,
    required this.rates,
    required this.compare,
    required this.workerTrades,
    required this.workerCities,
  });

  final String updatedLine;
  final List<_Rank> jobs;
  final List<_Rank> trades;
  final List<_Rank> cities;
  final List<_Rank> rates;
  final List<_CompareRow> compare;
  final List<_Rank> workerTrades;
  final List<_Rank> workerCities;

  factory _Insights.fromJson(Map<String, dynamic> json) {
    final summary = asMap(json['summary']);
    final source = summary['searchCoverage'] == 'search_engine'
        ? 'From SiteCrew job-search patterns'
        : 'From SiteCrew hiring demand patterns (search log warming up)';
    final generated = asString(json['generatedAt']);
    final when = generated.isEmpty ? 'just now' : generated.replaceFirst('T', ' ').split('.').first;
    return _Insights(
      updatedLine: '$source. Last refreshed $when. Updates daily.',
      jobs: _ranks(json['mostSearchedJobs']),
      trades: _ranks(json['mostSearchedTrades']),
      cities: _ranks(json['searchCities']),
      rates: _ranks(json['attractingRates']),
      compare: asList(json['demandVsSupply']).map(asMap).map((row) {
        return _CompareRow(
          label: asString(row['label'], fallback: '—'),
          demand: _num(row['demand']),
          supply: _num(row['supply']),
          demandShare: _num(row['demandShare']),
          supplyShare: _num(row['supplyShare']),
        );
      }).toList(),
      workerTrades: _ranks(json['workerTrades']),
      workerCities: _ranks(json['workerCities']),
    );
  }

  static _Insights sample() {
    _Rank rank(String label, double share) => _Rank(label: label, share: share, intensity: share);
    return _Insights(
      updatedLine: 'Sample demand from the preview desk. Live numbers load after you sign in.',
      jobs: [rank('Electrician', 28), rank('Carpenter', 22), rank('Dryliner', 18), rank('Plumber', 14)],
      trades: [rank('Electrical', 31), rank('Carpentry', 24), rank('Drylining', 19), rank('Plumbing', 12)],
      cities: [rank('Chelsea', 26), rank('Canary Wharf', 21), rank('Hackney', 17), rank('Isle of Dogs', 11)],
      rates: [rank('£220–260 / day', 34), rank('£180–220 / day', 27), rank('£260–300 / day', 18)],
      compare: const [
        _CompareRow(label: 'Electrician', demand: 34, supply: 18, demandShare: 34, supplyShare: 18),
        _CompareRow(label: 'Carpenter', demand: 22, supply: 26, demandShare: 22, supplyShare: 26),
        _CompareRow(label: 'Dryliner', demand: 19, supply: 11, demandShare: 19, supplyShare: 11),
      ],
      workerTrades: [rank('Carpenter', 24), rank('Electrician', 21), rank('Labourer', 16)],
      workerCities: [rank('Hackney', 18), rank('Chelsea', 14), rank('Stratford', 12)],
    );
  }
}

List<_Rank> _ranks(dynamic raw) => asList(raw).map(_Rank.fromJson).toList();

double _num(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse('${value ?? ''}') ?? 0;
}

class _Bars extends StatelessWidget {
  const _Bars({required this.items, required this.color});

  final List<_Rank> items;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Text('Not enough SiteCrew activity in this window yet.', style: AppType.text(13, Palette.mute));
    }
    return Column(
      children: [
        for (final item in items.take(8)) ...[
          Row(
            children: [
              Expanded(child: Text(item.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.text(14, Palette.ink, weight: FontWeight.w600))),
              Text('${item.share.round()}% of demand', style: AppType.text(12, Palette.mute)),
            ],
          ),
          const SizedBox(height: 6),
          _Fill(fraction: (item.intensity / 100).clamp(0.06, 1), color: color),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _Compare extends StatelessWidget {
  const _Compare({required this.rows});

  final List<_CompareRow> rows;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return Text('Demand vs supply will appear as searches and applications accumulate.', style: AppType.text(13, Palette.mute));
    }
    final maxValue = rows.fold<double>(1, (max, row) => [max, row.demand, row.supply].reduce((a, b) => a > b ? a : b));
    return Column(
      children: [
        for (final row in rows.take(8)) ...[
          Text(row.label, style: AppType.text(14, Palette.ink, weight: FontWeight.w600)),
          Text('Demand ${row.demandShare.round()}%  ·  Supply ${row.supplyShare.round()}%', style: AppType.text(12, Palette.mute)),
          const SizedBox(height: 6),
          _dual('Demand', row.demand / maxValue, Palette.copper),
          const SizedBox(height: 6),
          _dual('Supply', row.supply / maxValue, Palette.moss),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _dual(String label, double fraction, Color color) {
    return Row(
      children: [
        SizedBox(width: 58, child: Text(label, style: AppType.text(12, Palette.mute))),
        Expanded(child: _Fill(fraction: fraction.clamp(0.04, 1), color: color)),
      ],
    );
  }
}

class _Chips extends StatelessWidget {
  const _Chips({required this.items});

  final List<_Rank> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Text('No worker supply signal yet.', style: AppType.text(13, Palette.mute));
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final item in items.take(10))
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: Palette.paper, borderRadius: BorderRadius.circular(999)),
            child: Text('${item.label}  ${item.share.round()}%', style: AppType.text(13, Palette.ink, weight: FontWeight.w600)),
          ),
      ],
    );
  }
}

class _Fill extends StatelessWidget {
  const _Fill({required this.fraction, required this.color});

  final double fraction;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 7,
      decoration: BoxDecoration(color: Palette.paperDeep, borderRadius: BorderRadius.circular(99)),
      child: Align(
        alignment: Alignment.centerLeft,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: fraction),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
          builder: (context, value, child) {
            if (value <= 0) return const SizedBox(height: 7);
            return FractionallySizedBox(widthFactor: value.clamp(0.01, 1), child: child);
          },
          child: Container(
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(99)),
          ),
        ),
      ),
    );
  }
}
