import 'package:filmcase/features/tv/tv_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'controller/cubit/family_cubit.dart';
import 'controller/cubit/family_state.dart';
import 'widgets/family_mobile_layout.dart';
import 'widgets/family_tv_layout.dart';

/// نمای صفحه کنترل والدین.
class FamilyView extends StatelessWidget {
  const FamilyView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FamilyCubit, FamilyState>(
      builder: (context, state) {
        if (TvDevice.active) return FamilyTvLayout(state: state);
        return FamilyMobileLayout(state: state);
      },
    );
  }
}
