import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ecommerce_app/screens/admin_order_screen.dart'; // 1. ADD THIS
import 'package:ecommerce_app/screens/admin_chat_list_screen.dart'; // 1. ADD THIS
import 'package:ecommerce_app/screens/admin_stock_screen.dart'; // 1. ADD THIS

class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({super.key});

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  // 1. A key to validate our Form
  final _formKey = GlobalKey<FormState>();

  // 2. Controllers for each text field
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _imageUrlController = TextEditingController(); // For the image link
  final _stockController = TextEditingController(); // For stock quantity

  // 3. A variable to show a loading spinner
  bool _isLoading = false;

  // 4. An instance of Firestore to save data
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // 5. Clean up the controllers
  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _imageUrlController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  Future<void> _uploadProduct() async {
    // 1. First, check if all form fields are valid
    if (!_formKey.currentState!.validate()) {
      return; // If not, do nothing
    }

    // 2. Show the loading spinner
    setState(() {
      _isLoading = true;
    });

    try {
      // 3. Get the text from our URL controller
      String imageUrl = _imageUrlController.text.trim();

      // 4. Get stock quantity for the popup
      final int stockQuantity = int.tryParse(_stockController.text.trim()) ?? 0;
      
      // 5. Get product name before adding to Firestore
      final productName = _nameController.text.trim();
      
      // 6. Add the data to a new 'products' collection
      final productRef = await _firestore.collection('products').add({
        'name': productName,
        'description': _descriptionController.text.trim(),
        // 6. Try to parse the price text as a number
        'price': double.tryParse(_priceController.text.trim()) ?? 0.0,
        'imageUrl': imageUrl, // 7. Save the URL string
        'stock': stockQuantity, // 8. Stock quantity
        'createdAt': FieldValue.serverTimestamp(),
      });
      
      // 6.5. Create notifications for all users about the new product
      try {
        final usersSnapshot = await _firestore.collection('users').get();
        final batch = _firestore.batch();
        
        for (var userDoc in usersSnapshot.docs) {
          final userId = userDoc.id;
          // Skip admin users from getting notifications
          final userData = userDoc.data();
          if (userData['role'] == 'admin') continue;
          
          final notificationRef = _firestore.collection('notifications').doc();
          batch.set(notificationRef, {
            'userId': userId,
            'title': 'New Product Added!',
            'body': '$productName has been added to the store. Check it out!',
            'productId': productRef.id,
            'createdAt': FieldValue.serverTimestamp(),
            'isRead': false,
            'type': 'new_product',
          });
        }
        
        // Commit all notifications at once
        await batch.commit();
      } catch (e) {
        print("Error creating notifications: $e");
        // Don't fail the product upload if notifications fail
      }

      // 9. If successful, show a confirmation message with stock info
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Product uploaded successfully!\nStock Quantity: $stockQuantity items'),
          duration: const Duration(seconds: 4),
          backgroundColor: Colors.green[700],
        ),
      );
      
      // 10. Show a popup dialog with stock information
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Product Added Successfully!'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Product: ${_nameController.text.trim()}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: stockQuantity > 0 ? Colors.green[50] : Colors.red[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: stockQuantity > 0 ? Colors.green : Colors.red,
                      width: 2,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        stockQuantity > 0 ? Icons.inventory_2 : Icons.error_outline,
                        color: stockQuantity > 0 ? Colors.green[700] : Colors.red[700],
                        size: 28,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Stock Quantity',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[600],
                              ),
                            ),
                            Text(
                              '$stockQuantity items',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: stockQuantity > 0 ? Colors.green[700] : Colors.red[700],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  stockQuantity > 0
                      ? 'This product is now available for purchase.'
                      : '⚠️ This product is out of stock. Update stock to make it available.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[700],
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('OK'),
              ),
            ],
          );
        },
      );

      // 8. Clear all the text fields
      _formKey.currentState!.reset();
      _nameController.clear();
      _descriptionController.clear();
      _priceController.clear();
      _imageUrlController.clear();
      _stockController.clear();
    } catch (e) {
      // 9. If something went wrong, show an error
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to upload product: $e')),
      );
    } finally {
      // 10. ALWAYS hide the loading spinner
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // 1. Let's change the title to be more general
        title: const Text('Admin Panel'),
      ),
      // 1. Lets the user scroll if the keyboard covers the fields
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              
              // 3. --- ADD THIS NEW BUTTON ---
              ElevatedButton.icon(
                icon: const Icon(Icons.list_alt),
                label: const Text('Manage All Orders'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo, // A different color
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  textStyle: const TextStyle(fontSize: 16),
                ),
                onPressed: () {
                  // 4. Navigate to our new screen
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const AdminOrderScreen(),
                    ),
                  );
                },
              ),
              
              // 3. --- ADD THIS NEW BUTTON ---
              const SizedBox(height: 10),
              ElevatedButton.icon(
                icon: const Icon(Icons.chat_bubble_outline),
                label: const Text('View User Chats'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue[700],
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  textStyle: const TextStyle(fontSize: 16),
                ),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const AdminChatListScreen(),
                    ),
                  );
                },
              ),
              // --- END OF NEW BUTTON ---
              
              // 4. --- ADD STOCK MANAGEMENT BUTTON ---
              const SizedBox(height: 10),
              ElevatedButton.icon(
                icon: const Icon(Icons.inventory_2),
                label: const Text('Manage Stock'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green[700],
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  textStyle: const TextStyle(fontSize: 16),
                ),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const AdminStockScreen(),
                    ),
                  );
                },
              ),
              // --- END OF STOCK BUTTON ---
              
              // 5. A divider to separate it
              const Divider(height: 30, thickness: 1),
              
              const Text(
                'Add New Product',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              
              // 6. The rest of your form (wrapped in its own Form widget)
              Form(
                key: _formKey, // 3. Link the form to our key
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 4. The "Image URL" text field
                    TextFormField(
                  controller: _imageUrlController,
                  decoration: const InputDecoration(labelText: 'Image URL'),
                  keyboardType: TextInputType.url,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter an image URL';
                    }
                    if (!value.startsWith('http')) {
                      return 'Please enter a valid URL (e.g., http://...)';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                // 5. The "Product Name" text field
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Product Name'),
                  validator: (value) => value!.isEmpty ? 'Please enter a name' : null,
                ),
                const SizedBox(height: 16),
                // 6. The "Description" text field
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(labelText: 'Description'),
                  maxLines: 3, // Makes the field taller
                  validator: (value) => value!.isEmpty ? 'Please enter a description' : null,
                ),
                const SizedBox(height: 16),
                // 7. The "Price" text field
                TextFormField(
                  controller: _priceController,
                  decoration: const InputDecoration(labelText: 'Price'),
                  keyboardType: TextInputType.number, // Shows number keyboard
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter a price';
                    }
                    if (double.tryParse(value) == null) {
                      return 'Please enter a valid number';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                // 8. The "Stock" text field
                TextFormField(
                  controller: _stockController,
                  decoration: const InputDecoration(labelText: 'Stock Quantity'),
                  keyboardType: TextInputType.number, // Shows number keyboard
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter stock quantity';
                    }
                    if (int.tryParse(value) == null) {
                      return 'Please enter a valid number';
                    }
                    if (int.tryParse(value)! < 0) {
                      return 'Stock cannot be negative';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                // 8. The "Upload" Button
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  // 9. If loading, disable the button
                  onPressed: _isLoading ? null : _uploadProduct,
                  // 10. If loading, show spinner, else show text
                  child: _isLoading
                      ? const CircularProgressIndicator()
                      : const Text('Upload Product'),
                ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
