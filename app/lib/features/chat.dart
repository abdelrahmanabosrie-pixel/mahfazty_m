import 'dart:async';
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/widgets.dart';
import 'money.dart';

class RecipientScreen extends StatefulWidget {
  const RecipientScreen({super.key});
  @override
  State<RecipientScreen> createState() => _RecipientState();
}

class _RecipientState extends State<RecipientScreen> {
  final phone = TextEditingController();
  @override
  Widget build(BuildContext context) => Screen('تحويل لمين؟', [
        TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'رقم موبايل المستلم')),
        BusyButton('بحث', () async {
          final Map user = await Api.call('GET', '/users/lookup?phone=${Uri.encodeQueryComponent(phone.text.trim())}');
          if (context.mounted) open(context, ChatScreen(user));
        }),
      ]);
}

class ChatScreen extends StatefulWidget {
  final Map user;
  const ChatScreen(this.user, {super.key});
  @override
  State<ChatScreen> createState() => _ChatState();
}

class _ChatState extends State<ChatScreen> {
  final input = TextEditingController();
  final messages = <Map>[];
  late final Timer timer;
  bool loading = false, loaded = false;
  String? error;
  String get path => '/chats/${widget.user['id']}/messages';

  @override
  void initState() {
    super.initState();
    poll();
    timer = Timer.periodic(const Duration(seconds: 3), (_) => poll());
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  Future<void> poll() async {
    if (loading) return;
    loading = true;
    try {
      final List got = await Api.call('GET', '$path?after_id=${messages.isEmpty ? 0 : messages.last['id']}');
      if (mounted) setState(() { messages.addAll(got.cast<Map>()); loaded = true; error = null; });
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      loading = false;
    }
  }

  @override
  Widget build(BuildContext context) => Screen(widget.user['full_name'], [
        FilledButton.icon(onPressed: () => open(context, AmountScreen('transfer', to: widget.user)), icon: const Icon(Icons.send), label: const Text('حوّل المال')),
        if (error != null) Text(error!, style: const TextStyle(color: Colors.red)),
        if (!loaded && error == null) const Center(child: CircularProgressIndicator()),
        if (loaded && messages.isEmpty) const Center(child: Text('ابدأ المحادثة وتأكد من المستلم')),
        for (final m in messages)
          Align(
            alignment: m['sender_id'] == widget.user['id'] ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
            child: Card(child: Padding(padding: const EdgeInsets.all(12), child: Text(m['body']))),
          ),
        TextField(controller: input, maxLength: 500, decoration: const InputDecoration(labelText: 'اكتب رسالة')),
        BusyButton('إرسال', () async {
          final text = input.text.trim();
          if (text.isEmpty) return;
          await Api.call('POST', path, body: {'body': text});
          input.clear();
          await poll();
        }),
      ]);
}
