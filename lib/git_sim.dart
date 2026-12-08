class GitSim {
  bool repo = false;
  String head = 'main';
  final files = <String>{}, dirty = <String>{}, staged = <String>{};
  final branches = <String, List<String>>{'main': []};

  String run(String input) {
    final a = input.trim().split(RegExp(r'\s+'));
    if (input.trim() == 'help') return 'touch, ls, git init, status, add, commit -m, log, branch, switch [-c], merge';
    if (a[0] == 'ls') return files.join('  ');
    if (a[0] == 'touch' && a.length > 1) {
      files.add(a[1]);
      dirty.add(a[1]);
      return '';
    }
    if (a[0] != 'git' || a.length < 2) return 'Commande inconnue. Tapez help.';
    if (a[1] == 'init') {
      repo = true;
      return 'Initialized empty Git repository';
    }
    if (!repo) return 'fatal: not a git repository';
    final log = branches[head]!;
    switch (a[1]) {
      case 'status':
        return 'On branch $head\nStaged: ${staged.join(', ')}\nNon préparés: ${dirty.join(', ')}';
      case 'add':
        if (a.length < 3) return 'Nothing specified, nothing added.';
        final pick = a[2] == '.' ? dirty.toList() : [a[2]];
        if (a[2] != '.' && !files.contains(a[2])) return "fatal: pathspec '${a[2]}' did not match any files";
        for (final f in pick) {
          if (dirty.remove(f)) staged.add(f);
        }
        return '';
      case 'commit':
        final m = RegExp(r'-m\s+"([^"]+)"').firstMatch(input);
        if (m == null) return 'Utilisez : git commit -m "message"';
        if (staged.isEmpty) return 'nothing to commit';
        log.add(m[1]!);
        staged.clear();
        return '[$head] ${m[1]}';
      case 'log':
        return log.isEmpty ? 'Aucun commit' : log.reversed.join('\n');
      case 'branch':
        if (a.length > 2) {
          if (log.isEmpty) return 'fatal: faites d\'abord un commit';
          if (branches.containsKey(a[2])) return 'fatal: la branche existe déjà';
          branches[a[2]] = [...log];
          return '';
        }
        return branches.keys.map((b) => b == head ? '* $b' : '  $b').join('\n');
      case 'switch':
        final create = a.length > 3 && a[2] == '-c';
        if (a.length < 3 || a[2] == '-c' && !create) return 'Nom de branche manquant';
        final name = create ? a[3] : a[2];
        if (create) {
          if (branches.containsKey(name)) return 'fatal: la branche existe déjà';
          branches[name] = [...log];
        }
        if (!branches.containsKey(name)) return 'fatal: invalid reference: $name';
        head = name;
        return "Switched to branch '$name'";
      case 'merge':
        final other = a.length > 2 ? branches[a[2]] : null;
        if (other == null) return 'merge: branche introuvable';
        final fresh = other.where((c) => !log.contains(c)).toList();
        log.addAll(fresh);
        return fresh.isEmpty ? 'Already up to date.' : 'Fusion : ${fresh.length} commit(s) intégré(s)';
      default:
        return 'Commande non simulée. Tapez help.';
    }
  }
}
