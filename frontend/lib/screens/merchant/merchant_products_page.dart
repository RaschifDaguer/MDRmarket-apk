import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/products_provider.dart';
import '../../providers/product_provider.dart';
import '../../widgets/network_image_with_fallback.dart';

class MerchantProductsPage extends StatefulWidget {
  const MerchantProductsPage({super.key});

  @override
  State<MerchantProductsPage> createState() => _MerchantProductsPageState();
}

class _MerchantProductsPageState extends State<MerchantProductsPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProductsProvider>().fetchMyProducts();
      context.read<ProductProvider>().cargarCategorias();
    });
  }

  String _nombreCategoria(Map producto, Map<String, String> categoriaPorId) {
    final idCategoria = producto['id_categoria']?.toString() ?? producto['categoriaId']?.toString() ?? '';
    if (idCategoria.isEmpty) return 'Sin categoría';
    return categoriaPorId[idCategoria] ?? 'Sin categoría';
  }

  String? _obtenerImagenProducto(Map producto) {
    const keys = [
      'fotoPrincipal',
      'foto_principal',
      'imagenPrincipal',
      'imagen_principal',
      'imageUrl',
      'imagenUrl',
      'imagenes',
      'fotos',
      'url_imagen',
      'imagen',
    ];

    for (final key in keys) {
      final value = producto[key];
      final url = _extraerUrlImagen(value);
      if (url != null && url.isNotEmpty && !_esUrlPlaceholder(url)) {
        return url;
      }
    }
    return null;
  }

  String? _extraerUrlImagen(dynamic value) {
    if (value == null) return null;
    if (value is String) return value.trim();
    if (value is List) {
      for (final item in value) {
        final url = _extraerUrlImagen(item);
        if (url != null && url.isNotEmpty && !_esUrlPlaceholder(url)) {
          return url;
        }
      }
      return null;
    }
    if (value is Map) {
      final candidate = value['ruta'] ?? value['url'] ?? value['path'];
      if (candidate is String) return candidate.trim();
      if (candidate is Map) {
        final nested = candidate['ruta'] ?? candidate['url'] ?? candidate['path'];
        if (nested is String) return nested.trim();
      }
    }
    return null;
  }

  bool _esUrlPlaceholder(String url) {
    final normalized = url.toLowerCase();
    return normalized.contains('via.placeholder.com') || normalized.contains('placehold.co');
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Colors.purple[700] ?? Colors.purple;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi Inventario de Productos'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: IconButton(
              icon: const Icon(Icons.add_circle, color: Colors.white, size: 28),
              tooltip: 'Agregar Producto',
              onPressed: () async {
                final provider = context.read<ProductsProvider>();
                await Navigator.pushNamed(context, '/publicar-producto');
                if (!mounted) return;
                await provider.fetchMyProducts();
              },
            ),
          ),
        ],
      ),
      body: Consumer<ProductsProvider>(
        builder: (context, productsProvider, child) {
          if (productsProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (productsProvider.misProductos.isEmpty) {
            return const Center(
              child: Text(
                'No tienes productos registrados.\n¡Presiona el botón (+) para agregar uno!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            );
          }

          final categoriaPorId = {
            for (final cat in context.read<ProductProvider>().categorias)
              cat.id: cat.nombre,
          };

          return ListView.builder(
            padding: const EdgeInsets.all(12.0),
            itemCount: productsProvider.misProductos.length,
            itemBuilder: (context, index) {
              final producto = productsProvider.misProductos[index];
              final categoriaNombre = _nombreCategoria(producto, categoriaPorId);
              final imageUrl = _obtenerImagenProducto(producto);

              return Card(
                elevation: 3,
                margin: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(12),
                  leading: CircleAvatar(
                    radius: 28,
                    backgroundColor: primaryColor.withValues(alpha:0.1),
                    child: imageUrl == null
                        ? Icon(
                            Icons.shopping_bag,
                            color: primaryColor,
                            size: 28,
                          )
                        : ClipOval(
                            child: NetworkImageWithFallback(
                              imageUrl: imageUrl,
                              width: 56,
                              height: 56,
                              fit: BoxFit.cover,
                            ),
                          ),
                  ),
                  title: Text(
                    producto['nombre'] ?? 'Sin nombre',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text(
                        producto['descripcion'] ?? 'Sin descripción',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Tipo: $categoriaNombre',
                        style: TextStyle(
                          color: Colors.purple[700],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.green[50],
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: () {
                              final enOferta = producto['en_oferta'] == true || producto['en_oferta'] == 1;
                              final precioOferta = producto['precio_oferta'];
                              if (enOferta && precioOferta != null) {
                                return Row(mainAxisSize: MainAxisSize.min, children: [
                                  Text('Bs. $precioOferta',
                                      style: TextStyle(color: Colors.green[700],
                                          fontWeight: FontWeight.bold)),
                                  const SizedBox(width: 4),
                                  Text('Bs. ${producto['precio']}',
                                      style: TextStyle(color: Colors.grey[500], fontSize: 11,
                                          decoration: TextDecoration.lineThrough)),
                                ]);
                              }
                              return Text('Bs. ${producto['precio']}',
                                  style: TextStyle(color: Colors.green[700],
                                      fontWeight: FontWeight.bold));
                            }(),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Stock: ${producto['stock']}',
                            style: const TextStyle(
                              color: Colors.grey,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // ✏️ BOTÓN DE EDITAR
                      IconButton(
                        icon: const Icon(Icons.edit_note, color: Colors.blue),
                        onPressed: () {
                          _showEditProductDialog(
                            context,
                            productsProvider,
                            producto,
                          );
                        },
                      ),
                      // 🗑️ BOTÓN DE ELIMINAR
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.red,
                        ),
                        onPressed: () {
                          _confirmDelete(
                            context,
                            productsProvider,
                            producto['id'],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.pushNamed(context, '/publicar-producto');
        },
        label: const Text(
          'Nuevo Producto',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        icon: const Icon(Icons.add),
        backgroundColor: const Color(0xFF311B92),
      ),
    );
  }

  void _confirmDelete(
    BuildContext context,
    ProductsProvider provider,
    dynamic id,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Eliminar producto?'),
        content: const Text(
          'Esta acción quitará el producto de la tienda de forma permanente.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              final navigator = Navigator.of(context);
              final messenger = ScaffoldMessenger.of(context);
              navigator.pop();
              final numericId = id is int ? id : int.tryParse(id.toString());
              if (numericId != null) {
                final success = await provider.deleteProduct(numericId);
                if (success) {
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('Producto eliminado exitosamente'),
                    ),
                  );
                }
              }
            },
            child: const Text(
              'Eliminar',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  void _showEditProductDialog(
    BuildContext context,
    ProductsProvider provider,
    dynamic producto,
  ) {
    // Inicializamos los controladores con los valores actuales que vienen de la Base de Datos
    final nameController = TextEditingController(text: producto['nombre']);
    final descController = TextEditingController(text: producto['descripcion']);
    final priceController = TextEditingController(
      text: producto['precio']?.toString() ?? '0',
    );
    final stockController = TextEditingController(
      text: producto['stock']?.toString() ?? '0',
    );

    final productProvider = context.read<ProductProvider>();
    if (productProvider.categorias.isEmpty) {
      productProvider.cargarCategorias();
    }

    String selectedCategoryId = producto['id_categoria']?.toString() ?? producto['categoriaId']?.toString() ?? '';

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: Text(
                'Editar: ${producto['nombre'] ?? 'Producto'}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: selectedCategoryId.isEmpty ? null : selectedCategoryId,
                      decoration: const InputDecoration(labelText: 'Categoría'),
                      items: productProvider.categorias
                          .map(
                            (categoria) => DropdownMenuItem<String>(
                              value: categoria.id,
                              child: Text(categoria.nombre),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setStateDialog(() {
                            selectedCategoryId = value;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(labelText: 'Nombre'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: descController,
                      decoration: const InputDecoration(labelText: 'Descripción'),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: priceController,
                      decoration: const InputDecoration(labelText: 'Precio'),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: stockController,
                      decoration: const InputDecoration(labelText: 'Stock'),
                      keyboardType: TextInputType.number,
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final nombre = nameController.text.trim();
                    final descripcion = descController.text.trim();
                    final precio = double.tryParse(priceController.text) ?? 0.0;
                    final stock = int.tryParse(stockController.text) ?? 0;
                    final navigator = Navigator.of(context);
                    final messenger = ScaffoldMessenger.of(context);

                    if (nombre.isEmpty || descripcion.isEmpty || selectedCategoryId.isEmpty) {
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('Completa nombre, descripción y categoría.'),
                        ),
                      );
                      return;
                    }

                    if (precio <= 0 || stock < 0) {
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('Asegúrate de ingresar precio y stock válidos.'),
                        ),
                      );
                      return;
                    }

                    final productId = producto['id'] is int
                        ? producto['id'] as int
                        : int.tryParse(producto['id']?.toString() ?? '');

                    if (productId == null) {
                      navigator.pop();
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('No se pudo identificar el producto.'),
                        ),
                      );
                      return;
                    }

                    final updated = await provider.updateProduct(
                      id: productId,
                      idCategoria: int.tryParse(selectedCategoryId) ?? 0,
                      nombre: nombre,
                      descripcion: descripcion,
                      precio: precio,
                      stock: stock,
                      enOferta: 0,
                    );

                    navigator.pop();

                    if (updated) {
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('Producto actualizado correctamente.'),
                        ),
                      );
                    } else {
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('No se pudo actualizar el producto.'),
                        ),
                      );
                    }
                  },
                  child: const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
