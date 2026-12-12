import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:intl/intl.dart';
import 'calculator_dialog.dart';

const teal=Color(0xFF16B8A8), navy=Color(0xFF10243D), ink=Color(0xFF172B43), muted=Color(0xFF718096), canvas=Color(0xFFF4F7FB);
const currencies=['SDG','USD','EUR','SAR','AED','EGP','GBP'];
const rates={'SDG':1.0,'USD':0.00067,'EUR':0.00062,'SAR':0.00251,'AED':0.00246,'EGP':0.032,'GBP':0.00053};
const words={
'ar':['الرئيسية','نقطة البيع','المنتجات','التقارير','الإعدادات','مبيعات اليوم','السلة','الإجمالي','إتمام البيع','إضافة منتج','اسم المنتج','السعر بالجنيه السوداني','المخزون','حفظ','إلغاء','لا توجد منتجات','سجل المبيعات','اللغة','العملة','حول التطبيق','تم حفظ البيع','لا توجد مبيعات','تطوير MZ'],
'en':['Overview','Point of Sale','Products','Reports','Settings','Today sales','Cart','Total','Complete sale','Add product','Product name','Price in SDG','Stock','Save','Cancel','No products yet','Sales history','Language','Currency','About','Sale saved','No sales yet','Powered by MZ'],
'fr':['Accueil','Vente','Produits','Rapports','Paramètres','Ventes du jour','Panier','Total','Valider la vente','Ajouter un produit','Nom du produit','Prix en SDG','Stock','Enregistrer','Annuler','Aucun produit','Historique des ventes','Langue','Devise','À propos','Vente enregistrée','Aucune vente','Développé par MZ'],
'es':['Inicio','Punto de venta','Productos','Informes','Ajustes','Ventas de hoy','Carrito','Total','Completar venta','Añadir producto','Nombre del producto','Precio en SDG','Stock','Guardar','Cancelar','Sin productos','Historial de ventas','Idioma','Moneda','Acerca de','Venta guardada','Sin ventas','Desarrollado por MZ'],
'tr':['Genel Bakış','Satış Noktası','Ürünler','Raporlar','Ayarlar','Bugünkü satış','Sepet','Toplam','Satışı tamamla','Ürün ekle','Ürün adı','SDG fiyatı','Stok','Kaydet','İptal','Henüz ürün yok','Satış geçmişi','Dil','Para birimi','Hakkında','Satış kaydedildi','Henüz satış yok','MZ tarafından geliştirildi']
};

Future<void> main() async {WidgetsFlutterBinding.ensureInitialized();await Firebase.initializeApp(options: const FirebaseOptions(apiKey:'AIzaSyAQqzHuYdPKZ9KDGTQVBaccEKUdZiIl6I0',appId:'1:327885690887:android:5c1e900a275830c699f2a2',messagingSenderId:'327885690887',projectId:'cashier-mz',storageBucket:'cashier-mz.firebasestorage.app'));await DB.i.init();runApp(const CashierApp());}
class DB extends ChangeNotifier {
 DB._();static final i=DB._();Database? db;String lang='ar',currency='SDG';List<Map<String,Object?>> products=[],sales=[],users=[];Map<int,int> cart={};Map<String,Object?>? currentUser;
 bool get isManager=>currentUser?['role']=='manager';
 String t(int n)=>words[lang]![n];
 Future<void> init() async {
  db=await openDatabase(p.join(await getDatabasesPath(),'cashier.db'),version:3,onCreate:(d,v) async {
   await d.execute('CREATE TABLE products(id INTEGER PRIMARY KEY AUTOINCREMENT,name TEXT,price REAL,stock INTEGER)');
   await d.execute('CREATE TABLE sales(id INTEGER PRIMARY KEY AUTOINCREMENT,total REAL,currency TEXT,created TEXT)');
   await d.execute('CREATE TABLE lines(id INTEGER PRIMARY KEY AUTOINCREMENT,sale_id INTEGER,name TEXT,qty INTEGER,total REAL)');
   await d.execute('CREATE TABLE prefs(k TEXT PRIMARY KEY,v TEXT)');
   await d.execute('CREATE TABLE users(id INTEGER PRIMARY KEY AUTOINCREMENT,name TEXT,username TEXT UNIQUE,role TEXT,pin_hash TEXT,email TEXT,active INTEGER DEFAULT 1)');
  },onUpgrade:(d,oldVersion,newVersion) async {if(oldVersion<2){await d.execute('CREATE TABLE users(id INTEGER PRIMARY KEY AUTOINCREMENT,name TEXT,username TEXT UNIQUE,role TEXT,pin_hash TEXT,email TEXT,active INTEGER DEFAULT 1)');}else if(oldVersion<3){await d.execute('ALTER TABLE users ADD COLUMN email TEXT');}});
  for(final x in await db!.query('prefs')){if(x['k']=='lang')lang=x['v'] as String;if(x['k']=='currency')currency=x['v'] as String;}
  await refresh();await refreshUsers();
 }
 Future<void> refreshUsers() async {users=await db!.query('users',orderBy:'name COLLATE NOCASE');notifyListeners();}
 Future<Map<String,Object?>?> authorizeEmail(String email) async {
  final normalized=email.trim().toLowerCase();
  final matches=await db!.query('users',where:'email=? AND active=1',whereArgs:[normalized],limit:1);
  if(matches.isEmpty)return null;
  currentUser=matches.first;await refreshUsers();notifyListeners();return currentUser;
}
Future<bool> isEmailAllowed(String email) async {
  final all=await db!.query('users');
  if(all.isEmpty)return true;
  final matches=await db!.query('users',where:'email=? AND active=1',whereArgs:[email.trim().toLowerCase()],limit:1);
  return matches.isNotEmpty;
}
Future<void> registerFirstManager(String name,String email) async {
  final all=await db!.query('users');
  if(all.isNotEmpty)throw StateError('Manager account already exists.');
  final normalized=email.trim().toLowerCase();
  final id=await db!.insert('users',{'name':name.trim(),'username':normalized,'email':normalized,'role':'manager','pin_hash':'','active':1});
  final row=await db!.query('users',where:'id=?',whereArgs:[id],limit:1);
  currentUser=row.first;await refreshUsers();notifyListeners();
}
Future<void> addStaff(String name,String email) async {
  final normalized=email.toLowerCase().trim();
  await db!.insert('users',{'name':name.trim(),'username':normalized,'email':normalized,'role':'employee','pin_hash':'','active':1});
  await refreshUsers();
}
 void logout(){unawaited(FirebaseAuth.instance.signOut());currentUser=null;cart.clear();notifyListeners();}
 Future<void> setUserActive(int id,bool active) async {await db!.update('users',{'active':active?1:0},where:'id=? AND role=?',whereArgs:[id,'employee']);await refreshUsers();}
 Future<void> refresh() async {products=await db!.query('products',orderBy:'name COLLATE NOCASE');sales=await db!.query('sales',orderBy:'id DESC');notifyListeners();}
 Future<void> set(String k,String v) async {await db!.insert('prefs',{'k':k,'v':v},conflictAlgorithm:ConflictAlgorithm.replace);if(k=='lang')lang=v;if(k=='currency')currency=v;notifyListeners();}
 Future<void> save(String name,double price,int stock,[int? id]) async {final m={'name':name,'price':price,'stock':stock};if(id==null){await db!.insert('products',m);}else{await db!.update('products',m,where:'id=?',whereArgs:[id]);}await refresh();}
 Future<void> remove(int id) async {await db!.delete('products',where:'id=?',whereArgs:[id]);cart.remove(id);await refresh();}
 void add(int id){final x=products.firstWhere((v)=>v['id']==id);if((cart[id]??0)<(x['stock'] as int)){cart[id]=(cart[id]??0)+1;notifyListeners();}}
 void qty(int id,int delta){final q=(cart[id]??0)+delta;if(q<=0){cart.remove(id);}else{final x=products.firstWhere((v)=>v['id']==id);if(q<=(x['stock'] as int))cart[id]=q;}notifyListeners();}
 double get total=>cart.entries.fold<double>(0,(a,e)=>a+((products.firstWhere((x)=>x['id']==e.key)['price'] as num).toDouble()*e.value*(rates[currency]??1)));
 int get itemCount=>cart.values.fold<int>(0,(a,b)=>a+b);
 String money(num n,[String? c])=>'${NumberFormat('#,##0.##').format(n)} ${c??currency}';
 Future<bool> checkout() async {
  if(cart.isEmpty)return false;
  await db!.transaction((tx) async {
   final id=await tx.insert('sales',{'total':total,'currency':currency,'created':DateTime.now().toIso8601String()});
   for(final e in cart.entries){final x=products.firstWhere((v)=>v['id']==e.key);await tx.insert('lines',{'sale_id':id,'name':x['name'],'qty':e.value,'total':(x['price'] as num)*e.value*(rates[currency]??1)});await tx.rawUpdate('UPDATE products SET stock=stock-? WHERE id=?',[e.value,e.key]);}
  });
  cart.clear();await refresh();return true;
 }
 double get today {final d=DateTime.now();return sales.where((x){final v=DateTime.parse(x['created'] as String);return v.year==d.year&&v.month==d.month&&v.day==d.day;}).fold<double>(0,(a,x)=>a+(x['total'] as num).toDouble());}
}

class CashierApp extends StatelessWidget {
 const CashierApp({super.key});
 @override Widget build(BuildContext context)=>AnimatedBuilder(animation:DB.i,builder:(context,_){
  final s=DB.i;
  return MaterialApp(title:'CASHIER by MZ',debugShowCheckedModeBanner:false,
   theme:ThemeData(useMaterial3:true,scaffoldBackgroundColor:canvas,colorScheme:ColorScheme.fromSeed(seedColor:teal,primary:teal),
    appBarTheme:const AppBarTheme(backgroundColor:canvas,foregroundColor:ink,elevation:0),
    cardTheme:CardThemeData(color:Colors.white,elevation:0,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(18),side:const BorderSide(color:Color(0xFFE8EDF3)))),
    inputDecorationTheme:InputDecorationTheme(filled:true,fillColor:Colors.white,contentPadding:const EdgeInsets.symmetric(horizontal:16,vertical:14),
     border:OutlineInputBorder(borderRadius:BorderRadius.circular(14),borderSide:const BorderSide(color:Color(0xFFE3EAF1))),
     enabledBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(14),borderSide:const BorderSide(color:Color(0xFFE3EAF1))),
     focusedBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(14),borderSide:const BorderSide(color:teal,width:1.5)))),
   home:Directionality(textDirection:s.lang=='ar'?ui.TextDirection.rtl:ui.TextDirection.ltr,child:const AuthGate()));
 });
}
class AuthGate extends StatefulWidget {const AuthGate({super.key});@override State<AuthGate> createState()=>_AuthGateState();}
class _AuthGateState extends State<AuthGate> {
 bool _restoring=true;
 @override void initState(){super.initState();_restore();}
 Future<void> _restore() async {
  final user=FirebaseAuth.instance.currentUser;
  if(user!=null){
   await user.reload();
   final refreshed=FirebaseAuth.instance.currentUser;
   if(refreshed==null||!refreshed.emailVerified){await FirebaseAuth.instance.signOut();}
   else if(refreshed.email!=null){
    final allowed=await DB.i.authorizeEmail(refreshed.email!);
    if(allowed==null)await FirebaseAuth.instance.signOut();
   }
  }
  if(mounted)setState(()=>_restoring=false);
 }
 @override Widget build(BuildContext context){if(_restoring)return const Scaffold(body:Center(child:CircularProgressIndicator()));if(DB.i.currentUser!=null)return const MainShell();return const AccessScreen();}
}
String _authError(String code){switch(code){
 case 'invalid-email':return 'البريد الإلكتروني غير صحيح.';
 case 'user-disabled':return 'هذا الحساب معطّل.';
 case 'user-not-found':case 'wrong-password':case 'invalid-credential':return 'البريد الإلكتروني أو كلمة المرور غير صحيحة.';
 case 'email-already-in-use':return 'هذا البريد لديه حساب بالفعل. استخدم «نسيت كلمة المرور؟» لتعيين كلمة مرور.';
 case 'weak-password':return 'كلمة المرور ضعيفة. استخدم 6 أحرف على الأقل.';
 case 'too-many-requests':return 'محاولات كثيرة. حاول لاحقاً.';
 case 'network-request-failed':return 'تحقق من اتصال الإنترنت وحاول مجدداً.';
 default:return 'تعذر إكمال العملية. ($code)';
}}
class AccessScreen extends StatefulWidget {const AccessScreen({super.key});@override State<AccessScreen> createState()=>_AccessScreenState();}
class _AccessScreenState extends State<AccessScreen>{
 final email=TextEditingController(),password=TextEditingController(),name=TextEditingController();
 bool busy=false,register=false,showPassword=false;
 @override void dispose(){email.dispose();password.dispose();name.dispose();super.dispose();}
 void message(String value){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(value)));}
 Future<void> submit() async {
  final address=email.text.trim().toLowerCase(),pass=password.text,ar=DB.i.lang=='ar';
  if(!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(address)){message(ar?'أدخل بريداً إلكترونياً صحيحاً.':'Enter a valid email address.');return;}
  if(pass.length<6){message(ar?'كلمة المرور يجب أن تكون 6 أحرف على الأقل.':'Password must be at least 6 characters.');return;}
  if(register&&DB.i.users.isEmpty&&name.text.trim().isEmpty){message(ar?'أدخل اسم المدير.':'Enter the manager name.');return;}
  setState(()=>busy=true);
  try{
   if(register){
    if(!await DB.i.isEmailAllowed(address)){message(ar?'هذا البريد غير مضاف من المدير إلى فريق العمل.':'This email is not on the store team list.');}
    else{
     final credential=await FirebaseAuth.instance.createUserWithEmailAndPassword(email:address,password:pass);
     await credential.user?.sendEmailVerification();
     if(DB.i.users.isEmpty){await DB.i.registerFirstManager(name.text,address);}
     else{final allowed=await DB.i.authorizeEmail(credential.user?.email??address);if(allowed==null){await FirebaseAuth.instance.signOut();message(ar?'لا تملك صلاحية الدخول إلى هذا المتجر.':'This account is not authorized for this store.');}}
     await FirebaseAuth.instance.signOut();
     DB.i.currentUser=null;
     message(ar?'تم إنشاء الحساب. افتح رسالة التحقق في بريدك الإلكتروني، ثم سجّل الدخول.':'Account created. Verify your email, then sign in.');
    }
   }else{
    final credential=await FirebaseAuth.instance.signInWithEmailAndPassword(email:address,password:pass);
    await credential.user?.reload();
    final signedIn=FirebaseAuth.instance.currentUser;
    if(signedIn==null||!signedIn.emailVerified){
     await signedIn?.sendEmailVerification();
     await FirebaseAuth.instance.signOut();
     message(ar?'يجب تأكيد بريدك الإلكتروني أولاً. أرسلنا إليك رابط التحقق؛ افحص الوارد والرسائل غير المرغوب فيها.':'Verify your email first. A verification link has been sent; check your inbox and spam folder.');
    }else{
     final allowed=await DB.i.authorizeEmail(signedIn.email??address);
     if(allowed==null){await FirebaseAuth.instance.signOut();message(ar?'هذا البريد غير مسجل ضمن فريق المتجر أو أن الحساب معطّل.':'This email is not authorized for this store or the account is disabled.');}
    }
   }
  }on FirebaseAuthException catch(e){message(_authError(e.code));}
  catch(e){message(ar?'تعذر إكمال العملية: $e':'Could not complete: $e');}
  if(mounted)setState(()=>busy=false);
 }
 Future<void> resetPassword() async {
  final address=email.text.trim().toLowerCase(),ar=DB.i.lang=='ar';
  if(!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(address)){message(ar?'أدخل بريدك الإلكتروني أولاً لإرسال رابط إعادة تعيين كلمة المرور.':'Enter your email first.');return;}
  setState(()=>busy=true);
  try{await FirebaseAuth.instance.sendPasswordResetEmail(email:address);message(ar?'إذا كان البريد مسجلاً، فسيصلك رابط إعادة تعيين كلمة المرور.':'If the email is registered, a password reset link will be sent.');}
  on FirebaseAuthException catch(e){message(_authError(e.code));}
  if(mounted)setState(()=>busy=false);
 }
 @override Widget build(BuildContext context){
  final ar=DB.i.lang=='ar',firstManager=DB.i.users.isEmpty;
  return Scaffold(body:Center(child:SingleChildScrollView(padding:const EdgeInsets.all(24),child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:420),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
   const SizedBox(height:28),const Center(child:BrandMark()),const SizedBox(height:20),
   const Center(child:Text('CASHIER',style:TextStyle(fontSize:27,fontWeight:FontWeight.w900,letterSpacing:2,color:navy))),
   const Center(child:Text('BY MZ',style:TextStyle(color:teal,fontWeight:FontWeight.w900,letterSpacing:3))),
   const SizedBox(height:34),
   Text(register?(firstManager?(ar?'إنشاء حساب المدير':'Create manager account'):(ar?'تفعيل حساب الموظف':'Activate employee account')):(ar?'تسجيل الدخول':'Sign in'),textAlign:TextAlign.center,style:const TextStyle(fontSize:22,fontWeight:FontWeight.w900,color:ink)),
   const SizedBox(height:8),Text(ar?'سجّل الدخول باستخدام بريدك الإلكتروني وكلمة المرور.':'Sign in with your email and password.',textAlign:TextAlign.center,style:const TextStyle(color:muted,fontSize:12)),
   const SizedBox(height:24),
   if(register&&firstManager)TextField(controller:name,textInputAction:TextInputAction.next,decoration:InputDecoration(labelText:ar?'اسم المدير':'Manager name',prefixIcon:const Icon(Icons.person_outline))),
   if(register&&firstManager)const SizedBox(height:12),
   TextField(controller:email,keyboardType:TextInputType.emailAddress,autofillHints:const [AutofillHints.email],textInputAction:TextInputAction.next,decoration:InputDecoration(labelText:ar?'البريد الإلكتروني':'Email address',prefixIcon:const Icon(Icons.email_outlined))),
   const SizedBox(height:12),
   TextField(controller:password,obscureText:!showPassword,autofillHints:const [AutofillHints.password],onSubmitted:(_){if(!busy)submit();},decoration:InputDecoration(labelText:ar?'كلمة المرور':'Password',prefixIcon:const Icon(Icons.lock_outline),suffixIcon:IconButton(onPressed:()=>setState(()=>showPassword=!showPassword),icon:Icon(showPassword?Icons.visibility_off:Icons.visibility)))),
   const SizedBox(height:16),
   FilledButton.icon(onPressed:busy?null:submit,style:FilledButton.styleFrom(backgroundColor:navy,minimumSize:const Size.fromHeight(52),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14))),icon:busy?const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white)):Icon(register?Icons.person_add_alt_1:Icons.login_rounded),label:Text(busy?(ar?'يرجى الانتظار...':'Please wait...'):(register?(ar?'إنشاء الحساب':'Create account'):(ar?'دخول':'Sign in')))),
   if(!register)TextButton(onPressed:busy?null:resetPassword,child:Text(ar?'نسيت كلمة المرور؟':'Forgot password?')),
   const SizedBox(height:8),
   TextButton(onPressed:busy?null:()=>setState(()=>register=!register),child:Text(register?(ar?'لديك حساب؟ سجّل الدخول':'Already have an account? Sign in'):(firstManager?(ar?'إنشاء حساب المدير لأول مرة':'Create the first manager account'):(ar?'تفعيل حساب موظف تمت إضافته':'Activate an invited employee account')))),
   const SizedBox(height:20),Text(ar?'الموظفون يجب أن يستخدموا البريد الذي أضافه المدير إلى قائمة الفريق.':'Employees must use the email address added by the manager.',textAlign:TextAlign.center,style:const TextStyle(color:muted,fontSize:11))
  ])))));}
}

class BrandMark extends StatelessWidget {const BrandMark({super.key});@override Widget build(BuildContext context)=>Container(width:44,height:44,decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF071A3A),Color(0xFF123D75)],begin:Alignment.topLeft,end:Alignment.bottomRight),borderRadius:BorderRadius.circular(14),border:Border.all(color:teal.withOpacity(.35))),alignment:Alignment.center,child:const Text('C',style:TextStyle(fontSize:31,fontWeight:FontWeight.w900,fontStyle:FontStyle.italic,color:Color(0xFF21D9F4),height:1)));}
class MainShell extends StatefulWidget {const MainShell({super.key});@override State<MainShell> createState()=>_MainShellState();}
class _MainShellState extends State<MainShell>{
 int tab=0;
 @override Widget build(BuildContext context){
  return AnimatedBuilder(animation:DB.i,builder:(context,_){
   final s=DB.i;final pages=[const DashboardScreen(),const POSScreen(),const ProductsScreen(),const ReportsScreen(),const SettingsScreen()];
   final icons=[Icons.grid_view_rounded,Icons.point_of_sale_rounded,Icons.inventory_2_rounded,Icons.query_stats_rounded,Icons.tune_rounded];
   return Scaffold(
    appBar:AppBar(toolbarHeight:72,title:Row(children:[const BrandMark(),const SizedBox(width:12),const Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.center,children:[Text('CASHIER',style:TextStyle(fontSize:17,fontWeight:FontWeight.w900,letterSpacing:1.1)),Text('BUSINESS MANAGEMENT',style:TextStyle(fontSize:9,color:muted,fontWeight:FontWeight.w700,letterSpacing:1.1))])]),
     actions:[IconButton(tooltip:s.lang=='ar'?'آلة حاسبة':'Calculator',onPressed:()=>showCalculatorDialog(context,s.lang),icon:const Icon(Icons.calculate_outlined)),if(s.isManager)IconButton(onPressed:()=>setState(()=>tab=4),icon:const Icon(Icons.tune_rounded)),Padding(padding:const EdgeInsetsDirectional.only(end:8,start:4),child:Center(child:Text(s.currentUser?['name'] as String? ?? 'MZ',style:const TextStyle(fontSize:11,fontWeight:FontWeight.w700,color:muted)))),IconButton(tooltip:s.lang=='ar'?'تسجيل الخروج':'Sign out',onPressed:s.logout,icon:const Icon(Icons.logout_rounded))]),
    body:s.isManager?IndexedStack(index:tab,children:pages):const POSScreen(),
    bottomNavigationBar:s.isManager?NavigationBar(height:70,backgroundColor:Colors.white,indicatorColor:teal.withOpacity(.13),selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),destinations:[for(int i=0;i<5;i++)NavigationDestination(icon:Icon(icons[i]),selectedIcon:Icon(icons[i],color:teal),label:s.t(i))]):NavigationBar(height:70,backgroundColor:Colors.white,selectedIndex:0,destinations:[NavigationDestination(icon:const Icon(Icons.point_of_sale_rounded,color:teal),label:s.t(1))]));
  });
 }
}
class PageHeading extends StatelessWidget {
 final String title,subtitle;final Widget? trailing;
 const PageHeading({super.key,required this.title,required this.subtitle,this.trailing});
 @override Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.fromLTRB(18,8,18,18),child:Row(children:[
  Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:const TextStyle(fontSize:23,fontWeight:FontWeight.w900,color:ink)),const SizedBox(height:4),Text(subtitle,style:const TextStyle(fontSize:12,color:muted))])),
  if(trailing!=null)trailing!,
 ]));
}
class DashboardScreen extends StatelessWidget {
 const DashboardScreen({super.key});
 @override Widget build(BuildContext context){
  final s=DB.i;final low=s.products.where((x)=>(x['stock'] as int)<=5).length;
  return ListView(padding:const EdgeInsets.only(bottom:20),children:[
   PageHeading(title:s.t(0),subtitle:DateFormat('EEEE, d MMMM yyyy').format(DateTime.now())),
   Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF10243D),Color(0xFF1B4965)],begin:Alignment.topLeft,end:Alignment.bottomRight),borderRadius:BorderRadius.circular(22),boxShadow:[BoxShadow(color:navy.withOpacity(.16),blurRadius:18,offset:const Offset(0,8))]),
    child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
     Row(children:[const Icon(Icons.account_balance_wallet_outlined,color:teal),const SizedBox(width:8),Text(s.t(5),style:const TextStyle(color:Colors.white70,fontWeight:FontWeight.w600)),const Spacer(),const Icon(Icons.more_horiz,color:Colors.white70)]),
     const SizedBox(height:15),Text(s.money(s.today),style:const TextStyle(color:Colors.white,fontSize:30,fontWeight:FontWeight.w900)),
     const SizedBox(height:5),Text('${s.sales.length} ${s.t(16)}',style:const TextStyle(color:Colors.white60,fontSize:11)),
     const SizedBox(height:16),Row(children:[_pill(Icons.point_of_sale,s.t(1)),const SizedBox(width:8),_pill(Icons.inventory_2_outlined,s.t(2))])
    ]))),
   Padding(padding:const EdgeInsets.fromLTRB(18,22,18,10),child:Text(s.lang=='ar'?'ملخص المتجر':'Store overview',style:const TextStyle(fontWeight:FontWeight.w900,fontSize:16,color:ink))),
   Padding(padding:const EdgeInsets.symmetric(horizontal:14),child:GridView.count(crossAxisCount:2,shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),mainAxisSpacing:10,crossAxisSpacing:10,childAspectRatio:1.55,children:[
    _stat(Icons.receipt_long_rounded,s.lang=='ar'?'عدد المبيعات':'Transactions',s.sales.length.toString(),const Color(0xFF2878D0)),
    _stat(Icons.inventory_2_rounded,s.t(2),s.products.length.toString(),teal),
    _stat(Icons.warning_amber_rounded,s.lang=='ar'?'مخزون منخفض':'Low stock',low.toString(),const Color(0xFFE49A35)),
    _stat(Icons.shopping_basket_outlined,s.lang=='ar'?'وحدات في المخزون':'Units in stock',s.products.fold<int>(0,(a,x)=>a+(x['stock'] as int)).toString(),const Color(0xFF8766C5)),
   ])),
   Padding(padding:const EdgeInsets.fromLTRB(18,22,18,8),child:Text(s.t(16),style:const TextStyle(fontWeight:FontWeight.w900,fontSize:16,color:ink))),
   if(s.sales.isEmpty)_empty(Icons.receipt_long_outlined,s.t(21),s.lang=='ar'?'ستظهر عمليات البيع هنا بعد إتمام أول فاتورة.':'Sales will appear here after your first checkout.')
   else ...s.sales.take(5).map((x)=>saleTile(x)),
   Padding(padding:const EdgeInsets.fromLTRB(16,12,16,0),child:Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:teal.withOpacity(.08),borderRadius:BorderRadius.circular(16)),child:Row(children:[const Icon(Icons.shield_outlined,color:teal),const SizedBox(width:10),Expanded(child:Text(s.lang=='ar'?'بياناتك محفوظة محلياً على هذا الجهاز.':'Your data is stored locally on this device.',style:const TextStyle(color:ink,fontSize:12,fontWeight:FontWeight.w600)))])))
  ]);
 }
 Widget _pill(IconData icon,String label)=>Expanded(child:Container(padding:const EdgeInsets.symmetric(vertical:10,horizontal:8),decoration:BoxDecoration(color:Colors.white.withOpacity(.08),borderRadius:BorderRadius.circular(11),border:Border.all(color:Colors.white24)),child:Row(mainAxisAlignment:MainAxisAlignment.center,children:[Icon(icon,color:teal,size:15),const SizedBox(width:6),Flexible(child:Text(label,style:const TextStyle(color:Colors.white,fontSize:11),overflow:TextOverflow.ellipsis))])));
 Widget _stat(IconData icon,String label,String value,Color color)=>Card(child:Padding(padding:const EdgeInsets.all(13),child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
  Row(children:[Container(padding:const EdgeInsets.all(7),decoration:BoxDecoration(color:color.withOpacity(.12),borderRadius:BorderRadius.circular(10)),child:Icon(icon,color:color,size:17)),const Spacer(),const Icon(Icons.more_horiz,color:Color(0xFFB7C2CE),size:18)]),
  Text(value,style:const TextStyle(fontSize:21,fontWeight:FontWeight.w900,color:ink)),Text(label,style:const TextStyle(fontSize:11,color:muted,fontWeight:FontWeight.w600),maxLines:1,overflow:TextOverflow.ellipsis)
 ])));
}
class POSScreen extends StatefulWidget {const POSScreen({super.key});@override State<POSScreen> createState()=>_POSScreenState();}
class _POSScreenState extends State<POSScreen>{
 final search=TextEditingController();@override void dispose(){search.dispose();super.dispose();}
 @override Widget build(BuildContext context){
  final s=DB.i;final list=s.products.where((x)=>(x['name'] as String).toLowerCase().contains(search.text.toLowerCase())).toList();
  return Column(children:[
   PageHeading(title:s.t(1),subtitle:s.lang=='ar'?'اختر المنتجات لإضافتها إلى الفاتورة':'Select products for the current order'),
   Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:TextField(controller:search,onChanged:(_)=>setState((){}),decoration:InputDecoration(hintText:s.lang=='ar'?'ابحث عن منتج...':'Search products...',prefixIcon:const Icon(Icons.search),suffixIcon:search.text.isEmpty?null:IconButton(onPressed:(){search.clear();setState((){});},icon:const Icon(Icons.close))))),
   const SizedBox(height:10),
   Expanded(child:list.isEmpty?_empty(Icons.inventory_2_outlined,s.t(15),s.lang=='ar'?'أضف منتجاتك أولاً للبدء في البيع.':'Add products to start selling.')
    :GridView.builder(padding:const EdgeInsets.all(14),itemCount:list.length,gridDelegate:const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent:190,childAspectRatio:1.15,crossAxisSpacing:10,mainAxisSpacing:10),itemBuilder:(context,i){
     final x=list[i];final stock=x['stock'] as int;final selected=s.cart[x['id']]??0;
     return InkWell(onTap:stock>selected?()=>s.add(x['id'] as int):null,borderRadius:BorderRadius.circular(18),child:Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[Container(width:36,height:36,decoration:BoxDecoration(color:teal.withOpacity(.1),borderRadius:BorderRadius.circular(11)),child:const Icon(Icons.inventory_2_outlined,color:teal,size:19)),const Spacer(),if(selected>0)CircleAvatar(radius:12,backgroundColor:teal,child:Text('$selected',style:const TextStyle(color:Colors.white,fontSize:11,fontWeight:FontWeight.bold)))]),
      const Spacer(),Text(x['name'] as String,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.w800,color:ink,fontSize:13)),
      const SizedBox(height:4),Text(s.money(x['price'] as num,'SDG'),style:const TextStyle(fontWeight:FontWeight.w900,color:teal,fontSize:13)),
      Row(children:[Expanded(child:Text('${s.t(12)}: $stock',style:TextStyle(fontSize:10,color:stock<=5?Colors.deepOrange:muted))),const Icon(Icons.add_circle_rounded,color:teal,size:20)])
     ]))));
    })),
   Container(color:Colors.white,padding:const EdgeInsets.fromLTRB(16,12,16,14),child:Column(children:[
    Row(children:[Expanded(child:Text('${s.t(6)} (${s.itemCount})',style:const TextStyle(fontWeight:FontWeight.w800,color:ink))),Text(s.money(s.total),style:const TextStyle(fontSize:20,fontWeight:FontWeight.w900,color:navy))]),
    if(s.cart.isNotEmpty)SizedBox(height:math.min(112,s.cart.length*36.0),child:ListView(shrinkWrap:true,children:s.cart.entries.map((e){final x=s.products.firstWhere((v)=>v['id']==e.key);return Row(children:[
     Expanded(child:Text(x['name'] as String,style:const TextStyle(fontSize:12))),IconButton(visualDensity:VisualDensity.compact,onPressed:()=>s.qty(e.key,-1),icon:const Icon(Icons.remove_circle_outline,size:18)),
     Text('${e.value}',style:const TextStyle(fontWeight:FontWeight.bold)),IconButton(visualDensity:VisualDensity.compact,onPressed:()=>s.qty(e.key,1),icon:const Icon(Icons.add_circle_outline,size:18))
    ]);}).toList())),
    const SizedBox(height:8),
    SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:s.cart.isEmpty?null:()async{final ok=await s.checkout();if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(ok?s.t(20):s.t(21)),behavior:SnackBarBehavior.floating));},
     icon:const Icon(Icons.lock_rounded,size:18),label:Text('${s.t(8)} • ${s.money(s.total)}'),style:FilledButton.styleFrom(backgroundColor:navy,minimumSize:const Size.fromHeight(48),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14)))))
   ]))
  ]);
 }
}
class ProductsScreen extends StatelessWidget {
 const ProductsScreen({super.key});
 @override Widget build(BuildContext context){
  final s=DB.i;
  return Column(children:[
   PageHeading(title:s.t(2),subtitle:s.lang=='ar'?'إدارة الأصناف والأسعار والكميات':'Manage items, prices and stock',trailing:FilledButton.icon(onPressed:()=>productDialog(context),icon:const Icon(Icons.add,size:18),label:Text(s.t(9)))),
   Expanded(child:s.products.isEmpty?_empty(Icons.inventory_2_outlined,s.t(15),s.lang=='ar'?'ابدأ بإضافة أول منتج إلى متجرك.':'Add your first item to your store.')
    :ListView.separated(padding:const EdgeInsets.fromLTRB(14,0,14,18),itemCount:s.products.length,separatorBuilder:(_,__)=>const SizedBox(height:7),itemBuilder:(context,i){
     final x=s.products[i];final stock=x['stock'] as int;
     return Card(child:ListTile(contentPadding:const EdgeInsets.symmetric(horizontal:13,vertical:5),
      leading:Container(width:43,height:43,decoration:BoxDecoration(color:teal.withOpacity(.1),borderRadius:BorderRadius.circular(13)),child:const Icon(Icons.inventory_2_outlined,color:teal)),
      title:Text(x['name'] as String,style:const TextStyle(fontWeight:FontWeight.w800,color:ink)),
      subtitle:Text('${s.t(12)}: $stock',style:TextStyle(color:stock<=5?Colors.deepOrange:muted,fontSize:11)),
      trailing:Column(mainAxisAlignment:MainAxisAlignment.center,crossAxisAlignment:CrossAxisAlignment.end,children:[
       Text(s.money(x['price'] as num,'SDG'),style:const TextStyle(fontWeight:FontWeight.w900,color:navy)),
       PopupMenuButton<String>(padding:EdgeInsets.zero,onSelected:(v)async{if(v=='edit')await productDialog(context,x);if(v=='delete')await _deleteProduct(context,x);},itemBuilder:(_)=>[
        PopupMenuItem(value:'edit',child:Text(s.lang=='ar'?'تعديل':'Edit')),PopupMenuItem(value:'delete',child:Text(s.lang=='ar'?'حذف':'Delete'))
       ],child:const Icon(Icons.more_horiz,color:muted))
      ])));
    }))
  ]);
 }
}
Future<void> _deleteProduct(BuildContext context,Map<String,Object?> x)async{
 final s=DB.i;final yes=await showDialog<bool>(context:context,builder:(d)=>AlertDialog(title:Text(s.lang=='ar'?'حذف المنتج؟':'Delete product?'),
  content:Text(s.lang=='ar'?'سيتم حذف ${x['name']} من قائمة المنتجات.':'${x['name']} will be removed from products.'),
  actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:Text(s.t(14))),FilledButton(onPressed:()=>Navigator.pop(d,true),child:Text(s.lang=='ar'?'حذف':'Delete'))]));
 if(yes==true)await s.remove(x['id'] as int);
}
Future<void> productDialog(BuildContext context,[Map<String,Object?>? x])async{
 final s=DB.i;final name=TextEditingController(text:x==null?'':x['name'] as String);final price=TextEditingController(text:x==null?'':x['price'].toString());final stock=TextEditingController(text:x==null?'':x['stock'].toString());final key=GlobalKey<FormState>();
 await showDialog(context:context,builder:(d)=>AlertDialog(title:Text(x==null?s.t(9):s.lang=='ar'?'تعديل المنتج':'Edit product'),
  content:Form(key:key,child:Column(mainAxisSize:MainAxisSize.min,children:[
   TextFormField(controller:name,decoration:InputDecoration(labelText:s.t(10)),validator:(v)=>v==null||v.trim().isEmpty?(s.lang=='ar'?'أدخل اسم المنتج':'Enter a product name'):null),
   const SizedBox(height:10),TextFormField(controller:price,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:InputDecoration(labelText:s.t(11)),validator:(v){final n=double.tryParse(v??'');return n==null||n<0?(s.lang=='ar'?'أدخل سعراً صحيحاً':'Enter a valid price'):null;}),
   const SizedBox(height:10),TextFormField(controller:stock,keyboardType:TextInputType.number,decoration:InputDecoration(labelText:s.t(12)),validator:(v){final n=int.tryParse(v??'');return n==null||n<0?(s.lang=='ar'?'أدخل كمية صحيحة':'Enter a valid quantity'):null;})
  ])),
  actions:[TextButton(onPressed:()=>Navigator.pop(d),child:Text(s.t(14))),FilledButton(onPressed:()async{if(!key.currentState!.validate())return;await s.save(name.text.trim(),double.parse(price.text),int.parse(stock.text),x==null?null:x['id'] as int);if(d.mounted)Navigator.pop(d);},child:Text(s.t(13)))]
 ));
}
Future<void> staffDialog(BuildContext context) async {
 final s=DB.i;final name=TextEditingController(),email=TextEditingController();final key=GlobalKey<FormState>();
 await showDialog(context:context,builder:(d)=>AlertDialog(
  title:Text(s.lang=='ar'?'إضافة موظف':'Add employee'),
  content:Form(key:key,child:Column(mainAxisSize:MainAxisSize.min,children:[
   TextFormField(controller:name,decoration:InputDecoration(labelText:s.lang=='ar'?'اسم الموظف':'Employee name'),validator:(v)=>v==null||v.trim().isEmpty?'Required':null),
   const SizedBox(height:10),
   TextFormField(controller:email,keyboardType:TextInputType.emailAddress,decoration:InputDecoration(labelText:s.lang=='ar'?'البريد الإلكتروني للموظف':'Employee email'),validator:(v)=>v==null||!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())?'Enter a valid email':null)
  ])),
  actions:[TextButton(onPressed:()=>Navigator.pop(d),child:Text(s.t(14))),FilledButton(onPressed:()async{
   if(!key.currentState!.validate())return;
   try{await s.addStaff(name.text,email.text);if(d.mounted){Navigator.pop(d);ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s.lang=='ar'?'تمت إضافة الموظف. يمكنه إنشاء حسابه باستخدام البريد المضاف وكلمة مرور.':'Employee added. They can create an account using this email and a password.')));}}
   catch(e){if(d.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s.lang=='ar'?'تعذرت إضافة الموظف: $e':'Could not add employee: $e')));}
  },child:Text(s.lang=='ar'?'إضافة الموظف':'Add employee'))]));
 name.dispose();email.dispose();
}

class ReportsScreen extends StatelessWidget {
 const ReportsScreen({super.key});
 @override Widget build(BuildContext context){
  final s=DB.i;
  return ListView(padding:const EdgeInsets.only(bottom:18),children:[
   PageHeading(title:s.t(3),subtitle:s.lang=='ar'?'متابعة أداء المبيعات':'Track your sales performance'),
   Padding(padding:const EdgeInsets.symmetric(horizontal:14),child:Row(children:[Expanded(child:_metric(s.lang=='ar'?'إجمالي اليوم':'Today',s.money(s.today),Icons.payments_outlined)),const SizedBox(width:10),Expanded(child:_metric(s.lang=='ar'?'عدد الفواتير':'Invoices',s.sales.length.toString(),Icons.receipt_long_outlined))])),
   Padding(padding:const EdgeInsets.fromLTRB(18,22,18,10),child:Text(s.t(16),style:const TextStyle(fontWeight:FontWeight.w900,fontSize:16,color:ink))),
   if(s.sales.isEmpty)_empty(Icons.query_stats_outlined,s.t(21),s.lang=='ar'?'ستظهر تقاريرك بعد تسجيل المبيعات.':'Reports will appear after sales are recorded.') else ...s.sales.map((x)=>saleTile(x))
  ]);
 }
 Widget _metric(String label,String value,IconData icon)=>Card(child:Padding(padding:const EdgeInsets.all(15),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(icon,color:teal),const SizedBox(height:13),Text(value,style:const TextStyle(fontSize:19,fontWeight:FontWeight.w900,color:navy)),Text(label,style:const TextStyle(fontSize:11,color:muted))])));
}
class SettingsScreen extends StatelessWidget {
 const SettingsScreen({super.key});
 @override Widget build(BuildContext context){
  final s=DB.i;final langs={'ar':'العربية','en':'English','fr':'Français','es':'Español','tr':'Türkçe'};
  return ListView(padding:const EdgeInsets.only(bottom:24),children:[
   PageHeading(title:s.t(4),subtitle:s.lang=='ar'?'خصص التطبيق حسب احتياجات متجرك':'Customize your store experience'),
   _section(s.lang=='ar'?'التفضيلات':'Preferences',[
    ListTile(leading:_icon(Icons.language),title:Text(s.t(17)),subtitle:Text(langs[s.lang]!),trailing:const Icon(Icons.chevron_right),onTap:()=>_choose(context,s.lang=='ar'?'اختر اللغة':'Choose language',langs,s.lang,(v)=>s.set('lang',v))),
    ListTile(leading:_icon(Icons.currency_exchange),title:Text(s.t(18)),subtitle:Text(s.currency),trailing:const Icon(Icons.chevron_right),onTap:()=>_choose(context,s.lang=='ar'?'اختر العملة':'Choose currency',{for(final c in currencies)c:c},s.currency,(v)=>s.set('currency',v)))
   ]),
   _section(s.lang=='ar'?'فريق العمل':'Team management',[
    ListTile(leading:_icon(Icons.person_add_alt_1),title:Text(s.lang=='ar'?'إضافة موظف':'Add employee'),subtitle:Text(s.lang=='ar'?'إضافة بريد الموظف للسماح له بإنشاء حساب':'Add employee email to allow account registration'),trailing:const Icon(Icons.add_circle_outline,color:teal),onTap:()=>staffDialog(context)),
    ...s.users.where((u)=>u['role']=='employee').map((u)=>ListTile(leading:_icon(Icons.badge_outlined),title:Text(u['name'] as String),subtitle:Text(u['email'] as String? ?? ''),trailing:Switch(value:(u['active'] as int)==1,onChanged:(v)=>s.setUserActive(u['id'] as int,v))))
   ]),
   _section(s.lang=='ar'?'الحساب الحالي':'Current account',[ListTile(leading:_icon(Icons.account_circle_outlined),title:Text(s.currentUser?['name'] as String? ?? ''),subtitle:Text(s.isManager?(s.lang=='ar'?'مدير':'Manager'):(s.lang=='ar'?'موظف':'Employee')),trailing:TextButton(onPressed:s.logout,child:Text(s.lang=='ar'?'خروج':'Logout')))]),
   _section(s.lang=='ar'?'التطبيق':'Application',[ListTile(leading:_icon(Icons.info_outline),title:Text(s.t(19)),subtitle:const Text('CASHIER by MZ'),trailing:const Icon(Icons.chevron_right),onTap:()=>showAboutDialog(context:context,applicationName:'CASHIER',applicationVersion:'1.0.0',applicationLegalese:'© 2026 MZ'))]),
   Padding(padding:const EdgeInsets.all(20),child:Column(children:[const BrandMark(),const SizedBox(height:10),const Text('CASHIER',style:TextStyle(fontSize:18,fontWeight:FontWeight.w900,letterSpacing:1.5,color:navy)),const Text('BY MZ',style:TextStyle(color:teal,fontWeight:FontWeight.w900,letterSpacing:2)),const SizedBox(height:6),const Text('Version 1.0.0',style:TextStyle(color:muted,fontSize:11))])),
   Padding(padding:const EdgeInsets.symmetric(horizontal:18),child:Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:Colors.orange.withOpacity(.08),borderRadius:BorderRadius.circular(13)),child:Text(s.lang=='ar'?'أسعار تحويل العملات الحالية تقديرية وثابتة داخل التطبيق. راجعها وحدّثها قبل الاعتماد على عملة غير عملة التسعير.':'Exchange rates are estimated and fixed in the app. Review them before using a currency other than the pricing currency.',style:const TextStyle(fontSize:11,color:ink))))
  ]);
 }
 Widget _icon(IconData icon)=>Container(padding:const EdgeInsets.all(9),decoration:BoxDecoration(color:teal.withOpacity(.1),borderRadius:BorderRadius.circular(11)),child:Icon(icon,color:teal,size:20));
 Widget _section(String title,List<Widget> children)=>Padding(padding:const EdgeInsets.fromLTRB(14,4,14,12),child:Card(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Padding(padding:const EdgeInsets.fromLTRB(15,14,15,4),child:Text(title,style:const TextStyle(fontSize:12,fontWeight:FontWeight.w900,color:muted))),...children])));
 Future<void> _choose(BuildContext context,String title,Map<String,String> options,String current,ValueChanged<String> onSelect)async{
  final result=await showModalBottomSheet<String>(context:context,showDragHandle:true,builder:(c)=>SafeArea(child:ListView(shrinkWrap:true,padding:const EdgeInsets.only(bottom:20),children:[
   Padding(padding:const EdgeInsets.all(16),child:Text(title,style:const TextStyle(fontSize:18,fontWeight:FontWeight.w900))),
   ...options.entries.map((e)=>ListTile(title:Text(e.value),trailing:e.key==current?const Icon(Icons.check_circle,color:teal):null,onTap:()=>Navigator.pop(c,e.key)))
  ])));
  if(result!=null)onSelect(result);
 }
}
Widget saleTile(Map<String,Object?> x){
 final s=DB.i;final date=DateTime.tryParse(x['created'] as String);
 return Padding(padding:const EdgeInsets.symmetric(horizontal:14,vertical:3),child:Card(child:ListTile(
  leading:Container(width:40,height:40,decoration:BoxDecoration(color:teal.withOpacity(.1),borderRadius:BorderRadius.circular(12)),child:const Icon(Icons.receipt_long_rounded,color:teal)),
  title:Text('Invoice #${x['id']}',style:const TextStyle(fontWeight:FontWeight.w800,color:ink)),
  subtitle:Text(date==null?'':DateFormat('d MMM, yyyy • HH:mm').format(date),style:const TextStyle(fontSize:10,color:muted)),
  trailing:Text(s.money(x['total'] as num,x['currency'] as String),style:const TextStyle(fontWeight:FontWeight.w900,color:navy,fontSize:12))
 )));
}
Widget _empty(IconData icon,String title,String subtitle)=>Center(child:Padding(padding:const EdgeInsets.all(28),child:Column(mainAxisSize:MainAxisSize.min,children:[
 Container(width:68,height:68,decoration:BoxDecoration(color:teal.withOpacity(.1),borderRadius:BorderRadius.circular(22)),child:Icon(icon,color:teal,size:30)),
 const SizedBox(height:14),Text(title,style:const TextStyle(fontWeight:FontWeight.w900,fontSize:15,color:ink)),
 const SizedBox(height:6),Text(subtitle,textAlign:TextAlign.center,style:const TextStyle(fontSize:11,color:muted,height:1.5))
])));
