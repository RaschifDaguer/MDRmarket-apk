import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/producto_model.dart';
import '../../providers/product_provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/network_image_with_fallback.dart';

class ProductsManagementPage extends StatefulWidget {
  const ProductsManagementPage({super.key});

  @override
  State<ProductsManagementPage> createState() => _ProductsManagementPageState();
}

class _ProductsManagementPageState extends State<ProductsManagementPage> {
  final _apiService = ApiService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestión de Productos', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: Consumer<ProductProvider>(
        builder: (context, productProvider, _) {
          if (productProvider.isLoading) {
            return const Center(child: CircularProgressIndicator(color: Colors.deepPurple));
          }

          if (productProvider.productos.isEmpty) {
            return _buildEmptyState();
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            itemCount: productProvider.productos.length,
            itemBuilder: (context, index) {
              final producto = productProvider.productos[index];
              return _buildProductCard(producto);
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pushNamed(context, '/publicar-producto'),
        backgroundColor: Colors.deepPurple,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Nuevo Producto', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inventory_2_outlined, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text('Aún no tienes productos registrados',
            style: TextStyle(fontSize: 16, color: Colors.grey[600], fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildProductCard(Producto producto) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha:0.05), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: producto.fotoPrincipal != null
              ? NetworkImageWithFallback(
                  imageUrl: producto.fotoPrincipal,
                  width: 60,
                  height: 60,
                  fit: BoxFit.cover,
                )
              : Container(width: 60, height: 60, color: Colors.grey[100], child: const Icon(Icons.fastfood, color: Colors.grey)),
        ),
        title: Text(producto.nombre, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text('Bs. ${producto.precio.toStringAsFixed(2)}',
              style: const TextStyle(color: Colors.deepPurple, fontWeight: FontWeight.bold)),
            Text('Stock disponible: ${producto.stock}', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
          ],
        ),
        trailing: PopupMenuButton(
          icon: const Icon(Icons.more_vert),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          itemBuilder: (context) => [
            const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit, size: 20), SizedBox(width: 8), Text('Editar')])),
            const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete, size: 20, color: Colors.red), SizedBox(width: 8), Text('Eliminar', style: TextStyle(color: Colors.red))])),
          ],
          onSelected: (value) {
            if (value == 'edit') _showEditProductDialog(context, producto);
            if (value == 'delete') _showDeleteConfirmation(context, producto.id);
          },
        ),
      ),
    );
  }

  void _showEditProductDialog(BuildContext context, Producto producto) {
    final nombreController = TextEditingController(text: producto.nombre);
    final precioController = TextEditingController(text: producto.precio.toString());
    final stockController = TextEditingController(text: producto.stock.toString());
    final descripcionController = TextEditingController(text: producto.descripcion);

    _showProductFormDialog(
      context: context,
      title: 'Editar Producto',
      confirmLabel: 'Actualizar',
      controllers: {
        'nombre': nombreController,
        'precio': precioController,
        'stock': stockController,
        'descripcion': descripcionController,
      },
      onConfirm: () async {
        final auth = context.read<AppAuthProvider>();
        final productProvider = context.read<ProductProvider>();
        final navigator = Navigator.of(context);
        await _apiService.actualizarProducto(producto.id, {
          'nombre': nombreController.text,
          'descripcion': descripcionController.text,
          'precio': double.tryParse(precioController.text) ?? 0.0,
          'stock': int.tryParse(stockController.text) ?? 0,
        });
        if (mounted) {
          productProvider.cargarProductosPorComercio(auth.userId!);
          navigator.pop();
        }
      },
    );
  }

  void _showProductFormDialog({
    required BuildContext context,
    required String title,
    required String confirmLabel,
    required Map<String, TextEditingController> controllers,
    required VoidCallback onConfirm,
  }) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: controllers['nombre'], decoration: _inputStyle('Nombre del producto')),
              const SizedBox(height: 12),
              TextField(controller: controllers['descripcion'], decoration: _inputStyle('Descripción'), maxLines: 2),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: TextField(controller: controllers['precio'], keyboardType: TextInputType.number, decoration: _inputStyle('Precio'))),
                  const SizedBox(width: 12),
                  Expanded(child: TextField(controller: controllers['stock'], keyboardType: TextInputType.number, decoration: _inputStyle('Stock'))),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: onConfirm,
            style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurple, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            child: Text(confirmLabel, style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputStyle(String label) {
    return InputDecoration(
      labelText: label,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    );
  }

  void _showDeleteConfirmation(BuildContext context, String productoId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar Producto'),
        content: const Text('¿Estás seguro de que deseas eliminar este producto? Esta acción no se puede deshacer.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          TextButton(
            onPressed: () async {
              final auth = context.read<AppAuthProvider>();
              final productProvider = context.read<ProductProvider>();
              final navigator = Navigator.of(context);
              await _apiService.eliminarProducto(productoId);
              if (mounted) {
                productProvider.cargarProductosPorComercio(auth.userId!);
                navigator.pop();
              }
            },
            child: const Text('Eliminar', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
