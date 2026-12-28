import 'package:filmcase/features/support/domain/entities/support_ticket_summary.dart';
import 'package:filmcase/features/support/domain/repository/support_repository.dart';
import 'package:filmcase/features/support/domain/usecases/is_support_logged_in_usecase.dart';
import 'package:filmcase/features/support/domain/usecases/load_support_tickets_usecase.dart';
import 'package:filmcase/features/support/presentation/pages/support/controller/cubit/support_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockSupportRepository extends Mock implements SupportRepository {}

void main() {
  late MockSupportRepository repository;
  late SupportCubit cubit;

  setUp(() {
    repository = MockSupportRepository();
    cubit = SupportCubit(
      IsSupportLoggedInUseCase(repository),
      LoadSupportTicketsUseCase(repository),
    );
  });

  tearDown(() async {
    await cubit.close();
  });

  test('guest sees no tickets and is not logged in', () async {
    when(() => repository.isLoggedIn()).thenAnswer((_) async => false);

    await cubit.load();

    expect(cubit.state.loading, isFalse);
    expect(cubit.state.loggedIn, isFalse);
    expect(cubit.state.tickets, isEmpty);
    verifyNever(() => repository.loadTickets());
  });

  test('logged in user sees loaded tickets', () async {
    when(() => repository.isLoggedIn()).thenAnswer((_) async => true);
    when(() => repository.loadTickets()).thenAnswer(
      (_) async => const [
        SupportTicketSummary(id: 1, subject: 'پخش', categoryLabel: 'مشکل پخش', statusLabel: 'باز'),
      ],
    );

    await cubit.load();

    expect(cubit.state.loggedIn, isTrue);
    expect(cubit.state.tickets, hasLength(1));
    expect(cubit.state.tickets.first.subject, 'پخش');
    expect(cubit.state.error, isNull);
  });

  test('load error is shown without the exception prefix', () async {
    when(() => repository.isLoggedIn()).thenThrow(Exception('شبکه قطع است'));

    await cubit.load();

    expect(cubit.state.loading, isFalse);
    expect(cubit.state.error, 'شبکه قطع است');
  });
}
