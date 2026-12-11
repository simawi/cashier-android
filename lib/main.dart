import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:intl/intl.dart';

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

Future<void> main() async {WidgetsFlutterBinding.ensureInitialized();await DB.i.init();runApp(const CashierApp());}
class DB extends ChangeNotifier {
 DB._();static final i=DB._();Database? db;String lang='ar',currency='SDG';List<Map<String,Object?>> products=[],sales=[];Map<int,int> cart={};
 String t(int n)=>words[lang]![n];
 Future<void> init() async {
  db=await openDatabase(p.join(await getDatabasesPath(),'cashier.db'),version:1,onCreate:(d,v) async {
   await d.execute('CREATE TABLE products(id INTEGER PRIMARY KEY AUTOINCREMENT,name TEXT,price REAL,stock INTEGER)');
   await d.execute('CREATE TABLE sales(id INTEGER PRIMARY KEY AUTOINCREMENT,total REAL,currency TEXT,created TEXT)');
   await d.execute('CREATE TABLE lines(id INTEGER PRIMARY KEY AUTOINCREMENT,sale_id INTEGER,name TEXT,qty INTEGER,total REAL)');
   await d.execute('CREATE TABLE prefs(k TEXT PRIMARY KEY,v TEXT)');
  });
  for(final x in await db!.query('prefs')){if(x['k']=='lang')lang=x['v'] as String;if(x['k']=='currency')currency=x['v'] as String;}
  await refresh();
 }
 Future<void> refresh() async {products=await db!.query('products',orderBy:'name COLLATE NOCASE');sales=await db!.query('sales',orderBy:'id DESC');notifyListeners();}
 Future<void> set(String k,String v) async {await db!.insert('prefs',{'k':k,'v':v},conflictAlgorithm:ConflictAlgorithm.replace);if(k=='lang')lang=v;if(k=='currency')currency=v;notifyListeners();}
 Future<void> save(String name,double price,int stock,[int? id]) async {final m={'name':name,'price':price,'stock':stock};if(id==null){await db!.insert('products',m);}else{await db!.update('products',m,where:'id=?',whereArgs:[id]);}await refresh();}
 Future<void> remove(int id) async {await db!.delete('products',where:'id=?',whereArgs:[id]);cart.remove(id);await refresh();}
 void add(int id){final x=products.firstWhere((v)=>v['id']==id);if((cart[id]??0)<(x['stock'] as int)){cart[id]=(cart[id]??0)+1;notifyListeners();}}
 void qty(int id,int delta){final q=(cart[id]??0)+delta;if(q<=0){cart.remove(id);}else{final x=products.firstWhere((v)=>v['id']==id);if(q<=(x['stock'] as int))cart[id]=q;}notifyListeners();}
 double get total=>cart.entries.fold<double>(0,(a,e)=>a+((products.firstWhere((x)=>x['id']==e.key)['price'] as num).toDouble()*e.value*(rates[currency]??1)));
 int get itemCount=>cart.values.fold<int>(0,(a,b)=>a+b);
 String money(num n,[String? c])=>'${{NumberFormat('#,##0.##').format(n)} ${{c??currency}';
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
   home:Directionality(textDirection:s.lang=='ar'?ui.TextDirection.rtl:ui.TextDirection.ltr,child:const MainShell()));
 });
}
class BrandMark extends StatelessWidget {const BrandMark({super.key});@override Widget build(BuildContext context)=>Container(width:44,height:44,decoration:BoxDecoration(color:navy,borderRadius:BorderRadius.circular(14)),child:const Icon(Icons.shopping_bag_rounded,color:teal,size:24));}
class MainShell extends StatefulWidget {const MainShell({super.key});@override State<MainShell> createState()=>_MainShellState();}
class _MainShellState extends State<MainShell>{
 int tab=0;
 @override Widget build(BuildContext context){
  final s=DB.i;final pages=[const DashboardScreen(),const POSScreen(),const ProductsScreen(),const ReportsScreen(),const SettingsScreen()];
  final icons=[Icons.grid_view_rounded,Icons.point_of_sale_rounded,Icons.inventory_2_rounded,Icons.query_stats_rounded,Icons.tune_rounded];
  return Scaffold(
   appBar:AppBar(toolbarHeight:72,title:Row(children:[const BrandMark(),const SizedBox(width:12),const Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.center,children:[Text('CASHIER',style:TextStyle(fontSize:17,fontWeight:FontWeight.w900,letterSpacing:1.1)),Text('BUSINESS MANAGEMENT',style:TextStyle(fontSize:9,color:muted,fontWeight:FontWeight.w700,letterSpacing:1.1))])]),
    actions:[IconButton(onPressed:()=>setState(()=>tab=4),icon:const Icon(Icons.tune_rounded)),Padding(padding:const EdgeInsetsDirectional.only(end:16,start:4),child:CircleAvatar(backgroundColor:navy,child:const Text('MZ',style:TextStyle(color:teal,fontWeight:FontWeight.w900,fontSize:12))))]),
   body:IndexedStack(index:tab,children:pages),
   bottomNavigationBar:NavigationBar(height:70,backgroundColor:Colors.white,indicatorColor:teal.withOpacity(.13),selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),destinations:[for(int i=0;i<5;i++)NavigationDestination(icon:Icon(icons[i]),selectedIcon:Icon(icons[i],color:teal),label:s.t(i))]));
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
     const SizedBox(height:5),Text('${{s.sales.length} ${{s.t(16)}',style:const TextStyle(color:Colors.white60,fontSize:11)),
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
    :GridView.builder(padding:const EdgeInsets.all(14),itemCount:list.length,gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:2,childAspectRatio:1.15,crossAxisSpacing:10,mainAxisSpacing:10),itemBuilder:(context,i){
     final x=list[i];final stock=x['stock'] as int;final selected=s.cart[x['id']]??0;
     return InkWell(onTap:stock>selected?()=>s.add(x['id'] as int):null,borderRadius:BorderRadius.circular(18),child:Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[Container(width:36,height:36,decoration:BoxDecoration(color:teal.withOpacity(.1),borderRadius:BorderRadius.circular(11)),child:const Icon(Icons.inventory_2_outlined,color:teal,size:19)),const Spacer(),if(selected>0)CircleAvatar(radius:12,backgroundColor:teal,child:Text('$selected',style:const TextStyle(color:Colors.white,fontSize:11,fontWeight:FontWeight.bold)))]),
      const Spacer(),Text(x['name'] as String,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.w800,color:ink,fontSize:13)),
      const SizedBox(height:4),Text(s.money(x['price'] as num,'SDG'),style:const TextStyle(fontWeight:FontWeight.w900,color:teal,fontSize:13)),
      Row(children:[Expanded(child:Text('${{s.t(12)}: $stock',style:TextStyle(fontSize:10,color:stock<=5?Colors.deepOrange:muted))),const Icon(Icons.add_circle_rounded,color:teal,size:20)])
     ]))));
    })),
   Container(color:Colors.white,padding:const EdgeInsets.fromLTRB(16,12,16,14),child:Column(children:[
    Row(children:[Expanded(child:Text('${{s.t(6)} (${{s.itemCount})',style:const TextStyle(fontWeight:FontWeight.w800,color:ink))),Text(s.money(s.total),style:const TextStyle(fontSize:20,fontWeight:FontWeight.w900,color:navy))]),
    if(s.cart.isNotEmpty)SizedBox(height:Math.min(112,s.cart.length*36.0),child:ListView(shrinkWrap:true,children:s.cart.entries.map((e){final x=s.products.firstWhere((v)=>v['id']==e.key);return Row(children:[
     Expanded(child:Text(x['name'] as String,style:const TextStyle(fontSize:12))),IconButton(visualDensity:VisualDensity.compact,onPressed:()=>s.qty(e.key,-1),icon:const Icon(Icons.remove_circle_outline,size:18)),
     Text('${{e.value}',style:const TextStyle(fontWeight:FontWeight.bold)),IconButton(visualDensity:VisualDensity.compact,onPressed:()=>s.qty(e.key,1),icon:const Icon(Icons.add_circle_outline,size:18))
    ]);}).toList())),
    const SizedBox(height:8),
    SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:s.cart.isEmpty?null:()async{final ok=await s.checkout();if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(ok?s.t(20):s.t(21)),behavior:SnackBarBehavior.floating));},
     icon:const Icon(Icons.lock_rounded,size:18),label:Text('${{s.t(8)} • ${{s.money(s.total)}'),style:FilledButton.styleFrom(backgroundColor:navy,minimumSize:const Size.fromHeight(48),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14)))))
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
      subtitle:Text('${{s.t(12)}: $stock',style:TextStyle(color:stock<=5?Colors.deepOrange:muted,fontSize:11)),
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
  content:Text(s.lang=='ar'?'سيتم حذف ${{x['name']} من قائمة المنتجات.':'${{x['name']} will be removed from products.'),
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
  title:Text('Invoice #${{x['id']}',style:const TextStyle(fontWeight:FontWeight.w800,color:ink)),
  subtitle:Text(date==null?'':DateFormat('d MMM, yyyy • HH:mm').format(date),style:const TextStyle(fontSize:10,color:muted)),
  trailing:Text(s.money(x['total'] as num,x['currency'] as String),style:const TextStyle(fontWeight:FontWeight.w900,color:navy,fontSize:12))
 )));
}
Widget _empty(IconData icon,String title,String subtitle)=>Center(child:Padding(padding:const EdgeInsets.all(28),child:Column(mainAxisSize:MainAxisSize.min,children:[
 Container(width:68,height:68,decoration:BoxDecoration(color:teal.withOpacity(.1),borderRadius:BorderRadius.circular(22)),child:Icon(icon,color:teal,size:30)),
 const SizedBox(height:14),Text(title,style:const TextStyle(fontWeight:FontWeight.w900,fontSize:15,color:ink)),
 const SizedBox(height:6),Text(subtitle,textAlign:TextAlign.center,style:const TextStyle(fontSize:11,color:muted,height:1.5))
])));
