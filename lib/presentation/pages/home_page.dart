import 'package:flutter/material.dart';
import '../../core/config/supabase_config.dart';
import '../../core/theme/app_theme.dart';
import '../widgets/category_filter_bar.dart';
import '../widgets/pet_card.dart';
import 'create_listing_page.dart';
import 'favorite_page.dart';
import 'login_page.dart';
import 'messages_page.dart';
import 'pet_detail_page.dart';
import 'profile_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<PetListing> _pets = [];
  bool _isLoadingPets = true;

  String _selectedCity = 'Semua Kota';
  String _selectedCategory = 'Semua';
  String _selectedListingType = 'Semua';
  String _searchQuery = '';
  int _currentNavIndex = 0;

  final List<String> _cities = [
    'Semua Kota',
    'Bandung',
    'Cimahi',
    'Jakarta',
    'Yogyakarta',
    'Surabaya',
  ];

  @override
  void initState() {
    super.initState();
    _fetchPets();
  }

  //ambil data hewan dari tabel pets di supabase
  Future<void> _fetchPets() async {
    setState(() => _isLoadingPets = true);
    try {
      final response = await supabase
          .from('pets')
          .select()
          .order('created_at', ascending: false);

      final loadedPets = (response as List)
          .map((row) => PetListing.fromMap(row as Map<String, dynamic>))
          .toList();

      if (!mounted) return;
      setState(() {
        _pets = loadedPets;
      });
    } catch (_) {
      //abaikan jika tabel belum siap
    } finally {
      if (mounted) {
        setState(() => _isLoadingPets = false);
      }
    }
  }

  //hitung filter aktif
  int get _activeFilterCount => _selectedListingType != 'Semua' ? 1 : 0;

  //filter list hewan
  List<PetListing> get _filteredPets {
    const mainCategories = ['kucing', 'anjing', 'kelinci', 'burung', 'reptil'];

    return _pets.where((pet) {
      final matchesCity = _selectedCity == 'Semua Kota' ||
          pet.location.toLowerCase().contains(_selectedCity.toLowerCase());

      bool matchesCategory;
      if (_selectedCategory == 'Semua') {
        matchesCategory = true;
      } else if (_selectedCategory == 'Lainnya') {
        matchesCategory = !mainCategories.contains(pet.species.toLowerCase());
      } else {
        matchesCategory =
            pet.species.toLowerCase() == _selectedCategory.toLowerCase();
      }

      final matchesType = _selectedListingType == 'Semua' ||
          pet.listingType == _selectedListingType;

      final matchesQuery = _searchQuery.isEmpty ||
          pet.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          pet.species.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          pet.breed.toLowerCase().contains(_searchQuery.toLowerCase());

      return matchesCity && matchesCategory && matchesType && matchesQuery;
    }).toList();
  }

  //pilih kota
  void _openCitySelector() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Pilih Wilayah',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                ..._cities.map(
                  (city) => ListTile(
                    title: Text(city),
                    trailing: _selectedCity == city
                        ? const Icon(Icons.check_rounded, color: AppColors.primary)
                        : null,
                    onTap: () {
                      setState(() => _selectedCity = city);
                      Navigator.pop(context);
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  //filter tujuan listing
  void _openFilterSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Filter Pencarian',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                        ),
                        TextButton(
                          onPressed: () {
                            setModalState(() => _selectedListingType = 'Semua');
                            setState(() {});
                          },
                          child: const Text('Reset'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Tujuan Listing',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: ['Semua', 'Adopsi', 'Rehoming', 'Breeder'].map((type) {
                        final selected = _selectedListingType == type;
                        return ChoiceChip(
                          label: Text(type),
                          selected: selected,
                          showCheckmark: false,
                          selectedColor: AppColors.primarySoft,
                          labelStyle: TextStyle(
                            color: selected ? AppColors.primary : AppColors.textPrimary,
                            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                          ),
                          onSelected: (_) {
                            setModalState(() => _selectedListingType = type);
                            setState(() {});
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => Navigator.pop(context),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Terapkan Filter'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  //buka halaman pasang hewan
  Future<void> _onCreateListingPressed() async {
    if (supabase.auth.currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Masuk dulu untuk pasang hewan.'),
          duration: Duration(seconds: 2),
        ),
      );

      final loggedIn = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (context) => const LoginPage()),
      );

      if (loggedIn != true || !mounted) return;
      setState(() {});
    }

    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => const CreateListingPage(),
      ),
    );

    if (created == true) {
      await _fetchPets();
      if (!mounted) return;
      setState(() => _currentNavIndex = 0);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Listing berhasil ditayangkan!')),
      );
    }
  }

  //tampilan tab jelajah
  Widget _buildExploreTab() {
    final visiblePets = _filteredPets;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _fetchPets,
        color: AppColors.primary,
        child: CustomScrollView(
          slivers: [
            //header lokasi
            SliverAppBar(
              floating: true,
              titleSpacing: 20,
              title: InkWell(
                onTap: _openCitySelector,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _selectedCity,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            //search bar dan filter
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        onChanged: (value) => setState(() => _searchQuery = value),
                        decoration: const InputDecoration(
                          hintText: 'Cari jenis, ras, atau nama hewan...',
                          hintStyle: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Badge(
                      isLabelVisible: _activeFilterCount > 0,
                      label: Text('$_activeFilterCount'),
                      backgroundColor: AppColors.accent,
                      child: InkWell(
                        onTap: _openFilterSheet,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          height: 50,
                          width: 50,
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: const Icon(
                            Icons.tune_rounded,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            //kategori hewan
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: CategoryFilterBar(
                  selectedCategory: _selectedCategory,
                  onCategoryChanged: (val) => setState(() => _selectedCategory = val),
                ),
              ),
            ),

            //loading, empty state, atau grid katalog
            if (_isLoadingPets)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            else if (visiblePets.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: const BoxDecoration(
                          color: AppColors.surfaceVariant,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.pets_rounded,
                          size: 40,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Belum ada hewan tersedia',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Data akan muncul di sini setelah ada pemilik yang memposting.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 20),
                      OutlinedButton.icon(
                        onPressed: _onCreateListingPressed,
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Pasang Hewan Pertama'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.primary),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              //grid katalog hewan
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 88),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 230,
                    mainAxisExtent: 260,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final pet = visiblePets[index];
                      return PetCard(
                        pet: pet,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => PetDetailPage(pet: pet),
                            ),
                          );
                        },
                      );
                    },
                    childCount: visiblePets.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = supabase.auth.currentUser?.id;
    final myPetsCount = currentUserId == null
        ? 0
        : _pets.where((p) => p.ownerId == currentUserId).length;

    return Scaffold(
      //isi halaman sesuai tab aktif
      body: IndexedStack(
        index: _currentNavIndex,
        children: [
          _buildExploreTab(),
          FavoritePage(
            favoritePets: const [],
            onExploreTap: () => setState(() => _currentNavIndex = 0),
          ),
          MessagesPage(
            onExploreTap: () => setState(() => _currentNavIndex = 0),
          ),
          ProfilePage(
            myPetsCount: myPetsCount,
            favoriteCount: 0,
            selectedCity: _selectedCity,
            onCityTap: _openCitySelector,
            onAddListingTap: _onCreateListingPressed,
          ),
        ],
      ),

      //tombol pasang (khusus di tab jelajah)
      floatingActionButton: _currentNavIndex == 0
          ? FloatingActionButton.extended(
              onPressed: _onCreateListingPressed,
              backgroundColor: AppColors.accent,
              foregroundColor: Colors.white,
              elevation: 2,
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Pasang',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            )
          : null,

      //navigasi bawah
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentNavIndex,
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.primarySoft,
        onDestinationSelected: (index) => setState(() => _currentNavIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore_rounded, color: AppColors.primary),
            label: 'Jelajah',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_outline_rounded),
            selectedIcon: Icon(Icons.favorite_rounded, color: AppColors.primary),
            label: 'Favorit',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline_rounded),
            selectedIcon: Icon(Icons.chat_bubble_rounded, color: AppColors.primary),
            label: 'Pesan',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded, color: AppColors.primary),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}