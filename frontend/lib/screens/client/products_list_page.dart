import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/cart_provider.dart';
import '../../widgets/product_card.dart';
import '../../widgets/network_image_with_fallback.dart';
import '../../models/producto_model.dart';

class ProductsListPage extends StatefulWidget {
  const ProductsListPage({super.key});

  @override
  State<ProductsListPage> createState() => _ProductsListPageState();
}

class _ProductsListPageState extends State<ProductsListPage> {
  late TextEditingController _searchController;
  Timer? _searchDebounce;
  String? _selectedCategoryId;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _searchController.addListener(_onSearchChanged);
    Future.microtask(() {
      if (!mounted) return;
      final provider = context.read<ProductProvider>();
      if (provider.categorias.isEmpty || provider.productosRecomendados.isEmpty) {
        provider.cargarHomeData();
      }
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      _applyCurrentFilters();
    });
  }

  bool get _hasSearchQuery => _searchController.text.trim().isNotEmpty;

  Future<void> _applyCurrentFilters() async {
    final provider = context.read<ProductProvider>();
    final query = _searchController.text.trim();

    if (query.isNotEmpty) {
      await provider.buscarProductos(query, categoryId: _selectedCategoryId);
      return;
    }

    if (_selectedCategoryId != null) {
      await provider.cargarProductosPorCategoria(_selectedCategoryId!);
      return;
    }

    // "Todas" with no search: reload fresh from API so the grid is never stale
    await provider.cargarProductosRecomendados();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FE),
      appBar: AppBar(
        title: const Text(
          'Explorar Productos',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Column(
        children: [
          _buildSearchHeader(),
          _buildCategoryFilter(),
          Expanded(child: _buildProductGrid()),
        ],
      ),
    );
  }

  Widget _buildSearchHeader() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(13),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: ValueListenableBuilder<TextEditingValue>(
          valueListenable: _searchController,
          builder: (context, value, child) {
            return TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Buscar pizza, hamburguesas...',
                prefixIcon: const Icon(Icons.search, color: Colors.deepPurple),
                suffixIcon: value.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _searchController.clear();
                          _applyCurrentFilters();
                        },
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 15),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildCategoryFilter() {
    return Consumer<ProductProvider>(
      builder: (context, provider, _) {
        if (provider.categorias.isEmpty) {
          if (provider.cargandoCategorias) {
            return const SizedBox(
              height: 80,
              child: Center(child: CircularProgressIndicator(color: Colors.deepPurple)),
            );
          }

          if (provider.errorCategorias != null) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
              child: Text(
                provider.errorCategorias!,
                style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600),
              ),
            );
          }

          return const SizedBox(
            height: 80,
            child: Center(
              child: Text('No hay categorías disponibles todavía.', style: TextStyle(color: Colors.grey)),
            ),
          );
        }

        return SizedBox(
          height: 80,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            itemCount: provider.categorias.length + 1,
            itemBuilder: (context, index) {
              final isAllChip = index == 0;
              final cat = isAllChip ? null : provider.categorias[index - 1];
              final isSelected = isAllChip
                  ? _selectedCategoryId == null
                  : _selectedCategoryId == cat!.id;

              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(isAllChip ? 'Todas' : cat!.nombre),
                  selected: isSelected,
                  onSelected: (_) async {
                    // Compute next state ourselves — ignore Flutter's 'selected' bool
                    // so that tapping the active category deselects it (goes back to "Todas")
                    final newId = (isAllChip || _selectedCategoryId == cat?.id)
                        ? null
                        : cat!.id;

                    _searchDebounce?.cancel();
                    setState(() => _selectedCategoryId = newId);
                    _searchController.clear();
                    _searchDebounce?.cancel(); // clear() also fires the listener — cancel again
                    await _applyCurrentFilters();
                  },
                  selectedColor: Colors.deepPurple,
                  backgroundColor: Colors.white,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : Colors.grey[800],
                    fontWeight: FontWeight.w600,
                  ),
                  side: BorderSide(
                    color: isSelected ? Colors.deepPurple : Colors.grey.shade300,
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildProductGrid() {
    return Consumer<ProductProvider>(
      builder: (context, productProvider, _) {
        if (productProvider.isLoading) {
          return const Center(
            child: CircularProgressIndicator(color: Colors.deepPurple),
          );
        }

        final shouldShowFilteredResults = _hasSearchQuery || _selectedCategoryId != null;
        final products = shouldShowFilteredResults
            ? productProvider.productosFiltrados
            : productProvider.productosRecomendados;

        if (products.isEmpty) {
          if (shouldShowFilteredResults) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.search_off_rounded,
                    size: 80,
                    color: Colors.grey[300],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No se encontraron productos para tu búsqueda o categoría.',
                    style: TextStyle(color: Colors.grey[600], fontSize: 16),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.search_off_rounded,
                  size: 80,
                  color: Colors.grey[300],
                ),
                const SizedBox(height: 16),
                Text(
                  'No hay productos disponibles en este momento.',
                  style: TextStyle(color: Colors.grey[600], fontSize: 16),
                ),
              ],
            ),
          );
        }

        return GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: _calculateCrossAxisCount(context),
            childAspectRatio: 0.72,
            crossAxisSpacing: 15,
            mainAxisSpacing: 15,
          ),
          itemCount: products.length,
          itemBuilder: (context, index) {
            final producto = products[index];
            return ProductCard(
              producto: producto,
              onAddToCart: () {
                final result = context.read<CartProvider>().addToCart(producto);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      result == 'ok' ? '${producto.nombre} añadido'
                          : result == 'categoria_diferente'
                              ? 'Solo puedes agregar productos de la misma categoría'
                              : 'Stock insuficiente',
                    ),
                    duration: const Duration(seconds: 1),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              onTap: () => _showProductDetail(context, producto),
            );
          },
        );
      },
    );
  }

  int _calculateCrossAxisCount(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width >= 1500) return 6;
    if (width >= 1200) return 5;
    if (width >= 900) return 4;
    if (width >= 650) return 3;
    return 2;
  }

  void _mostrarComentariosDesdeDetalle(BuildContext context, Producto producto) {
    final provider = context.read<ProductProvider>();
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

  void _showProductDetail(BuildContext context, Producto producto) {
    // Capture the same provider instance so the Consumer inside the modal
    // can subscribe to the SAME ChangeNotifier (modal routes don't always
    // inherit InheritedWidgets reliably).
    final productProvider = context.read<ProductProvider>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return ChangeNotifierProvider<ProductProvider>.value(
          value: productProvider,
          child: DraggableScrollableSheet(
          initialChildSize: 0.85,
          minChildSize: 0.55,
          maxChildSize: 0.95,
          expand: false,
          builder: (context, scrollController) {
            return SafeArea(
              top: false,
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
                ),
                child: Column(
                  children: [
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(30),
                          ),
                          child: producto.fotoPrincipal != null
                              ? NetworkImageWithFallback(
                                  imageUrl: producto.fotoPrincipal,
                                  width: double.infinity,
                                  height: 250,
                                  fit: BoxFit.cover,
                                )
                              : Container(
                                  height: 250,
                                  color: Colors.grey[200],
                                  child: const Icon(Icons.fastfood, size: 100),
                                ),
                        ),
                        Positioned(
                          top: 20,
                          right: 20,
                          child: CircleAvatar(
                            backgroundColor: Colors.white,
                            child: IconButton(
                              icon: const Icon(Icons.close),
                              onPressed: () => Navigator.pop(sheetContext),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Expanded(
                      child: Consumer<ProductProvider>(
                        builder: (context, provider, _) {
                          // Always read the freshest version of the product
                          final p = provider.findProductoById(producto.id) ?? producto;
                          return SingleChildScrollView(
                            controller: scrollController,
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.nombre,
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Bs. ${p.precio}',
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.deepPurple,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.star_rounded,
                                        color: Colors.amber, size: 22),
                                    const SizedBox(width: 6),
                                    Text(
                                      p.rating != null && p.rating! > 0
                                          ? p.rating!.toStringAsFixed(1)
                                          : 'Nuevo',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 17,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '(${p.numeroResenas ?? 0} ${(p.numeroResenas ?? 0) == 1 ? 'reseña' : 'reseñas'})',
                                      style: TextStyle(
                                          color: Colors.grey[600], fontSize: 13),
                                    ),
                                    const Spacer(),
                                    TextButton.icon(
                                      onPressed: () =>
                                          _mostrarComentariosDesdeDetalle(context, p),
                                      icon: const Icon(Icons.comment_outlined, size: 16),
                                      label: const Text('Ver comentarios'),
                                      style: TextButton.styleFrom(
                                        foregroundColor: Colors.deepPurple,
                                        padding:
                                            const EdgeInsets.symmetric(horizontal: 8),
                                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                        textStyle: const TextStyle(fontSize: 13),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 18),
                                Text(
                                  'Descripción',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey[700],
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  p.descripcion ??
                                      'Sin descripción disponible para este producto.',
                                  style: TextStyle(
                                      color: Colors.grey[600], height: 1.5),
                                ),
                                const SizedBox(height: 18),
                                SizedBox(
                                  width: double.infinity,
                                  height: 55,
                                  child: ElevatedButton.icon(
                                    onPressed: () =>
                                        _showProductReviewDialog(context, p),
                                    icon: const Icon(Icons.rate_review),
                                    label: const Text('Dejar reseña'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.deepPurple,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(15),
                                      ),
                                      textStyle: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: double.infinity,
                                  height: 55,
                                  child: ElevatedButton(
                                    onPressed: () {
                                      final result =
                                          context.read<CartProvider>().addToCart(p);
                                      Navigator.pop(sheetContext);
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            result == 'ok'
                                                ? '${p.nombre} añadido'
                                                : result == 'categoria_diferente'
                                                    ? 'Solo productos de la misma categoría'
                                                    : 'Stock insuficiente',
                                          ),
                                          duration: const Duration(seconds: 1),
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.deepPurple,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(15),
                                      ),
                                    ),
                                    child: const Text(
                                      'Añadir al Carrito',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
      },
    );
  }

  void _showProductReviewDialog(BuildContext context, Producto producto) {
    int productStars = 5;
    final TextEditingController commentController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text('Reseña de ${producto.nombre}'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Cuéntanos tu experiencia con el producto recibido.'),
                  const SizedBox(height: 16),
                  const Text('Calificación del Producto:',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      final selected = index < productStars;
                      return IconButton(
                        onPressed: () => setState(() => productStars = index + 1),
                        icon: Icon(
                          selected ? Icons.star : Icons.star_border,
                          color: Colors.amber,
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: commentController,
                    minLines: 3,
                    maxLines: 5,
                    decoration: InputDecoration(
                      hintText: 'Escribe tu reseña aquí...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                  },
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final nav = Navigator.of(dialogContext);
                    final messenger = ScaffoldMessenger.of(context);
                    try {
                      await context.read<ProductProvider>().crearCalificacion(
                        idPedido: null,
                        producto: producto,
                        estrellasProducto: productStars,
                        estrellasRepartidor: null,
                        comentario: commentController.text.trim(),
                      );
                      nav.pop();
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text('Gracias por tu reseña. Has calificado el producto con $productStars estrellas.'),
                        ),
                      );
                    } catch (e) {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text('Error al guardar la reseña: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                  child: const Text('Enviar reseña'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

