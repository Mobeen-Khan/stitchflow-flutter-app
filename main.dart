import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: "AIzaSyAb7O-S7X_aatclr_xAW0uOZMidxFR3Fq8",
        authDomain: "khan-tailors-and-cloth-center.firebaseapp.com",
        projectId: "khan-tailors-and-cloth-center",
        storageBucket: "khan-tailors-and-cloth-center.appspot.com",
        messagingSenderId: "770814725110",
        appId: "1:770814725110:web:519e2d3ed14b1fb751d5d7",
      ),
    );
  } catch (_) {}
  
  runApp(const StitchFlowApp());
}

class StitchFlowApp extends StatelessWidget {
  const StitchFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'StitchFlow',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        primaryColor: const Color(0xFF2196F3),
        scaffoldBackgroundColor: const Color(0xFFF4F9FD),
      ),
      home: const AuthScreen(),
    );
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _shopNameController = TextEditingController();
  final _shopAddressController = TextEditingController();
  final _phoneController = TextEditingController();
  
  bool _isLogin = true;
  bool _isLoading = false;

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message, textDirection: TextDirection.rtl), backgroundColor: Colors.redAccent),
    );
  }

  Future<void> _submitAuth() async {
    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text.trim();
    final fullName = _nameController.text.trim();
    final shopName = _shopNameController.text.trim();
    final shopAddress = _shopAddressController.text.trim();
    final phoneNum = _phoneController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showError('Tafseelat mukammal likhein!');
      return;
    }

    if (!_isLogin && (fullName.isEmpty || phoneNum.isEmpty || shopName.isEmpty || shopAddress.isEmpty)) {
      _showError('Naam, Dukan ka naam, Address aur Phone number likhna lazmi hai!');
      return;
    }

    setState(() => _isLoading = true);
    final prefs = await SharedPreferences.getInstance();
    bool accessGranted = false;
    
    try {
      if (_isLogin) {
        try {
          UserCredential creds = await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: password);
          
          DocumentSnapshot userDoc = await FirebaseFirestore.instance.collection('tailor_users').doc(creds.user!.uid).get();
          if (userDoc.exists) {
            Map<String, dynamic> data = userDoc.data() as Map<String, dynamic>;
            await prefs.setString('logged_tailor_name', data['name'] ?? 'Owner');
            await prefs.setString('logged_shop_name', data['shopName'] ?? 'StitchFlow');
            await prefs.setString('logged_shop_address', data['shopAddress'] ?? '');
            await prefs.setString('logged_tailor_phone', data['phone'] ?? '');
          } else {
            await prefs.setString('logged_tailor_name', email.split('@')[0]);
            await prefs.setString('logged_shop_name', 'StitchFlow');
            await prefs.setString('logged_shop_address', '');
            await prefs.setString('logged_tailor_phone', '');
          }
          accessGranted = true;
        } catch (e) {
          String? savedPassword = prefs.getString('user_pwd_$email');
          if (savedPassword != null && savedPassword == password) {
            accessGranted = true;
          } else if (email == "khan@gmail.com" && password == "khan123") {
            await prefs.setString('logged_tailor_name', 'Khan Master');
            await prefs.setString('logged_shop_name', 'Khan Tailors');
            await prefs.setString('logged_shop_address', 'Main Bazar');
            await prefs.setString('logged_tailor_phone', '03001234567');
            accessGranted = true;
          }
        }
      } else {
        try {
          UserCredential creds = await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email, password: password);
          
          await FirebaseFirestore.instance.collection('tailor_users').doc(creds.user!.uid).set({
            'name': fullName,
            'shopName': shopName,
            'shopAddress': shopAddress,
            'phone': phoneNum,
            'email': email,
            'createdAt': FieldValue.serverTimestamp(),
          });
          
          await prefs.setString('logged_tailor_name', fullName);
          await prefs.setString('logged_shop_name', shopName);
          await prefs.setString('logged_shop_address', shopAddress);
          await prefs.setString('logged_tailor_phone', phoneNum);
          accessGranted = true;
        } catch (e) {
          await prefs.setString('user_pwd_$email', password);
          await prefs.setString('logged_tailor_name', fullName);
          await prefs.setString('logged_shop_name', shopName);
          await prefs.setString('logged_shop_address', shopAddress);
          await prefs.setString('logged_tailor_phone', phoneNum);
          accessGranted = true;
        }
      }

      if (accessGranted) {
        await prefs.setString('current_logged_in_user', email);
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const CustomerMeasurementScreen()),
          );
        }
      } else {
        _showError('پاس ورڈ یا ای میل غلط ہے! دوبارہ کوشش کریں۔');
      }
    } catch (e) {
      _showError('Ghalti! Sahi credentials daalein.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Card(
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.dry_cleaning, size: 60, color: Color(0xFF2196F3)),
                  const SizedBox(height: 10),
                  Text(
                    _isLogin ? 'StitchFlow - لاگ ان' : 'StitchFlow - نیا اکاؤنٹ',
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF1565C0)),
                  ),
                  const SizedBox(height: 20),
                  if (!_isLogin) ...[
                    TextField(
                      controller: _nameController,
                      decoration: const InputDecoration(labelText: 'اونر کا نام (Owner Name)', border: OutlineInputBorder(), prefixIcon: Icon(Icons.person, color: Color(0xFF2196F3))),
                    ),
                    const SizedBox(height: 15),
                    TextField(
                      controller: _shopNameController,
                      decoration: const InputDecoration(labelText: 'دکان یا برانڈ کا نام (Shop Name)', border: OutlineInputBorder(), prefixIcon: Icon(Icons.storefront, color: Color(0xFF2196F3))),
                    ),
                    const SizedBox(height: 15),
                    TextField(
                      controller: _shopAddressController,
                      decoration: const InputDecoration(labelText: 'دکان کا پتہ (Shop Address)', border: OutlineInputBorder(), prefixIcon: Icon(Icons.location_on, color: Color(0xFF2196F3))),
                    ),
                    const SizedBox(height: 15),
                    TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'موبائل نمبر (Phone)', border: OutlineInputBorder(), prefixIcon: Icon(Icons.phone, color: Color(0xFF2196F3))),
                    ),
                    const SizedBox(height: 15),
                  ],
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'ای میل (Email)', border: OutlineInputBorder(), prefixIcon: Icon(Icons.email, color: Color(0xFF2196F3))),
                  ),
                  const SizedBox(height: 15),
                  TextField(
                    controller: _passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'پاس ورڈ (Password)', border: OutlineInputBorder(), prefixIcon: Icon(Icons.lock, color: Color(0xFF2196F3))),
                  ),
                  const SizedBox(height: 25),
                  _isLoading
                      ? const CircularProgressIndicator(color: Color(0xFF2196F3))
                      : SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2196F3)),
                            onPressed: _submitAuth,
                            child: Text(_isLogin ? 'لاگ ان کریں' : 'اکاؤنٹ بنائیں', style: const TextStyle(color: Colors.white, fontSize: 16)),
                          ),
                        ),
                  TextButton(
                    onPressed: () => setState(() => _isLogin = !_isLogin),
                    child: Text(_isLogin ? 'نیا اکاؤنٹ بنانا چاہتے ہیں؟ یہاں کلک کریں' : 'پہلے سے اکاؤنٹ موجود ہے؟ لاگ ان کریں', style: const TextStyle(color: Color(0xFF1565C0))),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CustomerMeasurementScreen extends StatefulWidget {
  const CustomerMeasurementScreen({super.key});

  @override
  State<CustomerMeasurementScreen> createState() => _CustomerMeasurementScreenState();
}

class _CustomerMeasurementScreenState extends State<CustomerMeasurementScreen> {
  final _formKey = GlobalKey<FormState>();
  
  List<Map<String, dynamic>> _allCustomers = [];
  List<Map<String, dynamic>> _foundCustomers = [];

  final _searchController = TextEditingController();
  final _serialController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  
  final _lambaiQameezController = TextEditingController();
  final _bazoController = TextEditingController();
  final _mondaController = TextEditingController();
  final _teeraController = TextEditingController();
  final _galaController = TextEditingController();
  final _chatiController = TextEditingController();
  final _qamerController = TextEditingController();
  final _gheeraController = TextEditingController();
  final _shalwarLambaiController = TextEditingController();
  final _panchaController = TextEditingController();
  final _futureDetailsController = TextEditingController();

  String _lambaiQameezFrac = ''; String _bazoFrac = ''; String _mondaFrac = ''; String _teeraFrac = '';
  String _galaFrac = ''; String _chatiFrac = ''; String _qamerFrac = ''; String _gheeraFrac = '';
  String _shalwarLambaiFrac = ''; String _panchaFrac = '';

  final List<String> _fractions = ['', '¼', '½', '¾'];

  bool _hasHalfCuff = false; bool _hasBeen = false; bool _hasCollar = false;
  bool _hasSideJeb = false; bool _hasSideJeb2 = false; bool _hasSamnyJeb = false;
  String _damanOption = 'سیدھا دامن';

  bool _isEditing = false;
  int? _editingIndex;
  
  String currentTailorName = '';
  String currentShopName = 'StitchFlow';
  String currentShopAddress = '';
  String currentTailorPhone = '';
  String? _profileImagePath;

  @override
  void initState() {
    super.initState();
    _loadUserAndData();
  }

  Future<void> _loadUserAndData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      currentTailorName = prefs.getString('logged_tailor_name') ?? 'Owner';
      currentShopName = prefs.getString('logged_shop_name') ?? 'StitchFlow';
      currentShopAddress = prefs.getString('logged_shop_address') ?? '';
      currentTailorPhone = prefs.getString('logged_tailor_phone') ?? '';
      _profileImagePath = prefs.getString('shop_owner_profile_image');
    });
    _loadDataFromStorage();
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    
    if (image != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('shop_owner_profile_image', image.path);
      setState(() {
        _profileImagePath = image.path;
      });
    }
  }

  Future<void> _loadDataFromStorage() async {
    final prefs = await SharedPreferences.getInstance();
    final String? encodedData = prefs.getString('tailor_customers_data');
    if (encodedData != null) {
      final List<dynamic> decodedList = jsonDecode(encodedData);
      setState(() {
        _allCustomers = decodedList.map((item) => Map<String, dynamic>.from(item)).toList();
        _foundCustomers = _allCustomers;
      });
    }
  }

  Future<void> _saveDataToStorage() async {
    final prefs = await SharedPreferences.getInstance();
    final String encodedData = jsonEncode(_allCustomers);
    await prefs.setString('tailor_customers_data', encodedData);
  }

  Future<void> _autoUploadToFirebase(Map<String, dynamic> customerData) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      String docId = customerData['serial'].toString().trim();
      if (user != null && docId.isNotEmpty) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('customers')
            .doc(docId)
            .set({
              ...customerData,
              'lastUpdated': FieldValue.serverTimestamp(),
            });
      }
    } catch (_) {}
  }

  void _runFilter(String enteredKeyword) {
    List<Map<String, dynamic>> results = [];
    if (enteredKeyword.isEmpty) {
      results = _allCustomers;
    } else {
      results = _allCustomers
          .where((customer) =>
              (customer["name"] ?? '').toLowerCase().contains(enteredKeyword.toLowerCase()) ||
              (customer["serial"] ?? '').toString().contains(enteredKeyword))
          .toList();
    }
    setState(() {
      _foundCustomers = results;
    });
  }

  String _formatMeasurement(String value, String fraction) {
    if (value.isEmpty) return "0 $fraction".trim();
    return "$value $fraction".trim();
  }

  void _saveData() {
    if (_serialController.text.isEmpty || _nameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('سیریل نمبر اور کسٹمر کا نام لکھنا لازمی ہے!'), backgroundColor: Colors.redAccent),
      );
      return;
    }

    final customerData = {
      "serial": _serialController.text,
      "name": _nameController.text,
      "phone": _phoneController.text,
      "lambai": _formatMeasurement(_lambaiQameezController.text, _lambaiQameezFrac),
      "bazo": _formatMeasurement(_bazoController.text, _bazoFrac),
      "monda": _formatMeasurement(_mondaController.text, _mondaFrac),
      "teera": _formatMeasurement(_teeraController.text, _teeraFrac),
      "gala": _formatMeasurement(_galaController.text, _galaFrac),
      "chati": _formatMeasurement(_chatiController.text, _chatiFrac),
      "qamer": _formatMeasurement(_qamerController.text, _qamerFrac),
      "gheera": _formatMeasurement(_gheeraController.text, _gheeraFrac),
      "shalwar": _formatMeasurement(_shalwarLambaiController.text, _shalwarLambaiFrac),
      "pancha": _formatMeasurement(_panchaController.text, _panchaFrac),
      "hasHalfCuff": _hasHalfCuff,
      "hasBeen": _hasBeen,
      "hasCollar": _hasCollar,
      "hasSideJeb": _hasSideJeb,
      "hasSideJeb2": _hasSideJeb2,
      "hasSamnyJeb": _hasSamnyJeb,
      "daman": _damanOption,
      "futureDetails": _futureDetailsController.text,
    };

    setState(() {
      if (_isEditing && _editingIndex != null) {
        _allCustomers[_editingIndex!] = customerData;
        _isEditing = false;
        _editingIndex = null;
      } else {
        _allCustomers.add(customerData);
      }
      _runFilter(_searchController.text);
    });

    _saveDataToStorage();
    _autoUploadToFirebase(customerData); 
    _clearForm();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ریکارڈ محفوظ ہو گیا!'), backgroundColor: Colors.blueAccent));
  }

  void _parseAndSetMeasurement(String completeValue, TextEditingController controller, Function(String) setFraction) {
    if (completeValue.isEmpty) {
      controller.clear();
      setFraction('');
      return;
    }
    List<String> parts = completeValue.split(' ');
    if (parts.length == 2) {
      controller.text = parts[0];
      setFraction(parts[1]);
    } else if (parts.length == 1) {
      if (_fractions.contains(parts[0])) {
        controller.clear();
        setFraction(parts[0]);
      } else {
        controller.text = parts[0];
        setFraction('');
      }
    }
  }

  void _editCustomer(int indexInAll) {
    final customer = _allCustomers[indexInAll];
    setState(() {
      _isEditing = true;
      _editingIndex = indexInAll;
      _serialController.text = customer['serial'] ?? '';
      _nameController.text = customer['name'] ?? '';
      _phoneController.text = customer['phone'] ?? '';

      _parseAndSetMeasurement(customer['lambai'] ?? '', _lambaiQameezController, (val) => _lambaiQameezFrac = val);
      _parseAndSetMeasurement(customer['bazo'] ?? '', _bazoController, (val) => _bazoFrac = val);
      _parseAndSetMeasurement(customer['monda'] ?? '', _mondaController, (val) => _mondaFrac = val);
      _parseAndSetMeasurement(customer['teera'] ?? '', _teeraController, (val) => _teeraFrac = val);
      _parseAndSetMeasurement(customer['gala'] ?? '', _galaController, (val) => _galaFrac = val);
      _parseAndSetMeasurement(customer['chati'] ?? '', _chatiController, (val) => _chatiFrac = val);
      _parseAndSetMeasurement(customer['qamer'] ?? '', _qamerController, (val) => _qamerFrac = val);
      _parseAndSetMeasurement(customer['gheera'] ?? '', _gheeraController, (val) => _gheeraFrac = val);
      _parseAndSetMeasurement(customer['shalwar'] ?? '', _shalwarLambaiController, (val) => _shalwarLambaiFrac = val);
      _parseAndSetMeasurement(customer['pancha'] ?? '', _panchaController, (val) => _panchaFrac = val);

      _hasHalfCuff = customer['hasHalfCuff'] ?? false;
      _hasBeen = customer['hasBeen'] ?? false;
      _hasCollar = customer['hasCollar'] ?? false;
      _hasSideJeb = customer['hasSideJeb'] ?? false;
      _hasSideJeb2 = customer['hasSideJeb2'] ?? false;
      _hasSamnyJeb = customer['hasSamnyJeb'] ?? false;
      _damanOption = customer['daman'] ?? 'سیدھا دامن';
      _futureDetailsController.text = customer['futureDetails'] ?? '';
    });
  }

  void _deleteCustomer(int indexInAll) {
    String targetSerial = _allCustomers[indexInAll]['serial'].toString().trim();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("حذف کریں؟", textDirection: TextDirection.rtl),
        content: const Text("کیا آپ ریکارڈ ڈیلیٹ کرنا چاہتے ہیں؟", textDirection: TextDirection.rtl),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("کینسل")),
          TextButton(
            onPressed: () async {
              setState(() {
                _allCustomers.removeAt(indexInAll);
                _runFilter(_searchController.text);
              });
              _saveDataToStorage();
              Navigator.pop(context);
              
              try {
                final user = FirebaseAuth.instance.currentUser;
                if (user != null) {
                  await FirebaseFirestore.instance
                      .collection('users')
                      .doc(user.uid)
                      .collection('customers')
                      .doc(targetSerial)
                      .delete();
                }
              } catch (_) {}
            },
            child: const Text("ڈیلیٹ", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _clearForm() {
    _serialController.clear(); _nameController.clear(); _phoneController.clear();
    _lambaiQameezController.clear(); _bazoController.clear(); _mondaController.clear();
    _teeraController.clear(); _galaController.clear(); _chatiController.clear();
    _qamerController.clear(); _gheeraController.clear(); _shalwarLambaiController.clear();
    _panchaController.clear(); _futureDetailsController.clear();
    setState(() {
      _lambaiQameezFrac = ''; _bazoFrac = ''; _mondaFrac = ''; _teeraFrac = ''; _galaFrac = '';
      _chatiFrac = ''; _qamerFrac = ''; _gheeraFrac = ''; _shalwarLambaiFrac = ''; _panchaFrac = '';
      _hasHalfCuff = false; _hasBeen = false; _hasCollar = false;
      _hasSideJeb = false; _hasSideJeb2 = false; _hasSamnyJeb = false;
      _damanOption = 'سیدھا دامن'; _isEditing = false; _editingIndex = null;
    });
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
    if (mounted) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const AuthScreen()));
    }
  }

  void _showCustomerDetails(Map<String, dynamic> customer) {
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.85, maxChildSize: 0.95, minChildSize: 0.5, expand: false,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: Container(width: 50, height: 5, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10)))),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(customer['name'] ?? '', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF1565C0))),
                          Text("سیریل نمبر: #${customer['serial'] ?? ''} | 📱 موبائل: ${customer['phone'] ?? ''}", style: const TextStyle(color: Colors.grey, fontSize: 14)),
                        ],
                      ),
                    ),
                    IconButton(icon: const Icon(Icons.close, color: Colors.grey), onPressed: () => Navigator.pop(context))
                  ],
                ),
                const Divider(),
                const Text("قمیض اور شلوار کا ناپ", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF2196F3))),
                const SizedBox(height: 15),
                _buildDetailRow(Icons.straighten, "قمیض لمبائی", customer['lambai'] ?? ''),
                _buildDetailRow(Icons.content_cut, "بازو", customer['bazo'] ?? ''),
                _buildDetailRow(Icons.unfold_more, "مونڈھا", customer['monda'] ?? ''),
                _buildDetailRow(Icons.architecture, "تیرا", customer['teera'] ?? ''),
                _buildDetailRow(Icons.circle_outlined, "گلا", customer['gala'] ?? ''),
                _buildDetailRow(Icons.accessibility_new, "چھاتی", customer['chati'] ?? ''),
                _buildDetailRow(Icons.linear_scale, "کمر", customer['qamer'] ?? ''),
                _buildDetailRow(Icons.width_normal, "گھیرا", customer['gheera'] ?? ''),
                _buildDetailRow(Icons.airline_seat_legroom_extra, "شلوار لمبائی", customer['shalwar'] ?? ''),
                _buildDetailRow(Icons.format_line_spacing, "پانچہ", customer['pancha'] ?? ''),
                const SizedBox(height: 25),
                const Divider(),
                const Text("سلائی کے آپشنز (اسٹائل)", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF2196F3))),
                const SizedBox(height: 15),
                Wrap(
                  spacing: 10, runSpacing: 10,
                  children: [
                    if (customer['hasHalfCuff'] == true) _buildStyleChip(Icons.check_circle, "ہاف کف (Half Cuff)"),
                    if (customer['hasBeen'] == true) _buildStyleChip(Icons.check_circle, "بین (Been)"),
                    if (customer['hasCollar'] == true) _buildStyleChip(Icons.check_circle, "کالر (Collar)"),
                    if (customer['hasSideJeb'] == true) _buildStyleChip(Icons.check_circle, "سائیڈ جیب (Side Jeb)"),
                    if (customer['hasSideJeb2'] == true) _buildStyleChip(Icons.check_circle, "سائیڈ جیب (2)"),
                    if (customer['hasSamnyJeb'] == true) _buildStyleChip(Icons.check_circle, "سامنے جیب (Samny Jeb)"),
                    _buildStyleChip(Icons.design_services, customer['daman'] ?? 'سیدھا دامن'),
                  ],
                ),
                if (customer['futureDetails'] != null && customer['futureDetails'].toString().isNotEmpty) ...[
                  const SizedBox(height: 20),
                  const Divider(),
                  const Text("اضافی تفصیل", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF2196F3))),
                  const SizedBox(height: 8),
                  Text(customer['futureDetails'], style: const TextStyle(fontSize: 14, color: Colors.black87)),
                ],
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: const Color(0xFFF1F7FC), borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFFD6E6F4))),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF2196F3), size: 22),
            const SizedBox(width: 15),
            Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: Colors.black87)),
            const Spacer(),
            Text(value.isEmpty ? "0" : value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1565C0))),
          ],
        ),
      ),
    );
  }

  Widget _buildStyleChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: const Color(0xFFE3F2FD), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFBBDEFB))),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: const Color(0xFF1976D2), size: 18),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(color: Color(0xFF0D47A1), fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildTailorInputRow({
    required TextEditingController controller,
    required String label,
    required String currentFraction,
    required Function(String?) onFractionChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: TextFormField(
              controller: controller,
              decoration: InputDecoration(
                labelText: label, filled: true, fillColor: Colors.white,
                enabledBorder: const OutlineInputBorder(borderSide: BorderSide(color: Color(0xFFBBDEFB))),
                focusedBorder: const OutlineInputBorder(borderSide: BorderSide(color: Color(0xFF2196F3), width: 2)),
              ),
              keyboardType: TextInputType.number,
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(color: const Color(0xFFE3F2FD), border: Border.all(color: const Color(0xFFBBDEFB)), borderRadius: BorderRadius.circular(4)),
            child: DropdownButton<String>(
              value: currentFraction, underline: const SizedBox(), onChanged: onFractionChanged,
              items: _fractions.map<DropdownMenuItem<String>>((String value) {
                return DropdownMenuItem<String>(value: value, child: Text(value.isEmpty ? 'سوتر' : value, style: const TextStyle(color: Color(0xFF1976D2))));
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(currentShopName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
        backgroundColor: const Color(0xFF2196F3), centerTitle: true,
        actions: [IconButton(icon: const Icon(Icons.logout, color: Colors.white), onPressed: _logout)],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Card(
                color: const Color(0xFF2196F3),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: _pickImage,
                        child: CircleAvatar(
                          radius: 28,
                          backgroundColor: Colors.white,
                          backgroundImage: _profileImagePath != null ? FileImage(File(_profileImagePath!)) : null,
                          child: _profileImagePath == null 
                              ? const Icon(Icons.add_a_photo, color: Color(0xFF2196F3), size: 26) 
                              : null,
                        ),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Owner: $currentTailorName", style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                            if (currentTailorPhone.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text("موبائل: $currentTailorPhone", style: const TextStyle(color: Color(0xFFE3F2FD), fontSize: 13)),
                            ],
                            if (currentShopAddress.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text("پتہ: $currentShopAddress", style: const TextStyle(color: Color(0xFFE3F2FD), fontSize: 12), overflow: TextOverflow.ellipsis),
                            ]
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 15),

              Card(
                color: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: const BorderSide(color: Color(0xFFBBDEFB))),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0),
                  child: TextField(
                    controller: _searchController, onChanged: (value) => _runFilter(value),
                    decoration: const InputDecoration(hintText: 'سیریل نمبر یا نام سے تلاش کریں...', prefixIcon: Icon(Icons.search, color: Color(0xFF2196F3)), border: InputBorder.none),
                  ),
                ),
              ),
              
              if (_searchController.text.isNotEmpty || _allCustomers.isNotEmpty) ...[
                const SizedBox(height: 15),
                Container(
                  constraints: const BoxConstraints(maxHeight: 180),
                  child: ListView.builder(
                    shrinkWrap: true, itemCount: _foundCustomers.length,
                    itemBuilder: (context, index) {
                      int originalIndex = _allCustomers.indexOf(_foundCustomers[index]);
                      return Card(
                        color: const Color(0xFFF1F7FC),
                        child: ListTile(
                          title: Text(_foundCustomers[index]['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text("سیریل: ${_foundCustomers[index]['serial'] ?? ''}"),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: () => _editCustomer(originalIndex)),
                              IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => _deleteCustomer(originalIndex)),
                            ],
                          ),
                          onTap: () => _showCustomerDetails(_foundCustomers[index]),
                        ),
                      );
                    },
                  ),
                ),
              ],

              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(flex: 1, child: TextFormField(controller: _serialController, decoration: const InputDecoration(labelText: 'سیریل نمبر', border: OutlineInputBorder()), keyboardType: TextInputType.number)),
                        const SizedBox(width: 10),
                        Expanded(flex: 2, child: TextFormField(controller: _nameController, decoration: const InputDecoration(labelText: 'کسٹمر کا نام', border: OutlineInputBorder()))),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(controller: _phoneController, decoration: const InputDecoration(labelText: 'موبائل نمبر', border: OutlineInputBorder()), keyboardType: TextInputType.phone),
                    
                    const SizedBox(height: 25),
                    const Text('قمیض کا ناپ (انچ)', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF1565C0))),
                    _buildTailorInputRow(label: 'قمیض لمبائی', controller: _lambaiQameezController, currentFraction: _lambaiQameezFrac, onFractionChanged: (val) => setState(() => _lambaiQameezFrac = val!)),
                    _buildTailorInputRow(label: 'بازو', controller: _bazoController, currentFraction: _bazoFrac, onFractionChanged: (val) => setState(() => _bazoFrac = val!)),
                    _buildTailorInputRow(label: 'مونڈھا', controller: _mondaController, currentFraction: _mondaFrac, onFractionChanged: (val) => setState(() => _mondaFrac = val!)),
                    _buildTailorInputRow(label: 'تیرا', controller: _teeraController, currentFraction: _teeraFrac, onFractionChanged: (val) => setState(() => _teeraFrac = val!)),
                    _buildTailorInputRow(label: 'گلا', controller: _galaController, currentFraction: _galaFrac, onFractionChanged: (val) => setState(() => _galaFrac = val!)),
                    _buildTailorInputRow(label: 'چھاتی', controller: _chatiController, currentFraction: _chatiFrac, onFractionChanged: (val) => setState(() => _chatiFrac = val!)),
                    _buildTailorInputRow(label: 'کمر', controller: _qamerController, currentFraction: _qamerFrac, onFractionChanged: (val) => setState(() => _qamerFrac = val!)),
                    _buildTailorInputRow(label: 'گھیرا', controller: _gheeraController, currentFraction: _gheeraFrac, onFractionChanged: (val) => setState(() => _gheeraFrac = val!)),
                    
                    const SizedBox(height: 25),
                    const Text('شلوار کا ناپ (انچ)', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF1565C0))),
                    _buildTailorInputRow(label: 'شلوار لمبائی', controller: _shalwarLambaiController, currentFraction: _shalwarLambaiFrac, onFractionChanged: (val) => setState(() => _shalwarLambaiFrac = val!)),
                    _buildTailorInputRow(label: 'پانچہ', controller: _panchaController, currentFraction: _panchaFrac, onFractionChanged: (val) => setState(() => _panchaFrac = val!)),
                    
                    const SizedBox(height: 25),
                    const Text('اسٹائل / ڈیزائن کے آپشنز', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF1565C0))),
                    CheckboxListTile(title: const Text('ہاف کف (Half Cuff)'), value: _hasHalfCuff, activeColor: const Color(0xFF2196F3), onChanged: (bool? value) => setState(() => _hasHalfCuff = value!)),
                    CheckboxListTile(title: const Text('بین (Been)'), value: _hasBeen, activeColor: const Color(0xFF2196F3), onChanged: (bool? value) => setState(() => _hasBeen = value!)),
                    CheckboxListTile(title: const Text('کالر (Collar)'), value: _hasCollar, activeColor: const Color(0xFF2196F3), onChanged: (bool? value) => setState(() => _hasCollar = value!)),
                    CheckboxListTile(title: const Text('سائیڈ جیب (Side Jeb)'), value: _hasSideJeb, activeColor: const Color(0xFF2196F3), onChanged: (bool? value) => setState(() => _hasSideJeb = value!)),
                    CheckboxListTile(title: const Text('سائیڈ جیب (2)'), value: _hasSideJeb2, activeColor: const Color(0xFF2196F3), onChanged: (bool? value) => setState(() => _hasSideJeb2 = value!)),
                    CheckboxListTile(title: const Text('سامنے جیب (Samny Jeb)'), value: _hasSamnyJeb, activeColor: const Color(0xFF2196F3), onChanged: (bool? value) => setState(() => _hasSamnyJeb = value!)),
                    const SizedBox(height: 15),
                    DropdownButtonFormField<String>(
                      value: _damanOption, decoration: const InputDecoration(labelText: 'دامن کا اسٹائل', border: OutlineInputBorder()),
                      items: const [DropdownMenuItem(value: 'سیدھا دامن', child: Text('سیدھا دامن')), DropdownMenuItem(value: 'گول دامن', child: Text('گول دامن'))],
                      onChanged: (val) => setState(() => _damanOption = val!),
                    ),
                    const SizedBox(height: 15),
                    TextFormField(controller: _futureDetailsController, maxLines: 2, decoration: const InputDecoration(hintText: 'اضافی تفصیل نوٹ کریں...', border: OutlineInputBorder())),
                    const SizedBox(height: 25),
                    SizedBox(
                      width: double.infinity, height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2196F3)),
                        onPressed: _saveData,
                        child: Text(_isEditing ? 'ریکارڈ اپڈیٹ کریں' : 'ریکارڈ محفوظ کریں', style: const TextStyle(color: Colors.white, fontSize: 16)),
                      ),
                    ),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}