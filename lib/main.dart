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
import 'package:admin_switch/screen/mtn_to_prepaid.dart';
import 'package:admin_switch/screen/funding.dart';
import 'package:admin_switch/screen/westernunionsendtransactionspage.dart';
import 'package:admin_switch/screen/westernunionreceivetransactionspage.dart';
import 'package:admin_switch/screen/editfeespage.dart';
import 'package:admin_switch/screen/withdrawpage.dart';
import 'package:admin_switch/screen/momo_om.dart';
import 'package:admin_switch/screen/mtn_orange.dart';
import 'package:admin_switch/screen/login_admin.dart';
import 'package:admin_switch/screen/fcm_service.dart';
import 'package:admin_switch/screen/banks_management_page.dart';
import 'package:admin_switch/screen/bank_trans.dart';
import 'package:admin_switch/screen/fund_transfer.dart';
import 'package:admin_switch/screen/PayoutMethodsManagementScreen.dart';
import 'package:admin_switch/screen/admin_operations_page.dart';
import 'package:admin_switch/screen/admin_bank_accounts_page.dart';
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
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFF6A623),
          secondary: Color(0xFFF6A623),
          surface: Color(0xFF171717),
          onPrimary: Color(0xFF171717),
        ),
        scaffoldBackgroundColor: const Color(0xFF0A0A0A),
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF171717), foregroundColor: Colors.white),
        cardTheme: CardThemeData(color: Color(0xFF171717), elevation: 1),
        filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(backgroundColor: Color(0xFFF6A623), foregroundColor: Color(0xFF171717))),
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
                const AdminNavigationScaffold(child: AdminOperationsPage(collection: 'transactions', title: 'Verto transfers'));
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
                const AdminNavigationScaffold(child: AdminOperationsPage(collection: 'fund_transactions', title: 'Automatic wallet top-ups', automatic: true));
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
              FirebaseAuth.instance.signOut();
              WidgetsBinding.instance.addPostFrameCallback((_) {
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
