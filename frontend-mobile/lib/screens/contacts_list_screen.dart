import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/contact.dart';
import '../services/api_service.dart';
import '../widgets/contact_card.dart';
import 'contact_detail_screen.dart';

class ContactsListScreen extends StatefulWidget {
  const ContactsListScreen({super.key});

  @override
  State<ContactsListScreen> createState() => _ContactsListScreenState();
}

class _ContactsListScreenState extends State<ContactsListScreen> {
  final _searchController = TextEditingController();
  Area? _selectedArea;
  List<Contact> _contacts = [];
  int _total = 0;
  bool _loading = false;
  bool _loadingMore = false;
  int _page = 1;
  final int _limit = 20;
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadContacts(reset: true);
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200 &&
        !_loadingMore &&
        _contacts.length < _total) {
      _loadContacts();
    }
  }

  Future<void> _loadContacts({bool reset = false}) async {
    if (reset) {
      _page = 1;
      setState(() => _loading = true);
    } else {
      setState(() => _loadingMore = true);
    }

    try {
      final api = context.read<ApiService>();
      final result = await api.getContacts(
        q: _searchController.text.trim(),
        area: _selectedArea,
        page: _page,
        limit: _limit,
      );

      setState(() {
        if (reset) {
          _contacts = result.data;
        } else {
          _contacts.addAll(result.data);
        }
        _total = result.total;
        _page++;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  void _onSearchChanged(String value) {
    Future.delayed(const Duration(milliseconds: 400), () {
      if (value == _searchController.text) {
        _loadContacts(reset: true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Contactos'),
        actions: [
          Text(
            '$_total registros',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: const InputDecoration(
                hintText: 'Buscar por nombre o número...',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                _FilterChip(
                  label: 'Todos',
                  selected: _selectedArea == null,
                  onTap: () {
                    setState(() => _selectedArea = null);
                    _loadContacts(reset: true);
                  },
                ),
                const SizedBox(width: 8),
                ...Area.values.map((area) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _FilterChip(
                        label: area.label,
                        selected: _selectedArea == area,
                        onTap: () {
                          setState(() => _selectedArea = area);
                          _loadContacts(reset: true);
                        },
                      ),
                    )),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _contacts.isEmpty
                    ? const _EmptyState()
                    : RefreshIndicator(
                        onRefresh: () => _loadContacts(reset: true),
                        child: ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.all(16),
                          itemCount: _contacts.length + (_loadingMore ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index == _contacts.length) {
                              return const Center(
                                  child: CircularProgressIndicator());
                            }
                            final contact = _contacts[index];
                            return ContactCard(
                              contact: contact,
                              onTap: () async {
                                final updated = await Navigator.push<bool>(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ContactDetailScreen(
                                      contact: contact,
                                    ),
                                  ),
                                );
                                if (updated == true) {
                                  _loadContacts(reset: true);
                                }
                              },
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.contacts, size: 64, color: Colors.grey),
          SizedBox(height: 16),
          Text('No hay contactos registrados',
              style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }
}
