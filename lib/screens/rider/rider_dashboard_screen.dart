import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_lite/lucide_icons_lite.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/rider_session_provider.dart';
import '../../widgets/common/brand_button.dart';
import '../../widgets/common/cards.dart';
import '../../widgets/layout/navigation.dart';
import 'rider_delivery_detail_screen.dart';

class RiderDashboardScreen extends StatefulWidget {
  const RiderDashboardScreen({super.key});

  @override
  State<RiderDashboardScreen> createState() => _RiderDashboardScreenState();
}

class _RiderDashboardScreenState extends State<RiderDashboardScreen>
    with SingleTickerProviderStateMixin {
  int _tab = 0;
  String _historyFilter = 'All';
  String _historySearch = '';
  String _historyFrom = '';
  String _historyTo = '';
  Timer? _syncTimer;

  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      if (!mounted) return;
      final p = context.read<RiderSessionProvider>();
      if (p.rider == null) {
        final ok = await p.restore();
        if (!mounted) return;
        if (!ok) {
          Navigator.pushNamedAndRemoveUntil(
            context,
            Routes.riderLogin,
            (_) => false,
          );
          return;
        }
      }
      await p.refresh();
      _syncTimer = Timer.periodic(const Duration(seconds: 30), (_) {
        if (mounted) context.read<RiderSessionProvider>().refresh();
      });
    });
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    _ambient.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<RiderSessionProvider>(
      builder: (context, p, _) {
        final stats =
            (p.dashboard?['stats'] as Map?)?.cast<String, dynamic>() ?? {};
        final pages = [
          _home(context, p, stats),
          _assignments(context, p, p.deliveries),
          _list(
            context,
            p.history,
            'Delivery history',
            'Completed and past deliveries you handled.',
            LucideIcons.history,
            _historyFilter,
            (value) => setState(() => _historyFilter = value),
            _historySearch,
            (value) => setState(() => _historySearch = value),
            _historyFrom,
            (value) => setState(() {
              _historyFrom = value;
              _historyFilter = 'Custom';
            }),
            _historyTo,
            (value) => setState(() {
              _historyTo = value;
              _historyFilter = 'Custom';
            }),
          ),
          _batches(p),
          _profile(p),
        ];

        return Scaffold(
          backgroundColor: AppColors.light,
          // Keep the dashboard navigation fixed at the bottom when the
          // keyboard opens. The scrollable page can still be moved manually
          // without the navigation bar jumping above the keyboard.
          resizeToAvoidBottomInset: false,
          extendBody: true,
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFFFFBEA),
                  AppColors.light,
                  Color(0xFFF3F8F4),
                ],
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  _TopHeroBar(
                    rider: p.rider,
                    ambient: _ambient,
                    loading: p.loading,
                    onRefresh: p.refresh,
                    onLogout: () {
                      p.logout();
                      if (Navigator.canPop(context)) {
                        Navigator.pop(context);
                      } else {
                        Navigator.pushNamedAndRemoveUntil(
                          context,
                          Routes.home,
                          (_) => false,
                        );
                      }
                    },
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.green,
                      backgroundColor: Colors.white,
                      onRefresh: p.refresh,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 340),
                        switchInCurve: const Cubic(0.22, 1, 0.36, 1),
                        switchOutCurve: Curves.easeIn,
                        transitionBuilder: (child, anim) {
                          return FadeTransition(
                            opacity: anim,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0, 0.03),
                                end: Offset.zero,
                              ).animate(anim),
                              child: child,
                            ),
                          );
                        },
                        child: KeyedSubtree(
                          key: ValueKey(_tab),
                          child: pages[_tab],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          bottomNavigationBar: _Floating3DNavBar(
            selectedIndex: _tab,
            onSelect: (value) => setState(() => _tab = value),
          ),
        );
      },
    );
  }

  Widget _home(
    BuildContext context,
    RiderSessionProvider p,
    Map<String, dynamic> stats,
  ) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 112),
      children: [
        _Entrance3D(
          delayMs: 40,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'LIVE OVERVIEW',
                      style: AppText.body(
                        size: 11,
                        weight: FontWeight.w800,
                        letterSpacing: 1.8,
                        color: AppColors.green,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Today’s operations',
                      style: AppText.display(
                        size: 20,
                        color: AppColors.dark,
                      ),
                    ),
                  ],
                ),
              ),
              _PulsePill(label: p.loading ? 'Syncing…' : 'Live'),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GridView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisExtent: 122,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
          ),
          children: [
            _Entrance3D(
              delayMs: 80,
              child: _Stat3DCard(
                label: 'New assignments',
                value: stats['newAssignments'],
                icon: LucideIcons.sparkles,
                accent: AppColors.yellowDeep,
                tint: AppColors.amber50,
                iconBg: AppColors.yellow,
                iconColor: AppColors.dark,
                onTap: () => setState(() => _tab = 1),
              ),
            ),
            _Entrance3D(
              delayMs: 130,
              child: _Stat3DCard(
                label: 'Pending deliveries',
                value: stats['pending'],
                icon: LucideIcons.clock3,
                accent: const Color(0xFF2563EB),
                tint: const Color(0xFFEFF6FF),
                iconBg: AppColors.blue100,
                iconColor: AppColors.blue900,
                onTap: () => setState(() => _tab = 1),
              ),
            ),
            _Entrance3D(
              delayMs: 180,
              child: _Stat3DCard(
                label: 'Active deliveries',
                value: stats['active'],
                icon: LucideIcons.truck,
                accent: AppColors.green,
                tint: AppColors.emerald50,
                iconBg: AppColors.emerald100,
                iconColor: AppColors.emerald900,
                onTap: () => setState(() => _tab = 1),
              ),
            ),
            _Entrance3D(
              delayMs: 230,
              child: _Stat3DCard(
                label: 'Completed',
                value: stats['completed'],
                icon: LucideIcons.circleCheck,
                accent: AppColors.dark,
                tint: Colors.white,
                iconBg: AppColors.dark,
                iconColor: AppColors.yellow,
                onTap: () => setState(() => _tab = 2),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        _Entrance3D(
          delayMs: 260,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'My deliveries',
                style: AppText.display(size: 19, color: AppColors.dark),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.dark,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${p.deliveries.length} active',
                  style: AppText.body(
                    size: 11,
                    weight: FontWeight.w800,
                    color: AppColors.yellow,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (p.deliveries.isEmpty)
          const _Entrance3D(
            delayMs: 300,
            child: _Empty3DState(
              icon: LucideIcons.package,
              title: 'No deliveries assigned yet',
              subtitle: 'Pull down to refresh or check back shortly.',
            ),
          )
        else
          for (var i = 0; i < p.deliveries.length; i++)
            _Entrance3D(
              delayMs: 280 + (i * 55).clamp(0, 320),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _orderCard(context, p.deliveries[i]),
              ),
            ),
      ],
    );
  }

  Widget _list(
    BuildContext context,
    List<Map<String, dynamic>> list,
    String title,
    String subtitle,
    IconData icon, [
    String? historyFilter,
    ValueChanged<String>? onHistoryFilterChanged,
    String search = '',
    ValueChanged<String>? onSearchChanged,
    String from = '',
    ValueChanged<String>? onFromChanged,
    String to = '',
    ValueChanged<String>? onToChanged,
  ]) {
    final filtered = historyFilter == null
        ? list
        : list
            .where((order) =>
                _matchesHistoryFilter(order, historyFilter, from, to) &&
                _matchesHistorySearch(order, search))
            .toList();

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 112),
      children: [
        _Entrance3D(
          delayMs: 40,
          child: Row(
            children: [
              IconBadge(icon, size: 46, radius: 14),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppText.display(size: 20, color: AppColors.dark),
                    ),
                    Text(
                      subtitle,
                      style: AppText.body(size: 13, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (historyFilter != null && onHistoryFilterChanged != null) ...[
          const SizedBox(height: 16),
          _HistoryFilters(
            selected: historyFilter,
            onSelected: onHistoryFilterChanged,
            search: search,
            onSearchChanged: onSearchChanged,
            from: from,
            onFromChanged: onFromChanged,
            to: to,
            onToChanged: onToChanged,
          ),
        ],
        const SizedBox(height: 16),
        if (filtered.isEmpty)
          _Entrance3D(
            delayMs: 100,
            child: _Empty3DState(
              icon: icon,
              title: 'No deliveries found',
              subtitle: 'Pull down to refresh your latest list.',
            ),
          )
        else
          for (var i = 0; i < filtered.length; i++)
            _Entrance3D(
              delayMs: 80 + (i * 50).clamp(0, 320),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _orderCard(context, filtered[i]),
              ),
            ),
      ],
    );
  }

  bool _matchesHistoryFilter(
      Map<String, dynamic> order, String filter, String from, String to) {
    if (filter == 'All') return true;
    final raw = order['updatedAt'] ?? order['createdAt'];
    final date = DateTime.tryParse('${raw ?? ''}')?.toLocal();
    if (date == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final deliveryDay = DateTime(date.year, date.month, date.day);
    if (filter == 'Today') return deliveryDay == today;
    if (filter == 'Yesterday') {
      return deliveryDay == today.subtract(const Duration(days: 1));
    }
    if (filter == 'Last week') {
      return !deliveryDay.isBefore(today.subtract(const Duration(days: 7))) &&
          deliveryDay.isBefore(today);
    }
    if (filter == 'Last year') {
      return !deliveryDay.isBefore(today.subtract(const Duration(days: 365))) &&
          deliveryDay.isBefore(today);
    }
    if (filter == 'Custom') {
      final start = DateTime.tryParse(from);
      final end = DateTime.tryParse(to);
      if (start != null && deliveryDay.isBefore(start)) return false;
      if (end != null && deliveryDay.isAfter(end)) return false;
    }
    return true;
  }

  bool _matchesHistorySearch(Map<String, dynamic> order, String query) {
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) return true;
    final customer = order['customer'] is Map ? order['customer'] as Map : {};
    final haystack = [
      order['internalOrderId'],
      order['externalOrderId'],
      customer['name'],
      customer['phone'],
      order['status'],
    ].map((value) => '${value ?? ''}').join(' ').toLowerCase();
    return haystack.contains(needle);
  }

  Widget _assignments(
    BuildContext context,
    RiderSessionProvider p,
    List<Map<String, dynamic>> orders,
  ) {
    String riderId(dynamic value) {
      if (value is Map) return '${value['_id'] ?? value['id'] ?? ''}';
      return '${value ?? ''}';
    }

    final currentRiderIds = <String>{
      '${p.rider?['id'] ?? ''}',
      '${p.rider?['_id'] ?? ''}',
      '${p.rider?['riderId'] ?? ''}',
    }..remove('');
    bool assignedToAnother(Map<String, dynamic> order) {
      final assigned = order['assignedRider'];
      if (assigned == null) return false;
      final assignedIds = assigned is Map
          ? <String>{
              '${assigned['_id'] ?? ''}',
              '${assigned['id'] ?? ''}',
              '${assigned['riderId'] ?? ''}',
            }
          : <String>{riderId(assigned)};
      assignedIds.remove('');
      return assignedIds.isNotEmpty &&
          assignedIds.intersection(currentRiderIds).isEmpty;
    }

    final available = orders.where((o) {
      return ['NEW_ORDER', 'AWAITING_ASSIGNMENT', 'ASSIGNED']
              .contains('${o['status']}') &&
          !assignedToAnother(o);
    }).toList();
    final accepted = orders
        .where((o) =>
            ['RIDER_ACCEPTED', 'PICKED_UP'].contains('${o['status']}') &&
            !assignedToAnother(o))
        .toList();
    final unavailable = orders
        .where((o) =>
            ['ASSIGNED', 'RIDER_ACCEPTED', 'PICKED_UP']
                .contains('${o['status']}') &&
            assignedToAnother(o))
        .toList();

    Widget group(String title, String subtitle, IconData icon,
        List<Map<String, dynamic>> list) {
      final isUnavailable = title == 'Unavailable orders';
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            IconBadge(icon, size: 40, radius: 12),
            const SizedBox(width: 10),
            Expanded(
                child: Text(title,
                    style: AppText.display(size: 19, color: AppColors.dark))),
            Text('${list.length}',
                style: AppText.body(
                    size: 14, weight: FontWeight.w800, color: AppColors.green)),
          ]),
          const SizedBox(height: 4),
          Text(subtitle, style: AppText.body(size: 13, color: AppColors.muted)),
          const SizedBox(height: 10),
          if (list.isEmpty)
            _Empty3DState(
                icon: icon,
                title: 'None right now',
                subtitle: 'Pull down to refresh.')
          else
            for (var i = 0; i < list.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _orderCard(context, list[i], unavailable: isUnavailable),
              ),
          const SizedBox(height: 12),
        ],
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 112),
      children: [
        group('Available orders', 'Orders any rider can accept.',
            LucideIcons.clipboardList, available),
        group(
            'My accepted orders',
            'Orders you have accepted and must complete.',
            LucideIcons.circleCheck,
            accepted),
        if (unavailable.isNotEmpty)
          group('Unavailable orders', 'Already assigned to another rider.',
              LucideIcons.lock, unavailable),
      ],
    );
  }

  Widget _batches(RiderSessionProvider p) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 112),
      children: [
        _Entrance3D(
          delayMs: 40,
          child: Row(
            children: [
              const IconBadge(LucideIcons.layers, size: 46, radius: 14),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bulk delivery batches',
                      style: AppText.display(size: 20, color: AppColors.dark),
                    ),
                    Text(
                      'Grouped supermarket routes assigned to you.',
                      style: AppText.body(size: 13, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (p.batches.isEmpty)
          const _Entrance3D(
            delayMs: 100,
            child: _Empty3DState(
              icon: LucideIcons.truck,
              title: 'No batches assigned',
              subtitle: 'Bulk route batches will appear here once assigned.',
            ),
          )
        else
          for (var i = 0; i < p.batches.length; i++)
            _Entrance3D(
              delayMs: 80 + (i * 55).clamp(0, 320),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _Depth3DCard(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const IconBadge(
                        LucideIcons.truck,
                        size: 46,
                        color: AppColors.emerald100,
                        iconColor: AppColors.emerald900,
                        radius: 14,
                        shadow: false,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${p.batches[i]['batchId'] ?? 'Batch'}',
                              style: AppText.body(
                                size: 16,
                                weight: FontWeight.w800,
                                color: AppColors.dark,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${(p.batches[i]['orders'] as List?)?.length ?? 0} customer orders',
                              style: AppText.body(
                                size: 13,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _StatusPill('${p.batches[i]['status'] ?? ''}'),
                    ],
                  ),
                ),
              ),
            ),
      ],
    );
  }

  Widget _profile(RiderSessionProvider p) {
    final r = p.rider ?? {};
    final v = (r['vehicle'] as Map?) ?? {};
    final name = '${r['name'] ?? 'Rider'}';
    final initials = name.trim().isEmpty
        ? 'R'
        : name
            .trim()
            .split(RegExp(r'\s+'))
            .take(2)
            .map((e) => e[0].toUpperCase())
            .join();

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 112),
      children: [
        _Entrance3D(
          delayMs: 40,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.dark, Color(0xFF1F2B23)],
              ),
              boxShadow: AppShadows.lift,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.yellow, AppColors.yellowDeep],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.yellow.withValues(alpha: 0.35),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      initials,
                      style: AppText.display(size: 22, color: AppColors.dark),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: AppText.display(size: 20, color: Colors.white),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'ID: ${r['riderId'] ?? '—'}',
                        style: AppText.body(
                          size: 13,
                          weight: FontWeight.w700,
                          color: AppColors.yellowSoft,
                        ),
                      ),
                    ],
                  ),
                ),
                _StatusPill('${r['status'] ?? '—'}'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _Entrance3D(
          delayMs: 90,
          child: _section(
            'Rider ID',
            '${r['riderId'] ?? '—'}',
            LucideIcons.badgeCheck,
          ),
        ),
        _Entrance3D(
          delayMs: 130,
          child: _section(
            'Mobile',
            '${r['mobile'] ?? '—'}',
            LucideIcons.phone,
          ),
        ),
        _Entrance3D(
          delayMs: 170,
          child: _section(
            'Status',
            '${r['status'] ?? '—'}',
            LucideIcons.shieldCheck,
          ),
        ),
        _Entrance3D(
          delayMs: 210,
          child: _section(
            'Vehicle',
            '${v['vehicleType'] ?? '—'} · ${v['brand'] ?? ''} ${v['model'] ?? ''}'
                .trim(),
            LucideIcons.truck,
          ),
        ),
        _Entrance3D(
          delayMs: 250,
          child: _section(
            'Registration',
            '${v['registrationNumber'] ?? '—'}',
            LucideIcons.fileText,
          ),
        ),
        const SizedBox(height: 16),
        _Entrance3D(
          delayMs: 290,
          child: BrandButton(
            label: 'Change password',
            leading: LucideIcons.lock,
            expand: true,
            size: BrandButtonSize.lg,
            onPressed: () => _changePassword(p),
          ),
        ),
      ],
    );
  }

  Future<void> _changePassword(RiderSessionProvider p) async {
    if (!mounted) return;
    final ok = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Change password',
      barrierColor: Colors.black.withValues(alpha: 0.55),
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (context, _, __) => _ChangePasswordDialog(provider: p),
      transitionBuilder: (context, anim, _, child) {
        final curved = CurvedAnimation(
          parent: anim,
          curve: const Cubic(0.22, 1, 0.36, 1),
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
    if (ok == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password changed.')),
      );
    }
  }

  Widget _section(String label, String value, IconData icon) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: _Depth3DCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              IconBadge(
                icon,
                size: 40,
                color: AppColors.light,
                iconColor: AppColors.green,
                radius: 12,
                shadow: false,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label.toUpperCase(),
                      style: AppText.body(
                        size: 11,
                        weight: FontWeight.w800,
                        letterSpacing: 1.1,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: AppText.body(
                        size: 15,
                        weight: FontWeight.w700,
                        color: AppColors.dark,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );

  Widget _orderCard(
    BuildContext context,
    Map<String, dynamic> o, {
    bool unavailable = false,
  }) {
    final customer = (o['customer'] as Map?)?['name'] ?? 'Customer';
    final address =
        (o['deliveryAddress'] as Map?)?['address'] ?? 'Address not provided';
    final orderId =
        '${o['externalOrderId'] ?? o['internalOrderId'] ?? 'Order'}';
    final status = '${o['status'] ?? ''}';
    final assignedRider = o['assignedRider'];
    String? assignedName;
    if (assignedRider is Map) {
      final personalInformation = assignedRider['personalInformation'];
      if (personalInformation is Map) {
        assignedName = personalInformation['fullName']?.toString();
      }
    }

    return _Depth3DCard(
      onTap: unavailable
          ? null
          : () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => RiderDeliveryDetailScreen(order: o),
                ),
              ),
      tint: unavailable ? const Color(0xFFE5E7EB) : null,
      borderColor: unavailable ? const Color(0xFFD1D5DB) : null,
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBadge(
            unavailable ? LucideIcons.lock : LucideIcons.package,
            size: 46,
            color: unavailable ? const Color(0xFFD1D5DB) : AppColors.yellow,
            iconColor: unavailable ? const Color(0xFF6B7280) : AppColors.dark,
            radius: 14,
            shadow: false,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        orderId,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body(
                          size: 14,
                          weight: FontWeight.w800,
                          color: unavailable
                              ? const Color(0xFF6B7280)
                              : AppColors.green,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _StatusPill(status),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '$customer',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(
                    size: 16,
                    weight: FontWeight.w800,
                    color:
                        unavailable ? const Color(0xFF4B5563) : AppColors.dark,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$address',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(
                    size: 13,
                    color: AppColors.muted,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  unavailable
                      ? 'Accepted by another rider'
                      : assignedName == null
                          ? 'Available to accept'
                          : 'Accepted by $assignedName',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(
                      size: 12,
                      weight: FontWeight.w700,
                      color: assignedName == null
                          ? AppColors.green
                          : AppColors.muted),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text(
                      'Tap to view route & update',
                      style: AppText.body(
                        size: 12,
                        weight: FontWeight.w700,
                        color: AppColors.green,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      LucideIcons.arrowRight,
                      size: 14,
                      color: AppColors.green,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryFilters extends StatefulWidget {
  const _HistoryFilters({
    required this.selected,
    required this.onSelected,
    required this.search,
    required this.onSearchChanged,
    required this.from,
    required this.onFromChanged,
    required this.to,
    required this.onToChanged,
  });

  final String selected;
  final ValueChanged<String> onSelected;
  final String search;
  final ValueChanged<String>? onSearchChanged;
  final String from;
  final ValueChanged<String>? onFromChanged;
  final String to;
  final ValueChanged<String>? onToChanged;

  @override
  State<_HistoryFilters> createState() => _HistoryFiltersState();
}

class _HistoryFiltersState extends State<_HistoryFilters> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.search);
  }

  @override
  void didUpdateWidget(covariant _HistoryFilters oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.search != widget.search &&
        _searchController.text != widget.search) {
      _searchController.value = TextEditingValue(
        text: widget.search,
        selection: TextSelection.collapsed(offset: widget.search.length),
      );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const filters = [
      'All',
      'Today',
      'Yesterday',
      'Last week',
      'Last year',
      'Custom'
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _searchController,
          onChanged: widget.onSearchChanged,
          decoration: InputDecoration(
            hintText: 'Search order, customer or phone',
            prefixIcon: const Icon(LucideIcons.search, size: 19),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final filter in filters) ...[
                ChoiceChip(
                  label: Text(filter),
                  selected: widget.selected == filter,
                  onSelected: (_) => widget.onSelected(filter),
                  selectedColor: AppColors.dark,
                  backgroundColor: Colors.white,
                  labelStyle: AppText.body(
                    size: 12,
                    weight: FontWeight.w800,
                    color: widget.selected == filter
                        ? Colors.white
                        : AppColors.dark,
                  ),
                  side: BorderSide(
                    color: widget.selected == filter
                        ? AppColors.dark
                        : Colors.black.withValues(alpha: 0.08),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _HistoryDateField(
                label: 'From',
                value: widget.from,
                onChanged: widget.onFromChanged,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _HistoryDateField(
                label: 'To',
                value: widget.to,
                onChanged: widget.onToChanged,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _HistoryDateField extends StatelessWidget {
  const _HistoryDateField({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String value;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () async {
        final initial = DateTime.tryParse(value) ?? DateTime.now();
        final picked = await showDatePicker(
          context: context,
          initialDate: initial,
          firstDate: DateTime(2020),
          lastDate: DateTime.now(),
        );
        if (picked != null) {
          onChanged?.call(
              '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}');
        }
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: const Icon(LucideIcons.calendarDays, size: 18),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
        ),
        child: Text(value.isEmpty ? 'Choose date' : value),
      ),
    );
  }
}

class _TopHeroBar extends StatelessWidget {
  const _TopHeroBar({
    required this.rider,
    required this.ambient,
    required this.loading,
    required this.onRefresh,
    required this.onLogout,
  });

  final Map<String, dynamic>? rider;
  final AnimationController ambient;
  final bool loading;
  final VoidCallback onRefresh;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final name = '${rider?['name'] ?? 'Rider'}';
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 10, 14, 4),
      padding: const EdgeInsets.fromLTRB(18, 16, 16, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.dark, Color(0xFF1A281F)],
        ),
        boxShadow: AppShadows.lift,
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedBuilder(
            animation: ambient,
            builder: (context, _) {
              final shift = math.sin(ambient.value * math.pi * 2) * 8;
              return Positioned(
                right: -12 + shift,
                top: -22 - shift * 0.5,
                child: IgnorePointer(
                  child: Container(
                    width: 110,
                    height: 110,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppColors.yellow.withValues(alpha: 0.22),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'RIDER OPERATIONS',
                      style: AppText.body(
                        size: 11,
                        weight: FontWeight.w800,
                        letterSpacing: 1.8,
                        color: AppColors.yellow,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Welcome, $name',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.display(size: 21, color: Colors.white),
                    ),
                  ],
                ),
              ),
              _GlassIconButton(
                icon: LucideIcons.refreshCw,
                tooltip: 'Refresh',
                spinning: loading,
                onTap: onRefresh,
              ),
              const SizedBox(width: 8),
              _GlassIconButton(
                icon: LucideIcons.logOut,
                tooltip: 'Log out',
                accent: AppColors.yellow,
                iconColor: AppColors.dark,
                onTap: onLogout,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GlassIconButton extends StatelessWidget {
  const _GlassIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.accent,
    this.iconColor = Colors.white,
    this.spinning = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color? accent;
  final Color iconColor;
  final bool spinning;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Ink(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accent ?? Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color:
                    Colors.white.withValues(alpha: accent == null ? 0.14 : 0),
              ),
            ),
            child: Center(
              child: AnimatedRotation(
                turns: spinning ? 1 : 0,
                duration: const Duration(milliseconds: 650),
                child: Icon(icon, size: 18, color: iconColor),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Stat3DCard extends StatelessWidget {
  const _Stat3DCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
    required this.tint,
    required this.iconBg,
    required this.iconColor,
    required this.onTap,
  });

  final String label;
  final dynamic value;
  final IconData icon;
  final Color accent;
  final Color tint;
  final Color iconBg;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final numeric = int.tryParse('${value ?? 0}') ?? 0;

    return _Depth3DCard(
      onTap: onTap,
      tint: tint,
      borderColor: accent.withValues(alpha: 0.22),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(11),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.22),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(icon, size: 18, color: iconColor),
              ),
              Icon(
                LucideIcons.arrowUpRight,
                size: 15,
                color: AppColors.muted.withValues(alpha: 0.7),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: numeric.toDouble()),
                duration: const Duration(milliseconds: 700),
                curve: const Cubic(0.22, 1, 0.36, 1),
                builder: (context, val, _) => Text(
                  '${val.round()}',
                  style: AppText.display(size: 24, color: AppColors.dark),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body(
                  size: 12,
                  weight: FontWeight.w700,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Interactive 3D perspective card with top specular highlight and press depth.
class _Depth3DCard extends StatefulWidget {
  const _Depth3DCard({
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.tint,
    this.borderColor,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final Color? tint;
  final Color? borderColor;

  @override
  State<_Depth3DCard> createState() => _Depth3DCardState();
}

class _Depth3DCardState extends State<_Depth3DCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final matrix = Matrix4.identity()
      ..setEntry(3, 2, 0.0012)
      ..rotateX(_pressed ? 0.04 : 0)
      ..scaleByDouble(_pressed ? 0.975 : 1.0, _pressed ? 0.975 : 1.0, 1.0, 1.0);

    return GestureDetector(
      onTapDown:
          widget.onTap == null ? null : (_) => setState(() => _pressed = true),
      onTapUp: widget.onTap == null
          ? null
          : (_) {
              setState(() => _pressed = false);
              widget.onTap?.call();
            },
      onTapCancel:
          widget.onTap == null ? null : () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        transform: matrix,
        transformAlignment: Alignment.center,
        padding: widget.padding,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              widget.tint ?? Colors.white,
              Colors.white,
            ],
          ),
          border: Border.all(
            color: widget.borderColor ?? const Color(0x12000000),
          ),
          boxShadow: _pressed
              ? [
                  const BoxShadow(
                    color: Color(0x1A111713),
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  ),
                ]
              : [
                  const BoxShadow(
                    color: Color(0x1F111713),
                    blurRadius: 24,
                    spreadRadius: -8,
                    offset: Offset(0, 12),
                  ),
                  const BoxShadow(
                    color: Color(0x0D111713),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ],
        ),
        child: widget.child,
      ),
    );
  }
}

class _Entrance3D extends StatefulWidget {
  const _Entrance3D({required this.child, this.delayMs = 0});

  final Widget child;
  final int delayMs;

  @override
  State<_Entrance3D> createState() => _Entrance3DState();
}

class _Entrance3DState extends State<_Entrance3D>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );
  late final Animation<double> _a = CurvedAnimation(
    parent: _c,
    curve: const Cubic(0.22, 1, 0.36, 1),
  );

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: widget.delayMs), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) return widget.child;
    return AnimatedBuilder(
      animation: _a,
      child: widget.child,
      builder: (context, child) {
        final v = _a.value.clamp(0.0, 1.0);
        final matrix = Matrix4.identity()
          ..setEntry(3, 2, 0.001)
          ..translateByDouble(0.0, 18.0 * (1 - v), 0.0, 1.0)
          ..rotateX(0.06 * (1 - v));
        return Opacity(
          opacity: v,
          child: Transform(
            transform: matrix,
            alignment: Alignment.topCenter,
            child: child,
          ),
        );
      },
    );
  }
}

class _Floating3DNavBar extends StatelessWidget {
  const _Floating3DNavBar({
    required this.selectedIndex,
    required this.onSelect,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;

  static const _items = [
    (LucideIcons.layoutGrid, 'Dashboard'),
    (LucideIcons.clipboardList, 'Assignments'),
    (LucideIcons.history, 'History'),
    (LucideIcons.truck, 'Batches'),
    (LucideIcons.user, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.dark,
          borderRadius: BorderRadius.circular(26),
          boxShadow: AppShadows.lift,
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Row(
          children: [
            for (var i = 0; i < _items.length; i++)
              Expanded(
                child: _NavBarItem(
                  icon: _items[i].$1,
                  label: _items[i].$2,
                  selected: i == selectedIndex,
                  onTap: () => onSelect(i),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  const _NavBarItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: const Cubic(0.22, 1, 0.36, 1),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: selected ? AppColors.yellow : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: selected ? 1.08 : 1.0,
              duration: const Duration(milliseconds: 200),
              child: Icon(
                icon,
                size: 19,
                color: selected
                    ? AppColors.dark
                    : Colors.white.withValues(alpha: 0.72),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.body(
                size: 10,
                weight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected
                    ? AppColors.dark
                    : Colors.white.withValues(alpha: 0.72),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PulsePill extends StatelessWidget {
  const _PulsePill({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.emerald50,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.emerald100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: AppColors.green,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppText.body(
              size: 11,
              weight: FontWeight.w800,
              color: AppColors.emerald900,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill(this.status);
  final String status;

  @override
  Widget build(BuildContext context) {
    final s = status.toUpperCase();
    final Color bg;
    final Color fg;
    if (s.contains('DELIVERED') || s == 'ACTIVE' || s == 'COMPLETED') {
      bg = AppColors.emerald100;
      fg = AppColors.emerald900;
    } else if (s.contains('FAILED') ||
        s.contains('CANCEL') ||
        s.contains('REJECT')) {
      bg = AppColors.red100;
      fg = AppColors.red900;
    } else if (s.contains('NEW') ||
        s.contains('PENDING') ||
        s.contains('AWAITING')) {
      bg = AppColors.amber100;
      fg = AppColors.amber900;
    } else {
      bg = AppColors.blue100;
      fg = AppColors.blue900;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.replaceAll('_', ' '),
        style: AppText.body(size: 11, weight: FontWeight.w800, color: fg),
      ),
    );
  }
}

class _Empty3DState extends StatelessWidget {
  const _Empty3DState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return _Depth3DCard(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
      child: Column(
        children: [
          IconBadge(icon, size: 54, radius: 18),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppText.display(size: 17, color: AppColors.dark),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: AppText.body(size: 13, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog({required this.provider});
  final RiderSessionProvider provider;

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  bool _obscureCurrent = true;
  bool _obscureNext = true;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    if (_current.text.isEmpty || _next.text.isEmpty) {
      setState(() => _error = 'Please fill in both password fields.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final ok = await widget.provider.changePassword(_current.text, _next.text);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _saving = false;
        _error = widget.provider.error ?? 'Could not change password.';
      });
    }
  }

  Widget _passwordField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required bool obscure,
    required VoidCallback onToggle,
    TextInputAction? action,
    ValueChanged<String>? onSubmitted,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppText.body(
            size: 13,
            weight: FontWeight.w800,
            color: AppColors.dark,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: obscure,
          textInputAction: action,
          onSubmitted: onSubmitted,
          style: AppText.body(
            size: 14.5,
            weight: FontWeight.w600,
            color: AppColors.dark,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppText.body(
              size: 13.5,
              color: AppColors.muted.withValues(alpha: 0.75),
            ),
            filled: true,
            fillColor: AppColors.light,
            prefixIcon: const Icon(
              LucideIcons.lock,
              size: 17,
              color: AppColors.green,
            ),
            suffixIcon: IconButton(
              onPressed: onToggle,
              tooltip: obscure ? 'Show password' : 'Hide password',
              icon: Icon(
                obscure ? LucideIcons.eye : LucideIcons.eyeOff,
                size: 18,
                color: AppColors.muted,
              ),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0x14000000)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0x14000000)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AppColors.green, width: 1.8),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
            boxShadow: AppShadows.lift,
            border: Border.all(color: const Color(0x14000000)),
          ),
          clipBehavior: Clip.antiAlias,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 18, 16, 18),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.dark, Color(0xFF1A281F)],
                    ),
                  ),
                  child: Row(
                    children: [
                      const IconBadge(
                        LucideIcons.shieldCheck,
                        size: 44,
                        radius: 14,
                        shadow: false,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'SECURITY',
                              style: AppText.body(
                                size: 10.5,
                                weight: FontWeight.w800,
                                letterSpacing: 1.7,
                                color: AppColors.yellow,
                              ),
                            ),
                            Text(
                              'Change password',
                              style: AppText.display(
                                size: 19,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: _saving
                            ? null
                            : () => Navigator.pop(context, false),
                        icon: const Icon(
                          LucideIcons.x,
                          size: 18,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _passwordField(
                        label: 'Current password',
                        hint: 'Enter current password',
                        controller: _current,
                        obscure: _obscureCurrent,
                        action: TextInputAction.next,
                        onToggle: () => setState(
                          () => _obscureCurrent = !_obscureCurrent,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _passwordField(
                        label: 'New password',
                        hint: 'Enter new password',
                        controller: _next,
                        obscure: _obscureNext,
                        action: TextInputAction.done,
                        onSubmitted: (_) => _submit(),
                        onToggle: () =>
                            setState(() => _obscureNext = !_obscureNext),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.red50,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.red100),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                LucideIcons.triangleAlert,
                                size: 17,
                                color: AppColors.red600,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _error!,
                                  style: AppText.body(
                                    size: 12.5,
                                    weight: FontWeight.w700,
                                    color: AppColors.red700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 22),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _saving
                                  ? null
                                  : () => Navigator.pop(context, false),
                              style: OutlinedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 15),
                                side: const BorderSide(
                                  color: Color(0x1F000000),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                              child: Text(
                                'Cancel',
                                style: AppText.body(
                                  size: 14,
                                  weight: FontWeight.w800,
                                  color: AppColors.dark,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: BrandButton(
                              label: _saving ? 'Saving…' : 'Save password',
                              leading: LucideIcons.check,
                              expand: true,
                              loading: _saving,
                              onPressed: _saving ? null : _submit,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
