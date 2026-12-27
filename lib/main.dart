import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app/theme.dart';
import 'app/common.dart';
import 'features/warranties/store.dart';
import 'features/warranties/screens.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ChangeNotifierProvider(
      create: (_) => WarrantyStore(),
      child: const WarrentyWise(),
    ),
  );
}

class WarrentyWise extends StatelessWidget {
  const WarrentyWise({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'WarrentyWise',
    debugShowCheckedModeBanner: false,
    theme: softTeal(),
    home: const Startup(),
  );
}

class Startup extends StatefulWidget {
  const Startup({super.key});
  @override
  State<Startup> createState() => _StartupState();
}

class _StartupState extends State<Startup> with WidgetsBindingObserver {
  late final store = context.read<WarrantyStore>();
  late Future<void> opening = store.open();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) store.refreshDate();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: opening,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.done &&
          !snapshot.hasError) {
        return context.watch<WarrantyStore>().welcomed
            ? const Home()
            : const Welcome();
      }
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/warrentywise_logo.png',
                width: 112,
                height: 112,
                excludeFromSemantics: true,
              ),
              Text(
                'WarrentyWise',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const Text('Never lose a warranty again.'),
              const SizedBox(height: 40),
              if (snapshot.hasError) ...[
                const Text('Could not open your local records.'),
                FilledButton(
                  onPressed: () => setState(() => opening = store.open()),
                  child: const Text('Try again'),
                ),
              ] else
                const CircularProgressIndicator(),
            ],
          ),
        ),
      );
    },
  );
}

class Welcome extends StatefulWidget {
  const Welcome({super.key});
  @override
  State<Welcome> createState() => _WelcomeState();
}

class _WelcomeState extends State<Welcome> {
  int step = 0;
  bool busy = false;
  static const slides = [
    (
      'assets/onboarding/unboxing.webp',
      'Never lose a warranty again.',
      'Keep your purchases, receipts and expiry dates together on this device.',
    ),
    (
      'assets/onboarding/products.webp',
      'Organize products',
      'Group products by category and record their price, brand and serial number.',
    ),
    (
      'assets/onboarding/receipt.webp',
      'Save receipts',
      'Take a photo or choose an image from your gallery when you add a purchase.',
    ),
    (
      'assets/onboarding/calendar.webp',
      'Track expiry dates',
      'Active warranties have more than 30 days left. Expiring soon covers today through day 30. Past dates are expired.',
    ),
  ];
  Future<void> finish() async {
    setState(() => busy = true);
    try {
      await context.read<WarrantyStore>().setPreference('welcomed', 1);
    } catch (_) {
      if (mounted) {
        setState(() => busy = false);
        message(context, 'Could not save your preference. Try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final slide = slides[step];
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Row(
              children: [
                Expanded(
                  child: LinearProgressIndicator(
                    value: (step + 1) / 4,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                TextButton(
                  onPressed: busy ? null : finish,
                  child: const Text('Skip'),
                ),
              ],
            ),
            const SizedBox(height: 40),
            Card(
              clipBehavior: Clip.antiAlias,
              child: AspectRatio(
                aspectRatio: 1.5,
                child: Image.asset(
                  slide.$1,
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                ),
              ),
            ),
            const SizedBox(height: 32),
            Text(
              slide.$2,
              style: Theme.of(context).textTheme.headlineLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Text(slide.$3, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 48),
            FilledButton(
              onPressed: busy
                  ? null
                  : step == 3
                  ? finish
                  : () => setState(() => step++),
              child: Text(
                ['Get started', 'Continue', 'Continue', 'Open dashboard'][step],
              ),
            ),
            if (step > 0)
              TextButton(
                onPressed: busy ? null : () => setState(() => step--),
                child: const Text('Back'),
              ),
          ],
        ),
      ),
    );
  }
}
