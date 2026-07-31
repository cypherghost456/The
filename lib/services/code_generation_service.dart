import 'dart:io';
import 'package:path_provider/path_provider.dart';

class ProjectFile {
  final String name;
  final String content;
  ProjectFile(this.name, this.content);
}

class CodeGenerationService {
  Future<String> deployProject(String projectName, List<ProjectFile> files) async {
    final directory = await getApplicationDocumentsDirectory();
    final projectDir = Directory('${directory.path}/AgentProjects/$projectName');
    
    if (!await projectDir.exists()) {
      await projectDir.create(recursive: true);
    }

    String? mainFilePath;

    for (var file in files) {
      final f = File('${projectDir.path}/${file.name}');
      await f.writeAsString(file.content);
      if (file.name == 'index.html' || file.name == 'main.py') {
        mainFilePath = f.path;
      }
    }

    return mainFilePath ?? projectDir.path;
  }

  List<ProjectFile> parseAiResponse(String response) {
    final List<ProjectFile> files = [];
    
    // Simple parser for [FILETYPE: name] tags
    final regex = RegExp(r'\[FILETYPE:\s*(.*?)\](.*?)(?=\[FILETYPE:|$)', dotAll: true);
    final matches = regex.allMatches(response);
    
    if (matches.isEmpty) {
      // Fallback: assume it's one file
      files.add(ProjectFile('index.html', response));
    } else {
      for (var match in matches) {
        final fileName = match.group(1)!.trim();
        final content = match.group(2)!.trim();
        files.add(ProjectFile(fileName, content));
      }
    }
    
    return files;
  }
}
