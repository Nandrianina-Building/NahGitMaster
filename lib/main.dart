import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'data.dart';
import 'git_sim.dart';

class Store extends ChangeNotifier {
  Store(this.prefs);
  final SharedPreferences prefs;
  Set<String> get done => (prefs.getStringList('done') ?? []).toSet();
  bool get dark => prefs.getBool('dark') ?? true;
  int get xp => done.length * 50;
  Future<void> complete(int i) async {
    await prefs.setStringList('done', {...done, '$i'}.toList());
    notifyListeners();
  }
  Future<void> setDark(bool v) async {
    await prefs.setBool('dark', v);
    notifyListeners();
  }
  Future<void> reset() async {
    await prefs.remove('done');
    notifyListeners();
  }
}

final storeProvider = ChangeNotifierProvider<Store>((ref) => throw UnimplementedError());

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(ProviderScope(overrides: [storeProvider.overrideWith((ref) => Store(prefs))], child: const App()));
}

ThemeData theme(bool d) => ThemeData(
      fontFamily: 'Poppins',
      brightness: d ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor: Color(d ? 0xFF101114 : 0xFFF6F6F9),
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF7657F6), brightness: d ? Brightness.dark : Brightness.light).copyWith(
        primary: const Color(0xFF7657F6),
        onPrimary: Colors.white,
        secondary: const Color(0xFF32CBA5),
        surface: Color(d ? 0xFF101114 : 0xFFF6F6F9),
        surfaceContainerLow: Color(d ? 0xFF1B1D23 : 0xFFFFFFFF),
        outlineVariant: Color(d ? 0xFF2B2D35 : 0xFFE2E2E8),
      ),
    );

class App extends ConsumerWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp(
      title: 'NahGitMaster', debugShowCheckedModeBanner: false, theme: theme(ref.watch(storeProvider).dark), home: const Shell());
}

class Shell extends ConsumerStatefulWidget {
  const Shell({super.key});
  @override
  ConsumerState<Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<Shell> {
  int tab = 0;
  final sim = GitSim();
  final input = TextEditingController();
  final output = <String>['Tapez help pour voir les commandes.'];

  void open(int i) => Navigator.push(context, MaterialPageRoute(builder: (_) => Lesson(i)));

  Widget tile(int i, Set<String> done) => Card(
        child: ListTile(
          title: Text(modules[i].title),
          subtitle: Text(modules[i].level),
          trailing: Icon(done.contains('$i') ? Icons.check_circle_rounded : Icons.chevron_right_rounded),
          onTap: () => open(i),
        ),
      );

  void send(String v) {
    if (v.trim().isEmpty) return;
    setState(() => output.addAll(['\$ $v', sim.run(v)]));
    input.clear();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(storeProvider);
    final done = s.done;
    final progress = done.length / modules.length;
    final next = List.generate(modules.length, (i) => i).where((i) => !done.contains('$i')).firstOrNull;
    final big = Theme.of(context).textTheme.headlineSmall;
    Widget page(List<Widget> c) => ListView(padding: const EdgeInsets.all(16), children: c);
    final pages = [
      page([
        Text('Bienvenue', style: big),
        const SizedBox(height: 12),
        LinearProgressIndicator(value: progress, minHeight: 10, borderRadius: BorderRadius.circular(8)),
        const SizedBox(height: 8),
        Text('${done.length} leçons terminées sur ${modules.length}'),
        const SizedBox(height: 24),
        if (next != null) ...[const Text('Continuer'), tile(next, done)] else const Text('Formation terminée. Bravo.'),
      ]),
      page([for (var i = 0; i < modules.length; i++) tile(i, done)]),
      Column(children: [
        Expanded(
          child: Container(
            width: double.infinity,
            color: const Color(0xFF0A0B0D),
            padding: const EdgeInsets.all(12),
            child: SingleChildScrollView(
              reverse: true,
              child: SelectableText(output.join('\n'), style: const TextStyle(fontFamily: 'monospace', color: Color(0xFF32CBA5))),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: TextField(controller: input, autocorrect: false, enableSuggestions: false, onSubmitted: send,
              decoration: InputDecoration(hintText: 'git init', suffixIcon: IconButton(icon: const Icon(Icons.send_rounded), onPressed: () => send(input.text)))),
        ),
      ]),
      page([
        Text('${s.xp} XP', style: big),
        Text('Niveau : ${['Débutant', 'Junior', 'Intermédiaire', 'Avancé', 'Expert'][(progress * 4).floor()]}'),
        Text('Progression : ${(progress * 100).round()} %'),
        const SizedBox(height: 16),
        for (var i = 0; i < modules.length; i++)
          if (done.contains('$i')) ListTile(leading: const Icon(Icons.workspace_premium_rounded), title: Text(modules[i].title)),
        if (done.isEmpty) const Text('Réussissez un quiz pour obtenir votre premier badge.'),
      ]),
      page([
        SwitchListTile(title: const Text('Mode sombre'), value: s.dark, onChanged: s.setDark),
        ListTile(
          leading: const Icon(Icons.restart_alt_rounded),
          title: const Text('Réinitialiser la progression'),
          onTap: () => showDialog(
            context: context,
            builder: (c) => AlertDialog(title: const Text('Effacer la progression ?'), actions: [
              TextButton(onPressed: () => Navigator.pop(c), child: const Text('Annuler')),
              FilledButton(onPressed: () { s.reset(); Navigator.pop(c); }, child: const Text('Effacer')),
            ]),
          ),
        ),
        const ListTile(title: Text('NahGitMaster 1.0'), subtitle: Text('Fonctionne hors ligne')),
      ]),
    ];
    const names = ['Accueil', 'Apprendre', 'Laboratoire', 'Progression', 'Paramètres'];
    const icons = [Icons.home_rounded, Icons.menu_book_rounded, Icons.terminal_rounded, Icons.insights_rounded, Icons.settings_rounded];
    return Scaffold(
      appBar: AppBar(title: Text(names[tab])),
      body: SafeArea(child: pages[tab]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: [for (var i = 0; i < 5; i++) NavigationDestination(icon: Icon(icons[i]), label: names[i])],
      ),
    );
  }
}

class Lesson extends ConsumerStatefulWidget {
  const Lesson(this.index, {super.key});
  final int index;
  @override
  ConsumerState<Lesson> createState() => _LessonState();
}

class _LessonState extends ConsumerState<Lesson> {
  int? picked;
  @override
  Widget build(BuildContext context) {
    final m = modules[widget.index];
    final ok = picked == m.answer;
    return Scaffold(
      appBar: AppBar(title: Text('Module ${widget.index + 1}')),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Text(m.title, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 12),
          Text(m.lesson, style: const TextStyle(height: 1.6)),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: const Color(0xFF0A0B0D), borderRadius: BorderRadius.circular(12)),
            child: SelectableText(m.code, style: const TextStyle(fontFamily: 'monospace', color: Color(0xFF32CBA5))),
          ),
          const SizedBox(height: 24),
          Text(m.question, style: const TextStyle(fontWeight: FontWeight.w600)),
          for (var i = 0; i < m.choices.length; i++)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: OutlinedButton(
                onPressed: () {
                  setState(() => picked = i);
                  if (i == m.answer) ref.read(storeProvider).complete(widget.index);
                },
                child: Text(m.choices[i]),
              ),
            ),
          if (picked != null)
            Padding(padding: const EdgeInsets.only(top: 16), child: Text(ok ? 'Correct. ${m.why}' : 'Pas encore. Relisez la leçon et réessayez.')),
        ]),
      ),
    );
  }
}
