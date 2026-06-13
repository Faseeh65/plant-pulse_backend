import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../providers/theme_provider.dart';
import '../providers/weather_provider.dart';
import '../services/database_service.dart';
import '../utils/string_extensions.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _dbService = DatabaseService();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  late Future<List<Map<String, dynamic>>> _recentScansFuture;

  final List<Map<String, dynamic>> _notifications = [
    {
      'icon': Icons.wb_sunny_rounded,
      'title': 'Weather Update',
      'body': 'High humidity detected. Increased risk of Blast disease.',
      'time': 'Just now',
      'color': Colors.orangeAccent,
    },
    {
      'icon': Icons.check_circle_rounded,
      'title': 'Scan Successful',
      'body': 'Rice Leaf Folder detected in Field A. View recommendations.',
      'time': '2 hours ago',
      'color': const Color(0xFF245C34),
    },
    {
      'icon': Icons.info_outline_rounded,
      'title': 'System Update',
      'body': 'New AI models for Brown Spot detection are now live.',
      'time': '1 day ago',
      'color': Colors.blueAccent,
    },
  ];

  @override
  void initState() {
    super.initState();
    _recentScansFuture = _dbService.getUserScanHistory();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<WeatherProvider>().refreshWeather();
    });
  }

  String get _firstName {
    final user = Supabase.instance.client.auth.currentUser;
    final metadata = user?.userMetadata ?? const <String, dynamic>{};
    final rawName =
        (metadata['full_name'] ??
                metadata['name'] ??
                metadata['display_name'] ??
                user?.email?.split('@').first ??
                'Farmer')
            .toString()
            .trim();

    if (rawName.isEmpty) return 'Farmer';
    final cleaned = rawName.replaceAll(RegExp(r'[._-]+'), ' ');
    final first = cleaned.split(RegExp(r'\s+')).first;
    return first[0].toUpperCase() + first.substring(1).toLowerCase();
  }

  void _clearNotifications() {
    setState(() => _notifications.clear());
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Notifications cleared'),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 1),
      ),
    );
  }

  void _refreshRecentScans() {
    if (!mounted) return;
    setState(() {
      _recentScansFuture = _dbService.getUserScanHistory();
    });
  }

  Future<void> _pushAndRefresh(String routeName) async {
    await Navigator.pushNamed(context, routeName);
    _refreshRecentScans();
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final isDark = themeProvider.isDarkMode;

    return Scaffold(
      key: _scaffoldKey,
      extendBody: true,
      backgroundColor: _bg(isDark),
      drawer: _buildNavigationDrawer(isDark),
      endDrawer: _buildNotificationDrawer(isDark),
      body: Stack(
        children: [
          Positioned.fill(child: _buildBackground(isDark)),
          SafeArea(
            bottom: false,
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildTopBar(isDark),
                        const SizedBox(height: 28),
                        _buildGreeting(isDark),
                        const SizedBox(height: 22),
                        _buildScanCards(isDark),
                        const SizedBox(height: 30),
                        _sectionTitle('Quick Access', isDark),
                        const SizedBox(height: 18),
                        _buildQuickAccess(isDark),
                        const SizedBox(height: 28),
                        _sectionTitle('Recent Scans', isDark),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(child: _buildRecentScans(isDark)),
                SliverToBoxAdapter(child: _buildWeatherSummary(isDark)),
                const SliverPadding(padding: EdgeInsets.only(bottom: 122)),
              ],
            ),
          ),
          Positioned(
            left: 18,
            right: 18,
            bottom: 16 + MediaQuery.of(context).padding.bottom,
            child: _buildBottomNav(isDark),
          ),
        ],
      ),
    );
  }

  Color _bg(bool isDark) =>
      isDark ? const Color(0xFF0A0E0A) : ThemeProvider.lightBackground;

  Color _surface(bool isDark) =>
      isDark ? const Color(0xFF121A12) : const Color(0xFFFCFEF8);

  Color _primary(bool isDark) =>
      isDark ? const Color(0xFF6CFB7B) : ThemeProvider.lightPrimary;

  Color _text(bool isDark) =>
      isDark ? const Color(0xFFEAF3E8) : ThemeProvider.lightText;

  Color _muted(bool isDark) => isDark
      ? Colors.white.withValues(alpha: 0.58)
      : ThemeProvider.lightTextMuted;

  Widget _buildBackground(bool isDark) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? const [Color(0xFF142114), Color(0xFF0A0E0A)]
              : const [Color(0xFFF8FBF4), Color(0xFFF3F7EE)],
        ),
      ),
    );
  }

  Widget _buildTopBar(bool isDark) {
    return Row(
      children: [
        _circleButton(
          icon: Icons.menu_rounded,
          isDark: isDark,
          onTap: () => _scaffoldKey.currentState?.openDrawer(),
        ),
        Expanded(
          child: Text(
            'Plant Pulse',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              color: _primary(isDark),
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        _circleButton(
          icon: Icons.notifications_none_rounded,
          isDark: isDark,
          showDot: _notifications.isNotEmpty,
          onTap: () => _scaffoldKey.currentState?.openEndDrawer(),
        ),
      ],
    );
  }

  Widget _circleButton({
    required IconData icon,
    required bool isDark,
    required VoidCallback onTap,
    bool showDot = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.white,
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : ThemeProvider.lightPrimary.withValues(alpha: 0.08),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.24 : 0.06),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(icon, color: _text(isDark), size: 27),
              if (showDot)
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _primary(isDark),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGreeting(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Hello, $_firstName!',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.poppins(
            color: _text(isDark),
            fontSize: 28,
            height: 1.15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'How can we help you today?',
          style: GoogleFonts.poppins(
            color: _muted(isDark),
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildScanCards(bool isDark) {
    return Row(
      children: [
        Expanded(
          child: _scanCard(
            title: 'Rice\nDisease Scan',
            imageIcon: Icons.eco_rounded,
            actionIcon: Icons.search_rounded,
            tint: const Color(0xFFEAF2DD),
            darkTint: const Color(0xFF18311D),
            isDark: isDark,
            onTap: () => _pushAndRefresh('/scanner'),
          ),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: _scanCard(
            title: 'Plant\nIdentification',
            imageIcon: Icons.local_florist_rounded,
            actionIcon: Icons.center_focus_strong_rounded,
            tint: const Color(0xFFE5F0F8),
            darkTint: const Color(0xFF152936),
            isDark: isDark,
            onTap: () => Navigator.pushNamed(context, '/plant-identify'),
          ),
        ),
      ],
    );
  }

  Widget _scanCard({
    required String title,
    required IconData imageIcon,
    required IconData actionIcon,
    required Color tint,
    required Color darkTint,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    final cardColor = isDark ? darkTint : tint;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          height: 236,
          padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.white.withValues(alpha: 0.9),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.07),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Stack(
            children: [
              Align(
                alignment: Alignment.topCenter,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    color: _text(isDark),
                    fontSize: 21,
                    height: 1.35,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Positioned(
                left: -10,
                right: 24,
                bottom: -8,
                child: Icon(
                  imageIcon,
                  size: 126,
                  color: isDark
                      ? _primary(isDark).withValues(alpha: 0.78)
                      : const Color(0xFF4F8E2F).withValues(alpha: 0.9),
                ),
              ),
              Positioned(
                right: 8,
                bottom: 24,
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: ThemeProvider.lightPrimaryDeep,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: ThemeProvider.lightPrimaryDeep.withValues(
                          alpha: 0.28,
                        ),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Icon(actionIcon, color: Colors.white, size: 30),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String text, bool isDark) {
    return Text(
      text,
      style: GoogleFonts.poppins(
        color: _text(isDark),
        fontSize: 20,
        fontWeight: FontWeight.w800,
      ),
    );
  }

  Widget _buildQuickAccess(bool isDark) {
    final items = [
      _QuickAction(
        Icons.history_toggle_off_rounded,
        'History',
        '/history',
        const Color(0xFF65A844),
      ),
      _QuickAction(
        Icons.notifications_active_rounded,
        'Reminders',
        '/reminders',
        const Color(0xFFE8A51D),
      ),
      _QuickAction(
        Icons.location_on_rounded,
        'Map',
        '/map',
        ThemeProvider.lightPrimary,
      ),
      _QuickAction(
        Icons.wb_cloudy_rounded,
        'Weather',
        null,
        const Color(0xFF0F7F49),
      ),
    ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: items.map((item) {
        return Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: item.route == null
                ? () => context.read<WeatherProvider>().refreshWeather()
                : () => _pushAndRefresh(item.route!),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(item.icon, color: item.color, size: 42),
                  const SizedBox(height: 10),
                  Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      color: _text(isDark),
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildRecentScans(bool isDark) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _recentScansFuture,
      builder: (context, snapshot) {
        final scans = (snapshot.data ?? const <Map<String, dynamic>>[])
            .take(3)
            .toList();

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(28),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          );
        }

        if (scans.isEmpty) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: _surface(isDark),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _primary(isDark).withValues(alpha: 0.10),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.eco_outlined, color: _primary(isDark)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Your latest scan results will appear here.',
                      style: GoogleFonts.poppins(
                        color: _muted(isDark),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
          child: Column(
            children: [for (final scan in scans) _recentScanTile(scan, isDark)],
          ),
        );
      },
    );
  }

  Widget _recentScanTile(Map<String, dynamic> scan, bool isDark) {
    final disease =
        (scan['disease_name'] ?? scan['disease_result'] ?? 'Unknown')
            .toString();
    final risk = _riskLabel(disease);

    return InkWell(
      onTap: () => _pushAndRefresh('/history'),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: _text(isDark).withValues(alpha: 0.08)),
          ),
        ),
        child: Row(
          children: [
            _scanThumbnail(scan, isDark),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    disease.toDiseaseOnly(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      color: _text(isDark),
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    disease.toDisplayCrop(),
                    style: GoogleFonts.poppins(
                      color: _muted(isDark),
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: risk.color.withValues(alpha: isDark ? 0.18 : 0.72),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                risk.label,
                style: GoogleFonts.poppins(
                  color: isDark ? risk.color : ThemeProvider.lightPrimaryDeep,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _scanThumbnail(Map<String, dynamic> scan, bool isDark) {
    final imagePath = (scan['image_path'] ?? '').toString();
    final imageUrl = (scan['image_url'] ?? '').toString();

    Widget child;
    if (imagePath.isNotEmpty && File(imagePath).existsSync()) {
      child = Image.file(File(imagePath), fit: BoxFit.cover);
    } else if (imageUrl.isNotEmpty) {
      child = Image.network(imageUrl, fit: BoxFit.cover);
    } else {
      child = Icon(Icons.eco_rounded, color: _primary(isDark), size: 36);
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 70,
        height: 70,
        color: isDark
            ? Colors.white.withValues(alpha: 0.06)
            : const Color(0xFFEAF2DD),
        child: child,
      ),
    );
  }

  _RiskInfo _riskLabel(String disease) {
    final lower = disease.toLowerCase();
    if (lower.contains('healthy')) {
      return const _RiskInfo('Low Risk', Color(0xFFA9CF5A));
    }
    if (lower.contains('unknown') || lower.contains('non')) {
      return const _RiskInfo('Review', Color(0xFFE8A51D));
    }
    return const _RiskInfo('High Risk', Color(0xFFA9CF5A));
  }

  Widget _buildWeatherSummary(bool isDark) {
    final weather = context.watch<WeatherProvider>().currentWeather;
    final temp = weather == null ? '--' : weather.temp.toStringAsFixed(0);
    final humidity = weather == null ? '--' : '${weather.humidity}%';
    final wind = weather == null
        ? '--'
        : '${weather.windSpeed.toStringAsFixed(1)}m/s';

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 0),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF145F22), Color(0xFF79A92F)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: const Color(
                0xFF145F22,
              ).withValues(alpha: isDark ? 0.20 : 0.16),
              blurRadius: 26,
              offset: const Offset(0, 16),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _weatherMetric(Icons.water_drop_rounded, humidity),
                  const SizedBox(height: 14),
                  _weatherMetric(Icons.air_rounded, wind),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Icon(
                  Icons.wb_sunny_rounded,
                  color: Colors.white,
                  size: 48,
                ),
                const SizedBox(height: 8),
                Text(
                  '$temp C',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 38,
                    height: 1,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  weather?.locationName ?? 'Current Field',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _weatherMetric(IconData icon, String value) {
    return Row(
      children: [
        Icon(icon, color: Colors.white.withValues(alpha: 0.9), size: 28),
        const SizedBox(width: 12),
        Text(
          value,
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  Widget _buildBottomNav(bool isDark) {
    return Container(
      height: 78,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF111A11).withValues(alpha: 0.96)
            : Colors.white,
        borderRadius: BorderRadius.circular(38),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.10)
              : ThemeProvider.lightPrimary.withValues(alpha: 0.08),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.40 : 0.12),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _navItem(Icons.home_rounded, 'Home', true, isDark, null),
          _navItem(Icons.history_rounded, 'History', false, isDark, '/history'),
          _cameraNav(isDark),
          _navItem(
            Icons.notifications_none_rounded,
            'Reminders',
            false,
            isDark,
            '/reminders',
          ),
          _navItem(
            Icons.person_outline_rounded,
            'Profile',
            false,
            isDark,
            '/profile',
          ),
        ],
      ),
    );
  }

  Widget _navItem(
    IconData icon,
    String label,
    bool active,
    bool isDark,
    String? route,
  ) {
    final color = active ? _primary(isDark) : _muted(isDark);
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: route == null ? null : () => _pushAndRefresh(route),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 27),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                color: color,
                fontSize: 11,
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cameraNav(bool isDark) {
    return Expanded(
      child: Center(
        child: GestureDetector(
          onTap: () => _pushAndRefresh('/scanner'),
          child: Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [Color(0xFF0E3F22), Color(0xFF0B6B34)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0B6B34).withValues(alpha: 0.35),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(
              Icons.camera_alt_outlined,
              color: Colors.white,
              size: 34,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavigationDrawer(bool isDark) {
    return Drawer(
      backgroundColor: isDark
          ? const Color(0xFF0A0E0A)
          : const Color(0xFFF8FFF5),
      width: MediaQuery.of(context).size.width * 0.85,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 60, 24, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Plant Pulse Menu',
                    style: GoogleFonts.poppins(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: _text(isDark),
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'All secondary functions',
                    style: GoogleFonts.poppins(
                      color: _muted(isDark),
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  _drawerItem(
                    Icons.bar_chart_rounded,
                    'Analytics & Stats',
                    '/stats',
                    isDark,
                  ),
                  _drawerItem(
                    Icons.map_outlined,
                    'Disease Map',
                    '/map',
                    isDark,
                  ),
                  _drawerItem(
                    Icons.person_outline_rounded,
                    'My Profile',
                    '/profile',
                    isDark,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _drawerItem(
    IconData icon,
    String label,
    String routeName,
    bool isDark,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        onTap: () {
          Navigator.pop(context);
          Navigator.pushNamed(context, routeName);
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _text(isDark).withValues(alpha: 0.12)),
          ),
          child: Row(
            children: [
              Icon(icon, color: _primary(isDark), size: 24),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.poppins(
                    color: _text(isDark),
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: _muted(isDark),
                size: 24,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationDrawer(bool isDark) {
    return Drawer(
      width: MediaQuery.of(context).size.width * 0.85,
      backgroundColor: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          color: isDark
              ? const Color(0xFF0D150B).withValues(alpha: 0.97)
              : Colors.white.withValues(alpha: 0.97),
          borderRadius: const BorderRadius.horizontal(
            left: Radius.circular(32),
          ),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 60, 24, 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Notifications',
                    style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: _text(isDark),
                    ),
                  ),
                  TextButton(
                    onPressed: _clearNotifications,
                    child: const Text('Clear All'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _notifications.isEmpty
                  ? Center(
                      child: Text(
                        'No new notifications',
                        style: GoogleFonts.poppins(color: _muted(isDark)),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: _notifications.length,
                      itemBuilder: (context, index) {
                        final item = _notifications[index];
                        return _notificationItem(item, isDark);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _notificationItem(Map<String, dynamic> item, bool isDark) {
    final color = item['color'] as Color;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _text(isDark).withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _text(isDark).withValues(alpha: 0.08)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(item['icon'] as IconData, color: color, size: 24),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['title'] as String,
                  style: GoogleFonts.poppins(
                    color: _text(isDark),
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item['body'] as String,
                  style: GoogleFonts.poppins(
                    color: _muted(isDark),
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAction {
  const _QuickAction(this.icon, this.label, this.route, this.color);

  final IconData icon;
  final String label;
  final String? route;
  final Color color;
}

class _RiskInfo {
  const _RiskInfo(this.label, this.color);

  final String label;
  final Color color;
}
