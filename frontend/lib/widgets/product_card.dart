import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:provider/provider.dart';
import '../models/producto_model.dart';
import '../providers/product_provider.dart';
import 'network_image_with_fallback.dart';

class ProductCard extends StatelessWidget {
  final Producto producto;
  final VoidCallback onAddToCart;
  final VoidCallback? onTap;

  const ProductCard({
    Key? key,
    required this.producto,
    required this.onAddToCart,
    this.onTap,
  }) : super(key: key);

  void _mostrarComentarios(BuildContext context) {
    final provider = Provider.of<ProductProvider>(context, listen: false);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => ProductComentariosSheet(
        productoNombre: producto.nombre,
        fetch: () => provider.getCalificacionesProducto(producto.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double rating = (producto.rating ?? 0.0).toDouble();
    final int resenas = producto.numeroResenas ?? 0;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                Hero(
                  tag: 'prod_${producto.id}',
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                    child: producto.fotoPrincipal != null
                        ? NetworkImageWithFallback(
                            imageUrl: producto.fotoPrincipal,
                            width: double.infinity,
                            height: 100,
                            fit: BoxFit.cover,
                          )
                        : Container(
                            width: double.infinity,
                            height: 100,
                            color: Colors.deepPurple.withValues(alpha: 0.05),
                            child: const Icon(Icons.fastfood, color: Colors.deepPurple, size: 32),
                          ),
                  ),
                ),
                if (producto.enOferta && producto.precioOferta != null)
                  Positioned(
                    left: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '-${((1 - producto.precioOferta! / producto.precio) * 100).round()}%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  right: 10,
                  bottom: 10,
                  child: GestureDetector(
                    onTap: onAddToCart,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.deepPurple,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.deepPurple.withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.add_shopping_cart, color: Colors.white, size: 20),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    producto.nombre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    producto.descripcion ?? 'Sin descripción',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 8),
                  if (producto.enOferta && producto.precioOferta != null) ...[
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(children: [
                        Text('Bs. ${producto.precioOferta!.toStringAsFixed(2)}',
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.deepPurple)),
                        const SizedBox(width: 4),
                        Text('Bs. ${producto.precio.toStringAsFixed(2)}',
                          style: TextStyle(fontSize: 11, color: Colors.grey[500], decoration: TextDecoration.lineThrough)),
                      ]),
                    ),
                  ] else
                    Text('Bs. ${producto.precio.toStringAsFixed(2)}',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.deepPurple)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      RatingBarIndicator(
                        rating: rating,
                        itemBuilder: (_, _) => const Icon(Icons.star, color: Colors.amber),
                        itemCount: 5,
                        itemSize: 13.0,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        rating > 0 ? rating.toStringAsFixed(1) : 'Nuevo',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[800],
                        ),
                      ),
                    ],
                  ),
                  if (resenas > 0) ...[
                    const SizedBox(height: 2),
                    GestureDetector(
                      onTap: () => _mostrarComentarios(context),
                      child: Text(
                        'Ver $resenas ${resenas == 1 ? 'reseña' : 'reseñas'}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.deepPurple,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProductComentariosSheet extends StatefulWidget {
  final String productoNombre;
  final Future<Map<String, dynamic>> Function() fetch;

  const ProductComentariosSheet({
    super.key,
    required this.productoNombre,
    required this.fetch,
  });

  @override
  State<ProductComentariosSheet> createState() => _ProductComentariosSheetState();
}

class _ProductComentariosSheetState extends State<ProductComentariosSheet> {
  late final Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.fetch();
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      maxChildSize: 0.92,
      minChildSize: 0.3,
      expand: false,
      builder: (_, scrollController) => Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              widget.productoNombre,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 8),
          const Divider(),
          Expanded(
            child: FutureBuilder<Map<String, dynamic>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Error al cargar reseñas',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  );
                }

                // Unwrap Laravel 'data' wrapper in case the service didn't
                final rawData = snapshot.data!;
                final data = rawData.containsKey('data') &&
                        rawData['data'] is Map<String, dynamic>
                    ? rawData['data'] as Map<String, dynamic>
                    : rawData;

                // Find the review list under whichever key the backend uses
                List<dynamic> resenas = const [];
                for (final key in ['resenas', 'calificaciones', 'reviews', 'data']) {
                  if (data[key] is List) {
                    resenas = data[key] as List<dynamic>;
                    break;
                  }
                }

                // Try multiple key names the backend might use for the average
                final dynamic ratingRaw = data['rating_promedio']
                    ?? data['promedio']
                    ?? data['avg_rating']
                    ?? data['rating']
                    ?? data['calificacion_promedio'];
                double ratingPromedio = (ratingRaw as num?)?.toDouble() ?? 0.0;
                final int total = (data['total'] as num?)?.toInt()
                    ?? (data['count'] as num?)?.toInt()
                    ?? resenas.length;

                // If API returned 0 but we have reviews, calculate locally
                if (ratingPromedio == 0.0 && resenas.isNotEmpty) {
                  final sum = resenas.fold<double>(0.0, (acc, r) {
                    final rev = r as Map<String, dynamic>;
                    return acc +
                        ((rev['estrellas_producto'] ?? rev['estrellas'] ?? 0) as num)
                            .toDouble();
                  });
                  ratingPromedio = sum / resenas.length;
                }

                if (resenas.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.rate_review_outlined, size: 48, color: Colors.grey.shade400),
                        const SizedBox(height: 12),
                        Text('Sin reseñas todavía',
                            style: TextStyle(color: Colors.grey.shade600)),
                      ],
                    ),
                  );
                }

                return ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    // Rating summary header
                    Container(
                      padding: const EdgeInsets.all(16),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.deepPurple.shade50,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Text(
                            ratingPromedio.toStringAsFixed(1),
                            style: const TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.bold,
                              color: Colors.deepPurple,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              RatingBarIndicator(
                                rating: ratingPromedio,
                                itemBuilder: (_, _) =>
                                    const Icon(Icons.star, color: Colors.amber),
                                itemCount: 5,
                                itemSize: 20.0,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '$total ${total == 1 ? 'reseña' : 'reseñas'}',
                                style: TextStyle(
                                    color: Colors.grey.shade600, fontSize: 13),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    // Individual reviews
                    ...resenas.map((r) {
                      final review = r as Map<String, dynamic>;
                      final int estrellas =
                          (review['estrellas_producto'] ?? review['estrellas'] ?? 0) as int;
                      final String comentario =
                          review['comentario']?.toString() ?? '';
                      final String usuario =
                          review['nombre_usuario']?.toString() ??
                          review['usuario']?.toString() ??
                          'Anónimo';

                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 16,
                                    backgroundColor: Colors.deepPurple.shade100,
                                    child: Text(
                                      usuario.isNotEmpty
                                          ? usuario[0].toUpperCase()
                                          : '?',
                                      style: const TextStyle(
                                          color: Colors.deepPurple,
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(usuario,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 13)),
                                  ),
                                  RatingBarIndicator(
                                    rating: estrellas.toDouble(),
                                    itemBuilder: (_, _) =>
                                        const Icon(Icons.star, color: Colors.amber),
                                    itemCount: 5,
                                    itemSize: 14.0,
                                  ),
                                ],
                              ),
                              if (comentario.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(comentario,
                                    style: TextStyle(
                                        color: Colors.grey.shade700, fontSize: 13)),
                              ],
                            ],
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 16),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
