import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/config/supabase_config.dart';
import '../../core/theme/app_theme.dart';
import 'login_page.dart';

class ProfilePage extends StatelessWidget {
  final int myPetsCount;
  final int favoriteCount;
  final String selectedCity;
  final VoidCallback onCityTap;
  final VoidCallback onAddListingTap;

  const ProfilePage({
    super.key,
    required this.myPetsCount,
    required this.favoriteCount,
    required this.selectedCity,
    required this.onCityTap,
    required this.onAddListingTap,
  });

  //dialog ketentuan aplikasi
  void _showPolicyDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Ketentuan & Kebijakan',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: const Text(
          'Aplikasi ini melarang keras adopsi maupun jual-beli satwa yang dilindungi undang-undang di Indonesia.\n\nPastikan hewan dalam kondisi sehat sebelum diserahkan.',
          style: TextStyle(
            fontSize: 13,
            height: 1.4,
            color: AppColors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  //buka halaman login
  Future<void> _openLogin(BuildContext context) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const LoginPage()),
    );
  }

  //proses keluar akun
  Future<void> _handleLogout(BuildContext context) async {
    await supabase.auth.signOut();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Berhasil keluar dari akun.'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    //pantau status login secara otomatis
    return StreamBuilder<AuthState>(
      stream: supabase.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final user = supabase.auth.currentUser;
        final isLoggedIn = user != null;
        final fullName = user?.userMetadata?['full_name'] as String?;
        final displayName = isLoggedIn
            ? (fullName != null && fullName.isNotEmpty ? fullName : 'Pengguna')
            : 'Pengguna Tamu';
        final subtitleText = isLoggedIn ? (user.email ?? selectedCity) : selectedCity;

        return Scaffold(
          //header
          appBar: AppBar(
            title: const Text(
              'Profil',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(height: 1, color: AppColors.border),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              //kartu akun
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    //avatar
                    const CircleAvatar(
                      radius: 26,
                      backgroundColor: AppColors.primarySoft,
                      child: Icon(
                        Icons.person_rounded,
                        size: 28,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 14),

                    //nama dan email atau kota
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitleText,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),

                    //tombol edit profil jika sudah login
                    if (isLoggedIn)
                      IconButton(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Fitur edit profil'),
                              duration: Duration(seconds: 1),
                            ),
                          );
                        },
                        icon: const Icon(
                          Icons.edit_outlined,
                          size: 20,
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              //statistik ringkas
              Row(
                children: [
                  //listing saya
                  Expanded(
                    child: _buildStatCard(
                      label: 'Listing Saya',
                      value: '$myPetsCount',
                    ),
                  ),
                  const SizedBox(width: 12),

                  //favorit
                  Expanded(
                    child: _buildStatCard(
                      label: 'Favorit',
                      value: '$favoriteCount',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              //menu pengaturan
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    //menu listing saya
                    ListTile(
                      leading: const Icon(Icons.pets_rounded, color: AppColors.primary),
                      title: const Text(
                        'Listing Saya',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                      ),
                      subtitle: Text(
                        myPetsCount == 0
                            ? 'Belum ada hewan diposting'
                            : '$myPetsCount hewan aktif',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: onAddListingTap,
                    ),
                    const Divider(height: 1, color: AppColors.border),

                    //menu wilayah pencarian
                    ListTile(
                      leading: const Icon(
                        Icons.location_on_outlined,
                        color: AppColors.primary,
                      ),
                      title: const Text(
                        'Wilayah Pencarian',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                      ),
                      subtitle: Text(
                        selectedCity,
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: onCityTap,
                    ),
                    const Divider(height: 1, color: AppColors.border),

                    //menu ketentuan
                    ListTile(
                      leading: const Icon(
                        Icons.shield_outlined,
                        color: AppColors.primary,
                      ),
                      title: const Text(
                        'Ketentuan & Kebijakan',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _showPolicyDialog(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              //tombol masuk atau keluar akun
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  onPressed: () =>
                      isLoggedIn ? _handleLogout(context) : _openLogin(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor:
                        isLoggedIn ? AppColors.accent : AppColors.primary,
                    side: BorderSide(
                      color: isLoggedIn ? AppColors.accent : AppColors.primary,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    isLoggedIn ? 'Keluar' : 'Masuk ke Akun',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  //widget kotak angka statistik
  Widget _buildStatCard({required String label, required String value}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}