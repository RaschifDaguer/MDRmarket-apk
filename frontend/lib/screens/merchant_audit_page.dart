import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../utils/date_utils.dart';

class MerchantAuditPage extends StatefulWidget {
  final String? merchantUid;
  const MerchantAuditPage({super.key, this.merchantUid});

  @override
  State<MerchantAuditPage> createState() => _MerchantAuditPageState();
}

class _MerchantAuditPageState extends State<MerchantAuditPage> {

  Map<String, dynamic>? _resumen;
  List<Map<String, dynamic>> _pedidos = [];

  bool _cargando     = true;
  bool _cargandoMas  = false;
  bool _hayMas       = true;
  int  _pagina       = 1;

  String _filtro = 'todas'; // todas | pendiente | transferido

  @override
  void initState() {
    super.initState();
    _cargar(resetear: true);
  }

  Future<void> _cargar({bool resetear = false}) async {
    if (!_hayMas && !resetear) return;
    if (_cargandoMas && !resetear) return;

    if (resetear) {
      _pagina = 1;
      _hayMas = true;
      _pedidos = [];
      setState(() => _cargando = true);
    } else {
      setState(() => _cargandoMas = true);
    }

    try {
      final raw = await ApiService().merchantAudit(
        comercianteId:     widget.merchantUid,
        estadoLiquidacion: _filtro == 'todas' ? null : _filtro,
        pagina:            _pagina,
      );

      if (!mounted) return;

      final resumen   = raw['resumen'] as Map<String, dynamic>?;
      final items     = (raw['pedidos'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      final ultimaPag = (raw['ultima_pagina'] as num?)?.toInt() ?? 1;

      setState(() {
        if (resumen != null) _resumen = resumen;
        _pedidos = resetear ? items : [..._pedidos, ...items];
        _hayMas      = _pagina < ultimaPag;
        _pagina     += 1;
        _cargando    = false;
        _cargandoMas = false;
      });
    } catch (_) {
      if (mounted) setState(() { _cargando = false; _cargandoMas = false; });
    }
  }

  void _setFiltro(String f) {
    if (_filtro == f) return;
    setState(() => _filtro = f);
    _cargar(resetear: true);
  }

  Future<void> _refrescar() => _cargar(resetear: true);

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        title: const Text('Auditoría Financiera',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
        backgroundColor: const Color(0xFF1A237E),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Actualizar',
            onPressed: _refrescar,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refrescar,
        color: const Color(0xFF1A237E),
        child: _cargando
            ? const Center(child: CircularProgressIndicator(color: Color(0xFF1A237E)))
            : CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(child: _buildResumen()),
                  SliverToBoxAdapter(child: _buildMesBar()),
                  SliverToBoxAdapter(child: _buildFiltros()),
                  if (_pedidos.isEmpty)
                    SliverFillRemaining(child: _buildVacio())
                  else
                    SliverList.builder(
                      itemCount: _pedidos.length + (_hayMas ? 1 : 0),
                      itemBuilder: (_, i) {
                        if (i == _pedidos.length) {
                          if (!_cargandoMas) _cargar();
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 24),
                            child: Center(child: CircularProgressIndicator(
                                color: Color(0xFF1A237E), strokeWidth: 2)),
                          );
                        }
                        return _buildPedidoTile(_pedidos[i]);
                      },
                    ),
                  const SliverToBoxAdapter(child: SizedBox(height: 32)),
                ],
              ),
      ),
    );
  }

  // ── 3 Tarjetas resumen ────────────────────────────────────────────────────

  Widget _buildResumen() {
    final ventas   = (_resumen?['ventas_brutas']       as num?)?.toDouble() ?? 0;
    final comision = (_resumen?['comision_plataforma']  as num?)?.toDouble() ?? 0;
    final balance  = (_resumen?['balance_neto']         as num?)?.toDouble() ?? 0;
    final pct      = (_resumen?['comision_porcentaje']  as num?)?.toInt() ?? 10;
    final total    = (_resumen?['total_pedidos']        as num?)?.toInt() ?? 0;

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Column(children: [
        Row(children: [
          const Icon(Icons.storefront_rounded, color: Color(0xFF1A237E), size: 20),
          const SizedBox(width: 8),
          Text('Resumen de Ventas',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15,
                  color: Colors.grey[800])),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFFE8EAF6),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text('$total pedidos',
                style: const TextStyle(color: Color(0xFF1A237E),
                    fontSize: 11, fontWeight: FontWeight.w600)),
          ),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: _card(
            label:  'Ventas Brutas',
            monto:  ventas,
            icon:   Icons.shopping_bag_rounded,
            bgColor:   const Color(0xFFF5F5F5),
            iconColor: const Color(0xFF546E7A),
            textColor: const Color(0xFF37474F),
          )),
          const SizedBox(width: 10),
          Expanded(child: _card(
            label:  'Comisión App ($pct%)',
            monto:  comision,
            icon:   Icons.percent_rounded,
            bgColor:   const Color(0xFFFFEBEE),
            iconColor: const Color(0xFFC62828),
            textColor: const Color(0xFFC62828),
          )),
          const SizedBox(width: 10),
          Expanded(child: _card(
            label:  'Balance Neto',
            monto:  balance,
            icon:   Icons.account_balance_wallet_rounded,
            bgColor:   const Color(0xFFE8F5E9),
            iconColor: const Color(0xFF2E7D32),
            textColor: const Color(0xFF2E7D32),
          )),
        ]),
        const SizedBox(height: 12),
      ]),
    );
  }

  Widget _card({
    required String label,
    required double monto,
    required IconData icon,
    required Color bgColor,
    required Color iconColor,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: iconColor.withValues(alpha: 0.15)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        const SizedBox(height: 10),
        Text(label,
            style: TextStyle(color: Colors.grey[600], fontSize: 10.5,
                fontWeight: FontWeight.w500)),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            'Bs. ${monto.toStringAsFixed(2)}',
            style: TextStyle(
              color: textColor,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.3,
            ),
          ),
        ),
      ]),
    );
  }

  // ── Barra del mes ─────────────────────────────────────────────────────────

  Widget _buildMesBar() {
    final vMes = (_resumen?['ventas_mes']   as num?)?.toDouble() ?? 0;
    final cMes = (_resumen?['comision_mes'] as num?)?.toDouble() ?? 0;
    final bMes = (_resumen?['balance_mes']  as num?)?.toDouble() ?? 0;

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F7FF),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFDDE3F8)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _mesStat('Ventas del mes', vMes, const Color(0xFF546E7A)),
            _divider(),
            _mesStat('Comisión mes', cMes, const Color(0xFFC62828)),
            _divider(),
            _mesStat('Neto del mes', bMes, const Color(0xFF2E7D32)),
          ],
        ),
      ),
    );
  }

  Widget _divider() =>
      Container(width: 1, height: 32, color: const Color(0xFFCFD8DC));

  Widget _mesStat(String label, double v, Color color) => Column(children: [
    Text(label, style: TextStyle(color: Colors.grey[500], fontSize: 10)),
    const SizedBox(height: 3),
    Text('Bs. ${v.toStringAsFixed(0)}',
        style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.bold)),
  ]);

  // ── Filtros ───────────────────────────────────────────────────────────────

  Widget _buildFiltros() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Divider(height: 1, color: Color(0xFFECEFF1)),
        const SizedBox(height: 12),
        Text('Historial de Pedidos',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14,
                color: Colors.grey[800])),
        const SizedBox(height: 10),
        Row(children: [
          _filtroChip('Todas',       'todas'),
          const SizedBox(width: 8),
          _filtroChip('Pendientes',  'pendiente'),
          const SizedBox(width: 8),
          _filtroChip('Liquidadas',  'transferido'),
        ]),
        const SizedBox(height: 8),
      ]),
    );
  }

  Widget _filtroChip(String label, String valor) {
    final activo = _filtro == valor;
    return GestureDetector(
      onTap: () => _setFiltro(valor),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: activo ? const Color(0xFF1A237E) : const Color(0xFFF0F0F0),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: activo ? const Color(0xFF1A237E) : const Color(0xFFE0E0E0),
          ),
        ),
        child: Text(label,
            style: TextStyle(
              color: activo ? Colors.white : Colors.grey[700],
              fontSize: 12,
              fontWeight: activo ? FontWeight.bold : FontWeight.w500,
            )),
      ),
    );
  }

  // ── Tile de pedido ────────────────────────────────────────────────────────

  Widget _buildPedidoTile(Map<String, dynamic> p) {
    final pedidoId  = p['pedido_id'] ?? '—';
    final fecha     = FechaUtil.relativaConHora(FechaUtil.parsear(p['fecha']));
    final subtotal  = (p['subtotal_productos'] as num?)?.toDouble() ?? 0;
    final comision  = (p['comision_app']       as num?)?.toDouble() ?? 0;
    final neto      = (p['monto_neto']         as num?)?.toDouble() ?? 0;
    final estado    = p['estado_liquidacion']   as String? ?? 'pendiente';
    final liquidado = estado == 'transferido';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          // Icono
          Container(
            width: 46, height: 46,
            decoration: BoxDecoration(
              color: const Color(0xFFE8EAF6),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(Icons.receipt_long_rounded,
                color: Color(0xFF1A237E), size: 22),
          ),
          const SizedBox(width: 12),
          // Info
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Pedido #$pedidoId',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
              const SizedBox(height: 4),
              Row(children: [
                Icon(Icons.calendar_today_rounded, size: 11,
                    color: Colors.grey[400]),
                const SizedBox(width: 4),
                Text(fecha,
                    style: TextStyle(color: Colors.grey[500], fontSize: 11)),
                const SizedBox(width: 8),
                _estadoBadge(liquidado),
              ]),
              const SizedBox(height: 6),
              Row(children: [
                Text('Venta: Bs. ${subtotal.toStringAsFixed(2)}',
                    style: TextStyle(color: Colors.grey[500], fontSize: 10.5)),
                const SizedBox(width: 8),
                Text('Com: −Bs. ${comision.toStringAsFixed(2)}',
                    style: const TextStyle(color: Color(0xFFC62828), fontSize: 10.5)),
              ]),
            ],
          )),
          // Monto neto
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Bs. ${neto.toStringAsFixed(2)}',
                style: const TextStyle(
                  color: Color(0xFF2E7D32),
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 2),
              Text('neto',
                  style: TextStyle(color: Colors.grey[400], fontSize: 10)),
            ],
          ),
        ]),
      ),
    );
  }

  Widget _estadoBadge(bool liquidado) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: liquidado ? const Color(0xFFE8F5E9) : const Color(0xFFFFF8E1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(
          liquidado ? Icons.check_circle_rounded : Icons.schedule_rounded,
          size: 10,
          color: liquidado ? const Color(0xFF2E7D32) : const Color(0xFFF57F17),
        ),
        const SizedBox(width: 3),
        Text(
          liquidado ? 'Transferido' : 'Pendiente',
          style: TextStyle(
            color: liquidado ? const Color(0xFF2E7D32) : const Color(0xFFF57F17),
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ]),
    );
  }

  // ── Vacío ─────────────────────────────────────────────────────────────────

  Widget _buildVacio() => Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(Icons.receipt_long_rounded, size: 70, color: Colors.grey[300]),
      const SizedBox(height: 16),
      Text('Sin pedidos completados',
          style: TextStyle(color: Colors.grey[500], fontSize: 15)),
      if (_filtro != 'todas') ...[
        const SizedBox(height: 12),
        TextButton.icon(
          icon: const Icon(Icons.filter_alt_off_rounded, size: 16),
          label: const Text('Ver todas'),
          onPressed: () => _setFiltro('todas'),
        ),
      ],
    ]),
  );

}
