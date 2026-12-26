import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/widgets.dart';
import 'money.dart';
import 'chat.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeState();
}

class _HomeState extends State<HomeScreen> {
  late Future<List> data = load();
  Future<List> load() async => [await Api.call('GET', '/wallet'), await Api.call('GET', '/transactions')];
  void reload() => setState(() { data = load(); });
  Future<void> go(Widget page) async {
    await open(context, page);
    if (mounted) reload();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List>(
        future: data,
        builder: (context, s) {
          if (s.connectionState != ConnectionState.done) return const Scaffold(body: Center(child: CircularProgressIndicator()));
          if (s.hasError) {
            return Screen('محفظتي', [Text('${s.error}'), FilledButton(onPressed: reload, child: const Text('إعادة المحاولة'))]);
          }
          final Map wallet = s.data![0];
          final List txs = s.data![1];
          final active = wallet['status'] == 'active';
          Widget action(IconData i, String t, Widget page) => Expanded(
              child: FilledButton.tonal(
                  onPressed: active ? () => go(page) : null,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(i), Text(t)])));
          return Screen('محفظتي', [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(gradient: const LinearGradient(colors: [brand, Color(0xFF115E59)]), borderRadius: BorderRadius.circular(24)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(active ? 'رصيدك المتاح' : 'الحساب مجمد', style: const TextStyle(color: Colors.white)),
                Text(egp(wallet['balance']), style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold)),
              ]),
            ),
            Row(spacing: 10, children: [
              action(Icons.send, 'تحويل', const RecipientScreen()),
              action(Icons.add, 'إيداع', const AmountScreen('deposit')),
              action(Icons.remove, 'سحب', const AmountScreen('withdraw')),
            ]),
            const Text('آخر العمليات', style: TextStyle(fontWeight: FontWeight.bold)),
            if (txs.isEmpty) const Center(child: Text('لا توجد عمليات بعد')),
            for (final t in txs.take(5)) TxTile(t),
            OutlinedButton(onPressed: () => open(context, const HistoryScreen()), child: const Text('كل العمليات')),
            OutlinedButton(onPressed: reload, child: const Text('تحديث')),
            TextButton(onPressed: () async {
              try { await Api.call('POST', '/auth/logout', body: {'refresh_token': Api.refresh}); } catch (_) {}
              Api.signOut();
            }, child: const Text('تسجيل الخروج')),
          ]);
        },
      );
}

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryState();
}

class _HistoryState extends State<HistoryScreen> {
  final items = [];
  int page = 0;
  bool more = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try { await next(); } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    });
  }

  Future<void> next() async {
    final List got = await Api.call('GET', '/transactions?page=${page + 1}');
    if (mounted) setState(() { page++; items.addAll(got); more = got.length == 20; });
  }

  @override
  Widget build(BuildContext context) => Screen('سجل العمليات', [
        for (final t in items) TxTile(t),
        if (!more && items.isEmpty) const Center(child: Text('لا توجد عمليات بعد')),
        if (more) BusyButton('تحميل المزيد', next),
      ]);
}
