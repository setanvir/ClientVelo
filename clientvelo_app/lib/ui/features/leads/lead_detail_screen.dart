import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../data/models/lead_model.dart';
import '../../../data/models/mock_data.dart';
import '../../core/app_theme.dart';
import '../../core/widgets/lead_status_chip.dart';
import '../shell/app_view_model.dart';
import 'leads_view_model.dart';

/// Full CRUD Lead Create / Detail / Edit / Delete screen navigated via Navigator.push.
class LeadDetailScreen extends StatefulWidget {
  final Lead? existingLead;

  const LeadDetailScreen({super.key, this.existingLead});

  @override
  State<LeadDetailScreen> createState() => _LeadDetailScreenState();
}

class _LeadDetailScreenState extends State<LeadDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _websiteCtrl;
  late String _category;
  late Future<String> _auditPreviewFuture;
  bool _saving = false;

  static final _emailRegex = RegExp(r'^[\w\.\-]+@[\w\.\-]+\.\w{2,}$');
  static final _urlRegex = RegExp(r'^https?:\/\/[^\s]+$');

  bool get _isEditing => widget.existingLead != null;

  @override
  void initState() {
    super.initState();
    final l = widget.existingLead;
    _nameCtrl = TextEditingController(text: l?.businessName ?? '');
    _cityCtrl = TextEditingController(text: l?.city ?? 'Miami');
    _emailCtrl = TextEditingController(text: l?.email ?? '');
    _phoneCtrl = TextEditingController(text: l?.phone ?? '');
    _websiteCtrl = TextEditingController(text: l?.website ?? '');
    _category = (l != null && kSupportedNiches.contains(l.category))
        ? l.category
        : kSupportedNiches.first;
    _auditPreviewFuture = _loadAuditSummary();
  }

  Future<String> _loadAuditSummary() async {
    await Future<void>.delayed(const Duration(milliseconds: 180));
    final l = widget.existingLead;
    if (l == null) return 'New prospect ready for enrichment & validation.';
    return l.primaryIssue != null
        ? 'Primary Issue Detected: ${l.primaryIssue}'
        : 'Pending mobile audit — ready for outreach pipeline.';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _cityCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _websiteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final vm = context.read<LeadsViewModel>();
    final appVm = context.read<AppViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Lead Details & Edit' : 'Add New Lead'),
        actions: [
          if (_isEditing)
            IconButton(
              tooltip: 'Delete Lead',
              icon: const Icon(Icons.delete_outline_rounded,
                  color: AppColors.error),
              onPressed: () => _confirmDelete(context, vm),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: isDark ? AppColors.darkBorder : AppColors.border,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_isEditing) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              widget.existingLead!.businessName,
                              style: GoogleFonts.inter(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            LeadStatusChip(status: widget.existingLead!.status),
                          ],
                        ),
                        const SizedBox(height: 10),
                        FutureBuilder<String>(
                          future: _auditPreviewFuture,
                          builder: (context, snapshot) {
                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const LinearProgressIndicator(minHeight: 2);
                            }
                            return Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.accentTeal
                                    .withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                snapshot.data ?? '',
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 16),
                      ],
                      TextFormField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Business Name *',
                          hintText: 'e.g. Bright Smile Dental',
                        ),
                        validator: (v) {
                          if (v == null || v.trim().length < 2) {
                            return 'Business name must be at least 2 characters';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _category,
                        decoration: const InputDecoration(labelText: 'Niche'),
                        items: kSupportedNiches
                            .map((n) =>
                                DropdownMenuItem(value: n, child: Text(n)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _category = v);
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _cityCtrl,
                        decoration: const InputDecoration(
                          labelText: 'City / Location *',
                          hintText: 'e.g. Miami, FL',
                        ),
                        validator: (v) {
                          if (v == null || v.trim().length < 2) {
                            return 'Enter a valid city/location';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email Address',
                          hintText: 'contact@business.com',
                        ),
                        validator: (v) {
                          final val = v?.trim() ?? '';
                          if (val.isNotEmpty && !_emailRegex.hasMatch(val)) {
                            return 'Enter a valid email address';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Phone Number',
                          hintText: '+1 305 555 0199',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _websiteCtrl,
                        keyboardType: TextInputType.url,
                        decoration: const InputDecoration(
                          labelText: 'Website URL',
                          hintText: 'https://business.com',
                        ),
                        validator: (v) {
                          final val = v?.trim() ?? '';
                          if (val.isNotEmpty && !_urlRegex.hasMatch(val)) {
                            return 'URL must start with http:// or https://';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          if (_isEditing) ...[
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () async {
                                  final lead = widget.existingLead!;
                                  await vm.markAsReplied(lead.id);
                                  await appVm.triggerSimulatedReply(
                                    businessName: lead.businessName,
                                    email: lead.email ?? 'contact@lead.com',
                                  );
                                  if (!context.mounted) return;
                                  Navigator.of(context).pop();
                                },
                                icon: const Icon(Icons.reply_rounded, size: 18),
                                label: const Text('Mark Replied'),
                              ),
                            ),
                            const SizedBox(width: 12),
                          ],
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed:
                                  _saving ? null : () => _saveLead(context, vm),
                              icon: const Icon(Icons.save_rounded, size: 18),
                              label: Text(
                                _saving
                                    ? 'Saving...'
                                    : (_isEditing
                                        ? 'Save Changes'
                                        : 'Create Lead'),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _saveLead(BuildContext context, LeadsViewModel vm) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final email = _emailCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();
    final website = _websiteCtrl.text.trim();

    if (_isEditing) {
      final updated = widget.existingLead!.copyWith(
        businessName: _nameCtrl.text.trim(),
        category: _category,
        city: _cityCtrl.text.trim(),
        email: email.isEmpty ? null : email,
        phone: phone.isEmpty ? null : phone,
        website: website.isEmpty ? null : website,
      );
      await vm.updateLead(updated);
    } else {
      final created = Lead(
        id: 'lead_${DateTime.now().microsecondsSinceEpoch}',
        businessName: _nameCtrl.text.trim(),
        category: _category,
        city: _cityCtrl.text.trim(),
        email: email.isEmpty ? null : email,
        phone: phone.isEmpty ? null : phone,
        website: website.isEmpty ? null : website,
        status: LeadStatus.discovered,
        createdAt: DateTime.now(),
        qualificationScore: 80,
      );
      await vm.createLead(created);
    }

    if (!context.mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_isEditing ? 'Lead updated!' : 'New lead created!'),
        behavior: SnackBarBehavior.floating,
      ),
    );
    Navigator.of(context).pop();
  }

  Future<void> _confirmDelete(BuildContext context, LeadsViewModel vm) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Lead?'),
        content: Text(
          'Remove "${widget.existingLead!.businessName}" from your lead list?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await vm.deleteLead(widget.existingLead!.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Lead deleted'),
        behavior: SnackBarBehavior.floating,
      ),
    );
    Navigator.of(context).pop();
  }
}
