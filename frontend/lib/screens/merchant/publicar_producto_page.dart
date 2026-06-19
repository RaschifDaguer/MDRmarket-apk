import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/categoria_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/products_provider.dart';
import '../../services/api_service.dart';

class PublicarProductoPage extends StatefulWidget {
  const PublicarProductoPage({super.key});

  @override
  State<PublicarProductoPage> createState() => _PublicarProductoPageState();
}

class _PublicarProductoPageState extends State<PublicarProductoPage> {
  final _formKey = GlobalKey<FormState>();
  bool _cargandoCategorias = true;
  String? _errorCategorias;
  List<Categoria> _categorias = [];

  @override
  void initState() {
    super.initState();
    _obtenerCategorias();
  }

  Future<void> _obtenerCategorias() async {
    setState(() {
      _cargandoCategorias = true;
      _errorCategorias = null;
    });

    try {
      final response = await ApiService().dio.get('/categorias');
      final dynamic rawData = response.data;
      List<dynamic> dataOriginal = [];

      if (rawData is Map<String, dynamic>) {
        if (rawData['data'] is List) {
          dataOriginal = rawData['data'] as List<dynamic>;
        } else if (rawData['data'] is Map && rawData['data']['categorias'] is List) {
          dataOriginal = rawData['data']['categorias'] as List<dynamic>;
        } else if (rawData['data'] is List<dynamic>) {
          dataOriginal = rawData['data'] as List<dynamic>;
        } else {
          dataOriginal = [];
        }
      } else if (rawData is List) {
        dataOriginal = rawData;
      }

      final List<Categoria> categorias = dataOriginal.map((item) {
        final Map<String, dynamic> map = Map<String, dynamic>.from(item as Map);
        final String id = map['id']?.toString() ?? '';
        return Categoria.fromMap(map, id);
      }).toList();

      setState(() {
        _categorias = categorias;
        _cargandoCategorias = false;
      });
    } catch (e) {
      debugPrint('❌ ERROR CONECTANDO A CATEGORÍAS: $e');
      setState(() {
        _errorCategorias = e.toString();
        _cargandoCategorias = false;
      });
    }
  }

  // Controladores para los datos básicos del producto
  final _nombreController = TextEditingController();
  final _descripcionController = TextEditingController();
  final _precioController = TextEditingController();
  final _stockController = TextEditingController();

  String? _errorMessage;

  // 1. CARACTERÍSTICAS DE DESCUENTO (Campos relacionales: en_oferta, precio_oferta)
  bool _enOferta = false;
  final _precioOfertaController = TextEditingController();

  // 2. CARACTERÍSTICA DE IMAGEN REAL
  XFile? _imagenSeleccionada;
  final ImagePicker _picker = ImagePicker();

  // 3. Selector obligatorio de tipo de producto / categoría
  int? _idCategoriaSeleccionada;

  @override
  void dispose() {
    _nombreController.dispose();
    _descripcionController.dispose();
    _precioController.dispose();
    _stockController.dispose();
    _precioOfertaController.dispose();
    super.dispose();
  }

  Future<void> _enviarProducto() async {
    setState(() {
      _errorMessage = null;
    });

    if (!_formKey.currentState!.validate()) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Corrige los campos marcados en rojo antes de continuar.';
      });
      return;
    }

    final authProvider = Provider.of<AppAuthProvider>(context, listen: false);
    final String? tokenActivo = authProvider.token;

    if (tokenActivo == null || tokenActivo.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Colors.orange,
          content: Text('⚠️ No se encontró una sesión activa. Inicia sesión de nuevo.'),
        ),
      );
      return;
    }

    if (_idCategoriaSeleccionada == null) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Selecciona el tipo de producto.';
      });
      return;
    }

    if (_imagenSeleccionada == null) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Selecciona una imagen para el producto.';
      });
      return;
    }

    final String? comercianteId = authProvider.userId;
    if (comercianteId == null || comercianteId.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Colors.redAccent,
          content: Text('No se pudo identificar el comercio de la sesión activa.'),
        ),
      );
      return;
    }

    final Map<String, dynamic> nuevoProducto = {
      'id_comerciante': comercianteId,
      'id_categoria': _idCategoriaSeleccionada,
      'nombre': _nombreController.text.trim(),
      'precio': double.parse(_precioController.text),
      'stock': int.parse(_stockController.text),
      'en_oferta': _enOferta ? 1 : 0,
    };

    final String descripcion = _descripcionController.text.trim();
    if (descripcion.isNotEmpty) {
      nuevoProducto['descripcion'] = descripcion;
    }

    if (_enOferta && _precioOfertaController.text.trim().isNotEmpty) {
      nuevoProducto['precio_oferta'] = double.parse(_precioOfertaController.text);
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            CircularProgressIndicator(color: Colors.white),
            SizedBox(width: 16),
            Expanded(child: Text('Guardando producto en el servidor...')),
          ],
        ),
        duration: Duration(seconds: 2),
      ),
    );

    debugPrint('JSON enviado a Laravel: $nuevoProducto');

    final productsProvider = Provider.of<ProductsProvider>(context, listen: false);

    try {
      final response = await ApiService().crearProductoConImagen(nuevoProducto, _imagenSeleccionada!, tokenActivo);

      if (response.statusCode == 201) {
        final data = response.data is Map && response.data.containsKey('data')
            ? response.data['data']
            : response.data;

        if (data != null && data is Map<String, dynamic>) {
          productsProvider.addLocalProduct(data);
        }

        if (!mounted) return;
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Colors.green,
            content: Text('Producto publicado y guardado correctamente.'),
          ),
        );
        Navigator.pop(context);
        return;
      }

      final errorText = response.data is Map && response.data.containsKey('message')
          ? response.data['message']
          : 'Error desconocido al crear el producto';

      if (!mounted) return;
      setState(() {
        _errorMessage = errorText?.toString() ?? 'Error desconocido al crear el producto';
      });
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.redAccent,
          content: Text('❌ $_errorMessage'),
        ),
      );
    } catch (e) {
      String message = 'Error de autenticación o validación en el servidor.';
      if (e is DioException) {
        if (e.response != null) {
          debugPrint('❌ ERROR DEL BACKEND: ${e.response?.data}');
          if (e.response?.data is Map && (e.response?.data as Map).containsKey('message')) {
            message = (e.response?.data as Map)['message'].toString();
          } else {
            message = e.response?.data.toString() ?? message;
          }
        } else {
          debugPrint('❌ Error de red: ${e.message}');
          message = 'Error de red: ${e.message}';
        }
      } else {
        debugPrint('Error al publicar producto: $e');
        message = e.toString();
      }

      if (!mounted) return;
      setState(() {
        _errorMessage = message;
      });
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.redAccent,
          content: Text('❌ $message'),
        ),
      );
    }
  }

  Widget _buildPrecioPreview() {
    final regular = double.tryParse(_precioController.text.replaceAll(',', '.'));
    final oferta  = double.tryParse(_precioOfertaController.text.replaceAll(',', '.'));
    if (regular == null || regular <= 0) return const SizedBox.shrink();

    final tieneOferta = oferta != null && oferta > 0 && oferta < regular;
    final descuento   = tieneOferta ? ((1 - oferta / regular) * 100).round() : 0;

    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.green.shade200),
        ),
        child: Row(children: [
          Icon(Icons.sell_rounded, color: Colors.green[700], size: 22),
          const SizedBox(width: 10),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Precio Normal:',
                  style: TextStyle(fontSize: 11, color: Colors.grey[600])),
              Text(
                'Bs. ${regular.toStringAsFixed(2)}',
                style: TextStyle(
                  fontSize: 14,
                  color: tieneOferta ? Colors.grey[500] : Colors.grey[800],
                  fontWeight: FontWeight.w600,
                  decoration: tieneOferta ? TextDecoration.lineThrough : null,
                ),
              ),
            ],
          )),
          if (tieneOferta) ...[
            Container(width: 1, height: 36, color: Colors.grey[300]),
            const SizedBox(width: 10),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Precio Oferta:',
                    style: TextStyle(fontSize: 11, color: Colors.green[700])),
                Text(
                  'Bs. ${oferta.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.green[700],
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            )),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.red[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '-$descuento%',
                style: TextStyle(
                  color: Colors.red[700],
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Publicar Nuevo Producto'),
        backgroundColor: Colors.purple[800],
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _nombreController,
                decoration: const InputDecoration(
                  labelText: 'Nombre del Producto',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => v!.isEmpty ? 'Ingresa el nombre' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descripcionController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Descripción del Producto',
                  hintText: 'Describe las características, ingredientes, tamaño, etc.',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.description_outlined),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _precioController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Precio Regular (Bs.)',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Ingresa el precio';
                        final value = double.tryParse(v.replaceAll(',', '.'));
                        if (value == null || value <= 0) return 'Ingresa un precio válido mayor a 0';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _stockController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Stock Inicial',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Ingresa el stock';
                        final value = int.tryParse(v);
                        if (value == null || value < 0) return 'Ingresa un stock válido';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (_cargandoCategorias)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8.0),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      SizedBox(width: 12),
                      Text(
                        'Cargando categorías, espera un momento...',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                )
              else if (_errorCategorias != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: TextButton.icon(
                    onPressed: _obtenerCategorias,
                    icon: const Icon(Icons.refresh, color: Colors.red),
                    label: const Text(
                      'Error al cargar categorías. Clic para reintentar.',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                )
              else if (_categorias.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: TextButton.icon(
                    onPressed: _obtenerCategorias,
                    icon: const Icon(Icons.refresh, color: Colors.orange),
                    label: const Text(
                      'No se encontraron categorías. Reintenta.',
                      style: TextStyle(color: Colors.orange),
                    ),
                  ),
                )
              else
                DropdownButtonFormField<int>(
                  initialValue: _idCategoriaSeleccionada != null && _categorias.any((cat) => int.tryParse(cat.id) == _idCategoriaSeleccionada)
                      ? _idCategoriaSeleccionada
                      : null,
                  decoration: const InputDecoration(
                    labelText: 'Tipo de Producto (Categoría)',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.category, color: Colors.purple),
                  ),
                  items: _categorias
                      .where((categoria) => int.tryParse(categoria.id) != null)
                      .map((categoria) {
                    return DropdownMenuItem<int>(
                      value: int.tryParse(categoria.id)!,
                      child: Text(categoria.nombre),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _idCategoriaSeleccionada = value;
                    });
                  },
                  validator: (value) {
                    if (value == null) {
                      return 'Selecciona el tipo de producto';
                    }
                    return null;
                  },
                ),
              const SizedBox(height: 16),
              const Text(
                'Imagen del Producto',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 8),
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(color: Colors.grey.shade300),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _imagenSeleccionada != null
                            ? 'Archivo seleccionado: ${_imagenSeleccionada!.name}'
                            : 'No se ha seleccionado ninguna imagen',
                        style: TextStyle(
                          color: _imagenSeleccionada != null ? Colors.green[700] : Colors.grey[700],
                        ),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: () async {
                          final XFile? imagen = await _picker.pickImage(source: ImageSource.gallery);
                          if (imagen != null) {
                            setState(() {
                              _imagenSeleccionada = imagen;
                            });
                          }
                        },
                        icon: const Icon(Icons.photo_library),
                        label: const Text('Seleccionar Imagen'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.purple[800],
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Material(
                color: Colors.purple[50],
                borderRadius: BorderRadius.circular(8),
                clipBehavior: Clip.antiAlias,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.purple[200]!),
                  ),
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text(
                          '¿Aplicar descuento / Oferta?',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: const Text('Activa esta opción si el producto tiene rebaja'),
                        value: _enOferta,
                        activeThumbColor: Colors.purple[800],
                        onChanged: (bool value) {
                          setState(() {
                            _enOferta = value;
                            if (!_enOferta) _precioOfertaController.clear();
                          });
                        },
                      ),
                      if (_enOferta) ...[
                        Padding(
                          padding: const EdgeInsets.only(left: 16.0, right: 16.0, bottom: 12.0),
                          child: TextFormField(
                            controller: _precioOfertaController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Precio de Oferta Especial (Bs.)',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.local_offer, color: Colors.green),
                              filled: true,
                              fillColor: Colors.white,
                            ),
                            validator: (v) {
                              if (!_enOferta) return null;
                              if (v == null || v.trim().isEmpty) {
                                return 'Debes definir el precio rebajado';
                              }
                              final value = double.tryParse(v.replaceAll(',', '.'));
                              if (value == null || value <= 0) {
                                return 'Ingresa un precio de oferta válido mayor a 0';
                              }
                              final regularPrice = double.tryParse(_precioController.text.replaceAll(',', '.')) ?? 0;
                              if (value >= regularPrice) {
                                return 'El precio de oferta debe ser menor que el precio regular';
                              }
                              return null;
                            },
                          ),
                        ),
                        _buildPrecioPreview(),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.purple[800],
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _enviarProducto,
                  child: const Text(
                    'Publicar Producto con Características',
                    style: TextStyle(fontSize: 16),
                  ),
                ),
              ),
              if (_errorMessage != null && _errorMessage!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 16.0),
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
