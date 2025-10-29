import 'package:billing_application/models/customerModel.dart';
import 'package:billing_application/pages/billing/todays_loading.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class OutletListBilling extends StatefulWidget {
  final String userID;
  final String routeID;

  const OutletListBilling({
    super.key,
    required this.userID,
    required this.routeID,
  });

  @override
  State<OutletListBilling> createState() => _OutletListBillingState();
}

class _OutletListBillingState extends State<OutletListBilling> {
  bool _isLoading = true;
  List<CustomerModel> _outlets = [];
  List<CustomerModel> _filteredOutlets = [];
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchOutlets();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchOutlets() async {
    try {
      setState(() => _isLoading = true);

      final querySnapshot = await FirebaseFirestore.instance
          .collection('customers')
          .where('routeID', isEqualTo: widget.routeID)
          .where('repID', isEqualTo: widget.userID)
          .orderBy('outletName')
          .get();

      final outlets = querySnapshot.docs
          .map((doc) => CustomerModel.fromFirestore(doc))
          .toList();

      setState(() {
        _outlets = outlets;
        _filteredOutlets = outlets;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading outlets: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _filterOutlets(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredOutlets = _outlets;
      } else {
        _filteredOutlets = _outlets.where((outlet) {
          return outlet.outletName.toLowerCase().contains(
                query.toLowerCase(),
              ) ||
              outlet.address.toLowerCase().contains(query.toLowerCase());
        }).toList();
      }
    });
  }

  void _selectOutlet(CustomerModel outlet) async {
    // Navigate to TodaysLoading screen with selected outlet
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            TodaysLoading(uid: widget.userID, customer: outlet),
      ),
    );

    // Handle the result (bill items) if needed
    if (result != null) {
      // Bill items returned from TodaysLoading
      // You can navigate to the final bill screen here or pass it back
      if (mounted) {
        Navigator.pop(context, {'customer': outlet, 'billItems': result});
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'Select Outlet',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black87,
      ),
      body: Column(
        children: [
          // Search Bar
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              onChanged: _filterOutlets,
              decoration: InputDecoration(
                hintText: 'Search outlets...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _searchController.clear();
                          _filterOutlets('');
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.grey[100],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          // Outlets List
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Colors.black87),
                  )
                : _filteredOutlets.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.store_rounded,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _outlets.isEmpty
                              ? 'No outlets found'
                              : 'No matching outlets',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _filteredOutlets.length,
                    itemBuilder: (context, index) {
                      final outlet = _filteredOutlets[index];
                      return _buildOutletCard(outlet);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildOutletCard(CustomerModel outlet) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        onTap: () => _selectOutlet(outlet),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Store Icon
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.store_rounded,
                  color: Colors.black87,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),

              // Outlet Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      outlet.outletName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_rounded,
                          size: 14,
                          color: Colors.grey[600],
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            outlet.address,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[600],
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Arrow Icon
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: Colors.grey[400],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
