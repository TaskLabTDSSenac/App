import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tasklab_mobile/app.dart';
import 'package:tasklab_mobile/controllers/auth_controller.dart';
import 'package:tasklab_mobile/controllers/tasks_controller.dart';
import 'package:tasklab_mobile/services/api_client.dart';
import 'package:tasklab_mobile/services/task_service.dart';

import 'api_test.dart' show MemoryStorage, jsonResponse, userJson;

void main() {
  testWidgets('UC12 CT-01, CT-02, CT-03 e CT-04: cadastro e login', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final calls = <String>[];
    final api = ApiClient(
      client: MockClient((request) async {
        calls.add('${request.method} ${request.url.path}');
        if (request.url.path == '/auth/register') {
          return jsonResponse({'id': 1, ...userJson}, 201);
        }
        if (request.url.path == '/auth/login') {
          final body = request.body;
          if (body.contains('wrong-password')) {
            return jsonResponse({'detail': 'E-mail ou senha inválidos.'}, 401);
          }
          return jsonResponse({
            'access_token': 'token',
            'token_type': 'bearer',
          });
        }
        if (request.url.path == '/users/me') return jsonResponse(userJson);
        if (request.url.path == '/tasks') return jsonResponse([]);
        return jsonResponse({'detail': 'Unexpected request'}, 404);
      }),
      baseUrl: 'https://api.example',
    );
    final auth = AuthController(api, MemoryStorage());
    final tasks = TasksController(auth, TaskService(api));
    await tester.pumpWidget(TaskLabApp(auth: auth, tasks: tasks));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Novo por estas terras? Crie seu personagem'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('register-name')),
      'Personagem UC12',
    );
    await tester.enterText(
      find.byKey(const Key('register-email')),
      'qa.uc12@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('register-password')),
      'Teste@2026!',
    );
    await tester.enterText(
      find.byKey(const Key('register-confirmation')),
      'Teste@2026!',
    );
    await tester.tap(find.byKey(const Key('register-submit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('login-email')), findsOneWidget);
    expect(
      find.text('Personagem criado! Entre para continuar sua jornada.'),
      findsOneWidget,
    );
    expect(calls, contains('POST /auth/register'));

    await tester.enterText(
      find.byKey(const Key('login-email')),
      'email-invalido',
    );
    await tester.enterText(
      find.byKey(const Key('login-password')),
      'Teste@2026!',
    );
    await tester.ensureVisible(find.byKey(const Key('login-submit')));
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Informe um e-mail válido.'), findsOneWidget);
    expect(calls.where((call) => call == 'POST /auth/login'), isEmpty);

    await tester.enterText(
      find.byKey(const Key('login-email')),
      'qa.uc12@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('login-password')),
      'wrong-password',
    );
    await tester.ensureVisible(find.byKey(const Key('login-submit')));
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(find.text('E-mail ou senha inválidos.'), findsOneWidget);
    expect(find.byKey(const Key('login-email')), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('login-password')),
      'Teste@2026!',
    );
    await tester.ensureVisible(find.byKey(const Key('login-submit')));
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Quadro de missões'), findsOneWidget);
    expect(calls, contains('POST /auth/login'));

    await tester.pumpWidget(const SizedBox());
    tasks.dispose();
    auth.dispose();
    api.close();
  });

  testWidgets('UC12 CT-06, CT-07, CT-08 e CT-09: tarefas', (tester) async {
    SharedPreferences.setMockInitialValues({});
    var task = <String, dynamic>{
      'id': 12,
      'title': 'Missão UC12 - tarefa original',
      'description': 'Validar criação da tarefa',
      'completed': false,
      'created_at': '2026-11-03T12:00:00Z',
      'updated_at': '2026-11-03T12:00:00Z',
    };
    final calls = <String>[];
    final api = ApiClient(
      client: MockClient((request) async {
        final path = request.url.path;
        calls.add('${request.method} $path');
        if (path == '/users/me') return jsonResponse(userJson);
        if (path == '/tasks' && request.method == 'GET') {
          return jsonResponse(task.isEmpty ? [] : [task]);
        }
        if (path == '/tasks/12' && request.method == 'GET')
          return jsonResponse(task);
        if (path == '/tasks/12' && request.method == 'PUT') {
          final body = request.body;
          task = {
            ...task,
            'title': 'Missão UC12 - tarefa editada',
            'description': 'Descrição atualizada',
          };
          expect(body, contains('Descrição atualizada'));
          return jsonResponse(task);
        }
        if (path == '/tasks/12/complete') {
          task = {...task, 'completed': true};
          return jsonResponse(task);
        }
        if (path == '/tasks/12' && request.method == 'DELETE') {
          task = {};
          return http.Response('', 204);
        }
        return jsonResponse({'detail': 'Unexpected request'}, 404);
      }),
      baseUrl: 'https://api.example',
    );
    final auth = AuthController(api, MemoryStorage()..token = 'saved');
    final tasks = TasksController(auth, TaskService(api));
    await tester.pumpWidget(TaskLabApp(auth: auth, tasks: tasks));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('task-create')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('task-description')),
      'Descrição sem título',
    );
    await tester.tap(find.byKey(const Key('task-save')));
    await tester.pumpAndSettle();
    expect(find.textContaining('3 a 150 caracteres.'), findsOneWidget);
    expect(calls.where((call) => call == 'POST /tasks'), isEmpty);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('task-edit')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('task-title')),
      'Missão UC12 - tarefa editada',
    );
    await tester.enterText(
      find.byKey(const Key('task-description')),
      'Descrição atualizada',
    );
    await tester.tap(find.byKey(const Key('task-save')));
    await tester.pumpAndSettle();
    expect(find.text('Missão UC12 - tarefa editada'), findsOneWidget);
    expect(find.text('Descrição atualizada'), findsOneWidget);
    expect(calls, contains('PUT /tasks/12'));

    await tester.tap(find.byKey(const Key('task-complete')));
    await tester.pumpAndSettle();
    expect(find.text('Concluída'), findsOneWidget);
    expect(find.byKey(const Key('task-complete')), findsNothing);
    expect(calls, contains('PATCH /tasks/12/complete'));

    await tester.tap(find.byKey(const Key('task-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('delete-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Missão UC12 - tarefa editada'), findsNothing);
    expect(calls, contains('DELETE /tasks/12'));

    await tester.pumpWidget(const SizedBox());
    tasks.dispose();
    auth.dispose();
    api.close();
  });
}
