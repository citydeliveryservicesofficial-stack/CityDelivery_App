import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_lite/lucide_icons_lite.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/rider_session_provider.dart';
import '../../widgets/common/brand_button.dart';
import '../../widgets/common/cards.dart';

class RiderDeliveryDetailScreen extends StatefulWidget {
  const RiderDeliveryDetailScreen({super.key, required this.order});
  final Map<String, dynamic> order;

  @override
  State<RiderDeliveryDetailScreen> createState() =>
      _RiderDeliveryDetailScreenState();
}

class _RiderDeliveryDetailScreenState extends State<RiderDeliveryDetailScreen>
    with SingleTickerProviderStateMixin {
  bool _busy = false;

  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _ambient.dispose();
    super.dispose();
  }

  Future<void> _runBusy(Future<void> Function() task) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await task();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  static String _str(dynamic v, [String fallback = '—']) {
    final s = '${v ?? ''}'.trim();
    return s.isEmpty ? fallback : s;
  }

  static String _money(dynamic v) => '₹${v ?? 0}';

  static String _formatDate(dynamic v) {
    final raw = '${v ?? ''}'.trim();
    if (raw.isEmpty) return '—';
    final dt = DateTime.tryParse(raw)?.toLocal();
    if (dt == null) return raw;
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}, $h:$m $ampm';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.read<RiderSessionProvider>();
    final order = widget.order;
    final address =
        (order['deliveryAddress'] as Map?)?.cast<String, dynamic>() ?? {};
    final customer = (order['customer'] as Map?)?.cast<String, dynamic>() ?? {};
    final location =
        (order['deliveryLocation'] as Map?)?.cast<String, dynamic>() ?? {};
    final slot =
        (order['deliverySlot'] as Map?)?.cast<String, dynamic>() ?? {};
    final supermarket =
        (order['supermarket'] as Map?)?.cast<String, dynamic>() ?? {};
    final branch = (order['branch'] as Map?)?.cast<String, dynamic>() ?? {};
    final payment = (order['payment'] as Map?)?.cast<String, dynamic>() ?? {};
    final failed = (order['failed'] as Map?)?.cast<String, dynamic>() ?? {};
    final items = (order['items'] as List?)
            ?.whereType<Map>()
            .map((e) => e.cast<String, dynamic>())
            .toList() ??
        const <Map<String, dynamic>>[];

    final id = '${order['_id']}';
    final status = '${order['status'] ?? ''}';
    final externalId = _str(order['externalOrderId'], '');
    final internalId = _str(order['internalOrderId'], '');
    final orderTitle = externalId.isNotEmpty
        ? externalId
        : (internalId.isNotEmpty ? internalId : 'Delivery');

    final mapsUrl = _str(location['mapsUrl'], '');
    final hasCoords =
        location['latitude'] != null && location['longitude'] != null;
    final canNavigate = hasCoords || mapsUrl.isNotEmpty;
    final navUri = hasCoords
        ? Uri.parse(
            'https://www.google.com/maps/dir/?api=1&destination=${location['latitude']},${location['longitude']}',
          )
        : Uri.parse(mapsUrl);

    final hasPhone = _str(customer['phone'], '').isNotEmpty;
    final toCollect = double.tryParse('${order['toCollect'] ?? 0}') ?? 0;
    final distanceKm = location['distanceKm'];
    final addressParts = [
      _str(address['area'], ''),
      _str(address['city'], ''),
      _str(address['pincode'], ''),
    ].where((e) => e.isNotEmpty).join(' · ');

    final hasFailure = _str(failed['reason'], '').isNotEmpty ||
        _str(failed['remarks'], '').isNotEmpty ||
        failed['resolved'] == true;

    return Scaffold(
      backgroundColor: AppColors.light,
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
          child: Column(
            children: [
              _DetailHeroBar(
                orderTitle: orderTitle,
                internalOrderId: internalId,
                externalStatus: _str(order['externalStatus'], ''),
                source: _str(order['source'], ''),
                customerName: _str(customer['name'], 'Customer'),
                customerPhone: _str(customer['phone'], ''),
                status: status,
                ambient: _ambient,
                onBack: () => Navigator.pop(context),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
                  children: [
                    if (canNavigate || hasPhone) ...[
                      _Entrance3D(
                        delayMs: 40,
                        child: Row(
                          children: [
                            if (canNavigate)
                              Expanded(
                                child: _QuickAction3DCard(
                                  icon: LucideIcons.navigation,
                                  label: 'Navigate to customer',
                                  subtitle: distanceKm != null
                                      ? '$distanceKm km · Maps'
                                      : 'Open Google Maps',
                                  accent: AppColors.green,
                                  tint: AppColors.emerald50,
                                  iconBg: AppColors.green,
                                  iconColor: Colors.white,
                                  onTap: () => launchUrl(navUri),
                                ),
                              ),
                            if (canNavigate && hasPhone)
                              const SizedBox(width: 12),
                            if (hasPhone)
                              Expanded(
                                child: _QuickAction3DCard(
                                  icon: LucideIcons.phoneCall,
                                  label: 'Call customer',
                                  subtitle: _str(customer['phone']),
                                  accent: AppColors.yellowDeep,
                                  tint: AppColors.amber50,
                                  iconBg: AppColors.yellow,
                                  iconColor: AppColors.dark,
                                  onTap: () => launchUrl(
                                    Uri.parse('tel:${customer['phone']}'),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Delivery slot & distance
                    _Entrance3D(
                      delayMs: 70,
                      child: _Detail3DCard(
                        icon: LucideIcons.clock3,
                        title: 'Delivery slot & distance',
                        iconBg: AppColors.blue100,
                        iconColor: AppColors.blue900,
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: _MiniMeta(
                                    label: 'Slot date',
                                    value: _str(slot['date']),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _MiniMeta(
                                    label: 'Slot time',
                                    value: _str(slot['label']),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _MiniMeta(
                                    label: 'Distance',
                                    value: distanceKm != null
                                        ? '$distanceKm km'
                                        : '—',
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _MiniMeta(
                                    label: 'Coordinates',
                                    value: hasCoords
                                        ? '${(location['latitude'] as num).toStringAsFixed(4)}, ${(location['longitude'] as num).toStringAsFixed(4)}'
                                        : '—',
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Deliver to
                    _Entrance3D(
                      delayMs: 110,
                      child: _Detail3DCard(
                        icon: LucideIcons.mapPin,
                        title: 'Deliver to',
                        iconBg: AppColors.emerald100,
                        iconColor: AppColors.emerald900,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _str(address['address'], 'Address not provided'),
                              style: AppText.body(
                                size: 15,
                                weight: FontWeight.w700,
                                color: AppColors.dark,
                                height: 1.45,
                              ),
                            ),
                            if (addressParts.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                addressParts,
                                style: AppText.body(
                                  size: 13,
                                  weight: FontWeight.w600,
                                  color: AppColors.muted,
                                ),
                              ),
                            ],
                            if (_str(address['landmark'], '').isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                'Landmark: ${address['landmark']}',
                                style: AppText.body(
                                  size: 13,
                                  color: AppColors.muted,
                                ),
                              ),
                            ],
                            if (_str(address['instructions'], '').isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.amber50,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppColors.amber100),
                                ),
                                child: Text(
                                  'Instructions: ${address['instructions']}',
                                  style: AppText.body(
                                    size: 13,
                                    weight: FontWeight.w600,
                                    color: AppColors.amber900,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Supermarket & branch pickup
                    _Entrance3D(
                      delayMs: 140,
                      child: _Detail3DCard(
                        icon: LucideIcons.store,
                        title: 'Supermarket & pickup',
                        iconBg: AppColors.yellowSoft,
                        iconColor: AppColors.dark,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _str(supermarket['name'], 'Supermarket'),
                              style: AppText.body(
                                size: 15,
                                weight: FontWeight.w800,
                                color: AppColors.dark,
                              ),
                            ),
                            if (_str(supermarket['code'], '').isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                'Code: ${supermarket['code']}',
                                style: AppText.body(
                                  size: 12,
                                  weight: FontWeight.w600,
                                  color: AppColors.muted,
                                ),
                              ),
                            ],
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _MiniMeta(
                                    label: 'Branch',
                                    value: _str(branch['name']),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _MiniMeta(
                                    label: 'Contact',
                                    value: _str(branch['contactNumber']),
                                  ),
                                ),
                              ],
                            ),
                            if (_str(branch['pickupAddress'], '').isNotEmpty) ...[
                              const SizedBox(height: 10),
                              _MiniMeta(
                                label: 'Pickup address',
                                value: '${branch['pickupAddress']}',
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Order items
                    if (items.isNotEmpty) ...[
                      _Entrance3D(
                        delayMs: 170,
                        child: _Detail3DCard(
                          icon: LucideIcons.shoppingBag,
                          title: 'Items (${items.length})',
                          iconBg: AppColors.violet100,
                          iconColor: AppColors.violet900,
                          child: Column(
                            children: [
                              for (var i = 0; i < items.length; i++) ...[
                                if (i > 0)
                                  const Divider(
                                    height: 18,
                                    color: Color(0x10000000),
                                  ),
                                _OrderItemRow(item: items[i]),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Payment & bill breakdown
                    _Entrance3D(
                      delayMs: 200,
                      child: _Detail3DCard(
                        icon: LucideIcons.creditCard,
                        title: 'Payment & bill summary',
                        iconBg: AppColors.amber100,
                        iconColor: AppColors.amber900,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: toCollect > 0
                                    ? AppColors.amber50
                                    : AppColors.emerald50,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: toCollect > 0
                                      ? AppColors.amber100
                                      : AppColors.emerald100,
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Amount to collect',
                                    style: AppText.body(
                                      size: 13,
                                      weight: FontWeight.w700,
                                      color: AppColors.dark,
                                    ),
                                  ),
                                  Text(
                                    _money(order['toCollect']),
                                    style: AppText.display(
                                      size: 20,
                                      color: toCollect > 0
                                          ? AppColors.amber900
                                          : AppColors.emerald900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: _MiniMeta(
                                    label: 'Method',
                                    value: _str(payment['method']),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _MiniMeta(
                                    label: 'Payment status',
                                    value: _str(payment['status']),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            _BillLine('Subtotal', _money(order['subtotal'])),
                            _BillLine(
                              'Delivery charge',
                              _money(order['deliveryCharge']),
                            ),
                            _BillLine(
                              _str(order['couponCode'], '').isNotEmpty
                                  ? 'Discount (${order['couponCode']})'
                                  : 'Discount',
                              '-${_money(order['discount'])}',
                            ),
                            _BillLine(
                              'Wallet used',
                              _money(order['walletUsed']),
                            ),
                            if (order['cashCollected'] != null)
                              _BillLine(
                                'Cash collected',
                                _money(order['cashCollected']),
                              ),
                            const Divider(height: 16, color: Color(0x14000000)),
                            _BillLine(
                              'Total amount',
                              _money(order['totalAmount']),
                              bold: true,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Order metadata & status
                    _Entrance3D(
                      delayMs: 230,
                      child: _Detail3DCard(
                        icon: LucideIcons.fileText,
                        title: 'Order metadata',
                        iconBg: AppColors.slate200,
                        iconColor: AppColors.slate700,
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: _MiniMeta(
                                    label: 'Internal ID',
                                    value: _str(order['internalOrderId']),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _MiniMeta(
                                    label: 'External ID',
                                    value: _str(order['externalOrderId']),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _MiniMeta(
                                    label: 'Source',
                                    value: _str(order['source']),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _MiniMeta(
                                    label: 'Store status',
                                    value: _str(order['externalStatus']),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _MiniMeta(
                                    label: 'Created',
                                    value: _formatDate(order['createdAt']),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _MiniMeta(
                                    label: 'Updated',
                                    value: _formatDate(order['updatedAt']),
                                  ),
                                ),
                              ],
                            ),
                            if (_str(order['storeEventId'], '').isNotEmpty) ...[
                              const SizedBox(height: 10),
                              _MiniMeta(
                                label: 'Store event ID',
                                value: _str(order['storeEventId']),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                    if (hasFailure) ...[
                      const SizedBox(height: 14),
                      _Entrance3D(
                        delayMs: 250,
                        child: _Detail3DCard(
                          icon: LucideIcons.triangleAlert,
                          title: 'Delivery issue',
                          iconBg: AppColors.red100,
                          iconColor: AppColors.red900,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _BillLine('Reason', _str(failed['reason'])),
                              _BillLine('Remarks', _str(failed['remarks'])),
                              _BillLine(
                                'Resolved',
                                failed['resolved'] == true ? 'Yes' : 'No',
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 22),
                    _Entrance3D(
                      delayMs: 270,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if ([
                            'NEW_ORDER',
                            'AWAITING_ASSIGNMENT',
                            'ASSIGNED',
                            'RIDER_ACCEPTED',
                          ]
                              .contains(status)) ...[
                            if (['NEW_ORDER', 'AWAITING_ASSIGNMENT', 'ASSIGNED']
                                .contains(status))
                              BrandButton(
                                label: _busy ? 'Accepting…' : 'Accept delivery',
                                leading: LucideIcons.check,
                                size: BrandButtonSize.lg,
                                expand: true,
                                loading: _busy,
                                onPressed: _busy
                                    ? null
                                    : () => _runBusy(() async {
                                          final accepted = await p.accept(id);
                                          if (!context.mounted) return;
                                          if (accepted) {
                                            Navigator.pop(context);
                                            return;
                                          }

                                          ScaffoldMessenger.of(context)
                                            ..hideCurrentSnackBar()
                                            ..showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  p.error ??
                                                      'This order is no longer available. Another rider may have accepted it.',
                                                ),
                                                backgroundColor:
                                                    AppColors.red700,
                                                behavior:
                                                    SnackBarBehavior.floating,
                                              ),
                                            );
                                        }),
                              ),
                            if (status == 'ASSIGNED' ||
                                status == 'RIDER_ACCEPTED') ...[
                              const SizedBox(height: 10),
                              _Secondary3DButton(
                                label: 'Reject delivery',
                                icon: LucideIcons.x,
                                color: AppColors.red700,
                                bg: AppColors.red50,
                                borderColor: AppColors.red100,
                                onTap: _busy
                                    ? null
                                    : () => _runBusy(() async {
                                          final reason = await _reason(context);
                                          if (reason != null) {
                                            final rejected =
                                                await p.reject(id, reason);
                                            if (!context.mounted) return;
                                            if (rejected) {
                                              Navigator.pop(context);
                                              return;
                                            }
                                            ScaffoldMessenger.of(context)
                                              ..hideCurrentSnackBar()
                                              ..showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    p.error ??
                                                        'This delivery could not be released. Please refresh and try again.',
                                                  ),
                                                  backgroundColor:
                                                      AppColors.red700,
                                                  behavior: SnackBarBehavior
                                                      .floating,
                                                ),
                                              );
                                          }
                                        }),
                              ),
                            ],
                          ],
                          if (status == 'RIDER_ACCEPTED')
                            BrandButton(
                              label: _busy ? 'Updating…' : 'Mark picked up',
                              leading: LucideIcons.package,
                              size: BrandButtonSize.lg,
                              expand: true,
                              loading: _busy,
                              onPressed: _busy
                                  ? null
                                  : () => _runBusy(() async {
                                        await p.update(id, 'PICKED_UP');
                                        if (context.mounted) {
                                          Navigator.pop(context);
                                        }
                                      }),
                            ),
                          if (status == 'PICKED_UP')
                            BrandButton(
                              label: _busy ? 'Completing…' : 'Complete delivery',
                              leading: LucideIcons.circleCheck,
                              size: BrandButtonSize.lg,
                              expand: true,
                              loading: _busy,
                              onPressed: _busy
                                  ? null
                                  : () => _runBusy(() async {
                                        final cash = double.tryParse(
                                              '${order['toCollect'] ?? 0}',
                                            ) ??
                                            0;
                                        if (await p.update(
                                              id,
                                              'DELIVERED',
                                              cash: cash,
                                            ) &&
                                            context.mounted) {
                                          Navigator.pop(context);
                                        }
                                      }),
                            ),
                          if (['PICKED_UP', 'OUT_FOR_DELIVERY']
                              .contains(status)) ...[
                            const SizedBox(height: 10),
                            _Secondary3DButton(
                              label: 'Report delivery issue',
                              icon: LucideIcons.triangleAlert,
                              color: AppColors.red700,
                              bg: AppColors.red50,
                              borderColor: AppColors.red100,
                              onTap: _busy
                                  ? null
                                  : () => _runBusy(() async {
                                        await p.update(
                                          id,
                                          'DELIVERY_FAILED',
                                          reason: 'OTHER',
                                          remarks: 'Reported by rider',
                                        );
                                        if (context.mounted) {
                                          Navigator.pop(context);
                                        }
                                      }),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<String?> _reason(BuildContext context) async {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          'Reason for rejection',
          style: AppText.display(size: 19, color: AppColors.dark),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Reason'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              context,
              controller.text.trim().isEmpty
                  ? 'Not specified'
                  : controller.text.trim(),
            ),
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }
}

class _OrderItemRow extends StatelessWidget {
  const _OrderItemRow({required this.item});
  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final name = '${item['name'] ?? 'Item'}';
    final nameTamil = '${item['nameTamil'] ?? ''}'.trim();
    final pack = '${item['pack'] ?? ''}'.trim();
    final qty = item['quantity'] ?? 1;
    final price = item['price'] ?? 0;
    final mrp = item['mrp'];
    final gstRate = item['gstRate'];
    final total = item['total'] ?? 0;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppColors.light,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0x10000000)),
          ),
          child: Center(
            child: Text(
              '${qty}x',
              style: AppText.body(
                size: 12,
                weight: FontWeight.w800,
                color: AppColors.green,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: AppText.body(
                  size: 13.5,
                  weight: FontWeight.w800,
                  color: AppColors.dark,
                ),
              ),
              if (nameTamil.isNotEmpty)
                Text(
                  nameTamil,
                  style: AppText.body(size: 12, color: AppColors.muted),
                ),
              const SizedBox(height: 3),
              Wrap(
                spacing: 8,
                runSpacing: 2,
                children: [
                  if (pack.isNotEmpty)
                    Text(
                      pack,
                      style: AppText.body(size: 11.5, color: AppColors.muted),
                    ),
                  Text(
                    'Price: ₹$price',
                    style: AppText.body(size: 11.5, color: AppColors.muted),
                  ),
                  if (mrp != null)
                    Text(
                      'MRP: ₹$mrp',
                      style: AppText.body(size: 11.5, color: AppColors.muted),
                    ),
                  if (gstRate != null)
                    Text(
                      'GST: $gstRate%',
                      style: AppText.body(size: 11.5, color: AppColors.muted),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '₹$total',
          style: AppText.body(
            size: 14,
            weight: FontWeight.w800,
            color: AppColors.dark,
          ),
        ),
      ],
    );
  }
}

class _BillLine extends StatelessWidget {
  const _BillLine(this.label, this.value, {this.bold = false});
  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppText.body(
              size: bold ? 14.5 : 13,
              weight: bold ? FontWeight.w800 : FontWeight.w600,
              color: bold ? AppColors.dark : AppColors.muted,
            ),
          ),
          Text(
            value,
            style: AppText.body(
              size: bold ? 15.5 : 13.5,
              weight: bold ? FontWeight.w800 : FontWeight.w700,
              color: AppColors.dark,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailHeroBar extends StatelessWidget {
  const _DetailHeroBar({
    required this.orderTitle,
    required this.internalOrderId,
    required this.externalStatus,
    required this.source,
    required this.customerName,
    required this.customerPhone,
    required this.status,
    required this.ambient,
    required this.onBack,
  });

  final String orderTitle;
  final String internalOrderId;
  final String externalStatus;
  final String source;
  final String customerName;
  final String customerPhone;
  final String status;
  final AnimationController ambient;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 10, 14, 4),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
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
                right: -10 + shift,
                top: -20,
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
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: onBack,
                      borderRadius: BorderRadius.circular(14),
                      child: Ink(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.16),
                          ),
                        ),
                        child: const Icon(
                          LucideIcons.arrowLeft,
                          size: 18,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ORDER DETAILS',
                          style: AppText.body(
                            size: 10.5,
                            weight: FontWeight.w800,
                            letterSpacing: 1.7,
                            color: AppColors.yellow,
                          ),
                        ),
                        Text(
                          orderTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.display(size: 18, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                  _StatusPill(status),
                ],
              ),
              if (internalOrderId.isNotEmpty ||
                  source.isNotEmpty ||
                  externalStatus.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (internalOrderId.isNotEmpty)
                      _DarkMetaChip(internalOrderId),
                    if (source.isNotEmpty) _DarkMetaChip('Source: $source'),
                    if (externalStatus.isNotEmpty)
                      _DarkMetaChip('Store: $externalStatus'),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.10),
                  ),
                ),
                child: Row(
                  children: [
                    const IconBadge(
                      LucideIcons.user,
                      size: 38,
                      radius: 12,
                      shadow: false,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            customerName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.body(
                              size: 15,
                              weight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          if (customerPhone.trim().isNotEmpty)
                            Text(
                              customerPhone,
                              style: AppText.body(
                                size: 12.5,
                                weight: FontWeight.w600,
                                color: AppColors.yellowSoft,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DarkMetaChip extends StatelessWidget {
  const _DarkMetaChip(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Text(
        text,
        style: AppText.body(
          size: 11,
          weight: FontWeight.w700,
          color: Colors.white.withValues(alpha: 0.85),
        ),
      ),
    );
  }
}

class _QuickAction3DCard extends StatefulWidget {
  const _QuickAction3DCard({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.accent,
    required this.tint,
    required this.iconBg,
    required this.iconColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final Color accent;
  final Color tint;
  final Color iconBg;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  State<_QuickAction3DCard> createState() => _QuickAction3DCardState();
}

class _QuickAction3DCardState extends State<_QuickAction3DCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final matrix = Matrix4.identity()
      ..setEntry(3, 2, 0.0012)
      ..rotateX(_pressed ? 0.04 : 0)
      ..scaleByDouble(_pressed ? 0.97 : 1.0, _pressed ? 0.97 : 1.0, 1.0, 1.0);

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        transform: matrix,
        transformAlignment: Alignment.center,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [widget.tint, Colors.white],
          ),
          border: Border.all(color: widget.accent.withValues(alpha: 0.25)),
          boxShadow: _pressed
              ? [
                  const BoxShadow(
                    color: Color(0x1A111713),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ]
              : [
                  BoxShadow(
                    color: widget.accent.withValues(alpha: 0.20),
                    blurRadius: 22,
                    spreadRadius: -8,
                    offset: const Offset(0, 12),
                  ),
                  const BoxShadow(
                    color: Color(0x0D111713),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: widget.iconBg,
                borderRadius: BorderRadius.circular(13),
                boxShadow: [
                  BoxShadow(
                    color: widget.accent.withValues(alpha: 0.28),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Icon(widget.icon, size: 20, color: widget.iconColor),
            ),
            const SizedBox(height: 12),
            Text(
              widget.label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.body(
                size: 13.5,
                weight: FontWeight.w800,
                color: AppColors.dark,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              widget.subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.body(
                size: 11.5,
                weight: FontWeight.w600,
                color: AppColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Detail3DCard extends StatelessWidget {
  const _Detail3DCard({
    required this.icon,
    required this.title,
    required this.iconBg,
    required this.iconColor,
    required this.child,
  });

  final IconData icon;
  final String title;
  final Color iconBg;
  final Color iconColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0x12000000)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F111713),
            blurRadius: 24,
            spreadRadius: -8,
            offset: Offset(0, 12),
          ),
          BoxShadow(
            color: Color(0x0D111713),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBadge(
                icon,
                size: 38,
                color: iconBg,
                iconColor: iconColor,
                radius: 12,
                shadow: false,
              ),
              const SizedBox(width: 10),
              Text(
                title.toUpperCase(),
                style: AppText.body(
                  size: 11.5,
                  weight: FontWeight.w800,
                  letterSpacing: 1.3,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _MiniMeta extends StatelessWidget {
  const _MiniMeta({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.light,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0x0D000000)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: AppText.body(
              size: 10,
              weight: FontWeight.w800,
              letterSpacing: 1.0,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.body(
              size: 13,
              weight: FontWeight.w800,
              color: AppColors.dark,
            ),
          ),
        ],
      ),
    );
  }
}

class _Secondary3DButton extends StatelessWidget {
  const _Secondary3DButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.bg,
    required this.borderColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color bg;
  final Color borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Ink(
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: color),
              const SizedBox(width: 8),
              Text(
                label,
                style: AppText.body(
                  size: 14,
                  weight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
        ),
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
    } else if (s.contains('FAILED') || s.contains('CANCEL') || s.contains('REJECT')) {
      bg = AppColors.red100;
      fg = AppColors.red900;
    } else if (s.contains('NEW') || s.contains('PENDING') || s.contains('AWAITING')) {
      bg = AppColors.amber100;
      fg = AppColors.amber900;
    } else {
      bg = AppColors.blue100;
      fg = AppColors.blue900;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
