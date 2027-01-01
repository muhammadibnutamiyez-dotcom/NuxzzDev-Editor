import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'terminal.dart';

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final web = WebViewController();
  final shell = Shell();
  final tabs = <String>[];
  String? root, dir, active;
  File? cfg;
  bool terminal = false;
  Map<String, dynamic> opt = {'theme': 'dark', 'size': 14, 'wrap': false};

  String name(String p) => p.split('/').last;

  @override
  void initState() {
    super.initState();
    init();
  }

  Future<void> init() async {
    final base = (await getApplicationDocumentsDirectory()).path;
    final ws = Directory('$base/workspace')..createSync(recursive: true);
    cfg = File('$base/settings.json');
    try {
      opt = {...opt, ...jsonDecode(cfg!.readAsStringSync())};
    } catch (_) {}
    await web.setJavaScriptMode(JavaScriptMode.unrestricted);
    await web.addJavaScriptChannel('F', onMessageReceived: (m) {
      final d = jsonDecode(m.message);
      try {
        final f = File(d['path']);
        if (f.existsSync()) f.writeAsStringSync(d['text']);
      } catch (e) {
        say('Gagal menyimpan: $e');
      }
    });
    await web.setNavigationDelegate(NavigationDelegate(onPageFinished: (_) => applyOpt()));
    await web.loadFlutterAsset('assets/editor/index.html');
    setState(() => root = dir = ws.path);
  }

  void say(String s) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
  }

  Future<void> js(String code) => web.runJavaScript(code);
  void applyOpt() => js('setOpt(${jsonEncode(opt)})');

  void setOpt(String k, dynamic v) {
    setState(() => opt[k] = v);
    cfg?.writeAsStringSync(jsonEncode(opt));
    applyOpt();
  }

  Future<void> open(String p) async {
    try {
      final f = File(p);
      if (f.lengthSync() > 2 * 1024 * 1024) return say('File lebih dari 2 MB, tidak dibuka.');
      await js('flush()');
      final text = f.readAsStringSync();
      setState(() {
        if (!tabs.contains(p)) tabs.add(p);
        active = p;
      });
      await js('openDoc(${jsonEncode(p)},${jsonEncode(text)})');
    } catch (_) {
      say('Bukan file teks UTF-8.');
    }
  }

  Future<void> close(String p) async {
    await js('closeDoc(${jsonEncode(p)})');
    setState(() {
      tabs.remove(p);
      if (active == p) active = null;
    });
    if (active == null && tabs.isNotEmpty) await open(tabs.last);
  }

  Future<String?> ask(String title, [String value = '']) {
    final c = TextEditingController(text: value);
    return showDialog<String>(
      context: context,
      builder: (x) => AlertDialog(
        title: Text(title),
        content: TextField(controller: c, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(x), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(x, c.text.trim()), child: const Text('OK')),
        ],
      ),
    );
  }

  bool valid(String? n) => n != null && n.isNotEmpty && n != '.' && n != '..' && !n.contains('/');

  bool taken(String p) {
    final used = FileSystemEntity.typeSync(p) != FileSystemEntityType.notFound;
    if (used) say('Nama sudah dipakai.');
    return used;
  }

  Future<void> create(bool folder) async {
    final n = await ask(folder ? 'Folder baru' : 'File baru');
    if (!valid(n) || taken('$dir/$n')) return;
    if (folder) {
      Directory('$dir/$n').createSync();
      setState(() {});
    } else {
      File('$dir/$n').createSync();
      setState(() {});
      await open('$dir/$n');
    }
  }

  Future<void> closeUnder(String p) async {
    for (final t in tabs.where((t) => t == p || t.startsWith('$p/')).toList()) {
      await close(t);
    }
  }

  Future<void> action(String a, FileSystemEntity e) async {
    try {
      if (a == 'rename') {
        final n = await ask('Ganti nama', name(e.path));
        final to = '${e.parent.path}/$n';
        if (!valid(n) || taken(to)) return;
        await closeUnder(e.path);
        e.renameSync(to);
      } else if (a == 'delete') {
        final ok = await showDialog<bool>(
          context: context,
          builder: (x) => AlertDialog(
            title: Text('Hapus ${name(e.path)}?'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(x, false), child: const Text('Batal')),
              TextButton(onPressed: () => Navigator.pop(x, true), child: const Text('Hapus')),
            ],
          ),
        );
        if (ok != true) return;
        await closeUnder(e.path);
        e.deleteSync(recursive: true);
      } else if (e is File) {
        await js('flush()');
        await FilePicker.platform.saveFile(fileName: name(e.path), bytes: e.readAsBytesSync());
      }
      setState(() {});
    } catch (err) {
      say('Gagal: $err');
    }
  }

  Future<void> importFiles() async {
    final r = await FilePicker.platform.pickFiles(allowMultiple: true, withData: true);
    for (final f in r?.files ?? <PlatformFile>[]) {
      if (f.bytes != null && !taken('$dir/${f.name}')) File('$dir/${f.name}').writeAsBytesSync(f.bytes!);
    }
    setState(() {});
  }

  Widget explorer() {
    final items = Directory(dir!).listSync()
      ..sort((a, b) => a is Directory == b is Directory
          ? name(a.path).toLowerCase().compareTo(name(b.path).toLowerCase())
          : (a is Directory ? -1 : 1));
    return Drawer(
      child: SafeArea(
        child: Column(children: [
          Image.asset('assets/logo.png', height: 72),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            IconButton(tooltip: 'File baru', onPressed: () => create(false), icon: const Icon(Icons.note_add)),
            IconButton(tooltip: 'Folder baru', onPressed: () => create(true), icon: const Icon(Icons.create_new_folder)),
            IconButton(tooltip: 'Impor', onPressed: importFiles, icon: const Icon(Icons.file_upload)),
          ]),
          if (dir != root)
            ListTile(
              leading: const Icon(Icons.arrow_upward),
              title: Text(name(dir!)),
              onTap: () => setState(() => dir = Directory(dir!).parent.path),
            ),
          Expanded(
            child: ListView(children: [
              for (final e in items)
                ListTile(
                  dense: true,
                  leading: Icon(e is Directory ? Icons.folder : Icons.description),
                  title: Text(name(e.path)),
                  onTap: () {
                    if (e is Directory) {
                      setState(() => dir = e.path);
                    } else {
                      Navigator.pop(context);
                      open(e.path);
                    }
                  },
                  trailing: PopupMenuButton<String>(
                    onSelected: (a) => action(a, e),
                    itemBuilder: (_) => [
                      const PopupMenuItem(value: 'rename', child: Text('Ganti nama')),
                      const PopupMenuItem(value: 'delete', child: Text('Hapus')),
                      if (e is File) const PopupMenuItem(value: 'export', child: Text('Ekspor')),
                    ],
                  ),
                ),
            ]),
          ),
        ]),
      ),
    );
  }

  Future<void> preview() async {
    await js('flush()');
    final c = WebViewController();
    await c.setJavaScriptMode(JavaScriptMode.unrestricted);
    await c.loadFile(active!);
    if (!mounted) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Live Preview')),
          body: WebViewWidget(controller: c),
        )));
  }

  @override
  Widget build(BuildContext context) {
    if (root == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      drawer: Builder(builder: (_) => explorer()),
      appBar: AppBar(
        title: Text(active == null ? 'NuxzzDev' : name(active!), style: const TextStyle(fontSize: 16)),
        actions: [
          IconButton(onPressed: () => js("cmd('undo')"), icon: const Icon(Icons.undo)),
          IconButton(onPressed: () => js("cmd('redo')"), icon: const Icon(Icons.redo)),
          IconButton(onPressed: () => js("cmd('find')"), icon: const Icon(Icons.search)),
          IconButton(
              onPressed: () {
                shell.start(dir!);
                setState(() => terminal = !terminal);
              },
              icon: const Icon(Icons.terminal)),
          PopupMenuButton<VoidCallback>(
            onSelected: (f) => f(),
            itemBuilder: (_) => [
              if (active != null && active!.toLowerCase().endsWith('.html'))
                PopupMenuItem(value: preview, child: const Text('Live Preview')),
              for (final t in ['dark', 'amoled', 'light'])
                PopupMenuItem(value: () => setOpt('theme', t), child: Text('Tema $t')),
              PopupMenuItem(value: () => setOpt('size', (opt['size'] + 2).clamp(10, 28)), child: const Text('Font lebih besar')),
              PopupMenuItem(value: () => setOpt('size', (opt['size'] - 2).clamp(10, 28)), child: const Text('Font lebih kecil')),
              PopupMenuItem(value: () => setOpt('wrap', !opt['wrap']), child: const Text('Word wrap')),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Column(children: [
          SizedBox(
            height: 40,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              for (final t in tabs)
                InputChip(
                  label: Text(name(t)),
                  selected: t == active,
                  onPressed: () => open(t),
                  onDeleted: () => close(t),
                ),
            ]),
          ),
          Expanded(
            child: Stack(children: [
              WebViewWidget(controller: web),
              if (active == null)
                const ColoredBox(
                  color: Color(0xFF111318),
                  child: Center(child: Text('Buka menu kiri untuk membuat atau impor file')),
                ),
            ]),
          ),
          if (terminal) SizedBox(height: 220, child: TerminalPanel(shell: shell, dir: dir!)),
        ]),
      ),
    );
  }
}
