import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:admin_switch/widgets/alert_manager.dart';
import 'package:admin_switch/widgets/adminNavigation.dart';
import 'package:admin_switch/screen/admindashboardpage.dart';
import 'package:admin_switch/screen/allUsers.dart';
import 'package:admin_switch/screen/kyc_submissions.dart';
import 'package:admin_switch/screen/editfeespage.dart';
import 'package:admin_switch/screen/login_admin.dart';
import 'package:admin_switch/screen/fcm_service.dart';
import 'package:admin_switch/screen/banks_management_page.dart';
import 'package:admin_switch/screen/PayoutMethodsManagementScreen.dart';
import 'package:admin_switch/screen/admin_operations_page.dart';
import 'package:admin_switch/screen/admin_bank_accounts_page.dart';
import 'package:admin_switch/screen/admin_automatic_topups_page.dart';
import 'package:admin_switch/screen/admin_audit_logs_page.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';


final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // 🔔 CREATE NOTIFICATION CHANNEL (VERY IMPORTANT)
  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'admin_alert_channel',
    'Admin Alerts',
    description: 'Admin transaction alerts',
    importance: Importance.high,
    sound: RawResourceAndroidNotificationSound('alert'),
  );

  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);

  // 🔔 Initialize FCM AFTER channel creation
  await setupFCM().catchError((e) {
    print("[FCM SETUP ERROR] $e");
  });

  runApp(
    ChangeNotifierProvider(
      create: (_) => AlertManagerController(),
      child: const MyApp(),
    ),
  );
}



class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Admin Panel',
      theme: ThemeData.dark().copyWith(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFF6A623),
          brightness: Brightness.dark,
          primary: const Color(0xFFF6A623),
          surface: const Color(0xFF142131),
          error: const Color(0xFFD94A4A),
        ).copyWith(
          onPrimary: const Color(0xFF1B1B1B),
          onSurface: const Color(0xFFF4F7FA),
          onSurfaceVariant: const Color(0xFFA8B5C4),
          outline: const Color(0xFF2B3A4B),
          surfaceContainerLowest: const Color(0xFF0B1420),
          surfaceContainerLow: const Color(0xFF1B2B3D),
          surfaceContainer: const Color(0xFF142131),
          surfaceContainerHigh: const Color(0xFF1B2B3D),
          surfaceContainerHighest: const Color(0xFF1B2B3D),
        ),
        scaffoldBackgroundColor: const Color(0xFF0B1420),
        canvasColor: const Color(0xFF0B1420),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0B1420),
          foregroundColor: Color(0xFFF4F7FA),
          elevation: 0,
          surfaceTintColor: Colors.transparent,
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFF142131),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFF2B3A4B)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF1B2B3D),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF2B3A4B))),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF2B3A4B))),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFF6A623), width: 1.6)),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFF6A623),
            foregroundColor: const Color(0xFF1B1B1B),
            elevation: 0,
            minimumSize: const Size(48, 50),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFFF4F7FA),
            side: const BorderSide(color: Color(0xFF2B3A4B)),
            minimumSize: const Size(48, 48),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: const Color(0xFFE58A12)),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: const Color(0xFF142131),
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        ),
        dividerTheme: const DividerThemeData(color: Color(0xFF2B3A4B), thickness: 1),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF1B2B3D),
          contentTextStyle: const TextStyle(color: Color(0xFFF4F7FA)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: const Color(0xFF1B2B3D),
          selectedColor: const Color(0x2EF6A623),
          labelStyle: const TextStyle(color: Color(0xFFF4F7FA)),
          side: const BorderSide(color: Color(0xFF2B3A4B)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      debugShowCheckedModeBanner: false,
      initialRoute: '/',
      onGenerateRoute: (RouteSettings settings) {
        WidgetBuilder builder;

        switch (settings.name) {
          case '/':
            builder = (context) => const AuthGate();
            break;
          case '/admin_login':
            builder = (context) => const LoginAdminPage();
            break;
          case '/dashboard':
            builder = (context) =>
                const AdminNavigationScaffold(child: SuperAdminDashboard());
            break;

            case '/fundTransfer':
            builder = (context) =>
                const AdminNavigationScaffold(child: AdminOperationsPage(collection: 'transactions', title: 'Verto transfers', typeFilter: 'transfer_type', typeValue: 'verto'));
            break;

          case '/kyc_submissions':
            builder = (context) =>
                const AdminNavigationScaffold(child: KYCSubmissionsPage());
            break;
          case '/users':
            builder = (context) =>
                const AdminNavigationScaffold(child: AllUsersKYCStatusPage());
            break;
          case '/transactions':
            builder = (context) =>
                const AdminNavigationScaffold(child: AdminOperationsPage(collection: 'mtn_payments', title: 'Wallet-funded services'));
            break;
            case '/funding':
            builder = (context) =>
                const AdminNavigationScaffold(child: AdminAutomaticTopUpsPage());
            break;
          case '/western_send':
            builder = (context) => const AdminNavigationScaffold(child: AdminOperationsPage(collection: 'west_union', title: 'Western Union — Send', typeFilter: 'type', typeValue: 'send'));
            break;
          case '/western_receive':
            builder = (context) => const AdminNavigationScaffold(child: AdminOperationsPage(collection: 'west_union', title: 'Western Union — Receive', typeFilter: 'type', typeValue: 'receive'));
            break;
          case '/momo_om':
            builder =
                (context) => const AdminNavigationScaffold(child: AdminOperationsPage(collection: 'momo', title: 'Legacy MoMo / OM records'));
            break;
          case '/mtn_orange':
            builder =
                (context) => const AdminNavigationScaffold(child: AdminOperationsPage(collection: 'buy_unit', title: 'Legacy airtime records'));
            break;
          case '/fees':
            builder = (context) =>
                const AdminNavigationScaffold(child: EditFeesPage());
            break;
          case '/withdrawals':
            builder = (context) =>
                const AdminNavigationScaffold(child: AdminOperationsPage(collection: 'withdrawals', title: 'Wallet withdrawals'));
            break;
            case '/banks_management':
            builder = (context) =>
                const AdminNavigationScaffold(child: BanksManagementPage());
            break; 
            case '/audit_logs':
            builder = (context) => const AdminNavigationScaffold(child: AdminAuditLogsPage());
            break;
          case '/bank_trans':
            builder = (context) =>
                const AdminNavigationScaffold(child: AdminBankAccountsPage());
            break;
            case '/PayoutMethodsManagement':
            builder = (context) =>
                const AdminNavigationScaffold(child: PayoutMethodsManagementScreen());
            break;
          default:
            builder = (context) =>
                const Scaffold(body: Center(child: Text('Page not found')));
        }

        return MaterialPageRoute(builder: builder, settings: settings);
      },
    );
  }
}

/// AuthGate ensures only authenticated users access protected routes
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.active) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final user = snapshot.data;
        if (user == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) Navigator.pushReplacementNamed(context, '/admin_login');
          });
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        return FutureBuilder<IdTokenResult>(
          future: user.getIdTokenResult(true),
          builder: (context, token) {
            if (!token.hasData && !token.hasError) {
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }
            if (token.hasError || token.data?.claims?['admin'] != true) {
              WidgetsBinding.instance.addPostFrameCallback((_) async {
                await FirebaseAuth.instance.signOut();
                if (context.mounted) Navigator.pushReplacementNamed(context, '/admin_login');
              });
              return const Scaffold(body: Center(child: Text('Administrator access required.')));
            }
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (context.mounted) Navigator.pushReplacementNamed(context, '/dashboard');
            });
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          },
        );
      },
    );
  }
}
