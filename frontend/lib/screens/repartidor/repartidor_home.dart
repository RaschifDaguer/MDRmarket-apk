import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../utils/date_utils.dart';
import '../../providers/notification_provider.dart';
import '../../widgets/notification_bell.dart';
import '../delivery/delivery_profile_page.dart';

// Colores y constantes
const kPurple = Color(0xFF7C3AED);
const kPurpleLight = Color(0xFFEDE9FE);
const kPurpleMid = Color(0xFFA78BFA);
const kGrayBg = Color(0xFFF5F5F5);
const kDark = Color(0xFF1A1A2E);
const kGreen = Color(0xFF059669);
const kGreenLight = Color(0xFFD1FAE5);
const kAmber = Color(0xFFF59E0B);
const kRed = Color(0xFFDC2626);
const kRedLight = Color(0xFFFFF5F5);

// Models
class OrderModel {
  final String id;
  final String customer;
  final String address;
  final List<String> items;
  final String distance;
  final String earn;
  final String store;
  final String time;
  String status;

  OrderModel({
    required this.id,
    required this.customer,
    required this.address,
    required this.items,
    required this.distance,
    required this.earn,
    required this.store,
    required this.time,
    this.status = 'pending',
  });
}

class HistoryOrder {
  final String id;
  final String date;
  final String earn;
  final int rating;
  final String customer;
  final DateTime? rawDate;

  HistoryOrder({
    required this.id,
    required this.date,
    required this.earn,
    required this.rating,
    required this.customer,
    this.rawDate,
  });
}

// Root screen to embed in your app
class RepartidorHomeScreen extends StatefulWidget {
  const RepartidorHomeScreen({super.key});

  @override
  State<RepartidorHomeScreen> createState() => _RepartidorHomeState();
}

class _RepartidorHomeState extends State<RepartidorHomeScreen> {
  int _currentTab = 0;
  bool _online = true;

  final List<OrderModel> _pendingOrders = [
    OrderModel(
      id: 'ORD-1042',
      customer: 'María García',
      address: 'Av. Monseñor Rivero #345, Piso 2',
      items: ['2x Hamburguesa Clásica', '1x Refresco Grande'],
      distance: '1.2 km',
      earn: 'Bs. 18.00',
      store: 'Comerciante Demo',
      time: '12 min',
    ),
    OrderModel(
      id: 'ORD-1043',
      customer: 'Carlos Suárez',
      address: 'Calle Sucre #89, Barrio Equipetrol',
      items: ['1x Pizza Familiar', '1x Ensalada César'],
      distance: '2.8 km',
      earn: 'Bs. 25.00',
      store: 'Comercio Demo',
      time: '22 min',
    ),
  ];

  late final List<HistoryOrder> _history = () {
    final now = DateTime.now();
    final d1 = now.subtract(const Duration(hours: 2));
    final d2 = now.subtract(const Duration(hours: 18));
    final d3 = now.subtract(const Duration(days: 1, hours: 4));
    final d4 = now.subtract(const Duration(days: 2, hours: 6));
    return [
      HistoryOrder(id: 'ORD-1038', date: FechaUtil.relativaConHora(d1), earn: 'Bs. 20.00', rating: 5, customer: 'Ana Rodríguez', rawDate: d1),
      HistoryOrder(id: 'ORD-1031', date: FechaUtil.relativaConHora(d2), earn: 'Bs. 15.00', rating: 4, customer: 'Luis Pérez', rawDate: d2),
      HistoryOrder(id: 'ORD-1028', date: FechaUtil.relativaConHora(d3), earn: 'Bs. 22.00', rating: 5, customer: 'Sofía Torres', rawDate: d3),
      HistoryOrder(id: 'ORD-1020', date: FechaUtil.relativaConHora(d4), earn: 'Bs. 19.00', rating: 5, customer: 'Pedro Vidal', rawDate: d4),
    ];
  }();

  OrderModel? _activeOrder;

  void _acceptOrder(String id) {
    final order = _pendingOrders.firstWhere((o) => o.id == id);
    context.read<NotificationProvider>().notificarAsignacion(id);
    setState(() {
      _activeOrder = order;
      _pendingOrders.removeWhere((o) => o.id == id);
    });
  }

  void _rejectOrder(String id) {
    setState(() => _pendingOrders.removeWhere((o) => o.id == id));
  }

  void _completeDelivery() {
    setState(() => _activeOrder = null);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('¡Entrega completada!'), backgroundColor: Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kGrayBg,
      body: Column(
        children: [
          _TopBar(
            online: _online,
            onToggle: () => setState(() => _online = !_online),
          ),
          Expanded(
            child: IndexedStack(
              index: _currentTab,
              children: [
                InicioTab(
                  online: _online,
                  pendingOrders: _pendingOrders,
                  activeOrder: _activeOrder,
                  history: _history,
                  onAccept: _acceptOrder,
                  onReject: _rejectOrder,
                  onDelivered: _completeDelivery,
                ),
                PedidosTab(history: _history),
                const GananciasTab(),
                const DeliveryProfilePage(),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _BottomNav(
        current: _currentTab,
        onTap: (i) => setState(() => _currentTab = i),
      ),
    );
  }
}

// Top bar
class _TopBar extends StatelessWidget {
  final bool online;
  final VoidCallback onToggle;
  const _TopBar({required this.online, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 8,
        bottom: 10,
        left: 20,
        right: 20,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('MDRMarket', style: TextStyle(fontSize: 11, color: Colors.grey[500])),
              const Text(
                'Panel Repartidor',
                style: TextStyle(fontWeight: FontWeight.w800, color: kPurple, fontSize: 17),
              ),
            ],
          ),
          const NotificationBell(color: kPurple),
          GestureDetector(
            onTap: onToggle,
            child: Row(
              children: [
                Text(
                  online ? 'En línea' : 'Desconectado',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: online ? kGreen : Colors.grey,
                  ),
                ),
                const SizedBox(width: 8),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 44,
                  height: 24,
                  decoration: BoxDecoration(
                    color: online ? kGreen : Colors.grey[300],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: AnimatedAlign(
                    duration: const Duration(milliseconds: 200),
                    alignment: online ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.all(2),
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha:0.15), blurRadius: 4)],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Bottom nav
class _BottomNav extends StatelessWidget {
  final int current;
  final ValueChanged<int> onTap;
  const _BottomNav({required this.current, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final tabs = [
      {'icon': Icons.home_rounded, 'label': 'Inicio'},
      {'icon': Icons.delivery_dining_rounded, 'label': 'Pedidos'},
      {'icon': Icons.account_balance_wallet_rounded, 'label': 'Ganancias'},
      {'icon': Icons.person_rounded, 'label': 'Perfil'},
    ];

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFF0F0F0))),
      ),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom),
      child: Row(
        children: List.generate(tabs.length, (i) {
          final selected = i == current;
          return Expanded(
            child: GestureDetector(
              onTap: () => onTap(i),
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      tabs[i]['icon'] as IconData,
                      color: selected ? kPurple : Colors.grey[400],
                      size: 24,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tabs[i]['label'] as String,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                        color: selected ? kPurple : Colors.grey[400],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// Shared widgets
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  final Color? color;
  final Border? border;

  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.color,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding ?? const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color ?? Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: border,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: child,
    );
  }
}

class StarRating extends StatelessWidget {
  final double value;
  final double size;
  final int max;

  const StarRating({super.key, required this.value, this.size = 14, this.max = 5});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(max, (i) {
        return Icon(
          i < value ? Icons.star_rounded : Icons.star_outline_rounded,
          color: kAmber,
          size: size,
        );
      }),
    );
  }
}

class AppBadge extends StatelessWidget {
  final String text;
  final Color color;
  final Color bg;

  const AppBadge({
    super.key,
    required this.text,
    this.color = kPurple,
    this.bg = kPurpleLight,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(text, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}

class ChipTag extends StatelessWidget {
  final String text;
  const ChipTag({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: kGrayBg, borderRadius: BorderRadius.circular(20)),
      child: Text(text, style: const TextStyle(fontSize: 11, color: Color(0xFF555555))),
    );
  }
}

// Inicio tab and others
class InicioTab extends StatelessWidget {
  final bool online;
  final List<OrderModel> pendingOrders;
  final OrderModel? activeOrder;
  final List<HistoryOrder> history;
  final ValueChanged<String> onAccept;
  final ValueChanged<String> onReject;
  final VoidCallback onDelivered;

  const InicioTab({
    super.key,
    required this.online,
    required this.pendingOrders,
    required this.activeOrder,
    required this.history,
    required this.onAccept,
    required this.onReject,
    required this.onDelivered,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppCard(
            color: online ? kPurple : Colors.grey[600]!,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('¡Hola de nuevo!', style: TextStyle(color: Colors.white.withValues(alpha:0.85), fontSize: 12)),
                      const SizedBox(height: 2),
                      Text(
                        online ? 'Estás disponible para recibir pedidos' : 'Actívate para recibir pedidos',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                    ],
                  ),
                ),
                Icon(online ? Icons.delivery_dining : Icons.bedtime_outlined, size: 36, color: Colors.white),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _StatCard(icon: Icons.attach_money, value: 'Bs. 85', label: 'Hoy'),
              const SizedBox(width: 10),
              _StatCard(icon: Icons.inventory_2_outlined, value: '12', label: 'Entregas'),
              const SizedBox(width: 10),
              _StatCard(icon: Icons.star_rounded, value: '4.8', label: 'Tu rating'),
            ],
          ),
          const SizedBox(height: 16),
          if (activeOrder != null) ...[
            const _SectionTitle(icon: Icons.local_shipping_outlined, title: 'Entrega activa'),
            const SizedBox(height: 8),
            ActiveDeliveryCard(order: activeOrder!, onDelivered: onDelivered),
            const SizedBox(height: 16),
          ],
          if (online && pendingOrders.isNotEmpty) ...[
            const _SectionTitle(icon: Icons.inbox_outlined, title: 'Pedidos disponibles'),
            const SizedBox(height: 8),
            ...pendingOrders.map((o) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: OrderCard(order: o, onAccept: onAccept, onReject: onReject),
                )),
          ],
          if (online && pendingOrders.isEmpty && activeOrder == null)
            AppCard(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Column(
                    children: [
                      const Icon(Icons.access_time_outlined, size: 40, color: kPurple),
                      const SizedBox(height: 8),
                      const Text('Esperando pedidos...', style: TextStyle(fontWeight: FontWeight.w600, color: kDark)),
                      const SizedBox(height: 4),
                      Text('Te notificaremos cuando haya uno cerca.', style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 16),
          const _SectionTitle(icon: Icons.assignment_outlined, title: 'Últimas entregas'),
          const SizedBox(height: 8),
          ...history.take(3).map((h) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _HistoryRow(h: h),
              )),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  const _StatCard({required this.icon, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: AppCard(
        padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: kPurple),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w900, color: kDark, fontSize: 14)),
          Text(label, style: TextStyle(fontSize: 10, color: Colors.grey[600], fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final IconData icon;
  final String title;
  const _SectionTitle({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: kDark),
        const SizedBox(width: 6),
        Text(title, style: const TextStyle(fontWeight: FontWeight.w700, color: kDark, fontSize: 15)),
      ],
    );
  }
}

class _HistoryRow extends StatelessWidget {
  final HistoryOrder h;
  const _HistoryRow({required this.h});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(h.id, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: kDark)),
                const SizedBox(height: 2),
                Text('${h.date} · ${h.customer}', style: TextStyle(fontSize: 12, color: Colors.grey[500])),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(h.earn, style: const TextStyle(fontWeight: FontWeight.w700, color: kPurple)),
              const SizedBox(height: 4),
              StarRating(value: h.rating.toDouble()),
            ],
          ),
        ],
      ),
    );
  }
}

class OrderCard extends StatelessWidget {
  final OrderModel order;
  final ValueChanged<String> onAccept;
  final ValueChanged<String> onReject;

  const OrderCard({
    super.key,
    required this.order,
    required this.onAccept,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      border: Border.all(color: kPurpleLight, width: 1.5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(order.id, style: const TextStyle(fontWeight: FontWeight.w700, color: kDark, fontSize: 15)),
                  const SizedBox(width: 8),
                  const AppBadge(text: 'Nuevo pedido'),
                ],
              ),
              Text(order.earn, style: const TextStyle(color: kPurple, fontWeight: FontWeight.w700, fontSize: 16)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.store_rounded, size: 16, color: Colors.grey),
              const SizedBox(width: 6),
              Text(order.store, style: const TextStyle(fontSize: 13, color: Color(0xFF555555), fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.location_on_rounded, size: 16, color: Colors.grey),
              const SizedBox(width: 6),
              Expanded(
                child: Text(order.address, style: const TextStyle(fontSize: 13, color: Color(0xFF555555))),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 22),
            child: Text(order.items.join(' · '), style: TextStyle(fontSize: 12, color: Colors.grey[500])),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              ChipTag(text: order.time),
              ChipTag(text: order.distance),
              ChipTag(text: order.customer),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => onReject(order.id),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFE5E7EB)),
                    foregroundColor: Colors.grey,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Text('Rechazar', style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: () => onAccept(order.id),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPurple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    elevation: 0,
                  ),
                  child: const Text('✓ Aceptar pedido', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ActiveDeliveryCard extends StatefulWidget {
  final OrderModel order;
  final VoidCallback onDelivered;

  const ActiveDeliveryCard({super.key, required this.order, required this.onDelivered});

  @override
  State<ActiveDeliveryCard> createState() => _ActiveDeliveryCardState();
}

class _ActiveDeliveryCardState extends State<ActiveDeliveryCard> {
  int _step = 0;
  final _steps = ['Yendo al comercio', 'Pedido recogido', 'Entregando al cliente'];

  @override
  Widget build(BuildContext context) {
    return AppCard(
      border: Border.all(color: kPurple, width: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(widget.order.id, style: const TextStyle(fontWeight: FontWeight.w700, color: kDark, fontSize: 15)),
              const AppBadge(text: 'En curso', color: kGreen, bg: kGreenLight),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: List.generate(_steps.length, (i) {
              final done = i < _step;
              final active = i == _step;
              return Expanded(
                child: Row(
                  children: [
                    if (i > 0)
                      Expanded(
                        child: Container(
                          height: 2,
                          color: done || active ? kPurple : const Color(0xFFE5E7EB),
                        ),
                      ),
                    Column(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: done || active ? kPurple : const Color(0xFFE5E7EB),
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: done
                                ? const Icon(Icons.check, color: Colors.white, size: 14)
                                : Text(
                                    '${i + 1}',
                                    style: TextStyle(
                                      color: active ? Colors.white : Colors.grey,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        SizedBox(
                          width: 70,
                          child: Text(
                            _steps[i],
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 9,
                              color: done || active ? kPurple : Colors.grey,
                              fontWeight: active ? FontWeight.w700 : FontWeight.w400,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (i < _steps.length - 1)
                      Expanded(
                        child: Container(
                          height: 2,
                          color: done ? kPurple : const Color(0xFFE5E7EB),
                        ),
                      ),
                  ],
                ),
              );
            }),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: kGrayBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(_step < 2 ? Icons.store_rounded : Icons.location_on_rounded, color: kPurple, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_step < 2 ? widget.order.store : 'Destino del cliente', style: const TextStyle(fontWeight: FontWeight.w600, color: kDark, fontSize: 13)),
                      Text(_step < 2 ? '${widget.order.store} · ${widget.order.distance}' : widget.order.address, style: const TextStyle(fontSize: 12, color: Color(0xFF555555))),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                if (_step < _steps.length - 1) {
                  setState(() => _step++);
                } else {
                  widget.onDelivered();
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _step == _steps.length - 1 ? kGreen : kPurple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(vertical: 13),
                elevation: 0,
              ),
              child: Text(
                _step == 0 ? 'Llegué al comercio →' : _step == 1 ? 'Pedido recogido →' : '✓ Confirmar entrega',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class RatingModal extends StatefulWidget {
  final OrderModel order;
  const RatingModal({super.key, required this.order});

  @override
  State<RatingModal> createState() => _RatingModalState();
}

class _RatingModalState extends State<RatingModal> {
  int _rating = 5;
  final _commentCtrl = TextEditingController();

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.celebration_outlined, size: 48, color: kAmber),
            const SizedBox(height: 8),
            const Text('¡Entrega completada!', style: TextStyle(fontWeight: FontWeight.w800, color: kDark, fontSize: 18)),
            const SizedBox(height: 4),
            Text('${widget.order.id} · ${widget.order.earn}', style: TextStyle(color: Colors.grey[500], fontSize: 13)),
            const SizedBox(height: 16),
            const Text('¿Cómo fue la entrega?', style: TextStyle(fontWeight: FontWeight.w600, color: kDark)),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (i) {
                return GestureDetector(
                  onTap: () => setState(() => _rating = i + 1),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Icon(
                      i < _rating ? Icons.star_rounded : Icons.star_outline_rounded,
                      color: kAmber,
                      size: 36,
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _commentCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Comentario opcional...',
                hintStyle: TextStyle(color: Colors.grey[400]),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                ),
                contentPadding: const EdgeInsets.all(12),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPurple,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  elevation: 0,
                ),
                child: const Text('Enviar calificación', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PedidosTab extends StatefulWidget {
  final List<HistoryOrder> history;
  const PedidosTab({super.key, required this.history});

  @override
  State<PedidosTab> createState() => _PedidosTabState();
}

class _PedidosTabState extends State<PedidosTab> {
  String _filtro = 'Todos';

  List<HistoryOrder> get _filtered {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return widget.history.where((h) {
      if (_filtro == 'Todos') return true;
      final parsed = FechaUtil.parsear(h.rawDate);
      if (parsed == null) return true;
      if (_filtro == 'Hoy') return parsed.isAfter(today);
      if (_filtro == 'Esta semana') return parsed.isAfter(today.subtract(const Duration(days: 7)));
      if (_filtro == 'Este mes') return parsed.month == now.month && parsed.year == now.year;
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['Todos', 'Hoy', 'Esta semana', 'Este mes'].map((label) {
                final selected = label == _filtro;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _filtro = label),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: selected ? kPurple : kGrayBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(label, style: TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600,
                        color: selected ? Colors.white : Colors.grey[600],
                      )),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.inbox_outlined, size: 40, color: Colors.grey[300]),
                  const SizedBox(height: 8),
                  Text('Sin entregas en "$_filtro"', style: TextStyle(color: Colors.grey[500])),
                ]))
              : ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemCount: items.length,
                  itemBuilder: (_, i) {
                    final h = items[i];
                    return GestureDetector(
                      onTap: () => _showDetail(context, h),
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: AppCard(
                          padding: const EdgeInsets.all(10),
                          child: Row(children: [
                            Container(
                              width: 32, height: 32,
                              decoration: BoxDecoration(color: kPurpleLight, borderRadius: BorderRadius.circular(8)),
                              child: const Icon(Icons.delivery_dining_rounded, color: kPurple, size: 18),
                            ),
                            const SizedBox(width: 10),
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(h.id, style: const TextStyle(fontWeight: FontWeight.w700, color: kDark, fontSize: 13)),
                              Text('${h.date} · ${h.customer}', style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                            ])),
                            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                              Text(h.earn, style: const TextStyle(fontWeight: FontWeight.w800, color: kPurple, fontSize: 13)),
                              StarRating(value: h.rating.toDouble(), size: 11),
                            ]),
                          ]),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  void _showDetail(BuildContext context, HistoryOrder h) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(h.id, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: kDark)),
            const AppBadge(text: 'Entregado', color: kGreen, bg: kGreenLight),
          ]),
          const SizedBox(height: 14),
          _detailRow(Icons.person_outline, 'Cliente', h.customer),
          _detailRow(Icons.calendar_today, 'Fecha', h.date),
          _detailRow(Icons.attach_money, 'Ganancia', h.earn),
          _detailRow(Icons.star_rounded, 'Calificación', '${h.rating}/5 estrellas'),
          const SizedBox(height: 12),
        ]),
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(children: [
        Icon(icon, color: kPurple, size: 18),
        const SizedBox(width: 10),
        Text('$label: ', style: TextStyle(fontSize: 13, color: Colors.grey[600])),
        Expanded(child: Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: kDark))),
      ]),
    );
  }
}

class GananciasTab extends StatelessWidget {
  const GananciasTab({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppCard(
            color: kPurple,
            padding: const EdgeInsets.all(10),
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Esta semana', style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 10)),
                const Text('Bs. 420.00', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 22)),
                Text('12 entregas', style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 10)),
              ])),
              const Icon(Icons.account_balance_wallet_rounded, color: Colors.white38, size: 32),
            ]),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 4,
            crossAxisSpacing: 6,
            mainAxisSpacing: 6,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 0.85,
            children: [
              _EarningCard(label: FechaUtil.relativa(DateTime.now()), value: 'Bs. 85.00', sub: '5 entregas', icon: Icons.calendar_today),
              _EarningCard(label: FechaUtil.relativa(DateTime.now().subtract(const Duration(days: 1))), value: 'Bs. 110.00', sub: '7 entregas', icon: Icons.event),
              const _EarningCard(label: 'Propinas', value: 'Bs. 25.00', sub: 'esta semana', icon: Icons.favorite_outline),
              const _EarningCard(label: 'Bonos', value: 'Bs. 30.00', sub: 'hora punta', icon: Icons.emoji_events_outlined),
            ],
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Actividad semanal', style: TextStyle(fontWeight: FontWeight.w700, color: kDark, fontSize: 14)),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: () {
                    final hoy = DateTime.now().weekday; // 1=Lun ... 7=Dom
                    const dias = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
                    const vals = [55, 80, 65, 110, 85, 45, 25];
                    const alts = [40.0, 60.0, 50.0, 80.0, 65.0, 35.0, 20.0];
                    return List.generate(7, (i) => _Bar(
                      label: dias[i],
                      height: alts[i],
                      value: 'Bs.${vals[i]}',
                      highlighted: (i + 1) == hoy,
                    ));
                  }(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const _SectionTitle(icon: Icons.receipt_long_outlined, title: 'Desglose reciente'),
          const SizedBox(height: 8),
          ...[
            ('ORD-1038', FechaUtil.relativaConHora(DateTime.now().subtract(const Duration(hours: 2))), 'Bs. 20.00'),
            ('ORD-1031', FechaUtil.relativaConHora(DateTime.now().subtract(const Duration(hours: 18))), 'Bs. 15.00'),
            ('ORD-1028', FechaUtil.relativaConHora(DateTime.now().subtract(const Duration(days: 1, hours: 4))), 'Bs. 22.00'),
          ].map((e) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(e.$1, style: const TextStyle(fontWeight: FontWeight.w600, color: kDark, fontSize: 13)),
                          Text(e.$2, style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                        ],
                      ),
                      Text(e.$3, style: const TextStyle(fontWeight: FontWeight.w700, color: kPurple)),
                    ],
                  ),
                ),
              )),
        ],
      ),
    );
  }
}

class _EarningCard extends StatelessWidget {
  final String label;
  final String value;
  final String sub;
  final IconData icon;

  const _EarningCard({required this.label, required this.value, required this.sub, required this.icon});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(6),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, size: 16, color: kPurple),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w900, color: kDark, fontSize: 15)),
        Text(label, style: TextStyle(fontSize: 10, color: Colors.grey[600], fontWeight: FontWeight.w600)),
        Text(sub, style: const TextStyle(fontSize: 9, color: kPurple)),
      ]),
    );
  }
}

class _Bar extends StatelessWidget {
  final String label;
  final double height;
  final String value;
  final bool highlighted;

  const _Bar({required this.label, required this.height, required this.value, this.highlighted = false});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 8, color: highlighted ? kPurple : Colors.grey[400], fontWeight: highlighted ? FontWeight.w700 : FontWeight.w400)),
        const SizedBox(height: 4),
        Container(
          width: 28,
          height: height,
          decoration: BoxDecoration(
            color: highlighted ? kPurple : kPurpleLight,
            borderRadius: BorderRadius.circular(6),
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(fontSize: 11, color: highlighted ? kPurple : Colors.grey[500], fontWeight: highlighted ? FontWeight.w700 : FontWeight.w400)),
      ],
    );
  }
}

