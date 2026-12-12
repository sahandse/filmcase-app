import 'package:filmcase/features/tv/tv_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('TV tiles use directional keys and OK; Back returns to the original action', (tester) async {
    final play=FocusNode();
    final list=FocusNode();
    addTearDown(play.dispose);
    addTearDown(list.dispose);
    var selections=0;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:Builder(builder:(context)=>Row(
      textDirection:TextDirection.ltr,
      children:[
        TvFocusTile(focusNode:play,autofocus:true,onPressed:(){},child:const SizedBox(width:120,height:50,child:Text('Play'))),
        TvFocusTile(focusNode:list,onPressed:()async{
          selections++;
          await Navigator.of(context).push(MaterialPageRoute<void>(builder:(_)=>Scaffold(body:TvFocusTile(
            autofocus:true,onPressed:(){},child:const Text('Episode')))));
          if(list.context!=null)list.requestFocus();
        },child:const SizedBox(width:120,height:50,child:Text('Episodes'))),
      ],
    )))));
    await tester.pumpAndSettle();
    expect(play.hasFocus,isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(list.hasFocus,isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pumpAndSettle();
    expect(selections,1);
    expect(find.text('Episode'),findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Episode'),findsNothing);
    expect(list.hasFocus,isTrue);
  });
}
