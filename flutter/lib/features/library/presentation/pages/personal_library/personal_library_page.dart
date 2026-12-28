import 'package:filmcase/core/di/injection_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'controller/cubit/personal_library_cubit.dart';
import 'personal_library_view.dart';

/// پوسته صفحه کتابخانه شخصی.
class PersonalLibraryPage extends StatelessWidget {
  const PersonalLibraryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<PersonalLibraryCubit>()..load(),
      child: const PersonalLibraryView(),
    );
  }
}
