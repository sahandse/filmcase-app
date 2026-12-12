import '../models/filmcase_models.dart';

String normalizeCatalogueQuery(String value){
  const digits='۰۱۲۳۴۵۶۷۸۹';
  const arabic='٠١٢٣٤٥٦٧٨٩';
  var result=value.trim().toLowerCase().replaceAll('ي','ی').replaceAll('ى','ی').replaceAll('ك','ک').replaceAll('\u200c',' ');
  for(var i=0;i<10;i++){result=result.replaceAll(digits[i],i.toString()).replaceAll(arabic[i],i.toString());}
  return result.replaceAll(RegExp(r'\s+'),' ');
}
bool isImdbQuery(String value)=>RegExp(r'^tt[0-9]{7,12}$').hasMatch(normalizeCatalogueQuery(value));
bool matchesCatalogueGenres(MediaTitle title,Set<String> selected){
  final names=title.genres.map((g)=>normalizeCatalogueQuery(g.name)).toSet();
  return selected.every((g)=>names.contains(normalizeCatalogueQuery(g)));
}
int catalogueSearchRank(MediaTitle title,String query){
  final q=normalizeCatalogueQuery(query);
  if(q.isEmpty)return 0;
  if(normalizeCatalogueQuery(title.imdbId??'')==q)return 4;
  final names=[title.displayTitle,title.originalTitle??''].map(normalizeCatalogueQuery);
  if(names.any((n)=>n==q))return 3;
  if(names.any((n)=>n.startsWith(q)))return 2;
  if(names.any((n)=>n.contains(q)))return 1;
  return 0;
}
