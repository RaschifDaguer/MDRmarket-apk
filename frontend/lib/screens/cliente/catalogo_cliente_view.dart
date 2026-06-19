import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/cart_provider.dart';
import '../../widgets/network_image_with_fallback.dart';

class CatalogoClienteView extends StatefulWidget {
  const CatalogoClienteView({Key? key}) : super(key: key);

  @override
  State<CatalogoClienteView> createState() => _CatalogoClienteViewState();
}

class _CatalogoClienteViewState extends State<CatalogoClienteView> {
  final TextEditingController _searchController = TextEditingController();
  int? _categoriaSeleccionada;
  bool _catalogoFetchAttempted = false;

  final List<Map<String, Object?>> _categorias = [
    {'id': null, 'nombre': 'Todos'},
    {'id': 1, 'nombre': 'Restaurantes'},
    {'id': 2, 'nombre': 'Farmacias'},
    {'id': 3, 'nombre': 'Licorerias'},
    {'id': 4, 'nombre': 'Electronica'},
    {'id': 5, 'nombre': 'Hogar'},
    {'id': 6, 'nombre': 'Decoracion'},
    {'id': 7, 'nombre': 'Limpieza'},
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProductProvider>().fetchGlobalCatalog();
    });
  }

  void _ejecutarFiltros() {
    context.read<ProductProvider>().fetchGlobalCatalog(
          buscar: _searchController.text,
          idCategoria: _categoriaSeleccionada,
        );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  int _calculateCrossAxisCount(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width >= 1500) return 6;
    if (width >= 1200) return 5;
    if (width >= 900) return 4;
    if (width >= 650) return 3;
    return 2;
  }

  @override
  Widget build(BuildContext context) {
    final productsProvider = context.watch<ProductProvider>();
    final cartProvider = context.read<CartProvider>();
    final productos = productsProvider.catalogoGeneral;

    // Defensive: if the catalog is empty and we haven't attempted a fetch yet,
    // trigger a load. This helps when the view is rebuilt or mounted inside
    // navigation/IndexedStack changes that prevented initState from firing
    // as expected after edits in the home layout.
    if (!_catalogoFetchAttempted && !productsProvider.isLoadingCatalogo && productos.isEmpty) {
      _catalogoFetchAttempted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        productsProvider.fetchGlobalCatalog();
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('MDRmarket', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
        backgroundColor: Colors.purple[700],
        elevation: 0,
        centerTitle: true,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: '¿Qué deseas buscar hoy?',
                prefixIcon: const Icon(Icons.search, color: Colors.purple, size: 20),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                filled: true,
                fillColor: Colors.grey[100],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(25),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (value) => _ejecutarFiltros(),
            ),
          ),
          SizedBox(
            height: 38,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _categorias.length,
              itemBuilder: (context, index) {
                final cat = _categorias[index];
                final isSelected = _categoriaSeleccionada == cat['id'];

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Text(
                      cat['nombre'] as String,
                      style: TextStyle(fontSize: 12, color: isSelected ? Colors.white : Colors.black87),
                    ),
                    selected: isSelected,
                    selectedColor: Colors.purple[700],
                    backgroundColor: Colors.grey[200],
                    visualDensity: VisualDensity.compact,
                    onSelected: (selected) {
                      setState(() {
                        _categoriaSeleccionada = selected ? cat['id'] as int? : null;
                      });
                      _ejecutarFiltros();
                    },
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: productsProvider.isLoadingCatalogo
                ? const Center(child: CircularProgressIndicator(color: Colors.purple))
                : productos.isEmpty
                    ? const Center(child: Text('No hay productos disponibles.', style: TextStyle(color: Colors.grey)))
                    : GridView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: _calculateCrossAxisCount(context),
                          childAspectRatio: 0.82,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                        ),
                        itemCount: productos.length,
                        itemBuilder: (context, index) {
                          final prod = productos[index];
                          final imageUrl = prod.fotoPrincipal;
                          final precioFinal = prod.precio;

                          return Card(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            elevation: 1.5,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: double.infinity,
                                  height: 110,
                                  decoration: BoxDecoration(
                                    color: Colors.purple[50],
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                                    child: imageUrl != null && imageUrl.isNotEmpty
                                        ? NetworkImageWithFallback(
                                            imageUrl: imageUrl,
                                            fit: BoxFit.cover,
                                            width: double.infinity,
                                            height: double.infinity,
                                          )
                                        : const Center(
                                            child: Icon(Icons.dashboard_customize, size: 24, color: Colors.purple),
                                          ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            prod.nombre,
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            prod.descripcion ?? '',
                                            style: TextStyle(color: Colors.grey[500], fontSize: 10),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            '${precioFinal.toStringAsFixed(2)} Bs.',
                                            style: TextStyle(color: Colors.purple[700], fontWeight: FontWeight.bold, fontSize: 12),
                                          ),
                                          InkWell(
                                            onTap: () {
                                              final added = cartProvider.addToCart(prod);
                                              ScaffoldMessenger.of(context).hideCurrentSnackBar();
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    added == 'ok'
                                                        ? '➕ ${prod.nombre} agregado al carrito'
                                                        : added == 'categoria_diferente'
                                                            ? 'Solo productos de la misma categoría'
                                                            : 'Stock insuficiente',
                                                  ),
                                                  duration: const Duration(milliseconds: 700),
                                                  backgroundColor: Colors.purple[800],
                                                ),
                                              );
                                            },
                                            child: Container(
                                              padding: const EdgeInsets.all(6),
                                              decoration: BoxDecoration(color: Colors.purple[700], borderRadius: BorderRadius.circular(8)),
                                              child: const Icon(Icons.add_shopping_cart, size: 16, color: Colors.white),
                                            ),
                                          )
                                        ],
                                      ),
                                    ],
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
    );
  }
}
