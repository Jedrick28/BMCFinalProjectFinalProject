import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// 1. This is a simple StatelessWidget
class ProductCard extends StatelessWidget {
  // 2. We'll require the data we need to display
  final String productName;
  final double price;
  final String imageUrl;
  final int stock; // Stock quantity
  final String productId; // Product ID for rating
  final VoidCallback onTap; // 1. ADD THIS LINE

  // 3. The constructor takes this data
  const ProductCard({
    super.key,
    required this.productName,
    required this.price,
    required this.imageUrl,
    required this.stock, // Stock quantity
    required this.productId, // Product ID
    required this.onTap, // 2. ADD THIS TO THE CONSTRUCTOR
  });

  @override
  Widget build(BuildContext context) {
    // 1. The Card will get its style from our new 'cardTheme'
    return InkWell(
      onTap: onTap, // Call the function we passed in
      child: Card(
        // 2. The theme's 'clipBehavior' will handle the clipping
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 3. This Expanded makes the image take up most of the space
            Expanded(
              flex: 3, // Give the image 3 "parts" of the space
              child: Image.network(
                imageUrl,
                fit: BoxFit.cover, // This makes the image fill its box
                
                // Show a loading spinner
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return const Center(child: CircularProgressIndicator());
                },
                
                // Show an error icon
                errorBuilder: (context, error, stackTrace) {
                  return const Center(
                    child: Icon(Icons.broken_image, size: 40, color: Colors.grey),
                  );
                },
              ),
            ),
            // 4. This Expanded holds the text
            Expanded(
              flex: 2, // Give the text 2 "parts" of the space
              child: Padding(
                padding: const EdgeInsets.all(10.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    // Product Name
                    Text(
                      productName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                      maxLines: 2, // Allow two lines for the name
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(), // 5. Pushes the price to the bottom
                    // Stock indicator - Very low opacity for fastest navigation
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: stock > 0 
                            ? Colors.green.withOpacity(0.3) 
                            : Colors.red.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            stock > 0 ? Icons.inventory_2 : Icons.cancel,
                            size: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            stock > 0 ? '$stock in stock' : 'Out of Stock',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    // Price
                    Text(
                      '₱${price.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 15,
                        color: Colors.grey[800],
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

