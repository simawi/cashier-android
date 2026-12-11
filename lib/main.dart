import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:intl/intl.dart';
const teal=Color(0xFF10B8B0), navy=Color(0xFF10243D);
const currencies=['SDG','USD','EUR','SAR','AED','EGP','GBP'];
const rates={'SDG':1.0,'USD':0.00067,'EUR':0.00062,'SAR':0.00251,'AED':0.00246,'EGP':0.032,'GBP':0.00053};
const words={'ar':['الرئيسية','نقطة البيع','المنتجات','التقارير','الإعدادات','مبيعات اليوم','السلة','الإجمالي','إتمام البيع','إضافة','اسم المنتج','السعر بالجنيه السوداني','المخزون','حفظ','إلغاء','لا توجد منتجات','سجل المبيعات','اللغة','العملة','حول التطبيق','تم حفظ البيع','لا توجد مبيعات','تطوير MZ'],'en':['Home','Point of Sale','Products','Reports','Settings','Today sales','Cart','Total','Checkout','Add','Product name','Price in SDG','Stock','Save','Cancel','No products','Sales history','Language','Currency','About app','Sale saved','No sales','Powered by MZ'],'fr':['Accueil','Vente','Produits','Rapports','Paramètres','Ventes du jour','Panier','Total','Valider','Ajouter','Nom du produit','Prix SDG','Stock','Enregistrer','Annuler','Aucun produit','Historique','Langue','Devise','À propos','Vente enregistrée','Aucune vente','Développé par MZ'],'es':['Inicio','Venta','Productos','Informes','Ajustes','Ventas de hoy','Carrito','Total','Cobrar','Añadir','Nombre','Precio SDG','Stock','Guardar','Cancelar','Sin productos','Historial','Idioma','Moneda','Acerca de','Venta guardada','Sin ventas','Desarrollado por MZ'],'tr':['Ana sayfa','Satış','Ürünler','Raporlar','Ayarlar','Bugünkü satış','Sepet','Toplam','Satışı tamamla','Ekle','Ürün adı','SDG fiyatı','Stok','Kaydet','İptal','Ürün yok','Satış geçmişi','Dil','Para birimi','Hakkında','Satış kaydedildi','Satış yok','MZ tarafından geliştirildi']};
Future<void> main() async {WidgetsFlutterBinding.ensureInitialized();await DB.i.init();runApp(const App());}
class DB extends ChangeNotifier {
 DB._();static final i=DB._();Database? db;String lang='ar',currency='SDG';List<Map<String,Object?>> products=[],sales=[];Map<int,int> cart={};
 String t(int n)=>words[lang]![n];
 Future<void> init() async {db=await openDatabase(p.join(await getDatabasesPath(),'cashier.db'),version:1,onCreate:(d,v) async {await d.execute('CREATE TABLE products(id INTEGER PRIMARY KEY AUTOINCREMENT,name TEXT,price REAL,stock INTEGER)');await d.execute('CREATE TABLE sales(id INTEGER PRIMARY KEY AUTOINCREMENT,total REAL,currency TEXT,created TEXT)');await d.execute('CREATE TABLE lines(id INTEGER PRIMARY KEY AUTOINCREMENT,sale_id INTEGER,name TEXT,qty INTEGER,total REAL)');await d.execute('CREATE TABLE prefs(k TEXT PRIMARY KEY,v TEXT)');});for(final x in await db!.query('prefs')){if(x['k']=='lang')lang=x['v'] as String;if(x['k']=='currency')currency=x['v'] as String;}await refresh();}
 Future<void> refresh() async {products=await db!.query('products');sales=await db!.query('sales',orderBy:'id DESC');notifyListeners();}
 Future<void> set(String k,String v) async {await db!.insert('prefs',{'k':k,'v':v},conflictAlgorithm:ConflictAlgorithm.replace);if(k=='lang')lang=v;if(k=='currency')currency=v;notifyListeners();}
 Future<void> save(String name,double price,int stock,[int? id]) async {final m={'name':name,'price':price,'stock':stock};if(id==null){await db!.insert('products',m);}else{await db!.update('products',m,where:'id=?',whereArgs:[id]);}await refresh();}
 Future<void> remove(int id) async {await db!.delete('products',where:'id=?',whereArgs:[id]);cart.remove(id);await refresh();}
 void add(int id){final x=products.firstWhere((v)=>v['id']==id);if((cart[id]??0)<(x['stock'] as int)){cart[id]=(cart[id]??0)+1;notifyListeners();}}
 void qty(int id,int delta){final q=(cart[id]??0)+delta;if(q<=0){cart.remove(id);}else{final x=products.firstWhere((v)=>v['id']==id);if(q<=(x['stock'] as int))cart[id]=q;}notifyListeners();}
 double get total=>cart.entries.fold<double>(0.0,(a,e)=>a+((products.firstWhere((x)=>x['id']==e.key)['price'] as num).toDouble()*e.value*(rates[currency]??1.0)));
 String money(num n,[String? c])=>NumberFormat('#,##0.##').format(n)+' '+(c??currency);
 Future<bool> checkout() async {if(cart.isEmpty)return false;await db!.transaction((tx) async {final id=await tx.insert('sales',{'total':total,'currency':currency,'created':DateTime.now().toIso8601String()});for(final e in cart.entries){final x=products.firstWhere((v)=>v['id']==e.key);await tx.insert('lines',{'sale_id':id,'name':x['name'],'qty':e.value,'total':(x['price'] as num)*e.value*(rates[currency]??1)});await tx.rawUpdate('UPDATE products SET stock=stock-? WHERE id=?',[e.value,e.key]);}});cart.clear();await refresh();return true;}
 double get today {final d=DateTime.now();return sales.where((x){final v=DateTime.parse(x['created'] as String);return v.year==d.year&&v.month==d.month&&v.day==d.day;}).fold<double>(0.0,(a,x)=>a+(x['total'] as num).toDouble());}
}
class App extends StatelessWidget {const App({super.key});@override Widget build(BuildContext c)=>AnimatedBuilder(animation:DB.i,builder:(c,_){final s=DB.i;return MaterialApp(title:'CASHIER',debugShowCheckedModeBanner:false,theme:ThemeData(useMaterial3:true,colorScheme:ColorScheme.fromSeed(seedColor:teal),scaffoldBackgroundColor:const Color(0xFFF5F7FA),appBarTheme:const AppBarTheme(backgroundColor:navy,foregroundColor:Colors.white)),home:Directionality(textDirection:s.lang=='ar'?ui.TextDirection.rtl:ui.TextDirection.ltr,child:const Shell()));});}
class Mark extends StatelessWidget {const Mark({super.key});@override Widget build(BuildContext c)=>Container(width:42,height:42,decoration:BoxDecoration(color:navy,borderRadius:BorderRadius.circular(12)),child:const Icon(Icons.shopping_cart_checkout,color:teal));}
class Shell extends StatefulWidget {const Shell({super.key});@override State<Shell> createState()=>_ShellState();}
class _ShellState extends State<Shell>{int tab=0;@override Widget build(BuildContext c){final s=DB.i;final pages=[const Home(),const POS(),const Products(),const Reports(),const Settings()];final icons=[Icons.home,Icons.point_of_sale,Icons.inventory_2,Icons.bar_chart,Icons.settings];return Scaffold(appBar:AppBar(title:Row(children:[const Mark(),const SizedBox(width:9),const Text('CASHIER',style:TextStyle(fontWeight:FontWeight.w900)),const Spacer(),const Text('MZ',style:TextStyle(color:teal,fontWeight:FontWeight.bold))])),body:pages[tab],bottomNavigationBar:NavigationBar(selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),destinations:[for(int i=0;i<5;i++)NavigationDestination(icon:Icon(icons[i]),label:s.t(i))]));}}
class Home extends StatelessWidget {const Home({super.key});@override Widget build(BuildContext c){final s=DB.i;return ListView(padding:const EdgeInsets.all(14),children:[Card(color:navy,child:ListTile(leading:const Mark(),title:Text(s.t(0)+' • CASHIER',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold)),subtitle:Text(s.t(22),style:const TextStyle(color:teal)))),GridView.count(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),crossAxisCount:2,children:[_metric(s.t(5),s.money(s.today)),_metric(s.t(3),s.sales.length.toString()),_metric(s.t(2),s.products.length.toString()),_metric(s.t(12),s.products.fold<int>(0,(a,x)=>a+(x['stock'] as int))) ]),Text(s.t(16),style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold)),if(s.sales.isEmpty)Text(s.t(21)),...s.sales.take(10).map((x)=>Card(child:ListTile(leading:const Icon(Icons.receipt,color:teal),title:Text('Invoice #'+x['id'].toString()),subtitle:Text(x['created'] as String),trailing:Text(s.money(x['total'] as num,x['currency'] as String))))) ]);}}
Widget _metric(String a,Object b)=>Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Icon(Icons.insights,color:teal),const Spacer(),Text(b.toString(),style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold)),Text(a)])));
Future<void> productDialog(BuildContext c,[Map<String,Object?>? x]) async {final s=DB.i;final n=TextEditingController(text:x==null?'':x['name'] as String);final p=TextEditingController(text:x==null?'':x['price'].toString());final q=TextEditingController(text:x==null?'':x['stock'].toString());await showDialog(context:c,builder:(d)=>AlertDialog(title:Text(s.t(10)),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:n,decoration:InputDecoration(labelText:s.t(10))),TextField(controller:p,keyboardType:TextInputType.number,decoration:InputDecoration(labelText:s.t(11))),TextField(controller:q,keyboardType:TextInputType.number,decoration:InputDecoration(labelText:s.t(12)))]),actions:[TextButton(onPressed:()=>Navigator.pop(d),child:Text(s.t(14))),FilledButton(onPressed:()async{final a=double.tryParse(p.text),b=int.tryParse(q.text);if(n.text.trim().isEmpty||a==null||b==null||a<0||b<0)return;await s.save(n.text.trim(),a,b,x?['id'] as int?);if(d.mounted)Navigator.pop(d);},child:Text(s.t(13)))]));}
class Products extends StatelessWidget {
  const Products({super.key});
  @override
  Widget build(BuildContext c) {
    final s = DB.i;
    final items = s.products.map<Widget>((x) {
      return Card(
        child: ListTile(
          title: Text(x['name'] as String),
          subtitle: Text('${s.money(x['price'] as num, 'SDG')} • ${s.t(12)}: ${x['stock']}'),
          leading: const Icon(Icons.inventory_2, color: teal),
          trailing: PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'e') await productDialog(c, x);
              if (v == 'd') await s.remove(x['id'] as int);
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'e', child: Text(s.t(13))),
              PopupMenuItem(value: 'd', child: Text(s.t(14))),
            ],
          ),
        ),
      );
    }).toList();
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Expanded(
            child: items.isEmpty
                ? Center(child: Text(s.t(15)))
                : ListView(children: items),
          ),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => productDialog(c),
              icon: const Icon(Icons.add),
              label: Text(s.t(9)),
            ),
          ),
        ],
      ),
    );
  }
}
class POS extends StatelessWidget {const POS({super.key});@override Widget build(BuildContext c){final s=DB.i;return Padding(padding:const EdgeInsets.all(10),child:Column(children:[Expanded(child:s.products.isEmpty?Center(child:Text(s.t(15))):GridView.builder(itemCount:s.products.length,gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:2,childAspectRatio:1.5),itemBuilder:(c,i){final x=s.products[i];return Card(child:InkWell(onTap:()=>s.add(x['id'] as int),child:Padding(padding:const EdgeInsets.all(10),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Icon(Icons.shopping_bag,color:teal),const Spacer(),Text(x['name'] as String,style:const TextStyle(fontWeight:FontWeight.bold)),Text(s.money(x['price'] as num,'SDG')),Text(s.t(12)+': '+x['stock'].toString())]))));})),Card(child:Padding(padding:const EdgeInsets.all(10),child:Column(children:[Row(children:[Expanded(child:Text(s.t(6))),Text(s.money(s.total),style:const TextStyle(fontWeight:FontWeight.bold,fontSize:18))]),...s.cart.entries.map((e){final x=s.products.firstWhere((v)=>v['id']==e.key);return Row(children:[Expanded(child:Text(x['name'] as String)),IconButton(onPressed:()=>s.qty(e.key,-1),icon:const Icon(Icons.remove)),Text(e.value.toString()),IconButton(onPressed:()=>s.qty(e.key,1),icon:const Icon(Icons.add))]);}),SizedBox(width:double.infinity,child:FilledButton(onPressed:s.cart.isEmpty?null:()async{final ok=await s.checkout();if(c.mounted)ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text(ok?s.t(20):s.t(12))));},child:Text(s.t(8))))])))]));}}
class Reports extends StatelessWidget {const Reports({super.key});@override Widget build(BuildContext c){final s=DB.i;return ListView(padding:const EdgeInsets.all(12),children:[_metric(s.t(5),s.money(s.today)),Text(s.t(16),style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold)),if(s.sales.isEmpty)Text(s.t(21)),...s.sales.map((x)=>Card(child:ListTile(title:Text('Invoice #'+x['id'].toString()),subtitle:Text(x['created'] as String),trailing:Text(s.money(x['total'] as num,x['currency'] as String)))))]);}}
class Settings extends StatelessWidget {const Settings({super.key});@override Widget build(BuildContext c){final s=DB.i;return ListView(padding:const EdgeInsets.all(12),children:[Text(s.t(17),style:const TextStyle(fontWeight:FontWeight.bold)),for(final e in {'ar':'العربية','en':'English','fr':'Français','es':'Español','tr':'Türkçe'}.entries)RadioListTile<String>(value:e.key,groupValue:s.lang,title:Text(e.value),onChanged:(v){if(v!=null)s.set('lang',v);}),Text(s.t(18),style:const TextStyle(fontWeight:FontWeight.bold)),for(final x in currencies)RadioListTile<String>(value:x,groupValue:s.currency,title:Text(x),onChanged:(v){if(v!=null)s.set('currency',v);}),Text(s.t(19),style:const TextStyle(fontWeight:FontWeight.bold)),const Card(child:ListTile(leading:Mark(),title:Text('CASHIER by MZ'),subtitle:Text('Version 1.0.0 • © 2026 MZ'))),Text(s.t(22),style:const TextStyle(color:Colors.black54))]);}}
