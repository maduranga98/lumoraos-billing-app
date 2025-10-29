import 'package:billing_application/models/customerModel.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class LoadingItem {
  final String productId;
  final String batchId;
  final int availableQty;
  final double price;
  int selectedQty;
  String productName;

  LoadingItem({
    required this.productId,
    required this.batchId,
    required this.availableQty,
    required this.price,
    this.selectedQty = 0,
    this.productName = '',
  });

  double get total => selectedQty * price;
}

class TodaysLoading extends StatefulWidget {
  final String uid;
  final CustomerModel customer;
  const TodaysLoading({super.key, required this.uid, required this.customer});

  @override
  State<TodaysLoading> createState() => _TodaysLoadingState();
}

class _TodaysLoadingState extends State<TodaysLoading> {
  bool _isLoading = true;
  List<LoadingItem> _loadingItems = [];
  String? _loadingDocId;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchTodaysLoading();
  }

  Future<void> _fetchTodaysLoading() async {
    try {
      setState(() => _isLoading = true);

      // Get today's date in YYYY-MM-DD format
      final today = DateTime.now();
      final dateString =
          '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

      // Fetch loading data for today and current user
      final querySnapshot = await FirebaseFirestore.instance
          .collection('daily_loadings')
          .where('repId', isEqualTo: widget.uid)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        setState(() {
          _error = "No loading data found for today";
          _isLoading = false;
        });
        return;
      }

      final loadingDoc = querySnapshot.docs.first;
      _loadingDocId = loadingDoc.id;
      final loadingData = loadingDoc.data();
      final stockList = loadingData['stock'] as List<dynamic>?;

      if (stockList == null || stockList.isEmpty) {
        setState(() {
          _error = "No stock items in loading";
          _isLoading = false;
        });
        return;
      }

      // Create loading items and fetch product names
      List<LoadingItem> items = [];
      for (var stockItem in stockList) {
        final item = LoadingItem(
          productId: stockItem['productId'] ?? '',
          batchId: stockItem['batchId'] ?? '',
          availableQty: stockItem['qty'] ?? 0,
          price: (stockItem['price'] ?? 0).toDouble(),
        );

        // Fetch product name
        if (item.productId.isNotEmpty) {
          try {
            final productDoc = await FirebaseFirestore.instance
                .collection('products')
                .doc(item.productId)
                .get();

            if (productDoc.exists) {
              item.productName =
                  productDoc.data()?['name'] ?? 'Unknown Product';
            }
          } catch (e) {
            item.productName = 'Product ${item.productId}';
          }
        }

        items.add(item);
      }

      setState(() {
        _loadingItems = items;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = "Error: ${e.toString()}";
        _isLoading = false;
      });
    }
  }

  Future<void> _updateLoadingQuantities() async {
    if (_loadingDocId == null) return;

    try {
      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) =>
            const Center(child: CircularProgressIndicator(color: Colors.white)),
      );

      // Update stock quantities in Firestore
      List<Map<String, dynamic>> updatedStock = _loadingItems.map((item) {
        return {
          'productId': item.productId,
          'batchId': item.batchId,
          'qty': item.availableQty - item.selectedQty,
          'price': item.price,
        };
      }).toList();

      await FirebaseFirestore.instance
          .collection('loadings')
          .doc(_loadingDocId)
          .update({'stock': updatedStock});

      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Loading updated successfully'),
            backgroundColor: Colors.green,
          ),
        );
        _fetchTodaysLoading(); // Refresh data
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _createBill() {
    // Validate that at least one item is selected
    final hasSelectedItems = _loadingItems.any((item) => item.selectedQty > 0);

    if (!hasSelectedItems) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one item'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Prepare bill data
    final billItems = _loadingItems
        .where((item) => item.selectedQty > 0)
        .map(
          (item) => {
            'productId': item.productId,
            'productName': item.productName,
            'batchId': item.batchId,
            'qty': item.selectedQty,
            'price': item.price,
            'total': item.total,
          },
        )
        .toList();

    // Navigate to bill creation screen with selected items
    Navigator.pop(context, billItems);
  }

  double get _grandTotal {
    return _loadingItems.fold(0, (sum, item) => sum + item.total);
  }

  int get _totalSelectedQty {
    return _loadingItems.fold(0, (sum, item) => sum + item.selectedQty);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          "Today's Loading",
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black87,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _fetchTodaysLoading,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Colors.black87),
            )
          : _error != null
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 64,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _error!,
                    style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: _fetchTodaysLoading,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black87,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                // Items List
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _loadingItems.length,
                    itemBuilder: (context, index) {
                      return _buildLoadingItemCard(_loadingItems[index]);
                    },
                  ),
                ),

                // Summary and Actions
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: .1),
                        blurRadius: 10,
                        offset: const Offset(0, -4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Summary Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Total Items',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '$_totalSelectedQty',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'Grand Total',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Rs.${_grandTotal.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Action Buttons
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _totalSelectedQty > 0
                                  ? _updateLoadingQuantities
                                  : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                disabledBackgroundColor: Colors.grey[300],
                              ),
                              icon: const Icon(Icons.save_rounded),
                              label: const Text(
                                'Update Stock',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _totalSelectedQty > 0
                                  ? _createBill
                                  : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.black87,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                disabledBackgroundColor: Colors.grey[300],
                              ),
                              icon: const Icon(Icons.receipt_long_rounded),
                              label: const Text(
                                'Create Bill',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildLoadingItemCard(LoadingItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product Name and Price
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.productName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Batch: ${item.batchId}',
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green[50],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Rs.${item.price.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.green[700],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Available Quantity
            Row(
              children: [
                Icon(
                  Icons.inventory_2_rounded,
                  size: 16,
                  color: Colors.grey[600],
                ),
                const SizedBox(width: 6),
                Text(
                  'Available: ${item.availableQty}',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[700],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Quantity Selector
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Select Quantity',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[700],
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Row(
                  children: [
                    // Decrement Button
                    IconButton(
                      onPressed: item.selectedQty > 0
                          ? () {
                              setState(() {
                                item.selectedQty--;
                              });
                            }
                          : null,
                      icon: const Icon(Icons.remove_circle_outline_rounded),
                      color: Colors.black87,
                      iconSize: 28,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                    const SizedBox(width: 12),

                    // Quantity Input
                    Container(
                      width: 70,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: TextField(
                        textAlign: TextAlign.center,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                        controller:
                            TextEditingController(
                                text: item.selectedQty.toString(),
                              )
                              ..selection = TextSelection.fromPosition(
                                TextPosition(
                                  offset: item.selectedQty.toString().length,
                                ),
                              ),
                        onChanged: (value) {
                          final qty = int.tryParse(value) ?? 0;
                          if (qty <= item.availableQty) {
                            setState(() {
                              item.selectedQty = qty;
                            });
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Cannot exceed available quantity (${item.availableQty})',
                                ),
                                backgroundColor: Colors.red,
                                duration: const Duration(seconds: 1),
                              ),
                            );
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Increment Button
                    IconButton(
                      onPressed: item.selectedQty < item.availableQty
                          ? () {
                              setState(() {
                                item.selectedQty++;
                              });
                            }
                          : null,
                      icon: const Icon(Icons.add_circle_outline_rounded),
                      color: Colors.black87,
                      iconSize: 28,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ],
            ),

            // Item Total
            if (item.selectedQty > 0) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Item Total',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.blue[900],
                      ),
                    ),
                    Text(
                      'Rs.${item.total.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue[900],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
