import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  Get.put(ChatController());
  runApp(const ChatApp());
}

class ChatApp extends StatelessWidget {
  const ChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Flutter Chat AI (GetX + Dio)',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const ChatHome(),
    );
  }
}

class ChatHome extends StatelessWidget {
  const ChatHome({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<ChatController>();
    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= 900;
      return Scaffold(
        appBar: AppBar(
          leading: !wide
              ? Builder(
                  builder: (context) => IconButton(
                    icon: const Icon(Icons.menu),
                    onPressed: () => Scaffold.of(context).openDrawer(),
                  ),
                )
              : null,
          title: const Text('Flutter Chat AI'),
          actions: [
            IconButton(
              tooltip: 'Settings',
              onPressed: () => Get.dialog(SettingsDialog()),
              icon: const Icon(Icons.settings),
            )
          ],
        ),
        drawer: !wide ? const Drawer(child: _Sidebar()) : null,
        body: Row(
          children: [
            if (wide) const _Sidebar(width: 320),
            Expanded(
              child: Column(
                children: [
                  Expanded(
                    child: Obx(
                      () => ListView.builder(
                        key: ValueKey(c.activeConversationId.value),
                        controller: c.scrollCtrl,
                        padding: const EdgeInsets.all(16),
                        itemCount:
                            c.activeMessages.length + (c.loading.value ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (c.loading.value &&
                              index == c.activeMessages.length) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 8.0),
                              child: _TypingIndicator(),
                            );
                          }
                          final msg = c.activeMessages[index];
                          final isUser = msg.role == 'user';
                          final width =
                              wide ? 720.0 : constraints.maxWidth * 0.9;
                          return Align(
                            alignment: isUser
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: ConstrainedBox(
                              constraints: BoxConstraints(maxWidth: width),
                              child: Card(
                                elevation: 0.8,
                                color: isUser
                                    ? Colors.indigo.shade50
                                    : Theme.of(context)
                                        .colorScheme
                                        .surface,
                                child: Padding(
                                  padding: const EdgeInsets.all(12.0),
                                  child: isUser
                                      ? Text(msg.text)
                                      : MarkdownBody(
                                          selectable: true,
                                          data: msg.text,
                                        ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  const _InputBar(),
                ],
              ),
            ),
          ],
        ),
        floatingActionButton: !wide
            ? FloatingActionButton.extended(
                onPressed: () => c.newChat(),
                icon: const Icon(Icons.add),
                label: const Text('Chat baru'),
              )
            : null,
      );
    });
  }
}

/// Sidebar berisi: Project info → Tips → Riwayat (history)
class _Sidebar extends StatelessWidget {
  final double width;
  const _Sidebar({super.key, this.width = 300});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<ChatController>();
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: SafeArea(
        child: SizedBox(
          width: width,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Project info
              const Padding(
                padding: EdgeInsets.fromLTRB(12, 12, 12, 4),
                child: Text('Project',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              Obx(
                () => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Model: ${c.model.value}',
                          style: const TextStyle(fontSize: 12)),
                      Text('Base URL: ${Uri.parse(c.baseUrl.value).host}',
                          style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),
              const Divider(height: 1),

              // Tips section
              const Padding(
                padding: EdgeInsets.fromLTRB(12, 12, 12, 8),
                child: Text('Tips', style: TextStyle(fontWeight: FontWeight.w600)),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('• Markdown didukung pada jawaban AI.'),
                    Text('• Untuk key non-OpenAI (mis. OpenRouter), ubah Base URL.'),
                  ],
                ),
              ),

              const SizedBox(height: 12),
              const Divider(height: 1),

              // History header
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text('Riwayat',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                    IconButton(
                      tooltip: 'Chat baru',
                      onPressed: () => c.newChat(),
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
              ),

              // daftar history (scrollable)
              Expanded(
                child: Obx(
                  () {
                    final items = c.conversations;
                    if (items.isEmpty) {
                      return const Center(child: Text('Belum ada percakapan'));
                    }
                    return ListView.builder(
                      itemCount: items.length,
                      itemBuilder: (context, i) {
                        final conv = items[i];
                        final selected =
                            conv.id == c.activeConversationId.value;
                        return Dismissible(
                          key: ValueKey(conv.id),
                          background: Container(
                            color: Colors.red.shade400,
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 16),
                            child: const Icon(Icons.delete, color: Colors.white),
                          ),
                          direction: DismissDirection.endToStart,
                          onDismissed: (_) => c.deleteConversation(conv.id),
                          child: ListTile(
                            dense: true,
                            selected: selected,
                            title: Text(
                              conv.title.isNotEmpty
                                  ? conv.title
                                  : 'Tanpa judul',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: conv.messages.isNotEmpty
                                ? Text(
                                    conv.messages.last.text,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  )
                                : null,
                            onTap: () => c.selectConversation(conv.id),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InputBar extends StatelessWidget {
  const _InputBar({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<ChatController>();
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: c.inputCtrl,
                minLines: 1,
                maxLines: 8,
                decoration: const InputDecoration(
                  hintText: 'Tulis pesan...',
                  border: OutlineInputBorder(),
                ),
                onSubmitted: (_) => c.send(),
              ),
            ),
            const SizedBox(width: 8),
            Obx(
              () => FilledButton.icon(
                onPressed: c.loading.value ? null : c.send,
                icon: const Icon(Icons.send),
                label: const Text('Kirim'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SettingsDialog extends StatelessWidget {
  SettingsDialog({super.key});
  final c = Get.find<ChatController>();

  @override
  Widget build(BuildContext context) {
    final apiKey = TextEditingController(text: c.apiKey.value);
    final baseUrl = TextEditingController(text: c.baseUrl.value);
    final model = TextEditingController(text: c.model.value);
    final timeout =
        TextEditingController(text: c.timeoutSeconds.value.toString());

    return AlertDialog(
      title: const Text('Settings'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: apiKey,
              decoration:
                  const InputDecoration(labelText: 'API Key', hintText: 'sk-...'),
              obscureText: true,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: baseUrl,
              decoration: const InputDecoration(
                  labelText: 'Base URL', hintText: 'https://api.openai.com/v1'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: model,
              decoration: const InputDecoration(
                  labelText: 'Model', hintText: 'gpt-4o-mini'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: timeout,
              decoration:
                  const InputDecoration(labelText: 'Timeout (detik)'),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Get.back(), child: const Text('Batal')),
        FilledButton(
          onPressed: () async {
            final t = int.tryParse(timeout.text.trim()) ?? 60;
            await c.updateSettings(
              apiKey: apiKey.text.trim(),
              baseUrl: baseUrl.text.trim(),
              model: model.text.trim(),
              timeout: t,
            );
            Get.back();
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator({super.key});

  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (i) {
        final begin = i * 0.2;
        final end = (i * 0.2 + 0.8).clamp(0.0, 1.0);
        return FadeTransition(
          opacity: Tween<double>(begin: 0.2, end: 1).animate(
            CurvedAnimation(parent: _c, curve: Interval(begin, end)),
          ),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 2),
            child: Icon(Icons.circle, size: 10),
          ),
        );
      }),
    );
  }
}

/// ====== MODEL & CONTROLLER ======

class ChatMessage {
  final String role; // 'user' | 'assistant'
  final String text;
  ChatMessage({required this.role, required this.text});

  Map<String, dynamic> toMap() => {'role': role, 'text': text};
  factory ChatMessage.fromMap(Map<String, dynamic> m) =>
      ChatMessage(role: m['role'] as String, text: m['text'] as String);

  Map<String, dynamic> toOpenAIDict() => {'role': role, 'content': text};
}

class Conversation {
  final String id;
  String title;
  final List<ChatMessage> messages;
  Conversation({
    required this.id,
    required this.title,
    required this.messages,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'messages': messages.map((e) => e.toMap()).toList(),
      };

  factory Conversation.fromMap(Map<String, dynamic> m) => Conversation(
        id: m['id'] as String,
        title: (m['title'] as String?) ?? '',
        messages: (m['messages'] as List<dynamic>? ?? [])
            .map((e) => ChatMessage.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}

class ChatController extends GetxController {
  // Config
  final apiKey = ''.obs;
  final baseUrl = 'https://api.openai.com/v1'.obs;
  final model = 'gpt-4o-mini'.obs;
  final timeoutSeconds = 60.obs;

  final inputCtrl = TextEditingController();
  final scrollCtrl = ScrollController();

  // Conversations / history
  final conversations = <Conversation>[].obs;
  final activeConversationId = ''.obs;

  // Derived getter untuk messages percakapan aktif
  List<ChatMessage> get activeMessages {
    final conv =
        conversations.firstWhereOrNull((e) => e.id == activeConversationId.value);
    return conv?.messages ?? <ChatMessage>[];
  }

  final _prefsKeyConvs = 'conversations_json';
  final _prefsKeyActive = 'active_conversation_id';

  final loading = false.obs;

  @override
  void onInit() {
    super.onInit();
    _loadEnvFromAssets().then((_) => _loadPrefs());
  }

  Future<void> _loadPrefs() async {
    final sp = await SharedPreferences.getInstance();

    apiKey.value = sp.getString('apiKey') ?? apiKey.value;
    baseUrl.value = sp.getString('baseUrl') ?? baseUrl.value;
    model.value = sp.getString('model') ?? model.value;
    timeoutSeconds.value = sp.getInt('timeout') ?? timeoutSeconds.value;

    final stored = sp.getString(_prefsKeyConvs);
    if (stored != null && stored.isNotEmpty) {
      final list = (jsonDecode(stored) as List<dynamic>)
          .map((e) =>
              Conversation.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
      conversations.assignAll(list);
    }

    activeConversationId.value =
        sp.getString(_prefsKeyActive) ?? activeConversationId.value;

    // Jika belum ada percakapan aktif, buat baru
    if (activeConversationId.value.isEmpty ||
        conversations.indexWhere((e) => e.id == activeConversationId.value) ==
            -1) {
      await newChat();
    }
  }

  Future<void> _savePrefs() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString('apiKey', apiKey.value);
    await sp.setString('baseUrl', baseUrl.value);
    await sp.setString('model', model.value);
    await sp.setInt('timeout', timeoutSeconds.value);
    await _saveConversations();
  }

  Future<void> _saveConversations() async {
    final sp = await SharedPreferences.getInstance();
    final data = jsonEncode(conversations.map((e) => e.toMap()).toList());
    await sp.setString(_prefsKeyConvs, data);
    await sp.setString(_prefsKeyActive, activeConversationId.value);
  }

  Future<void> updateSettings({
    required String apiKey,
    required String baseUrl,
    required String model,
    required int timeout,
  }) async {
    this.apiKey.value = apiKey;
    this.baseUrl.value = baseUrl;
    this.model.value = model;
    timeoutSeconds.value = timeout;
    await _savePrefs();
  }

  Future<void> newChat() async {
    final id = const Uuid().v4();
    final conv = Conversation(
      id: id,
      title: 'Percakapan baru',
      messages: [
        ChatMessage(
            role: 'assistant',
            text: 'Halo! Aku siap membantu. Tanyakan apa saja 😊'),
      ],
    );
    conversations.insert(0, conv);
    activeConversationId.value = id;
    await _saveConversations();
  }

  Future<void> selectConversation(String id) async {
    activeConversationId.value = id;
    await _saveConversations();
  }

  Future<void> deleteConversation(String id) async {
    final idx = conversations.indexWhere((e) => e.id == id);
    if (idx >= 0) {
      conversations.removeAt(idx);
      if (conversations.isEmpty) {
        await newChat();
      } else if (activeConversationId.value == id) {
        activeConversationId.value = conversations.first.id;
      }
      await _saveConversations();
    }
  }

  Future<void> send() async {
    final conv = conversations
        .firstWhereOrNull((e) => e.id == activeConversationId.value);
    if (conv == null) return;

    final text = inputCtrl.text.trim();
    if (text.isEmpty || loading.value) return;

    conv.messages.add(ChatMessage(role: 'user', text: text));
    if (conv.title == 'Percakapan baru' || conv.title.trim().isEmpty) {
      conv.title = _makeTitle(text);
    }
    conversations.refresh();

    inputCtrl.clear();
    loading.value = true;
    await _scrollToBottom();

    try {
      final reply = await _callChatApi([
        {'role': 'system', 'content': 'You are a helpful assistant.'},
        for (final m in conv.messages) m.toOpenAIDict(),
        {'role': 'user', 'content': text},
      ]);
      conv.messages.add(ChatMessage(role: 'assistant', text: reply));
      conversations.refresh();
      await _saveConversations();
    } catch (e) {
      conv.messages.add(
          ChatMessage(role: 'assistant', text: '⚠️ Error: $e'));
      conversations.refresh();
    } finally {
      loading.value = false;
      await _scrollToBottom();
    }
  }

  String _makeTitle(String text) {
    final t = text.trim();
    return t.length <= 30 ? t : '${t.substring(0, 30)}…';
  }

  Future<void> _scrollToBottom() async {
    await Future.delayed(const Duration(milliseconds: 100));
    if (scrollCtrl.hasClients) {
      scrollCtrl.animateTo(
        scrollCtrl.position.maxScrollExtent + 80,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _loadEnvFromAssets() async {
    try {
      final envStr = await rootBundle.loadString('assets/.env');
      final lines = const LineSplitter().convert(envStr);
      for (final raw in lines) {
        final line = raw.trim();
        if (line.isEmpty || line.startsWith('#')) continue;
        final idx = line.indexOf('=');
        if (idx == -1) continue;
        final key = line.substring(0, idx).trim();
        final val = line.substring(idx + 1).trim();
        switch (key) {
          case 'OPENAI_API_KEY':
            if (val.isNotEmpty) apiKey.value = val;
            break;
          case 'OPENAI_BASE_URL':
            if (val.isNotEmpty) baseUrl.value = val;
            break;
          case 'OPENAI_MODEL':
            if (val.isNotEmpty) model.value = val;
            break;
          case 'REQUEST_TIMEOUT_SECONDS':
            final n = int.tryParse(val);
            if (n != null && n > 0) timeoutSeconds.value = n;
            break;
        }
      }
    } catch (_) {}
  }

  // Memanggil API yang kompatibel dgn OpenAI /chat/completions
  Future<String> _callChatApi(List<Map<String, dynamic>> messages) async {
    if (apiKey.value.isEmpty) {
      throw 'API key kosong. Buka Settings dan isi API key Anda.';
    }
    final uri = '${baseUrl.value}/chat/completions';
    try {
      final dio = Dio(
        BaseOptions(
          connectTimeout: Duration(seconds: timeoutSeconds.value),
          receiveTimeout: Duration(seconds: timeoutSeconds.value),
          sendTimeout: Duration(seconds: timeoutSeconds.value),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer ${apiKey.value}',
          },
        ),
      );
      final resp = await dio.post(uri, data: {
        'model': model.value,
        'messages': messages,
        'temperature': 0.2,
        'stream': false,
      });
      final data = resp.data is Map
          ? resp.data as Map<String, dynamic>
          : json.decode(resp.data);
      final choices = data['choices'] as List<dynamic>?;
      if (choices == null || choices.isEmpty) {
        throw 'Tidak ada respons dari model.';
      }
      final content = choices.first['message']?['content'] as String?;
      return content ?? '(Kosong)';
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      final body = e.response?.data;
      throw 'HTTP ${code ?? 'ERR'}: ${body ?? e.message}';
    }
  }
}
