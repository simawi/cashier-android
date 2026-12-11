import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('مرحباً بك 👋', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
    const SizedBox(height: 5), const Text('إليك ملخص أداء متجرك اليوم', style: TextStyle(color: Colors.black54)),
    const SizedBox(height: 18),
    Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF10243D), Color(0xFF174B63)]), borderRadius: BorderRadius.circular(22)), child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('إجمالي مبيعات اليوم', style: TextStyle(color: Colors.white70)), SizedBox(height: 8), Text('142,500 ج.س', style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900)), SizedBox(height: 8), Row(children: [Icon(Icons.trending_up, color: Color(0xFF35D6B7)), Text('  12% مقارنة بالأمس', style: TextStyle(color: Color(0xFF35D6B7)))])])),
    const SizedBox(height: 16),
    const Wrap(spacing: 12, runSpacing: 12, children: [MetricCard(title:'الفواتير',value:'68',icon:Icons.receipt_long,color:Color(0xFF1687D9)),MetricCard(title:'العملاء',value:'245',icon:Icons.people_alt,color:Color(0xFF10A99F)),MetricCard(title:'المنتجات',value:'1,250',icon:Icons.inventory_2,color:Color(0xFFF39A35)),MetricCard(title:'المصروفات',value:'32,700 ج.س',icon:Icons.account_balance_wallet,color:Color(0xFF8B68D8))]),
    const SizedBox(height: 22), const Text('آخر النشاطات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)), const SizedBox(height: 10),
    const ActivityRow(title:'فاتورة بيع #00068',subtitle:'اليوم، 12:45 م',amount:'3,250 ج.س'),
    const ActivityRow(title:'إضافة مخزون - مياه معدنية',subtitle:'اليوم، 11:20 ص',amount:'40 قطعة'),
    const ActivityRow(title:'مصروفات تشغيلية',subtitle:'اليوم، 09:15 ص',amount:'1,500 ج.س'),
  ]);
}
class MetricCard extends StatelessWidget { final String title,value; final IconData icon; final Color color; const MetricCard({super.key,required this.title,required this.value,required this.icon,required this.color}); @override Widget build(BuildContext context)=>SizedBox(width:(MediaQuery.of(context).size.width-44)/2,child:Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(icon,color:color,size:24),const SizedBox(height:12),Text(value,style:const TextStyle(fontSize:18,fontWeight:FontWeight.w900)),Text(title,style:const TextStyle(color:Colors.black54,fontSize:12))])))); }
class ActivityRow extends StatelessWidget {final String title,subtitle,amount;const ActivityRow({super.key,required this.title,required this.subtitle,required this.amount});@override Widget build(BuildContext context)=>Card(child:ListTile(leading:const CircleAvatar(backgroundColor:Color(0xFFE7F8F6),child:Icon(Icons.receipt,color:Color(0xFF10A99F))),title:Text(title,style:const TextStyle(fontWeight:FontWeight.bold,fontSize:14)),subtitle:Text(subtitle),trailing:Text(amount,style:const TextStyle(fontWeight:FontWeight.bold,fontSize:12))));}
