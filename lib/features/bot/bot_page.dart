import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/shared/config_controller.dart';

class BotPage extends ConsumerStatefulWidget {
  const BotPage({super.key});

  @override
  ConsumerState<BotPage> createState() => _BotPageState();
}

class _BotPageState extends ConsumerState<BotPage> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<_ChatMessage> _messages = <_ChatMessage>[];

  bool _sending = false;
  bool _checkingHealth = false;
  bool? _botOnline;
  String _healthMessage = 'Verificando disponibilidad...';

  @override
  void initState() {
    super.initState();
    _checkHealth();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _checkHealth() async {
    setState(() {
      _checkingHealth = true;
    });

    try {
      final Map<String, dynamic> result =
          await ref.read(botRepositoryProvider).health();
      if (!mounted) {
        return;
      }
      setState(() {
        _botOnline = result['success'] == true;
        _healthMessage = (result['message'] ?? '').toString().trim().isNotEmpty
            ? result['message'].toString()
            : (_botOnline == true ? 'Bot disponible' : 'Bot no disponible');
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _botOnline = false;
        _healthMessage = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _checkingHealth = false;
        });
      }
    }
  }

  Future<void> _sendMessage() async {
    if (_sending) {
      return;
    }
    final String text = _messageController.text.trim();
    if (text.isEmpty) {
      return;
    }

    _messageController.clear();
    setState(() {
      _messages.add(_ChatMessage.fromUser(text));
      _sending = true;
    });
    _scrollToBottom();

    try {
      final Map<String, dynamic> result =
          await ref.read(botRepositoryProvider).sendMessage(text);
      final bool success = result['success'] == true;
      final String reply = success
          ? (result['respuesta'] ?? 'Mensaje procesado').toString()
          : (result['message'] ?? 'No se pudo procesar el mensaje').toString();

      if (!mounted) {
        return;
      }
      setState(() {
        _messages.add(_ChatMessage.fromBot(reply));
      });
      _scrollToBottom();
    } on DioException catch (error) {
      final dynamic data = error.response?.data;
      String message = error.message ?? 'Error de conexion';
      if (data is Map<String, dynamic> &&
          (data['message'] ?? '').toString().trim().isNotEmpty) {
        message = data['message'].toString();
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _messages.add(
          _ChatMessage.fromBot('Error al comunicarse con el bot: $message'),
        );
      });
      _scrollToBottom();
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _messages.add(
          _ChatMessage.fromBot('Error inesperado: $error'),
        );
      });
      _scrollToBottom();
    } finally {
      if (mounted) {
        setState(() {
          _sending = false;
        });
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) {
        return;
      }
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent + 72,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final String baseUrl = ref.watch(apiClientProvider).dio.options.baseUrl;
    final ThemeData theme = Theme.of(context);

    return Column(
      children: <Widget>[
        Container(
          width: double.infinity,
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest
                .withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: <Widget>[
              Icon(
                _botOnline == true
                    ? Icons.check_circle
                    : (_botOnline == false ? Icons.error : Icons.hourglass_top),
                color: _botOnline == true
                    ? Colors.green
                    : (_botOnline == false
                        ? theme.colorScheme.error
                        : theme.colorScheme.primary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      _healthMessage,
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'API: $baseUrl',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Verificar',
                onPressed: _checkingHealth ? null : _checkHealth,
                icon: _checkingHealth
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh),
              ),
            ],
          ),
        ),
        Expanded(
          child: _messages.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Escribe un mensaje como "almuerzo 18000 y uber 12000"\n'
                      'o comandos como "ayuda", "saldo", "resumen".',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                )
              : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
                  itemCount: _messages.length + (_sending ? 1 : 0),
                  itemBuilder: (BuildContext context, int index) {
                    if (_sending && index == _messages.length) {
                      return _TypingBubble(colorScheme: theme.colorScheme);
                    }
                    final _ChatMessage item = _messages[index];
                    return _MessageBubble(item: item);
                  },
                ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: _messageController,
                  minLines: 1,
                  maxLines: 3,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _sendMessage(),
                  decoration: const InputDecoration(
                    hintText: 'Escribe al bot...',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _sending ? null : _sendMessage,
                child: const Icon(Icons.send),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.item});

  final _ChatMessage item;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final bool isUser = item.fromUser;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 5),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isUser
                ? colors.primaryContainer
                : colors.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(14),
          ),
          child: SelectableText(
            item.text,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: isUser ? colors.onPrimaryContainer : colors.onSurface,
              height: 1.35,
            ),
          ),
        ),
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble({required this.colorScheme});

  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const SizedBox.square(
          dimension: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}

class _ChatMessage {
  const _ChatMessage({
    required this.text,
    required this.fromUser,
  });

  final String text;
  final bool fromUser;

  factory _ChatMessage.fromUser(String text) {
    return _ChatMessage(text: text, fromUser: true);
  }

  factory _ChatMessage.fromBot(String text) {
    return _ChatMessage(text: text, fromUser: false);
  }
}
