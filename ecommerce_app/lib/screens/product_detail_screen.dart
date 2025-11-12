import 'package:flutter/material.dart';
import 'package:ecommerce_app/providers/cart_provider.dart'; // 1. ADD THIS
import 'package:provider/provider.dart'; // 2. ADD THIS
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// 1. Changed to StatefulWidget to support quantity state
class ProductDetailScreen extends StatefulWidget {
  // 2. We will pass in the product's data (the map)
  final Map<String, dynamic> productData;
  // 3. We'll also pass the unique product ID (critical for 'Add to Cart' later)
  final String productId;

  // 4. The constructor takes both parameters
  const ProductDetailScreen({
    super.key,
    required this.productData,
    required this.productId,
  });

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

// 5. State class for ProductDetailScreen
class _ProductDetailScreenState extends State<ProductDetailScreen> {
  // 6. State variable for quantity (starts at 1)
  int _quantity = 1;

  // 7. Function to increment quantity
  void _incrementQuantity() {
    final int stock = (widget.productData['stock'] ?? 0) as int;
    setState(() {
      // Don't allow quantity to exceed available stock
      if (_quantity < stock) {
        _quantity++;
      }
    });
  }

  // 8. Function to decrement quantity
  void _decrementQuantity() {
    // We don't want to go below 1
    if (_quantity > 1) {
      setState(() {
        _quantity--;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // 1. Extract data from the map for easier use (now using widget.productData)
    final String name = widget.productData['name'];
    final String description = widget.productData['description'];
    final String imageUrl = widget.productData['imageUrl'];
    final double price = (widget.productData['price'] is num)
        ? (widget.productData['price'] as num).toDouble()
        : double.tryParse(widget.productData['price']?.toString() ?? '0') ?? 0.0;
    final int stock = (widget.productData['stock'] ?? 0) as int;

    // 2. Get the CartProvider (we don't need to rebuild here)
    final cart = Provider.of<CartProvider>(context, listen: false);
    
    // 3. Check if product is out of stock
    final bool isOutOfStock = stock == 0;

    // 3. The main screen widget
    return Scaffold(
      appBar: AppBar(
        // 3. Show the product name in the top bar
        title: Text(name),
      ),
      // 4. This allows scrolling if the description is very long
      body: SingleChildScrollView(
        child: Column(
          // 5. Make children fill the width
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 6. The large product image
            Image.network(
              imageUrl,
              height: 300, // Give it a fixed height
              fit: BoxFit.cover, // Make it fill the space
              // 7. Add the same loading/error builders as the card
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return const SizedBox(
                  height: 300,
                  child: Center(child: CircularProgressIndicator()),
                );
              },
              errorBuilder: (context, error, stackTrace) {
                return const SizedBox(
                  height: 300,
                  child: Center(child: Icon(Icons.broken_image, size: 100)),
                );
              },
            ),
            // 8. A Padding widget to contain all the text
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 9. Product Name (large font)
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  // 10. Price (large font, different color)
                  Text(
                    '₱${price.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w600,
                      color: Colors.deepPurple,
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Stock information - Very low opacity for fastest navigation
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: isOutOfStock 
                          ? Colors.red.withOpacity(0.05) 
                          : Colors.green.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isOutOfStock ? Colors.red.withOpacity(0.3) : Colors.green.withOpacity(0.3),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isOutOfStock ? Icons.cancel : Icons.inventory_2,
                          color: isOutOfStock ? Colors.red[700] : Colors.green[700],
                          size: 24,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isOutOfStock ? 'Out of Stock' : 'In Stock',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: isOutOfStock ? Colors.red[700] : Colors.green[700],
                                ),
                              ),
                              if (!isOutOfStock)
                                Text(
                                  '$stock items available',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey[700],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // 11. A horizontal dividing line
                  const Divider(thickness: 1),
                  const SizedBox(height: 16),
                  // 12. The full description
                  Text(
                    'About this item',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 16,
                      height: 1.5, // Adds line spacing for readability
                    ),
                  ),
                  const SizedBox(height: 20),
                  // 13. Quantity selector section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // DECREMENT BUTTON
                      IconButton.filledTonal(
                        icon: const Icon(Icons.remove),
                        onPressed: _decrementQuantity,
                      ),
                      // QUANTITY DISPLAY
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Text(
                          '$_quantity', // Display our state variable
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                        ),
                      ),
                      // INCREMENT BUTTON
                      IconButton.filled(
                        icon: const Icon(Icons.add),
                        onPressed: isOutOfStock ? null : _incrementQuantity,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  // 14. The "Add to Cart" button (updated to use quantity)
                  ElevatedButton.icon(
                    onPressed: isOutOfStock
                        ? null
                        : () {
                            // Check if quantity exceeds stock
                            if (_quantity > stock) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Only $stock items available in stock.'),
                                  backgroundColor: Colors.orange,
                                ),
                              );
                              return;
                            }
                            // Pass the selected quantity
                            cart.addItem(
                              widget.productId,
                              name,
                              price,
                              _quantity, // Pass the selected quantity
                            );
                            // Update the SnackBar message
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Added $_quantity x $name to cart!'),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          },
                    icon: Icon(isOutOfStock ? Icons.block : Icons.shopping_cart_outlined),
                    label: Text(isOutOfStock ? 'Out of Stock' : 'Add to Cart'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      textStyle: const TextStyle(fontSize: 18),
                    ),
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
