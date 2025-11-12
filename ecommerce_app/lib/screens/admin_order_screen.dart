import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart'; // We'll use this for dates again

class AdminOrderScreen extends StatefulWidget {
  const AdminOrderScreen({super.key});

  @override
  State<AdminOrderScreen> createState() => _AdminOrderScreenState();
}

class _AdminOrderScreenState extends State<AdminOrderScreen> {
  // 1. Get an instance of Firestore
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // 2. This is the function that updates the status in Firestore
  // MODIFY: Accept userId parameter to create notification
  Future<void> _updateOrderStatus(String orderId, String newStatus, String userId) async {
    try {
      // 3. Find the document and update the 'status' field
      await _firestore.collection('orders').doc(orderId).update({
        'status': newStatus,
      });

      // 4. --- ADD THIS NEW LOGIC ---
      //    Create a new notification document
      await _firestore.collection('notifications').add({
        'userId': userId, // The user this notification is for
        'title': 'Order Status Updated',
        'body': 'Your order ($orderId) has been updated to "$newStatus".',
        'orderId': orderId,
        'createdAt': FieldValue.serverTimestamp(),
        'isRead': false, // Mark it as unread
      });
      // --- END OF NEW LOGIC ---

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Order status updated!')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update status: $e')),
      );
    }
  }

  
  // 4. This function shows the update dialog
  // MODIFY: Accept userId parameter to pass to _updateOrderStatus
  // FIX: Renamed builder parameter from 'context' to 'dialogContext' to avoid BuildContext conflict
  void _showStatusDialog(String orderId, String currentStatus, String userId) {
    showDialog(
      context: context, // This is the main screen's context
      builder: (dialogContext) { // FIX: Renamed to dialogContext
        // 5. A list of all possible statuses
        const statuses = ['Pending', 'Processing', 'Shipped', 'Delivered', 'Cancelled'];
        
        return AlertDialog(
          title: const Text('Update Order Status'),
          content: Column(
            mainAxisSize: MainAxisSize.min, // Make the dialog small
            children: statuses.map((status) {
              // 6. Create a button for each status
              return ListTile(
                title: Text(status),
                // 7. Show a checkmark next to the current status
                trailing: currentStatus == status ? const Icon(Icons.check) : null,
                onTap: () {
                  // 8. When tapped:
                  // PASS userId to our update function
                  _updateOrderStatus(orderId, status, userId); // Call update
                  // FIX: Use dialogContext to pop the dialog
                  Navigator.of(dialogContext).pop(); // Close the dialog
                },
              );
            }).toList(),
          ),
          actions: [
            TextButton(
              // FIX: Use dialogContext to pop the dialog
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            )
          ],
        );
      },
    );
  }

  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Orders'),
      ),
      // 1. Use a StreamBuilder to get all orders
      body: StreamBuilder<QuerySnapshot>(
        // 2. This is our query
        stream: _firestore
            .collection('orders')
            .orderBy('createdAt', descending: true) // Newest first
            .snapshots(),
            
        builder: (context, snapshot) {
          // 3. Handle all states: loading, error, empty
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No orders found.'));
          }
          // 4. We have the orders!
          final orders = snapshot.data!.docs;
          return ListView.builder(
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final order = orders[index];
              final orderData = order.data() as Map<String, dynamic>;
              
              // 5. Format the date (same as OrderCard)
              final Timestamp? timestamp = orderData['createdAt'];
              final String formattedDate;
              if (timestamp != null) {
                formattedDate = DateFormat('MM/dd/yyyy hh:mm a')
                    .format(timestamp.toDate());
              } else {
                formattedDate = 'Date not available';
              }
              
              // 6. Get the current status (null-safe)
              final String status = orderData['status'] ?? 'Unknown';
              
              // 7. Safely get the total price (null-safe)
              final double totalPrice = orderData['totalPrice'] is num
                  ? (orderData['totalPrice'] as num).toDouble()
                  : double.tryParse(orderData['totalPrice']?.toString() ?? '0') ?? 0.0;
              
              // 8. Safely get userId (null-safe)
              final String userId = orderData['userId'] ?? 'Unknown User';
              final String formattedTotal = '₱${totalPrice.toStringAsFixed(2)}';
              
              // 9. Build a Card for each order
              return Card(
                margin: const EdgeInsets.all(8.0),
                child: ListTile(
                  title: Text(
                    'Order ID: ${order.id}', // Show the doc ID
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                  subtitle: Text(
                    'User: $userId\n'
                    'Total: $formattedTotal | Date: $formattedDate'
                  ),
                  isThreeLine: true,
                  
                  // 10. Show the status with a colored chip
                  trailing: Chip(
                    label: Text(
                      status,
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                    backgroundColor: 
                      status == 'Pending' ? Colors.orange : 
                      status == 'Processing' ? Colors.blue :
                      status == 'Shipped' ? Colors.deepPurple : 
                      status == 'Delivered' ? Colors.green : Colors.red,
                  ),
                  
                  // 11. On tap, show our update dialog
                  // PASS userId from the order data to our dialog
                  onTap: () {
                    _showStatusDialog(order.id, status, userId);
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}


