import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_expence_tracker/data/models/app_user_model.dart';
import 'package:flutter_expence_tracker/core/widgets/app_widgets.dart';
import 'package:flutter_expence_tracker/providers/group_member_provider.dart';

class AddMemberScreen extends StatefulWidget {
  const AddMemberScreen({super.key});

  @override
  State<AddMemberScreen> createState() => _AddMemberScreenState();
}

class _AddMemberScreenState extends State<AddMemberScreen> {
  final _emailController = TextEditingController();
  AppUserModel? _found;
  bool _searched = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _search(GroupMemberProvider provider) async {
    final result = await provider.searchByEmail(_emailController.text);
    if (!mounted) return;
    setState(() {
      _found = result;
      _searched = true;
    });
  }

  Future<void> _add(GroupMemberProvider provider) async {
    if (_found == null) return;
    final success = await provider.addMember(_found!);
    if (!mounted) return;
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${_found!.displayName.isNotEmpty ? _found!.displayName : _found!.email} added')),
      );
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.errorMessage ?? 'Failed to add member')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GroupMemberProvider>();

    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Add Member')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Text(
            'Search for a registered user by their account email.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              labelText: 'Email',
              prefixIcon: Icon(Icons.email_outlined),
            ),
            onSubmitted: (_) => _search(provider),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: provider.isSearching ? null : () => _search(provider),
            icon: provider.isSearching
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.search_rounded),
            label: const Text('Search'),
          ),
          const SizedBox(height: 24),
          if (_searched)
            _found == null
                ? const Padding(
                    padding: EdgeInsets.only(top: 24),
                    child: EmptyState(
                      icon: Icons.person_search_rounded,
                      title: 'No user found',
                      message: 'No registered user matches that email.',
                    ),
                  )
                : Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundImage: _found!.photoUrl != null
                                ? NetworkImage(_found!.photoUrl!)
                                : null,
                            child: _found!.photoUrl == null
                                ? const Icon(Icons.person_rounded)
                                : null,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _found!.displayName.isNotEmpty
                                      ? _found!.displayName
                                      : _found!.email,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleMedium,
                                ),
                                Text(
                                  _found!.email,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(72, 42),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                              ),
                            ),
                            onPressed: provider.isAdding
                                ? null
                                : () => _add(provider),
                            child: provider.isAdding
                                ? const SizedBox(
                                    height: 18,
                                    width: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text('Add'),
                          ),
                        ],
                      ),
                    ),
                  ),
        ],
      ),
    );
  }
}
