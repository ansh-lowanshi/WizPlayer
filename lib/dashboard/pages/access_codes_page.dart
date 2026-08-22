import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wiz_player/analytics/models/access_code_model.dart';
import 'package:wiz_player/analytics/providers/analytics_providers.dart';
import 'package:wiz_player/analytics/repository/analytics_repository.dart';
import 'package:wiz_player/core/config/theme/app_colors.dart';

class AccessCodesPage extends ConsumerStatefulWidget {
  const AccessCodesPage({super.key});

  @override
  ConsumerState<AccessCodesPage> createState() => _AccessCodesPageState();
}

class _AccessCodesPageState extends ConsumerState<AccessCodesPage> {
  final TextEditingController _labelCtrl = TextEditingController();
  bool _generating = false;
  String? _lastGenerated;

  @override
  void dispose() {
    _labelCtrl.dispose();
    super.dispose();
  }

  String _generateCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rand = Random.secure();
    return List.generate(8, (_) => chars[rand.nextInt(chars.length)]).join();
  }

  Future<void> _createCode() async {
    final code = _generateCode();
    final label = _labelCtrl.text.trim();
    setState(() => _generating = true);
    try {
      await AnalyticsRepository.instance.createAccessCode(
        code,
        label.isEmpty ? null : label,
      );
      setState(() {
        _lastGenerated = code;
        _labelCtrl.clear();
      });
    } finally {
      setState(() => _generating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final codesAsync = ref.watch(accessCodesProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ─── Header ──────────────────────────────────────────────────────
          const Text(
            'Access Codes',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w900,
              fontFamily: 'Bitter',
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Generate and share invite codes with your users',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.4),
              fontFamily: 'Bitter',
              fontSize: 13,
            ),
          ),

          const SizedBox(height: 24),

          // ─── Generate form ────────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: Colors.white.withValues(alpha: 0.04),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Generate New Code',
                  style: TextStyle(
                    color: Colors.white,
                    fontFamily: 'Bitter',
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _labelCtrl,
                  style: const TextStyle(color: Colors.white, fontFamily: 'Bitter'),
                  decoration: InputDecoration(
                    hintText: 'Label (optional) — e.g. "For Riya"',
                    hintStyle: TextStyle(
                      color: Colors.white.withValues(alpha: 0.3),
                      fontFamily: 'Bitter',
                    ),
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.06),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                          color: Colors.white.withValues(alpha: 0.1)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                          color: Colors.white.withValues(alpha: 0.1)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.primary),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _generating ? null : _createCode,
                    icon: _generating
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.add_rounded),
                    label: Text(
                      _generating ? 'Generating…' : 'Generate Code',
                      style: const TextStyle(fontFamily: 'Bitter'),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),

                // ─── Show last generated code ───────────────────────────────
                if (_lastGenerated != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: AppColors.primary.withValues(alpha: 0.1),
                      border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle_rounded,
                            color: AppColors.primary, size: 18),
                        const SizedBox(width: 10),
                        Text(
                          'Code created: ',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.6),
                            fontFamily: 'Bitter',
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          _lastGenerated!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontFamily: 'Bitter',
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 4,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.copy_rounded,
                              color: AppColors.primary, size: 18),
                          onPressed: () {
                            Clipboard.setData(
                                ClipboardData(text: _lastGenerated!));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Code copied to clipboard')),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 28),

          // ─── Codes table ──────────────────────────────────────────────────
          const Text(
            'All Codes',
            style: TextStyle(
              color: Colors.white,
              fontFamily: 'Bitter',
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 12),

          codesAsync.when(
            data: (codes) => _CodesTable(codes: codes),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) =>
                Text('$e', style: const TextStyle(color: AppColors.pink)),
          ),
        ],
      ),
    );
  }
}

class _CodesTable extends StatelessWidget {
  final List<AccessCodeModel> codes;
  const _CodesTable({required this.codes});

  @override
  Widget build(BuildContext context) {
    if (codes.isEmpty) {
      return Text(
        'No codes yet. Generate one above.',
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.3),
          fontFamily: 'Bitter',
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: Colors.white.withValues(alpha: 0.04),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        children: [
          // Header
          _TableRow(
            cells: const ['Code', 'Label', 'Status', 'Used At'],
            isHeader: true,
          ),
          const Divider(color: Colors.white12, height: 1),
          ...codes.map((c) => Column(
                children: [
                  _TableRow(
                    cells: [
                      c.code,
                      c.label ?? '—',
                      c.used ? '✓ Used' : '○ Available',
                      c.usedAt != null
                          ? _fmt(c.usedAt!)
                          : '—',
                    ],
                    isUsed: c.used,
                    codeId: c.code,
                  ),
                  if (codes.last != c)
                    const Divider(color: Colors.white12, height: 1),
                ],
              )),
        ],
      ),
    );
  }

  String _fmt(DateTime dt) {
    return '${dt.day}/${dt.month} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}

class _TableRow extends ConsumerWidget {
  final List<String> cells;
  final bool isHeader;
  final bool isUsed;
  final String? codeId;

  const _TableRow({
    required this.cells,
    this.isHeader = false,
    this.isUsed = false,
    this.codeId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
              child: _cell(cells[0],
                  mono: true, header: isHeader, used: isUsed)),
          Expanded(child: _cell(cells[1], header: isHeader)),
          SizedBox(
            width: 90,
            child: _cell(
              cells[2],
              header: isHeader,
              statusColor: isUsed ? Colors.grey : AppColors.primary,
            ),
          ),
          SizedBox(width: 100, child: _cell(cells[3], header: isHeader)),
          if (!isHeader && codeId != null)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.pink, size: 20),
              onPressed: () => _confirmDelete(context),
            )
          else
            const SizedBox(width: 40),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final delete = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.darkBackground,
        title: const Text('Delete Code', style: TextStyle(color: Colors.white, fontFamily: 'Bitter')),
        content: Text('Are you sure you want to delete the code "$codeId"?',
            style: const TextStyle(color: Colors.white70, fontFamily: 'Bitter')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.pink),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (delete == true && codeId != null && context.mounted) {
      try {
        await AnalyticsRepository.instance.deleteAccessCode(codeId!);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Code deleted successfully')),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to delete: $e\nCheck your Firebase Rules to ensure "delete" is allowed!'),
              backgroundColor: AppColors.pink,
              duration: const Duration(seconds: 5),
            ),
          );
        }
      }
    }
  }

  Widget _cell(String text,
      {bool mono = false,
      bool header = false,
      bool used = false,
      Color? statusColor}) {
    return Text(
      text,
      style: TextStyle(
        color: statusColor ??
            (header
                ? Colors.white.withValues(alpha: 0.4)
                : used
                    ? Colors.white.withValues(alpha: 0.35)
                    : Colors.white),
        fontFamily: 'Bitter',
        fontWeight: header ? FontWeight.w600 : FontWeight.w400,
        fontSize: header ? 11 : 13,
        letterSpacing: mono && !header ? 3 : 0,
      ),
    );
  }
}
