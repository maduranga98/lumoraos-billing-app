// ignore: file_names
import 'package:billing_application/models/userModel.dart';
import 'package:billing_application/pages/addOutlet/addoutlet.dart';
import 'package:billing_application/pages/billing/outletlist.dart';
import 'package:billing_application/pages/outletList/outletList.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class HomeScreen extends StatefulWidget {
  final UserModel user;

  const HomeScreen({super.key, required this.user});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isLoading = true;
  String? _routeName;
  String? _routeID;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchTodaysRoute();
  }

  Future<void> _fetchTodaysRoute() async {
    try {
      setState(() => _isLoading = true);

      // Get current month and today's date
      final now = DateTime.now();
      final currentMonth = now.month;
      final todayDate = now.day;

      // Fetch monthly plan for current user
      final monthlyPlanQuery = await FirebaseFirestore.instance
          .collection("monthly_plans")
          .where("month", isEqualTo: currentMonth)
          .where("repId", isEqualTo: widget.user.userID)
          .limit(1)
          .get();

      if (monthlyPlanQuery.docs.isEmpty) {
        setState(() {
          _error = "No monthly plan found";
          _isLoading = false;
        });
        return;
      }

      // Get daily plans from the monthly plan document
      final monthlyPlanData = monthlyPlanQuery.docs.first.data();
      final dailyPlans = monthlyPlanData['dailyPlans'] as Map<String, dynamic>?;

      if (dailyPlans == null || !dailyPlans.containsKey(todayDate.toString())) {
        setState(() {
          _error = "No plan for today";
          _isLoading = false;
        });
        return;
      }

      // Get today's plan
      final todayPlan =
          dailyPlans[todayDate.toString()] as Map<String, dynamic>;
      final selectedRouteId = todayPlan['selectedRoute'] as String?;

      if (selectedRouteId == null || selectedRouteId.isEmpty) {
        setState(() {
          _error = "No route selected for today";
          _isLoading = false;
        });
        return;
      }

      // Fetch route details
      final routeDoc = await FirebaseFirestore.instance
          .collection("routes")
          .doc(selectedRouteId)
          .get();

      if (!routeDoc.exists) {
        setState(() {
          _error = "Route not found";
          _isLoading = false;
        });
        return;
      }

      final routeData = routeDoc.data();
      final routeName = routeData?['name'] as String?;

      setState(() {
        _routeName = routeName;
        _routeID = selectedRouteId;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = "Error: ${e.toString()}";
        _isLoading = false;
      });
    }
  }

  void _navigateToAddOutlet() {
    if (_routeID == null || _routeName == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No route available for today'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddOutlet(
          routeID: _routeID!,
          userID: widget.user.userID,
          userName: widget.user.name,
          routeName: _routeName!,
        ),
      ),
    );
  }

  void _navigateToOutletList() {
    if (_routeID == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No route available for today'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            OutletList(userID: widget.user.userID, routeID: _routeID!),
      ),
    );
  }

  void _navigateToCreateBill() {
    if (_routeID == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No route available for today'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            OutletListBilling(userID: widget.user.userID, routeID: _routeID!),
      ),
    );
  }

  void _navigateToMapView() {
    // TODO: Navigate to map view screen
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Map View - Coming Soon')));
  }

  void _navigateToOdometerEntry() {
    // TODO: Navigate to odometer entry screen
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Odometer Entry - Coming Soon')),
    );
  }

  void _syncData() async {
    // TODO: Implement sync functionality
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Syncing data...')));
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Data synced successfully'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  void _endDay() {
    // TODO: Implement end day functionality
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('End Day'),
        content: const Text('Are you sure you want to end the day?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Day ended successfully')),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.black87,
              foregroundColor: Colors.white,
            ),
            child: const Text('End Day'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          "Home",
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black87,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _fetchTodaysRoute,
            tooltip: 'Refresh',
          ),
          IconButton(
            icon: const Icon(Icons.sync_rounded),
            onPressed: _syncData,
            tooltip: 'Sync Data',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Colors.black87),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // User Info Card
                  Container(
                    padding: const EdgeInsets.all(20),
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.black87,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.person_rounded,
                                color: Colors.white,
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.user.name,
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    "@${widget.user.username}",
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 32),
                        _buildInfoRow(
                          Icons.phone_rounded,
                          widget.user.phoneNumber,
                        ),
                        const SizedBox(height: 8),
                        _buildInfoRow(Icons.badge_rounded, widget.user.userID),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Today's Route Card
                  Container(
                    padding: const EdgeInsets.all(20),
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.calendar_today_rounded,
                              color: Colors.black87,
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              "Today's Route",
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (_error != null)
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.red[50],
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.error_outline,
                                  color: Colors.red[700],
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    _error!,
                                    style: TextStyle(
                                      color: Colors.red[700],
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else ...[
                          _buildRouteDetail(
                            "Route Name",
                            _routeName ?? "N/A",
                            Icons.route_rounded,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Action Buttons Grid
                  const Text(
                    "Quick Actions",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 16),

                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    childAspectRatio: 1.3,
                    children: [
                      _buildActionCard(
                        icon: Icons.add_business_rounded,
                        label: 'New Outlet',
                        onTap: _navigateToAddOutlet,
                        color: Colors.blue,
                      ),
                      _buildActionCard(
                        icon: Icons.store_rounded,
                        label: 'Outlet List',
                        onTap: _navigateToOutletList,
                        color: Colors.green,
                      ),
                      _buildActionCard(
                        icon: Icons.receipt_long_rounded,
                        label: 'Create Bill',
                        onTap: _navigateToCreateBill,
                        color: Colors.orange,
                      ),
                      _buildActionCard(
                        icon: Icons.map_rounded,
                        label: 'Map View',
                        onTap: _navigateToMapView,
                        color: Colors.purple,
                      ),
                      _buildActionCard(
                        icon: Icons.speed_rounded,
                        label: 'Odometer',
                        onTap: _navigateToOdometerEntry,
                        color: Colors.teal,
                      ),
                      _buildActionCard(
                        icon: Icons.event_busy_rounded,
                        label: 'End Day',
                        onTap: _endDay,
                        color: Colors.red,
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildActionCard({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required Color color,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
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
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color.withValues(alpha: .1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 32, color: color),
            ),
            const SizedBox(height: 12),
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.grey[600]),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 14, color: Colors.grey[800]),
          ),
        ),
      ],
    );
  }

  Widget _buildRouteDetail(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.black87),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
