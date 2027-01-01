import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';

/// Sesi shell Android asli (/system/bin/sh), tanpa PTY.
class Shell extends ChangeNotifier {
  Process? _p;
  String out = '';

  Future<void> start(String dir) async {
    if (_p != null) return;
    try {
      final p = _p = await Process.start('/system/bin/sh', [], workingDirectory: dir);
      for (final s in [p.stdout, p.stderr]) {
        s.transform(const Utf8Decoder(allowMalformed: true)).listen(_add);
      }
      p.exitCode.then((c) {
        _p = null;
        _add('\n[proses selesai: $c]\n');
      });
    } catch (e) {
      _add('Gagal membuka shell: $e\n');
    }
  }

  void _add(String s) {
    out += s;
    if (out.length > 40000) out = out.substring(out.length - 30000);
    notifyListeners();
  }

  void run(String c) {
    _add('\$ $c\n');
    _p?.stdin.writeln(c);
  }

  void clear() {
    out = '';
    notifyListeners();
  }

  void stop() => _p?.kill(ProcessSignal.sigkill);
}

class TerminalPanel extends StatelessWidget {
  TerminalPanel({super.key, required this.shell, required this.dir});
  final Shell shell;
  final String dir;
  final _input = TextEditingController();

  void _send(String v) {
    shell.start(dir).then((_) => shell.run(v));
    _input.clear();
  }

  @override
  Widget build(BuildContext context) => Container(
        color: Colors.black,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Column(children: [
          Row(children: [
            const Expanded(child: Text('Terminal')),
            IconButton(onPressed: shell.clear, icon: const Icon(Icons.delete_sweep)),
            IconButton(onPressed: shell.stop, icon: const Icon(Icons.stop)),
          ]),
          Expanded(
            child: ListenableBuilder(
              listenable: shell,
              builder: (_, __) => SingleChildScrollView(
                reverse: true,
                child: SizedBox(
                  width: double.infinity,
                  child: SelectableText(shell.out, style: const TextStyle(fontFamily: 'monospace')),
                ),
              ),
            ),
          ),
          TextField(
            controller: _input,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(prefixText: '\$ '),
            onSubmitted: _send,
          ),
        ]),
      );
}
