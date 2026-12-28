import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'controller/cubit/history_cubit.dart';
import 'controller/cubit/history_state.dart';
import 'widgets/history_filter_chips.dart';
import 'widgets/history_list.dart';

/// نمای صفحه تاریخچه تماشا.
class HistoryView extends StatelessWidget {
  const HistoryView({super.key});

  Future<void> _confirmClear(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تاریخچه پاک شود؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('انصراف'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('پاک کردن'),
          ),
        ],
      ),
    );
    if (yes == true && context.mounted) {
      await context.read<HistoryCubit>().clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<HistoryCubit>();
    return BlocBuilder<HistoryCubit, HistoryState>(
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('تاریخچه تماشا'),
            actions: [
              IconButton(
                tooltip: 'پاک کردن تاریخچه',
                icon: const Icon(Icons.delete_sweep_outlined),
                onPressed: () => _confirmClear(context),
              ),
            ],
          ),
          body: Column(children: [
            HistoryFilterChips(
              unfinished: state.unfinished,
              onFilterSelected: cubit.selectFilter,
            ),
            Expanded(
              child: HistoryList(
                entries: state.visibleEntries,
                onRemove: cubit.remove,
              ),
            ),
          ]),
        );
      },
    );
  }
}
