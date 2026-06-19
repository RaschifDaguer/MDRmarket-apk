import 'package:flutter/material.dart';
import '../models/comerciante_model.dart';
import 'network_image_with_fallback.dart';

class MerchantCard extends StatelessWidget {
  final Comerciante comerciante;
  final VoidCallback onTap;

  const MerchantCard({
    Key? key,
    required this.comerciante,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Imagen de banner
            Container(
              width: double.infinity,
              height: 100,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                color: Colors.grey[300],
              ),
              child: comerciante.bannerFoto != null
                  ? NetworkImageWithFallback(
                      imageUrl: comerciante.bannerFoto,
                      width: double.infinity,
                      height: 100,
                      fit: BoxFit.cover,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                      errorWidget: const Icon(
                        Icons.store,
                        size: 40,
                        color: Colors.grey,
                      ),
                    )
                  : const Center(
                      child: Icon(
                        Icons.store,
                        size: 40,
                        color: Colors.grey,
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Nombre del negocio
                  Text(
                    comerciante.nombreNegocio,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  // Descripción
                  if (comerciante.descripcion != null)
                    Text(
                      comerciante.descripcion!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                  const SizedBox(height: 8),
                  // Rating y estado
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.star, size: 16, color: Colors.amber),
                          const SizedBox(width: 4),
                          Text(
                            '${comerciante.rating?.toStringAsFixed(1) ?? '0.0'}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      if (comerciante.verificado == MerchantVerificationStatus.verificado)
                        const Icon(
                          Icons.verified,
                          color: Colors.green,
                          size: 16,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
