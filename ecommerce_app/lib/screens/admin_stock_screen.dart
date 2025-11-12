import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AdminStockScreen extends StatefulWidget {
  const AdminStockScreen({super.key});

  @override
  State<AdminStockScreen> createState() => _AdminStockScreenState();
}

class _AdminStockScreenState extends State<AdminStockScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Function to update stock for a product
  Future<void> _updateStock(String productId, String productName, int newStock) async {
    try {
      await _firestore.collection('products').doc(productId).update({
        'stock': newStock,
      });
      
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Stock updated for $productName')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update stock: $e')),
      );
    }
  }

  // Function to show dialog for updating stock
  void _showUpdateStockDialog(String productId, String productName, int currentStock) {
    final TextEditingController stockController = TextEditingController(text: currentStock.toString());
    
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('Update Stock: $productName'),
          content: TextField(
            controller: stockController,
            decoration: const InputDecoration(
              labelText: 'New Stock Quantity',
              hintText: 'Enter stock quantity',
            ),
            keyboardType: TextInputType.number,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                final newStock = int.tryParse(stockController.text.trim());
                if (newStock != null && newStock >= 0) {
                  _updateStock(productId, productName, newStock);
                  Navigator.of(dialogContext).pop();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please enter a valid number')),
                  );
                }
              },
              child: const Text('Update'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Stock Management'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore
            .collection('products')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No products found.'));
          }

          final products = snapshot.data!.docs;
          return ListView.builder(
            padding: const EdgeInsets.all(8.0),
            itemCount: products.length,
            itemBuilder: (context, index) {
              final product = products[index];
              final productData = product.data() as Map<String, dynamic>;
              
              final String productName = productData['name'] ?? 'Unknown';
              final int stock = (productData['stock'] ?? 0) as int;
              final double price = (productData['price'] ?? 0.0) as double;
              
              // Determine stock status color
              Color stockColor;
              String stockStatus;
              if (stock == 0) {
                stockColor = Colors.red;
                stockStatus = 'Out of Stock';
              } else if (stock < 10) {
                stockColor = Colors.orange;
                stockStatus = 'Low Stock';
              } else {
                stockColor = Colors.green;
                stockStatus = 'In Stock';
              }

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: stockColor.withOpacity(0.2),
                    child: Icon(
                      stock == 0 ? Icons.error_outline : Icons.inventory_2,
                      color: stockColor,
                    ),
                  ),
                  title: Text(
                    productName,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text('Price: ₱${price.toStringAsFixed(2)}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Stock display with status
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Stock: $stock',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: stockColor,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            stockStatus,
                            style: TextStyle(
                              fontSize: 12,
                              color: stockColor,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 16),
                      // Edit button
                      IconButton(
                        icon: const Icon(Icons.edit),
                        onPressed: () {
                          _showUpdateStockDialog(product.id, productName, stock);
                        },
                        tooltip: 'Update Stock',
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}





