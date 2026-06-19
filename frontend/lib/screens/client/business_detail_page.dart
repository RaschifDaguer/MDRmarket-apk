import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/negocio_model.dart';
import '../../models/producto_model.dart';
import '../../providers/cart_provider.dart';
import '../../providers/product_provider.dart';
import '../../widgets/network_image_with_fallback.dart';

class BusinessDetailPage extends StatefulWidget {
  final NegocioModel negocio;

  const BusinessDetailPage({super.key, required this.negocio});

  @override
  State<BusinessDetailPage> createState() => _BusinessDetailPageState();
}

class _BusinessDetailPageState extends State<BusinessDetailPage> {
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadProducts());
  }

  Future<void> _loadProducts() async {
    setState(() => _isLoading = true);
    await context.read<ProductProvider>().cargarProductosPorComercio(widget.negocio.uid);
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductProvider>();
    final productos = provider.productos;
    final n = widget.negocio;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FE),
      body: CustomScrollView(
        slivers: [
          // ── Header con imagen ──
          SliverAppBar(
            expandedHeight: 180,
            pinned: true,
            backgroundColor: Colors.deepPurple,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(n.nombreNegocio,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              background: n.bannerFoto != null
                  ? Stack(fit: StackFit.expand, children: [
                      NetworkImageWithFallback(
                        imageUrl: n.bannerFoto,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.6),
                            ],
                          ),
                        ),
                      ),
                    ])
                  : Container(
                      color: Colors.deepPurple.shade300,
                      child: const Icon(Icons.storefront_rounded,
                          size: 60, color: Colors.white54),
                    ),
            ),
          ),

          // ── Info del negocio ──
          SliverToBoxAdapter(
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.all(16),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: Colors.purple.shade50,
                  child: n.fotoPerfil != null && n.fotoPerfil!.isNotEmpty
                      ? ClipOval(
                          child: NetworkImageWithFallback(
                            imageUrl: n.fotoPerfil,
                            width: 48, height: 48, fit: BoxFit.cover,
                          ))
                      : const Icon(Icons.storefront, color: Colors.deepPurple, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (n.descripcion != null && n.descripcion!.isNotEmpty)
                      Text(n.descripcion!,
                          style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                          maxLines: 3, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 8),
                    Wrap(spacing: 8, runSpacing: 6, children: [
                      if (n.rating != null)
                        _infoBadge(Icons.star_rounded, n.rating!.toStringAsFixed(1),
                            Colors.amber, const Color(0xFFFFF8E1)),
                      if (n.totalVentas != null)
                        _infoBadge(Icons.shopping_bag_outlined, '${n.totalVentas} ventas',
                            Colors.deepPurple, const Color(0xFFF3E5F5)),
                      if (n.direccion != null)
                        _infoBadge(Icons.location_on_outlined, n.direccion!,
                            Colors.deepPurple, const Color(0xFFEDE7F6)),
                    ]),
                  ],
                )),
              ]),
            ),
          ),

          // ── Título productos ──
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(children: [
                const Icon(Icons.inventory_2_rounded, size: 18, color: Colors.deepPurple),
                const SizedBox(width: 8),
                const Text('Productos',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const Spacer(),
                if (!_isLoading)
                  Text('${productos.length} items',
                      style: TextStyle(fontSize: 12, color: Colors.grey[500])),
              ]),
            ),
          ),

          // ── Grid de productos ──
          if (_isLoading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator(color: Colors.deepPurple)),
            )
          else if (productos.isEmpty)
            SliverFillRemaining(
              child: Center(child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.inventory_2_outlined, size: 50, color: Colors.grey[300]),
                  const SizedBox(height: 12),
                  Text('Sin productos disponibles',
                      style: TextStyle(color: Colors.grey[500])),
                ],
              )),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: MediaQuery.of(context).size.width > 900 ? 5 : 4,
                  childAspectRatio: 0.75,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) => _productCard(productos[index]),
                  childCount: productos.length,
                ),
              ),
            ),

          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }

  Widget _infoBadge(IconData icon, String text, Color iconColor, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 13, color: iconColor),
        const SizedBox(width: 4),
        Flexible(
          child: Text(text,
              style: TextStyle(fontSize: 11, color: Colors.grey[800],
                  fontWeight: FontWeight.w500),
              maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ]),
    );
  }

  // ── Product Card ──────────────────────────────────────────────────────────

  Widget _productCard(Producto p) {
    final tieneOferta = p.enOferta && p.precioOferta != null;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Imagen
        Expanded(
          child: Stack(children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
              child: p.fotoPrincipal != null
                  ? NetworkImageWithFallback(
                      imageUrl: p.fotoPrincipal,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    )
                  : Container(
                      color: Colors.purple.shade50,
                      child: const Center(
                        child: Icon(Icons.shopping_bag_rounded,
                            color: Colors.deepPurple, size: 28),
                      ),
                    ),
            ),
            if (tieneOferta)
              Positioned(
                left: 4, top: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '-${((1 - p.precioOferta! / p.precio) * 100).round()}%',
                    style: const TextStyle(color: Colors.white, fontSize: 8,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            Positioned(
              right: 4, bottom: 4,
              child: GestureDetector(
                onTap: () => _addToCart(p),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.deepPurple,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(Icons.add_rounded,
                      color: Colors.white, size: 14),
                ),
              ),
            ),
          ]),
        ),
        // Info
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p.nombre,
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 11)),
            const SizedBox(height: 3),
            if (tieneOferta)
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Bs. ${p.precioOferta!.toStringAsFixed(2)}',
                    style: const TextStyle(color: Colors.deepPurple,
                        fontWeight: FontWeight.bold, fontSize: 12)),
                Text('Bs. ${p.precio.toStringAsFixed(2)}',
                    style: TextStyle(fontSize: 9, color: Colors.grey[500],
                        decoration: TextDecoration.lineThrough)),
              ])
            else
              Text('Bs. ${p.precio.toStringAsFixed(2)}',
                  style: const TextStyle(color: Colors.deepPurple,
                      fontWeight: FontWeight.bold, fontSize: 12)),
          ]),
        ),
      ]),
    );
  }

  void _addToCart(Producto producto) {
    final cart = context.read<CartProvider>();
    final result = cart.addToCart(producto);

    if (result == 'ok') {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('${producto.nombre} agregado'),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 1),
      ));
      return;
    }

    if (result == 'categoria_diferente') {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Categoría diferente'),
          content: const Text(
            'Solo puedes agregar productos de la misma categoría.\n¿Vaciar carrito y agregar este?',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context),
                child: const Text('Cancelar')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.amber[800]),
              onPressed: () {
                cart.clearCart();
                cart.addToCart(producto);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: const Text('Carrito reiniciado con nueva categoría'),
                  backgroundColor: Colors.amber[800],
                ));
              },
              child: const Text('Vaciar y Cambiar'),
            ),
          ],
        ),
      );
    }
  }
}
