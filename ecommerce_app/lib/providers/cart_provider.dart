import 'dart:async'; // 1. ADD THIS (for StreamSubscription)
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart'; // 2. ADD THIS
import 'package:cloud_firestore/cloud_firestore.dart'; // 3. ADD THIS

// 1. A simple class to hold the data for an item in the cart
class CartItem {
  final String id; // The unique product ID
  final String name;
  final double price;
  int quantity; // Quantity can change

  CartItem({
    required this.id,
    required this.name,
    required this.price,
    this.quantity = 1,
  });

  // 1. ADD THIS: A method to convert our CartItem object into a Map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'quantity': quantity,
    };
  }

  // 2. ADD THIS: A factory constructor to create a CartItem from a Map
  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      id: json['id'],
      name: json['name'],
      price: (json['price'] is num)
          ? (json['price'] as num).toDouble()
          : double.tryParse(json['price']?.toString() ?? '0') ?? 0.0,
      quantity: json['quantity'] ?? 1,
    );
  }
}

// 1. The CartProvider class "mixes in" ChangeNotifier
class CartProvider with ChangeNotifier {
  // 4. Change this: _items is no longer final
  List<CartItem> _items = [];

  // 5. ADD THESE: New properties for auth and database
  String? _userId; // Will hold the current user's ID
  StreamSubscription? _authSubscription; // To listen to auth changes

  // 6. ADD THESE: Get Firebase instances
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // 3. Public getter for items
  List<CartItem> get items => _items;

  // 4. Total item count (using fold for cleaner code)
  int get itemCount {
    // This 'fold' is a cleaner way to sum a list
    return _items.fold(0, (total, item) => total + item.quantity);
  }

  // 5. Subtotal (total price before tax)
  double get subtotal {
    double total = 0.0;
    for (var item in _items) {
      total += (item.price * item.quantity);
    }
    return total;
  }

  // 6. VAT (12% of subtotal)
  double get vat {
    return subtotal * 0.12; // 12% of the subtotal
  }

  // 7. Total price with VAT (final total)
  double get totalPriceWithVat {
    return subtotal + vat;
  }

  // 8. Keep old totalPrice for backward compatibility (deprecated - use totalPriceWithVat)
  @deprecated
  double get totalPrice {
    return totalPriceWithVat;
  }

  // 7. FIX: Empty constructor to avoid deadlock
  CartProvider() {
    // ignore: avoid_print
    print('CartProvider created.');
  }

  // 8. FIX: Public method to initialize auth listener (moved from constructor)
  void initializeAuthListener() {
    // ignore: avoid_print
    print('CartProvider auth listener initialized');
    // Listen to authentication changes
    _authSubscription = _auth.authStateChanges().listen((User? user) {
      if (user == null) {
        // User is logged out
        // ignore: avoid_print
        print('User logged out, clearing cart.');
        _userId = null;
        _items = []; // Clear local cart
      } else {
        // User is logged in
        // ignore: avoid_print
        print('User logged in: ${user.uid}. Fetching cart...');
        _userId = user.uid;
        _fetchCart(); // Load their cart from Firestore
      }
      // Notify listeners to update UI (e.g., clear cart badge on logout)
      notifyListeners();
    });
  }

  // 9. ADD THIS: Fetches the cart from Firestore
  Future<void> _fetchCart() async {
    if (_userId == null) return; // Not logged in, nothing to fetch
    try {
      // 1. Get the user's specific cart document
      final doc = await _firestore.collection('userCarts').doc(_userId).get();

      if (doc.exists && doc.data()!['cartItems'] != null) {
        // 2. Get the list of items from the document
        final List<dynamic> cartData = doc.data()!['cartItems'];

        // 3. Convert that list of Maps into our List<CartItem>
        //    (This is why we made CartItem.fromJson!)
        _items = cartData.map((item) => CartItem.fromJson(item as Map<String, dynamic>)).toList();
        // ignore: avoid_print
        print('Cart fetched successfully: ${_items.length} items');
      } else {
        // 4. The user has no saved cart, start with an empty one
        _items = [];
      }
    } catch (e) {
      // ignore: avoid_print
      print('Error fetching cart: $e');
      _items = []; // On error, default to an empty cart
    }
    notifyListeners(); // Update the UI
  }

  // 10. ADD THIS: Saves the current local cart to Firestore
  Future<void> _saveCart() async {
    if (_userId == null) return; // Not logged in, nowhere to save
    try {
      // 1. Convert our List<CartItem> into a List<Map>
      //    (This is why we made toJson()!)
      final List<Map<String, dynamic>> cartData =
          _items.map((item) => item.toJson()).toList();

      // 2. Find the user's document and set the 'cartItems' field
      await _firestore.collection('userCarts').doc(_userId).set({
        'cartItems': cartData,
      });
      // ignore: avoid_print
      print('Cart saved to Firestore');
    } catch (e) {
      // ignore: avoid_print
      print('Error saving cart: $e');
    }
  }

  // 6. Add item logic (updated to accept quantity parameter)
  void addItem(String id, String name, double price, int quantity) {
    // Check if the item is already in the cart
    final index = _items.indexWhere((i) => i.id == id);
    if (index != -1) {
      // If YES: Add the new quantity to the existing quantity
      _items[index].quantity += quantity;
    } else {
      // If NO: Add the item with the specified quantity
      _items.add(CartItem(
        id: id,
        name: name,
        price: price,
        quantity: quantity, // Use the quantity from the parameter
      ));
    }
    _saveCart(); // 10. ADD THIS LINE
    notifyListeners();
  }

  // 11. Remove item logic
  void removeItem(String id) {
    _items.removeWhere((i) => i.id == id);
    _saveCart(); // 11. ADD THIS LINE
    notifyListeners();
  }

  // 1. ADD THIS: Creates an order in the 'orders' collection
  Future<void> placeOrder() async {
    // 2. Check if we have a user and items
    if (_userId == null || _items.isEmpty) {
      // Don't place an order if cart is empty or user is logged out
      throw Exception('Cart is empty or user is not logged in.');
    }

    try {
      // 3. Convert our List<CartItem> to a List<Map> using toJson()
      final List<Map<String, dynamic>> cartData = 
          _items.map((item) => item.toJson()).toList();
      
      // 4. Get all our new calculated values
      final double sub = subtotal;
      final double v = vat;
      final double total = totalPriceWithVat;
      final int count = itemCount;

      // 5. --- NEW: Deduct stock from products ---
      // Use a batch to update multiple products atomically
      final batch = _firestore.batch();
      
      for (var item in _items) {
        // Get the product document
        final productRef = _firestore.collection('products').doc(item.id);
        final productDoc = await productRef.get();
        
        if (productDoc.exists) {
          final productData = productDoc.data()!;
          final int currentStock = (productData['stock'] ?? 0) as int;
          final int requestedQuantity = item.quantity;
          
          // Check if enough stock is available
          if (currentStock < requestedQuantity) {
            throw Exception('Insufficient stock for ${item.name}. Available: $currentStock, Requested: $requestedQuantity');
          }
          
          // Deduct the stock
          final int newStock = currentStock - requestedQuantity;
          batch.update(productRef, {'stock': newStock});
        } else {
          throw Exception('Product ${item.name} not found');
        }
      }
      
      // Commit the stock updates
      await batch.commit();
      // --- END OF STOCK DEDUCTION ---

      // 6. Create a new document in the 'orders' collection
      await _firestore.collection('orders').add({
        'userId': _userId,
        'items': cartData, // Our list of item maps
        'subtotal': sub, // Subtotal before VAT
        'vat': v, // VAT amount (12%)
        'totalPrice': total, // Final total with VAT
        'itemCount': count,
        'status': 'Pending', // 7. IMPORTANT: For admin verification
        'createdAt': FieldValue.serverTimestamp(), // For sorting
      });
      
      // 8. Note: We DO NOT clear the cart here.
      //    We'll call clearCart() separately from the UI after this succeeds.
      
    } catch (e) {
      print('Error placing order: $e');
      // 9. Re-throw the error so the UI can catch it
      throw e; 
    }
  }

  // 9. ADD THIS: Clears the cart locally AND in Firestore
  Future<void> clearCart() async {
    // 10. Clear the local list
    _items = [];
    
    // 11. If logged in, clear the Firestore cart as well
    if (_userId != null) {
      try {
        // 12. Set the 'cartItems' field in their cart doc to an empty list
        await _firestore.collection('userCarts').doc(_userId).set({
          'cartItems': [],
        });
        print('Firestore cart cleared.');
      } catch (e) {
        print('Error clearing Firestore cart: $e');
      }
    }
    
    // 13. Notify all listeners (this will clear the UI)
    notifyListeners();
  }

  // 12. ADD THIS METHOD
  @override
  void dispose() {
    _authSubscription?.cancel(); // Cancel the auth listener
    super.dispose();
  }
}
