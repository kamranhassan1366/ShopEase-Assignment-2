import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_options.dart';

// Set true only after running `flutterfire configure` and publishing the
// Firestore rules described in README.md. Default false enables local demo mode.
const bool useFirebase = false;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (useFirebase) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
  await ShopStore.instance.init();
  runApp(const ShopEaseApp());
}

class ShopEaseApp extends StatelessWidget {
  const ShopEaseApp({super.key});

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF172A5A);
    const orange = Color(0xFFF4AB3E);
    return MaterialApp(
      title: 'ShopEase',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: navy,
          primary: navy,
          secondary: orange,
          surface: const Color(0xFFF7F8FC),
        ),
        scaffoldBackgroundColor: const Color(0xFFF7F8FC),
        appBarTheme: const AppBarTheme(
          backgroundColor: navy,
          foregroundColor: Colors.white,
          centerTitle: false,
          elevation: 0,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: Color(0xFFE0E5EF)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: Color(0xFFE0E5EF)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: navy, width: 1.5),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: orange,
            foregroundColor: navy,
            minimumSize: const Size(0, 50),
            textStyle: const TextStyle(fontWeight: FontWeight.w800),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13),
            ),
          ),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}

class Product {
  final String id, title, description, category, imageUrl;
  final int price, stock;
  const Product({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.price,
    required this.stock,
    required this.imageUrl,
  });

  factory Product.fromMap(String id, Map<String, dynamic> m) => Product(
    id: id,
    title: (m['title'] ?? '').toString(),
    description: (m['description'] ?? '').toString(),
    category: (m['category'] ?? 'Other').toString(),
    price: (m['price'] as num? ?? 0).toInt(),
    stock: (m['stock'] as num? ?? 0).toInt(),
    imageUrl: (m['imageUrl'] ?? '').toString(),
  );

  Map<String, dynamic> toMap() => {
    'title': title, 'description': description, 'category': category,
    'price': price, 'stock': stock, 'imageUrl': imageUrl,
  };
}

class CartItem {
  final Product product;
  final int quantity;
  const CartItem(this.product, this.quantity);
  int get lineTotal => product.price * quantity;
  Map<String, dynamic> toMap() => {
    'product': product.toMap(), 'id': product.id, 'quantity': quantity,
  };
}

const demoProducts = <Product>[
  Product(id:'p1', title:'Cotton Lawn Suit', description:'Three-piece printed lawn suit, unstitched. Lightweight fabric for everyday comfort.', category:'Clothing', price:3499, stock:25, imageUrl:'https://images.unsplash.com/photo-1610030469983-98e550d6193c?w=900'),
  Product(id:'p2', title:"Men's Kurta", description:'Classic comfortable kurta with a clean, versatile design.', category:'Clothing', price:2799, stock:18, imageUrl:'https://images.unsplash.com/photo-1617137968427-85924c800a22?w=900'),
  Product(id:'p3', title:'Leather Sandals', description:'Everyday sandals with a simple design and comfortable sole.', category:'Clothing', price:1999, stock:30, imageUrl:'https://images.unsplash.com/photo-1543163521-1bf539c55dd2?w=900'),
  Product(id:'p4', title:'Wireless Earbuds', description:'Compact wireless earbuds for music, calls and daily use.', category:'Electronics', price:5999, stock:15, imageUrl:'https://images.unsplash.com/photo-1606220945770-b5b6c2c55bf1?w=900'),
  Product(id:'p5', title:'Power Bank 10000 mAh', description:'Portable backup power for your everyday devices.', category:'Electronics', price:3299, stock:20, imageUrl:'https://images.unsplash.com/photo-1609091839311-d5365f9ff1c5?w=900'),
  Product(id:'p6', title:'Bluetooth Speaker', description:'Portable speaker with clear sound. Limited stock available.', category:'Electronics', price:4799, stock:4, imageUrl:'https://images.unsplash.com/photo-1608043152269-423dbba4e7e1?w=900'),
  Product(id:'p7', title:'Basmati Rice 5 kg', description:'Long-grain basmati rice for everyday meals.', category:'Grocery', price:2150, stock:50, imageUrl:'https://images.unsplash.com/photo-1586201375761-83865001e31c?w=900'),
  Product(id:'p8', title:'Green Tea 100 bags', description:'A refreshing pack of green tea bags.', category:'Grocery', price:899, stock:60, imageUrl:'https://images.unsplash.com/photo-1556679343-c7306c1976bc?w=900'),
];

class ShopStore {
  ShopStore._();
  static final instance = ShopStore._();
  SharedPreferences? prefs;
  String? demoName;
  String? demoEmail;
  List<CartItem> localCart = [];

  Future<void> init() async {
    prefs = await SharedPreferences.getInstance();
    demoName = prefs!.getString('demo_name');
    demoEmail = prefs!.getString('demo_email');
    final raw = prefs!.getString('demo_cart');
    if (raw != null) {
      try {
        final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
        localCart = list.map((m) {
          final p = Product.fromMap(m['id'], Map<String, dynamic>.from(m['product']));
          return CartItem(p, (m['quantity'] as num).toInt());
        }).toList();
      } catch (_) { localCart = []; }
    }
  }

  bool get signedIn => useFirebase
      ? FirebaseAuth.instance.currentUser != null
      : demoEmail != null;

  String get uid => useFirebase
      ? FirebaseAuth.instance.currentUser!.uid
      : (demoEmail ?? 'guest').replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_');

  String get displayName => useFirebase
      ? (FirebaseAuth.instance.currentUser?.displayName ?? 'Shopper')
      : (demoName ?? 'Shopper');

  Future<void> signIn(String email, String password) async {
    if (useFirebase) {
      await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: password);
    } else {
      if (!email.contains('@') || password.length < 6) {
        throw Exception('Enter a valid email and a password of at least 6 characters.');
      }
      demoEmail = email.trim();
      demoName = email.split('@').first;
      await prefs!.setString('demo_email', demoEmail!);
      await prefs!.setString('demo_name', demoName!);
    }
  }

  Future<void> signUp(String name, String email, String password) async {
    if (useFirebase) {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email, password: password);
      await cred.user!.updateDisplayName(name);
      await FirebaseFirestore.instance.collection('users').doc(cred.user!.uid).set({
        'name': name, 'email': email, 'createdAt': FieldValue.serverTimestamp(),
      });
    } else {
      if (name.trim().isEmpty || !email.contains('@') || password.length < 6) {
        throw Exception('Please enter a name, valid email and password of at least 6 characters.');
      }
      demoName = name.trim();
      demoEmail = email.trim();
      await prefs!.setString('demo_name', demoName!);
      await prefs!.setString('demo_email', demoEmail!);
    }
  }

  Future<void> signOut() async {
    if (useFirebase) {
      await FirebaseAuth.instance.signOut();
    } else {
      demoName = null; demoEmail = null;
      await prefs!.remove('demo_name');
      await prefs!.remove('demo_email');
    }
  }

  Future<List<Product>> getProducts() async {
    if (!useFirebase) return demoProducts;
    final snap = await FirebaseFirestore.instance.collection('products').get();
    return snap.docs.map((d) => Product.fromMap(d.id, d.data())).toList();
  }

  Future<List<CartItem>> getCart() async {
    if (!useFirebase) return List<CartItem>.from(localCart);
    final snap = await FirebaseFirestore.instance.collection('carts').doc(uid).collection('items').get();
    return snap.docs.map((d) {
      final m = d.data();
      final p = Product(id:d.id, title:(m['title']??'').toString(), description:'',
        category:'', price:(m['price'] as num? ?? 0).toInt(), stock:999,
        imageUrl:(m['imageUrl']??'').toString());
      return CartItem(p, (m['quantity'] as num? ?? 1).toInt());
    }).toList();
  }

  Future<void> _saveLocalCart() async {
    await prefs!.setString('demo_cart', jsonEncode(localCart.map((e) => e.toMap()).toList()));
  }

  Future<void> addToCart(Product p, int quantity) async {
    if (useFirebase) {
      final ref = FirebaseFirestore.instance.collection('carts').doc(uid).collection('items').doc(p.id);
      await ref.set({
        'title': p.title, 'price': p.price, 'imageUrl': p.imageUrl,
        'quantity': FieldValue.increment(quantity),
      }, SetOptions(merge: true));
    } else {
      final i = localCart.indexWhere((e) => e.product.id == p.id);
      if (i < 0) { localCart.add(CartItem(p, quantity)); }
      else { localCart[i] = CartItem(p, localCart[i].quantity + quantity); }
      await _saveLocalCart();
    }
  }

  Future<void> setQuantity(CartItem item, int quantity) async {
    if (quantity < 1) return;
    if (useFirebase) {
      await FirebaseFirestore.instance.collection('carts').doc(uid).collection('items')
          .doc(item.product.id).update({'quantity': quantity});
    } else {
      final i = localCart.indexWhere((e) => e.product.id == item.product.id);
      if (i >= 0) localCart[i] = CartItem(item.product, quantity);
      await _saveLocalCart();
    }
  }

  Future<void> removeFromCart(CartItem item) async {
    if (useFirebase) {
      await FirebaseFirestore.instance.collection('carts').doc(uid).collection('items').doc(item.product.id).delete();
    } else {
      localCart.removeWhere((e) => e.product.id == item.product.id);
      await _saveLocalCart();
    }
  }

  Future<String> placeOrder({
    required String name, required String phone, required String city,
    required String address, required List<CartItem> items,
    required int subtotal, required int delivery,
  }) async {
    if (useFirebase) {
      final db = FirebaseFirestore.instance;
      final uidNow = FirebaseAuth.instance.currentUser!.uid;
      final cartRef = db.collection('carts').doc(uidNow).collection('items');
      final cartSnap = await cartRef.get();
      final orderRef = db.collection('orders').doc();
      final batch = db.batch();
      batch.set(orderRef, {
        'userId': uidNow,
        'items': items.map((e) => {
          'productId': e.product.id, 'title': e.product.title,
          'price': e.product.price, 'quantity': e.quantity,
        }).toList(),
        'subtotal': subtotal, 'deliveryFee': delivery, 'total': subtotal + delivery,
        'address': {'name':name,'phone':phone,'city':city,'street':address},
        'paymentMethod': 'COD', 'status': 'placed',
        'createdAt': FieldValue.serverTimestamp(),
      });
      for (final d in cartSnap.docs) { batch.delete(d.reference); }
      await batch.commit();
      return orderRef.id;
    } else {
      final orderId = 'DEMO-${DateTime.now().millisecondsSinceEpoch}';
      localCart.clear();
      await _saveLocalCart();
      return orderId;
    }
  }
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override State<SplashScreen> createState() => _SplashScreenState();
}
class _SplashScreenState extends State<SplashScreen> {
  @override void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(
        builder: (_) => ShopStore.instance.signedIn ? const ProductListScreen() : const LoginScreen(),
      ));
    });
  }
  @override Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF172A5A),
    body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      Container(width:88,height:88,decoration:BoxDecoration(color:const Color(0xFFF4AB3E),borderRadius:BorderRadius.circular(25)),
        child: const Icon(Icons.shopping_bag_rounded,size:48,color:Color(0xFF172A5A))),
      const SizedBox(height:20),
      const Text('ShopEase',style:TextStyle(color:Colors.white,fontSize:34,fontWeight:FontWeight.w900,letterSpacing:0.5)),
      const SizedBox(height:8),
      const Text('SHOP SMART. LIVE EASY.',style:TextStyle(color:Color(0xFFF4AB3E),letterSpacing:2,fontWeight:FontWeight.w700)),
      const SizedBox(height:28), const SizedBox(width:26,height:26,child:CircularProgressIndicator(color:Colors.white,strokeWidth:2)),
    ])),
  );
}

class AuthShell extends StatelessWidget {
  final String title, subtitle;
  final Widget child;
  const AuthShell({super.key,required this.title,required this.subtitle,required this.child});
  @override Widget build(BuildContext context) => Scaffold(
    body: Center(child: SingleChildScrollView(padding:const EdgeInsets.all(24),child:ConstrainedBox(
      constraints:const BoxConstraints(maxWidth:430),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        const SizedBox(height:25),
        Center(child:Container(width:68,height:68,decoration:BoxDecoration(color:const Color(0xFF172A5A),borderRadius:BorderRadius.circular(20)),
          child:const Icon(Icons.shopping_bag_rounded,color:Color(0xFFF4AB3E),size:38))),
        const SizedBox(height:16),
        const Center(child:Text('ShopEase',style:TextStyle(fontSize:30,fontWeight:FontWeight.w900,color:Color(0xFF172A5A)))),
        const SizedBox(height:5),
        Center(child:Text(subtitle,style:const TextStyle(color:Colors.black54))),
        const SizedBox(height:28),
        Text(title,style:const TextStyle(fontSize:24,fontWeight:FontWeight.w800,color:Color(0xFF172A5A))),
        const SizedBox(height:18),child,
      ]),
    ))),
  );
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override State<LoginScreen> createState()=>_LoginScreenState();
}
class _LoginScreenState extends State<LoginScreen> {
  final email=TextEditingController(), password=TextEditingController();
  bool busy=false, obscure=true;
  Future<void> submit() async {
    setState(()=>busy=true);
    try {
      await ShopStore.instance.signIn(email.text.trim(),password.text);
      if(!mounted)return;
      Navigator.pushAndRemoveUntil(context,MaterialPageRoute(builder:(_)=>const ProductListScreen()),(_)=>false);
    } catch(e) { if(mounted)showMessage(context,e.toString().replaceFirst('Exception: ','').replaceFirst('FirebaseAuthException: ','')); }
    if(mounted)setState(()=>busy=false);
  }
  @override Widget build(BuildContext context)=>AuthShell(title:'Welcome back',subtitle:'Sign in to continue shopping',child:Column(children:[
    TextField(controller:email,keyboardType:TextInputType.emailAddress,decoration:const InputDecoration(labelText:'Email address',prefixIcon:Icon(Icons.email_outlined))),
    const SizedBox(height:13),
    TextField(controller:password,obscureText:obscure,decoration:InputDecoration(labelText:'Password',prefixIcon:const Icon(Icons.lock_outline),suffixIcon:IconButton(onPressed:()=>setState(()=>obscure=!obscure),icon:Icon(obscure?Icons.visibility:Icons.visibility_off)))),
    const SizedBox(height:20),
    SizedBox(width:double.infinity,child:ElevatedButton(onPressed:busy?null:submit,child:busy?const CircularProgressIndicator():const Text('SIGN IN'))),
    const SizedBox(height:12),
    TextButton(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const SignUpScreen())),child:const Text("Don't have an account? Create one")),
    if(!useFirebase) const Text('Demo mode: use any valid email and a password of 6+ characters.',textAlign:TextAlign.center,style:TextStyle(fontSize:12,color:Colors.black54)),
  ]));
}

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});
  @override State<SignUpScreen> createState()=>_SignUpScreenState();
}
class _SignUpScreenState extends State<SignUpScreen>{
  final name=TextEditingController(),email=TextEditingController(),pass=TextEditingController(),confirm=TextEditingController();
  bool busy=false;
  Future<void> submit() async {
    if(name.text.trim().isEmpty||!email.text.contains('@')||pass.text.length<6||pass.text!=confirm.text){
      showMessage(context,'Check your name, email and passwords. Passwords must match and contain at least 6 characters.');return;
    }
    setState(()=>busy=true);
    try{
      await ShopStore.instance.signUp(name.text,email.text,pass.text);
      if(!mounted)return;
      Navigator.pushAndRemoveUntil(context,MaterialPageRoute(builder:(_)=>const ProductListScreen()),(_)=>false);
    }catch(e){if(mounted)showMessage(context,e.toString());}
    if(mounted)setState(()=>busy=false);
  }
  @override Widget build(BuildContext context)=>AuthShell(title:'Create account',subtitle:'Join ShopEase for an easier shopping experience',child:Column(children:[
    TextField(controller:name,decoration:const InputDecoration(labelText:'Full name',prefixIcon:Icon(Icons.person_outline))),
    const SizedBox(height:11),TextField(controller:email,keyboardType:TextInputType.emailAddress,decoration:const InputDecoration(labelText:'Email address',prefixIcon:Icon(Icons.email_outlined))),
    const SizedBox(height:11),TextField(controller:pass,obscureText:true,decoration:const InputDecoration(labelText:'Password (minimum 6 characters)',prefixIcon:Icon(Icons.lock_outline))),
    const SizedBox(height:11),TextField(controller:confirm,obscureText:true,decoration:const InputDecoration(labelText:'Confirm password',prefixIcon:Icon(Icons.lock_reset))),
    const SizedBox(height:18),SizedBox(width:double.infinity,child:ElevatedButton(onPressed:busy?null:submit,child:busy?const CircularProgressIndicator():const Text('CREATE ACCOUNT'))),
    TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Already have an account? Sign in')),
  ]));
}

class ProductListScreen extends StatefulWidget {
  const ProductListScreen({super.key});
  @override State<ProductListScreen> createState()=>_ProductListScreenState();
}
class _ProductListScreenState extends State<ProductListScreen>{
  late Future<List<Product>> future;
  String category='All', query='';
  @override void initState(){super.initState();future=ShopStore.instance.getProducts();}
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:const Text('ShopEase',style:TextStyle(fontWeight:FontWeight.w900)),actions:[
      IconButton(tooltip:'My cart',onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const CartScreen())).then((_)=>setState((){})),icon:const Icon(Icons.shopping_cart_outlined)),
      PopupMenuButton<String>(onSelected:(v)async{if(v=='logout'){await ShopStore.instance.signOut();if(context.mounted)Navigator.pushAndRemoveUntil(context,MaterialPageRoute(builder:(_)=>const LoginScreen()),(_)=>false);}},itemBuilder:(_)=>const[PopupMenuItem(value:'logout',child:Text('Log out'))]),
    ]),
    body:FutureBuilder<List<Product>>(future:future,builder:(context,snap){
      if(snap.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());
      if(snap.hasError)return Center(child:Text('Could not load products.\n${snap.error}'));
      final all=snap.data??[];
      final filtered=all.where((p)=>(category=='All'||p.category==category)&&(p.title.toLowerCase().contains(query.toLowerCase()))).toList();
      final categories=['All',...{...all.map((p)=>p.category)}];
      return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Padding(padding:const EdgeInsets.fromLTRB(18,18,18,5),child:Text('Hello, ${ShopStore.instance.displayName} 👋',style:const TextStyle(fontSize:21,fontWeight:FontWeight.w800,color:Color(0xFF172A5A)))),
        const Padding(padding:EdgeInsets.symmetric(horizontal:18),child:Text('Find something you love.',style:TextStyle(color:Colors.black54))),
        Padding(padding:const EdgeInsets.all(16),child:TextField(onChanged:(v)=>setState(()=>query=v),decoration:const InputDecoration(hintText:'Search products',prefixIcon:Icon(Icons.search)))),
        SizedBox(height:42,child:ListView(scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:12),children:categories.map((c)=>Padding(padding:const EdgeInsets.symmetric(horizontal:4),child:ChoiceChip(label:Text(c),selected:category==c,onSelected:(_)=>setState(()=>category=c)))).toList())),
        Expanded(child:filtered.isEmpty?const Center(child:Text('No products found.')):GridView.builder(padding:const EdgeInsets.all(12),gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:2,childAspectRatio:.69,crossAxisSpacing:12,mainAxisSpacing:12),itemCount:filtered.length,itemBuilder:(context,i)=>ProductCard(product:filtered[i],onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>ProductDetailScreen(product:filtered[i]))).then((_)=>setState((){}))))),
      ]);
    }),
  );
}

class ProductCard extends StatelessWidget{
  final Product product;final VoidCallback onTap;
  const ProductCard({super.key,required this.product,required this.onTap});
  @override Widget build(BuildContext context)=>Card(clipBehavior:Clip.antiAlias,elevation:1,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16)),child:InkWell(onTap:onTap,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Expanded(child:Stack(fit:StackFit.expand,children:[
      ProductImage(url:product.imageUrl),
      if(product.stock<5)const Positioned(top:8,left:8,child:DecoratedBox(decoration:BoxDecoration(color:Color(0xFFFFE8D1),borderRadius:BorderRadius.all(Radius.circular(8))),child:Padding(padding:EdgeInsets.symmetric(horizontal:7,vertical:4),child:Text('LOW STOCK',style:TextStyle(fontSize:9,fontWeight:FontWeight.w900,color:Color(0xFF9B4D00)))))),
    ])),
    Padding(padding:const EdgeInsets.fromLTRB(11,9,11,11),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(product.title,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.w800)),
      const SizedBox(height:4),Text(product.category,style:const TextStyle(fontSize:11,color:Colors.black54)),
      const SizedBox(height:5),Text('Rs ${product.price}',style:const TextStyle(fontWeight:FontWeight.w900,color:Color(0xFF172A5A),fontSize:16)),
    ])),
  ])));
}

class ProductImage extends StatelessWidget{
  final String url;const ProductImage({super.key,required this.url});
  @override Widget build(BuildContext context)=>url.isEmpty?const ColoredBox(color:Color(0xFFE8ECF4),child:Icon(Icons.image_outlined,size:45,color:Color(0xFF8792A8))):Image.network(url,fit:BoxFit.cover,errorBuilder:(_,__,___)=>const ColoredBox(color:Color(0xFFE8ECF4),child:Center(child:Icon(Icons.image_not_supported_outlined,size:40,color:Color(0xFF8792A8)))));
}

class ProductDetailScreen extends StatefulWidget{
  final Product product;const ProductDetailScreen({super.key,required this.product});
  @override State<ProductDetailScreen> createState()=>_ProductDetailScreenState();
}
class _ProductDetailScreenState extends State<ProductDetailScreen>{
  int qty=1;bool busy=false;
  @override Widget build(BuildContext context){final p=widget.product;return Scaffold(
    appBar:AppBar(title:Text(p.title),leading:IconButton(icon:const Icon(Icons.arrow_back),onPressed:()=>Navigator.pop(context))),
    body:ListView(padding:const EdgeInsets.all(18),children:[
      ClipRRect(borderRadius:BorderRadius.circular(18),child:SizedBox(height:280,child:ProductImage(url:p.imageUrl))),
      const SizedBox(height:18),Text(p.title,style:const TextStyle(fontSize:25,fontWeight:FontWeight.w900,color:Color(0xFF172A5A))),
      const SizedBox(height:6),Text('Rs ${p.price}',style:const TextStyle(fontSize:23,fontWeight:FontWeight.w900,color:Color(0xFFF0A22E))),
      const SizedBox(height:8),Text(p.stock<5?'Only ${p.stock} left · ${p.category}':'${p.category} · ${p.stock} in stock',style:const TextStyle(color:Colors.black54)),
      const SizedBox(height:14),Text(p.description,style:const TextStyle(fontSize:15,height:1.5)),
      const SizedBox(height:22),Row(children:[
        const Text('Quantity',style:TextStyle(fontWeight:FontWeight.w800)),
        const Spacer(),
        IconButton(onPressed:qty>1?()=>setState(()=>qty--):null,icon:const Icon(Icons.remove_circle_outline)),
        Text('$qty',style:const TextStyle(fontSize:18,fontWeight:FontWeight.w800)),
        IconButton(onPressed:qty<p.stock?()=>setState(()=>qty++):null,icon:const Icon(Icons.add_circle_outline)),
      ]),
      const SizedBox(height:14),SizedBox(height:52,child:ElevatedButton(onPressed:busy||p.stock<1?null:()async{
        setState(()=>busy=true);try{await ShopStore.instance.addToCart(p,qty);if(context.mounted){showMessage(context,'Added to cart');Navigator.pop(context);}}catch(e){if(context.mounted)showMessage(context,e.toString());}if(mounted)setState(()=>busy=false);
      },child:busy?const CircularProgressIndicator():const Text('ADD TO CART'))),
    ]),
  );}
}

class CartScreen extends StatefulWidget{
  const CartScreen({super.key});
  @override State<CartScreen> createState()=>_CartScreenState();
}
class _CartScreenState extends State<CartScreen>{
  late Future<List<CartItem>> future;
  @override void initState(){super.initState();reload();}
  void reload()=>future=ShopStore.instance.getCart();
  int subtotal(List<CartItem> items)=>items.fold(0,(s,e)=>s+e.lineTotal);
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:const Text('My Cart'),leading:IconButton(icon:const Icon(Icons.arrow_back),onPressed:()=>Navigator.pop(context))),
    body:FutureBuilder<List<CartItem>>(future:future,builder:(context,snap){
      if(snap.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());
      final items=snap.data??[];
      if(items.isEmpty)return const Center(child:Column(mainAxisSize:MainAxisSize.min,children:[Icon(Icons.shopping_cart_outlined,size:65,color:Color(0xFF9AA4B7)),SizedBox(height:12),Text('Your cart is empty',style:TextStyle(fontSize:18,fontWeight:FontWeight.w700))]));
      final sub=subtotal(items),delivery=sub>=5000?0:200;
      return Column(children:[
        Expanded(child:ListView.separated(padding:const EdgeInsets.all(14),itemCount:items.length,separatorBuilder:(_,__)=>const SizedBox(height:10),itemBuilder:(context,i){
          final item=items[i];return Card(child:Padding(padding:const EdgeInsets.all(10),child:Row(children:[
            ClipRRect(borderRadius:BorderRadius.circular(10),child:SizedBox(width:75,height:75,child:ProductImage(url:item.product.imageUrl))),
            const SizedBox(width:11),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(item.product.title,style:const TextStyle(fontWeight:FontWeight.w800)),
              Text('Rs ${item.lineTotal}',style:const TextStyle(color:Color(0xFF172A5A),fontWeight:FontWeight.w700)),
              Row(children:[
                IconButton(visualDensity:VisualDensity.compact,onPressed:item.quantity>1?()async{await ShopStore.instance.setQuantity(item,item.quantity-1);setState(reload);}:null,icon:const Icon(Icons.remove_circle_outline)),
                Text('${item.quantity}',style:const TextStyle(fontWeight:FontWeight.w800)),
                IconButton(visualDensity:VisualDensity.compact,onPressed:()async{await ShopStore.instance.setQuantity(item,item.quantity+1);setState(reload);},icon:const Icon(Icons.add_circle_outline)),
                TextButton(onPressed:()async{await ShopStore.instance.removeFromCart(item);setState(reload);},child:const Text('Remove')),
              ]),
            ])),
          ])));
        })),
        Container(padding:const EdgeInsets.all(18),decoration:const BoxDecoration(color:Colors.white,border:Border(top:BorderSide(color:Color(0xFFE5E9F0)))),child:Column(children:[
          _totalRow('Subtotal','Rs $sub'),_totalRow('Delivery',delivery==0?'Free':'Rs $delivery'),
          const Divider(),_totalRow('Total','Rs ${sub+delivery}',bold:true),
          const SizedBox(height:12),SizedBox(width:double.infinity,child:ElevatedButton(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const CheckoutScreen())).then((_)=>setState(reload)),child:const Text('CHECKOUT'))),
        ])),
      ]);
    }),
  );
}
Widget _totalRow(String label,String value,{bool bold=false})=>Padding(padding:const EdgeInsets.symmetric(vertical:4),child:Row(children:[Text(label,style:TextStyle(fontWeight:bold?FontWeight.w900:FontWeight.w500,fontSize:bold?17:14)),const Spacer(),Text(value,style:TextStyle(fontWeight:bold?FontWeight.w900:FontWeight.w600,fontSize:bold?18:14,color:bold?const Color(0xFF172A5A):null))]));

class CheckoutScreen extends StatefulWidget{
  const CheckoutScreen({super.key});
  @override State<CheckoutScreen> createState()=>_CheckoutScreenState();
}
class _CheckoutScreenState extends State<CheckoutScreen>{
  final name=TextEditingController(),phone=TextEditingController(),city=TextEditingController(),address=TextEditingController();
  bool busy=false;late Future<List<CartItem>> future;
  @override void initState(){super.initState();future=ShopStore.instance.getCart();}
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:const Text('Checkout'),leading:IconButton(icon:const Icon(Icons.arrow_back),onPressed:()=>Navigator.pop(context))),
    body:FutureBuilder<List<CartItem>>(future:future,builder:(context,snap){
      if(snap.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());
      final items=snap.data??[];final sub=items.fold(0,(s,e)=>s+e.lineTotal);final delivery=sub>=5000?0:200;
      return ListView(padding:const EdgeInsets.all(18),children:[
        const Text('Delivery details',style:TextStyle(fontSize:21,fontWeight:FontWeight.w900,color:Color(0xFF172A5A))),
        const SizedBox(height:15),
        _field(name,'Full name',Icons.person_outline),
        const SizedBox(height:12),_field(phone,'Phone (03xxxxxxxxx)',Icons.phone_outlined,keyboard:TextInputType.phone),
        const SizedBox(height:12),_field(city,'City',Icons.location_city_outlined),
        const SizedBox(height:12),_field(address,'Street address',Icons.home_outlined,maxLines:2),
        const SizedBox(height:18),Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          const Text('Payment method',style:TextStyle(fontWeight:FontWeight.w800)),
          const SizedBox(height:8),const Row(children:[Icon(Icons.payments_outlined,color:Color(0xFF172A5A)),SizedBox(width:9),Text('Cash on Delivery')]),
          const Divider(height:24),_totalRow('${items.length} cart item(s)','Rs ${sub+delivery}',bold:true),
          _totalRow('Delivery',delivery==0?'Free':'Rs $delivery'),
        ]))),
        const SizedBox(height:18),SizedBox(height:52,child:ElevatedButton(onPressed:busy||items.isEmpty?null:()async{
          if(name.text.trim().isEmpty||!RegExp(r'^03\d{9}$').hasMatch(phone.text.trim())||city.text.trim().isEmpty||address.text.trim().isEmpty){
            showMessage(context,'Enter all details. Phone must be 11 digits starting with 03.');return;
          }
          setState(()=>busy=true);
          try{final id=await ShopStore.instance.placeOrder(name:name.text.trim(),phone:phone.text.trim(),city:city.text.trim(),address:address.text.trim(),items:items,subtotal:sub,delivery:delivery);
            if(context.mounted){showDialog(context:context,barrierDismissible:false,builder:(ctx)=>AlertDialog(title:const Text('Order placed!'),content:Text('Your order ID is $id'),actions:[TextButton(onPressed:(){Navigator.pop(ctx);Navigator.pop(context);Navigator.pop(context);},child:const Text('Continue shopping'))]));}
          }catch(e){if(context.mounted)showMessage(context,e.toString());}
          if(mounted)setState(()=>busy=false);
        },child:busy?const CircularProgressIndicator():const Text('PLACE ORDER'))),
      ]);
    }),
  );
  Widget _field(TextEditingController c,String label,IconData icon,{TextInputType keyboard=TextInputType.text,int maxLines=1})=>TextField(controller:c,keyboardType:keyboard,maxLines:maxLines,decoration:InputDecoration(labelText:label,prefixIcon:Icon(icon)));
}
