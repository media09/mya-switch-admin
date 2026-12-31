import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AdminNavigationScaffold extends StatefulWidget {
  final Widget child;
  const AdminNavigationScaffold({super.key, required this.child});

  @override
  State<AdminNavigationScaffold> createState() => _AdminNavigationScaffoldState();
}

class _AdminNavigationScaffoldState extends State<AdminNavigationScaffold>
    with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  bool _isCollapsed = true;
  bool _isHidden = true;
  bool _isBanksExpanded = false;

  late AnimationController _controller;
  // ignore: unused_field
  late Animation<double> _slideAnimation;
  late Animation<double> _fadeAnimation;

  final List<_NavItem> _navItems = [
    _NavItem('Dashboard', Icons.dashboard, '/dashboard'),
    _NavItem('Verto Transfers', Icons.directions_transit_filled_rounded, '/fundTransfer'),
    _NavItem('KYC Submissions', Icons.verified_user, '/kyc_submissions'),
    _NavItem('Users', Icons.people, '/users'),
    _NavItem('Wallet Services', Icons.swap_horiz, '/transactions'),
    _NavItem('Automatic Top-ups', Icons.account_balance_wallet, '/funding'),
    _NavItem('Western Send', Icons.credit_card, '/western_send'),
    _NavItem('Western Receive', Icons.credit_card, '/western_receive'),
    _NavItem('Legacy MoMo / OM', Icons.history, '/momo_om'),
    _NavItem('Legacy Airtime', Icons.history, '/mtn_orange'),
    _NavItem('MYA SWITCH Fees', Icons.monetization_on, '/fees'),
    _NavItem('Withdrawals', Icons.money, '/withdrawals'),
    _NavItem('Audit Logs', Icons.history, '/audit_logs'),
    _NavItem('Payout Methods', Icons.money, '/PayoutMethodsManagement'),
  ];

  @override
  void initState() {
    super.initState();
    _checkAuthentication();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );

    _slideAnimation =
        Tween<double>(begin: -1.0, end: 0.0).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    ));

    _fadeAnimation =
        Tween<double>(begin: 0.0, end: 1.0).animate(_controller);
  }

  Future<void> _checkAuthentication() async {
    final user = FirebaseAuth.instance.currentUser;
    var allowed = false;
    if (user != null) {
      try {
        final token = await user.getIdTokenResult(true);
        allowed = token.claims?['admin'] == true;
      } catch (_) {
        allowed = false;
      }
    }
    if (!mounted || allowed) return;
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/admin_login');
  }

  void _navigateTo(int index) {
    setState(() => _selectedIndex = index);
    Navigator.pushReplacementNamed(context, _navItems[index].route);
  }

  void _navigateToCustom(String route) {
    Navigator.pushReplacementNamed(context, route);
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    if (mounted) {
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/admin_login',
        (Route<dynamic> route) => false,
      );
    }
  }

  void _toggleSidebar() {
    setState(() {
      _isHidden = !_isHidden;
      if (_isHidden) {
        _controller.reverse();
      } else {
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double sidebarWidth =
        MediaQuery.of(context).size.width < 400 ? 200 : 250;

    return SafeArea(
      child: Scaffold(
        body: Stack(
          children: [
            // Main content
            widget.child,

            // Dim overlay when sidebar is open
            if (!_isHidden)
              FadeTransition(
                opacity: _fadeAnimation,
                child: GestureDetector(
                  onTap: _toggleSidebar,
                  child: Container(color: Colors.black.withOpacity(0.5)),
                ),
              ),

            // Sidebar
            SlideTransition(
              position:
                  Tween<Offset>(begin: const Offset(-1, 0), end: Offset.zero)
                      .animate(_controller),
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: Material(
                  color: Theme.of(context).colorScheme.surface,
                  child: SizedBox(
                    width: _isCollapsed ? 70 : sidebarWidth,
                    child: Column(
                    children: [
                      // Header
                      Container(
                        padding: const EdgeInsets.all(16),
                        color: Colors.orange,
                        width: double.infinity,
                        child: Row(
                          children: [
                            const Icon(Icons.admin_panel_settings,
                                color: Colors.black),
                            if (!_isCollapsed) const SizedBox(width: 8),
                            if (!_isCollapsed)
                              const Expanded(
                                child: Text(
                                  'Admin Panel',
                                  style: TextStyle(
                                    color: Colors.black,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                        ),
                      ),

                      // Menu items
                      Expanded(
                        child: ListView(
                          children: [
                            for (int index = 0; index < _navItems.length; index++)
                              _buildNavItem(_navItems[index], index),

                            // Banks expandable section
                            if (!_isCollapsed)
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 250),
                                child: Column(
                                  children: [
                                    ListTile(
                                      leading: const Icon(Icons.account_balance,
                                          color: Colors.orange),
                                      title: Text(
                                        'Manage Banks',
                                        style: const TextStyle(
                                          color: Colors.orange,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      trailing: Icon(
                                        _isBanksExpanded
                                            ? Icons.expand_less
                                            : Icons.expand_more,
                                        color: Colors.orangeAccent,
                                      ),
                                      onTap: () {
                                        setState(() {
                                          _isBanksExpanded = !_isBanksExpanded;
                                        });
                                      },
                                    ),
                                    if (_isBanksExpanded)
                                      Padding(
                                        padding: const EdgeInsets.only(left: 40),
                                        child: Column(
                                          children: [
                                            ListTile(
                                              leading: const Icon(
                                                  Icons.account_balance_wallet,
                                                  color: Colors.white70),
                                              title: const Text(
                                                'Banks Management',
                                                style: TextStyle(
                                                    color: Colors.white70),
                                              ),
                                              onTap: () => _navigateToCustom(
                                                  '/banks_management'),
                                            ),
                                            ListTile(
                                              leading: const Icon(
                                                  Icons.receipt_long,
                                                  color: Colors.white70),
                                              title: const Text(
                                                'User Bank Accounts',
                                                style: TextStyle(
                                                    color: Colors.white70),
                                              ),
                                              onTap: () =>
                                                  _navigateToCustom('/bank_trans'),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ),

                            // Collapsed version (just the icon)
                            if (_isCollapsed)
                              IconButton(
                                icon: const Icon(Icons.account_balance,
                                    color: Colors.orange),
                                tooltip: 'Banks',
                                onPressed: () {
                                  setState(() {
                                    _isBanksExpanded = !_isBanksExpanded;
                                  });
                                },
                              ),
                          ],
                        ),
                      ),

                      const Divider(color: Colors.white24),

                      // Logout button
                      ListTile(
                        leading:
                            const Icon(Icons.logout, color: Colors.redAccent),
                        title: _isCollapsed
                            ? null
                            : const Text(
                                'Logout',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: Colors.redAccent),
                              ),
                        onTap: _logout,
                      ),

                      // Collapse / Expand
                      IconButton(
                        icon: Icon(
                          _isCollapsed
                              ? Icons.arrow_forward_ios
                              : Icons.arrow_back_ios,
                          color: Colors.orange,
                        ),
                        onPressed: () {
                          setState(() => _isCollapsed = !_isCollapsed);
                        },
                      ),
                      const SizedBox(height: 50),
                    ],
                    ),
                  ),
                ),
              ),
            ),

            // Menu toggle button (top-right)
            Positioned(
              top: 45,
              right: 5,
              child: Material(
                color: Colors.transparent,
                child: IconButton(
                  icon: Icon(
                    _isHidden ? Icons.menu : Icons.close,
                    color: Colors.orangeAccent,
                    size: 30,
                  ),
                  onPressed: _toggleSidebar,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(_NavItem item, int index) {
    final selected = index == _selectedIndex;

    return ListTile(
      leading: Icon(item.icon, color: selected ? Colors.orange : Colors.white),
      title: _isCollapsed
          ? null
          : Text(
              item.label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selected ? Colors.orange : Colors.white,
              ),
            ),
      selected: selected,
      selectedTileColor: Colors.grey[800],
      onTap: () => _navigateTo(index),
    );
  }
}

class _NavItem {
  final String label;
  final IconData icon;
  final String route;
  _NavItem(this.label, this.icon, this.route);
}
