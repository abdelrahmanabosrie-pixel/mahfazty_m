import 'package:flutter/material.dart';

const brand = Color(0xFF0F766E);

String egp(int p) => '${p < 0 ? '-' : ''}${p.abs() ~/ 100}.${(p.abs() % 100).toString().padLeft(2, '0')} ج.م';

Future<T?> open<T>(BuildContext c, Widget page) => Navigator.push<T>(c, MaterialPageRoute(builder: (_) => page));

class Screen extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const Screen(this.title, this.children, {super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(padding: const EdgeInsets.all(20), children: [
              for (final w in children) Padding(padding: const EdgeInsets.only(bottom: 14), child: w),
            ]),
          ),
        ),
      );
}

/// Disables itself while running and shows errors, so a double tap sends once.
class BusyButton extends StatefulWidget {
  final String label;
  final Future<void> Function()? onPressed;
  const BusyButton(this.label, this.onPressed, {super.key});
  @override
  State<BusyButton> createState() => _BusyButtonState();
}

class _BusyButtonState extends State<BusyButton> {
  bool busy = false;
  Future<void> run() async {
    setState(() => busy = true);
    try {
      await widget.onPressed!();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FilledButton(
        onPressed: busy || widget.onPressed == null ? null : run,
        child: busy ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(widget.label),
      );
}

class TxTile extends StatelessWidget {
  final Map tx;
  const TxTile(this.tx, {super.key});
  @override
  Widget build(BuildContext context) {
    final int amount = tx['amount'];
    final label = switch (tx['type']) { 'deposit' => 'إيداع', 'withdraw' => 'سحب', _ => amount > 0 ? 'تحويل وارد' : 'تحويل صادر' };
    final color = amount > 0 ? const Color(0xFF166534) : const Color(0xFFB91C1C);
    final at = DateTime.parse(tx['created_at']).toLocal().toString().substring(0, 16);
    return Card(
      child: ListTile(
        leading: Icon(amount > 0 ? Icons.south_west : Icons.north_east, color: color),
        title: Text(label),
        subtitle: Text(at, textDirection: TextDirection.ltr, textAlign: TextAlign.right),
        trailing: Text('${amount > 0 ? '+' : ''}${egp(amount)}', style: TextStyle(color: color, fontWeight: FontWeight.bold)),
      ),
    );
  }
}
