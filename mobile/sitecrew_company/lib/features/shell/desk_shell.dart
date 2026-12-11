import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/models.dart';
import '../../core/parse.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/ui.dart';
import '../crew/crew_page.dart';
import '../home/home_page.dart';
import '../inbox/inbox_page.dart';
import '../jobs/jobs_page.dart';
import '../market/market_screen.dart';
import '../studio/studio_page.dart';
import '../sheets.dart';

class DeskJump extends InheritedWidget {
  const DeskJump({required this.go, required super.child, super.key});

  final void Function(int section, {int? crewTab}) go;

  static DeskJump of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<DeskJump>();
    assert(scope != null, 'DeskJump is missing');
    return scope!;
  }

  @override
  bool updateShouldNotify(DeskJump oldWidget) => false;
}

class DeskShell extends StatefulWidget {
  const DeskShell({super.key});

  @override
  State<DeskShell> createState() => _DeskShellState();
}

class _DeskShellState extends State<DeskShell> {
  late final PageController _pages = PageController();
  double _page = 0;
  int _latched = 0;
  int _crewTab = 0;

  @override
  void initState() {
    super.initState();
    _pages.addListener(() {
      final page = _pages.page;
      if (page == null || !mounted) return;
      final next = page.round();
      if ((page - next).abs() < 0.04 && next != _latched) {
        _latched = next;
        HapticFeedback.selectionClick();
      }
      setState(() => _page = page);
    });
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int index, {int? crewTab}) {
    if (crewTab != null) setState(() => _crewTab = crewTab);
    _pages.animateToPage(index, duration: const Duration(milliseconds: 460), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final account = session.account;
    final desk = session.desk;
    if (account == null || desk == null) return const SizedBox.shrink();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: DeskJump(
        go: _go,
        child: Scaffold(
          backgroundColor: Palette.paper,
          body: Stack(
            children: [
              Column(
                children: [
                  _Mast(account: account, notes: desk.unreadNotes),
                  if (session.preview) const _SampleRibbon(),
                  Expanded(
                    child: PageView(
                      controller: _pages,
                      physics: const BouncingScrollPhysics(),
                      children: [
                        const HomePage(),
                        const JobsPage(),
                        CrewPage(
                          tab: _crewTab,
                          onTab: (value) => setState(() => _crewTab = value),
                        ),
                        const InboxPage(),
                        const StudioPage(),
                      ],
                    ),
                  ),
                  _Rail(page: _page, controller: _pages),
                ],
              ),
              Positioned(
                left: 22,
                right: 22,
                bottom: 18 + MediaQuery.paddingOf(context).bottom + 78,
                child: IgnorePointer(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 280),
                    switchInCurve: Curves.easeOutCubic,
                    transitionBuilder: (child, animation) {
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero).animate(animation),
                          child: child,
                        ),
                      );
                    },
                    child: session.toast == null
                        ? const SizedBox.shrink(key: ValueKey('quiet'))
                        : _Toast(key: ValueKey(session.toast), message: session.toast!),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Mast extends StatelessWidget {
  const _Mast({required this.account, required this.notes});

  final CompanyAccount account;
  final int notes;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Palette.night,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 12, 14),
          child: Row(
            children: [
              Pressable(
                onTap: () => showAccountSheet(context),
                child: BrandMark(size: 44, onDark: true, label: initialsOf(account.name)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(account.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.display(20, Colors.white)),
                    const SizedBox(height: 2),
                    Text(
                      account.placeLine,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.text(13, Colors.white70),
                    ),
                  ],
                ),
              ),
              Semantics(
                button: true,
                label: 'Market statistic',
                child: Pressable(
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MarketScreen())),
                  child: Container(
                    width: 42,
                    height: 42,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: Palette.nightSoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.insights_rounded, color: Colors.white, size: 20),
                  ),
                ),
              ),
              Pressable(
                onTap: () => showNotesSheet(context),
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Palette.nightSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      const Icon(Icons.notifications_none_rounded, color: Colors.white, size: 20),
                      if (notes > 0)
                        Positioned(
                          top: 10,
                          right: 10,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: Palette.copper,
                              shape: BoxShape.circle,
                              border: Border.all(color: Palette.nightSoft, width: 1.5),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SampleRibbon extends StatelessWidget {
  const _SampleRibbon();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Palette.copperSoft,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      child: Text(
        'Sample site  ·  pull down on Today to reset',
        textAlign: TextAlign.center,
        style: AppType.text(12, Palette.copperDeep, weight: FontWeight.w600),
      ),
    );
  }
}

class _Toast extends StatelessWidget {
  const _Toast({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Palette.night,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Color(0x3312161F), blurRadius: 18, offset: Offset(0, 8))],
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(color: Palette.copper, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(message, style: AppType.text(13, Colors.white, weight: FontWeight.w600))),
        ],
      ),
    );
  }
}

class _Rail extends StatelessWidget {
  const _Rail({required this.page, required this.controller});

  final double page;
  final PageController controller;

  static const _items = [
    (Icons.wb_sunny_outlined, 'Today'),
    (Icons.work_outline_rounded, 'Jobs'),
    (Icons.groups_outlined, 'Crew'),
    (Icons.chat_bubble_outline_rounded, 'Inbox'),
    (Icons.grid_view_rounded, 'Studio'),
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(14, 0, 14, 10 + MediaQuery.paddingOf(context).bottom),
      child: LayoutBuilder(
        builder: (context, constraints) {
          const inset = 6.0;
          final inner = constraints.maxWidth - inset * 2;
          final segment = inner / _items.length;
          return GestureDetector(
            onHorizontalDragUpdate: (details) => _scrub(details.localPosition.dx, constraints.maxWidth),
            onHorizontalDragEnd: (_) => _snap(),
            onTapUp: (details) {
              final next = (details.localPosition.dx / segment).floor().clamp(0, _items.length - 1);
              controller.animateToPage(next, duration: const Duration(milliseconds: 360), curve: Curves.easeOutCubic);
            },
            child: Container(
              height: 68,
              decoration: BoxDecoration(
                color: Palette.card,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Palette.line),
                boxShadow: const [BoxShadow(color: Color(0x1412161F), blurRadius: 24, offset: Offset(0, 10))],
              ),
              child: Stack(
                children: [
                  Positioned(
                    left: inset + page * segment + 3,
                    top: 6,
                    bottom: 6,
                    width: segment - 6,
                    child: DecoratedBox(
                      decoration: BoxDecoration(color: Palette.night, borderRadius: BorderRadius.circular(18)),
                    ),
                  ),
                  Row(
                    children: [
                      for (var i = 0; i < _items.length; i++)
                        Expanded(child: _RailItem(icon: _items[i].$1, label: _items[i].$2, active: (page - i).abs() < 0.5)),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _scrub(double localX, double width) {
    if (!controller.hasClients || width <= 0) return;
    final viewport = controller.position.viewportDimension;
    if (viewport <= 0) return;
    final t = (localX / width).clamp(0.0, 1.0);
    controller.jumpTo(t * (_items.length - 1) * viewport);
  }

  void _snap() {
    if (!controller.hasClients) return;
    final target = page.round().clamp(0, _items.length - 1);
    controller.animateToPage(target, duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({required this.icon, required this.label, required this.active});

  final IconData icon;
  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = active ? Colors.white : Palette.mute;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(height: 3),
        Text(label, style: AppType.text(10, color, weight: FontWeight.w600, height: 1)),
      ],
    );
  }
}
