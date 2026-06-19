import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/network_image_with_fallback.dart';

int _calculateHomeGridCrossAxisCount(double width) {
  if (width >= 1500) return 6;
  if (width >= 1200) return 5;
  if (width >= 900) return 4;
  if (width >= 700) return 3;
  return 2;
}

class HomeClientePage extends StatelessWidget {
  const HomeClientePage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AppAuthProvider>(context);
    final Map<String, dynamic>? userNode = authProvider.currentUserData?['user'] as Map<String, dynamic>?;
    final String nombreCliente = userNode?['name']?.toString() ?? 'Usuario';
    final size = MediaQuery.of(context).size;
    final crossAxisCount = _calculateHomeGridCrossAxisCount(size.width);

    final List<Map<String, dynamic>> deliveryCategories = [
      {
        'icon': Icons.restaurant_rounded,
        'title': 'Restaurantes',
        'subtitle': 'Comida caliente',
        'color': Colors.orange,
      },
      {
        'icon': Icons.local_grocery_store_rounded,
        'title': 'Supermercado',
        'subtitle': 'Alimentos y bebidas',
        'color': Colors.green,
      },
      {
        'icon': Icons.medical_services_rounded,
        'title': 'Farmacias',
        'subtitle': 'Medicinas y cuidado',
        'color': Colors.red,
      },
      {
        'icon': Icons.flash_on_rounded,
        'title': 'Express',
        'subtitle': 'Mandados urgentes',
        'color': Colors.amber,
      },
      {
        'icon': Icons.tv_rounded,
        'title': 'Electrónicos',
        'subtitle': 'Audio y gadgets',
        'color': Colors.blue,
      },
      {
        'icon': Icons.chair_rounded,
        'title': 'Decoración',
        'subtitle': 'Muebles y hogar',
        'color': Colors.purple,
      },
    ];

    final List<Map<String, dynamic>> featuredMerchants = [
      {
        'name': 'Pollos Chuy - Express',
        'tags': 'Pollo frito • Combo familiar',
        'deliveryTime': '20-30 min',
        'deliveryFee': '10 Bs',
        'rating': '4.9',
        'imageUrl': 'https://images.unsplash.com/photo-1562967916-eb82221dfb92?w=800',
      },
      {
        'name': 'Supermercado Fidalga',
        'tags': 'Abarrotes • Bebidas • Frescos',
        'deliveryTime': '25-40 min',
        'deliveryFee': '12 Bs',
        'rating': '4.7',
        'imageUrl': 'https://images.unsplash.com/photo-1598514982938-2d51a2003346?w=800',
      },
      {
        'name': 'Farmacia SaludPlus',
        'tags': 'Medicamentos • Cuidado personal',
        'deliveryTime': '15-25 min',
        'deliveryFee': '8 Bs',
        'rating': '4.8',
        'imageUrl': 'https://images.unsplash.com/photo-1514888286974-6c03e2ca1dba?w=800',
      },
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 190,
            floating: false,
            pinned: true,
            elevation: 0,
            backgroundColor: const Color(0xFF5E17EB),
            automaticallyImplyLeading: false,
            actions: [
              Container(
                margin: const EdgeInsets.only(right: 16, top: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha:0.16),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: const Icon(Icons.logout_rounded, color: Colors.white, size: 22),
                  onPressed: () async => await authProvider.logout(context),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF5E17EB), Color(0xFF4A12B8)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                padding: const EdgeInsets.only(left: 20, right: 20, top: 60, bottom: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: const [
                        Icon(Icons.location_on, color: Colors.white, size: 18),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Entrega en Santa Cruz de la Sierra, BO',
                            style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600, fontSize: 13),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Icon(Icons.keyboard_arrow_down, color: Colors.white, size: 18),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(
                      '¡Hola, $nombreCliente!',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Encuentra tu comercio favorito y sigue tu pedido en tiempo real.',
                      style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.4),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverToBoxAdapter(
              child: Column(
                children: [
                  const SizedBox(height: 20),
                  _buildSearchBar(),
                  const SizedBox(height: 20),
                  _buildOrderStatusCard(),
                  const SizedBox(height: 25),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: const [
                      Text('Categorías de delivery', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                      Text('Ver todo', style: TextStyle(color: Color(0xFF5E17EB), fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: 1.15,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final category = deliveryCategories[index];
                  return _buildDeliveryCategoryCard(
                    icon: category['icon'] as IconData,
                    title: category['title'] as String,
                    subtitle: category['subtitle'] as String,
                    color: category['color'] as Color,
                  );
                },
                childCount: deliveryCategories.length,
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text('Comercios destacados', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  SizedBox(height: 12),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final merchant = featuredMerchants[index];
                  return Padding(
                    padding: EdgeInsets.only(bottom: index == featuredMerchants.length - 1 ? 24 : 14),
                    child: _buildMerchantCard(
                      merchantName: merchant['name'] as String,
                      tags: merchant['tags'] as String,
                      deliveryTime: merchant['deliveryTime'] as String,
                      deliveryFee: merchant['deliveryFee'] as String,
                      rating: merchant['rating'] as String,
                      imageUrl: merchant['imageUrl'] as String,
                    ),
                  );
                },
                childCount: featuredMerchants.length,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha:0.05), blurRadius: 16, offset: const Offset(0, 10)),
        ],
      ),
      child: TextField(
        decoration: InputDecoration(
          hintText: 'Buscar restaurantes, tiendas, farmacias, muebles...',
          hintStyle: TextStyle(color: Colors.grey[400], fontSize: 15),
          prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF5E17EB), size: 24),
          suffixIcon: const Padding(
            padding: EdgeInsets.only(right: 12.0),
            child: Icon(Icons.filter_list_rounded, color: Color(0xFF5E17EB), size: 22),
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
        ),
      ),
    );
  }

  Widget _buildOrderStatusCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha:0.04), blurRadius: 16, offset: const Offset(0, 8)),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF5E17EB).withValues(alpha:0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.delivery_dining_rounded, color: Color(0xFF5E17EB), size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text('Tu pedido va en camino', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                SizedBox(height: 6),
                Text('Repartidor recogiendo en Pollos Chuy • Entrega estimada 20 min', style: TextStyle(color: Colors.black54, fontSize: 13, height: 1.4)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF5E17EB).withValues(alpha:0.16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFF5E17EB), size: 18),
          ),
        ],
      ),
    );
  }

  Widget _buildDeliveryCategoryCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha:0.04), blurRadius: 14, offset: const Offset(0, 8)),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () {},
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: color.withValues(alpha:0.14), shape: BoxShape.circle),
                  child: Icon(icon, color: color, size: 24),
                ),
                const SizedBox(height: 18),
                Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                const SizedBox(height: 6),
                Text(subtitle, style: TextStyle(color: Colors.grey[500], fontSize: 12)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMerchantCard({
    required String merchantName,
    required String tags,
    required String deliveryTime,
    required String deliveryFee,
    required String rating,
    required String imageUrl,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha:0.04), blurRadius: 18, offset: const Offset(0, 10)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24)),
                child: NetworkImageWithFallback(
                  imageUrl: imageUrl,
                  height: 170,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              Positioned(
                bottom: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                  child: Row(
                    children: const [
                      Icon(Icons.access_time_filled, color: Color(0xFF5E17EB), size: 14),
                      SizedBox(width: 4),
                      Text('20-30 min', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.black87)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(merchantName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF1E1E2F))),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(color: const Color(0xFF5E17EB).withValues(alpha:0.12), borderRadius: BorderRadius.circular(14)),
                      child: Row(
                        children: [
                          const Icon(Icons.star_rounded, color: Color(0xFFFFB300), size: 14),
                          const SizedBox(width: 4),
                          Text(rating, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF1E1E2F))),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(tags, style: TextStyle(color: Colors.grey[600], fontSize: 13, height: 1.4)),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Icon(Icons.local_shipping_rounded, color: Colors.grey, size: 16),
                    const SizedBox(width: 6),
                    Text('Envío $deliveryFee', style: const TextStyle(color: Colors.black54, fontSize: 13)),
                    const SizedBox(width: 16),
                    const Icon(Icons.verified_user_rounded, color: Colors.green, size: 16),
                    const SizedBox(width: 6),
                    const Text('Verificado', style: TextStyle(fontSize: 12, color: Colors.green, fontWeight: FontWeight.w600)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
