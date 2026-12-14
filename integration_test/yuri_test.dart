import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:tasklab_mobile/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const password = 'Teste@2026!';
  String uniqueEmail() =>
      'qa.uc12+${DateTime.now().microsecondsSinceEpoch}@example.com';

  Future<void> launchSignedOut(WidgetTester tester) async {
    await app.main();
    await tester.pumpAndSettle();
    if (find.byKey(const Key('task-create')).evaluate().isNotEmpty) {
      await tester.tap(find.text('Aventureiro'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('logout')));
      await tester.pumpAndSettle();
    }
  }

  Future<void> openRegister(WidgetTester tester) async {
    await tester.tap(find.text('Novo por estas terras? Crie seu personagem'));
    await tester.pumpAndSettle();
  }

  Future<void> fillRegistration(
    WidgetTester tester, {
    required String address,
  }) async {
    await tester.enterText(
      find.byKey(const Key('register-name')),
      'Personagem UC12',
    );
    await tester.enterText(find.byKey(const Key('register-email')), address);
    await tester.enterText(
      find.byKey(const Key('register-password')),
      password,
    );
    await tester.enterText(
      find.byKey(const Key('register-confirmation')),
      password,
    );
  }

  Future<void> registerAccount(WidgetTester tester, String address) async {
    await openRegister(tester);
    await fillRegistration(tester, address: address);
    await tester.tap(find.byKey(const Key('register-submit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('login-email')), findsOneWidget);
  }

  Future<void> login(WidgetTester tester, String address, String secret) async {
    await tester.enterText(find.byKey(const Key('login-email')), address);
    await tester.enterText(find.byKey(const Key('login-password')), secret);
    await tester.ensureVisible(find.byKey(const Key('login-submit')));
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
  }

  testWidgets('UC12 CT-01 e CT-02: cadastra e valida e-mail inválido', (
    tester,
  ) async {
    final address = uniqueEmail();
    await launchSignedOut(tester);
    await openRegister(tester);
    await fillRegistration(tester, address: 'email-invalido');
    await tester.tap(find.byKey(const Key('register-submit')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Informe um e-mail válido.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('register-email')), address);
    await tester.tap(find.byKey(const Key('register-submit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('login-email')), findsOneWidget);
    expect(
      find.text('Personagem criado! Entre para continuar sua jornada.'),
      findsOneWidget,
    );
  });

  testWidgets('UC12 CT-03 e CT-04: login válido e senha incorreta', (
    tester,
  ) async {
    final address = uniqueEmail();
    await launchSignedOut(tester);
    await registerAccount(tester, address);

    await login(tester, address, 'senha-incorreta');
    expect(find.text('E-mail ou senha inválidos.'), findsOneWidget);
    expect(find.byKey(const Key('login-email')), findsOneWidget);

    await login(tester, address, password);
    expect(find.text('Quadro de missões'), findsOneWidget);
    await tester.tap(find.text('Aventureiro'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('logout')));
    await tester.pumpAndSettle();
  });

  testWidgets('UC12 CT-06 a CT-09: valida, edita, conclui e exclui tarefa', (
    tester,
  ) async {
    final address = uniqueEmail();
    await launchSignedOut(tester);
    await registerAccount(tester, address);
    await login(tester, address, password);

    await tester.tap(find.byKey(const Key('task-create')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('task-description')),
      'Descrição sem título',
    );
    await tester.ensureVisible(find.byKey(const Key('task-save')));
    await tester.tap(find.byKey(const Key('task-save')));
    await tester.pumpAndSettle();
    expect(find.textContaining('3 a 150 caracteres.'), findsOneWidget);

    // CT-05 está bloqueado na planilha; a tarefa válida abaixo é apenas a
    // pré-condição necessária para exercitar os casos CT-07 a CT-09.
    await tester.enterText(
      find.byKey(const Key('task-title')),
      'Missão UC12 - tarefa original',
    );
    await tester.enterText(
      find.byKey(const Key('task-description')),
      'Validar criação da tarefa',
    );
    await tester.ensureVisible(find.byKey(const Key('task-save')));
    await tester.tap(find.byKey(const Key('task-save')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('task-edit')));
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

    await tester.ensureVisible(find.byKey(const Key('task-complete')));
    await tester.tap(find.byKey(const Key('task-complete')));
    await tester.pumpAndSettle();
    expect(find.text('Concluída'), findsOneWidget);
    expect(find.byKey(const Key('task-complete')), findsNothing);

    await tester.ensureVisible(find.byKey(const Key('task-delete')));
    await tester.tap(find.byKey(const Key('task-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('delete-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Missão UC12 - tarefa editada'), findsNothing);
  });
}
