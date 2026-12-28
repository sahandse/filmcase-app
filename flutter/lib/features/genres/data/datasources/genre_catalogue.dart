import 'dart:convert';
import 'package:injectable/injectable.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_constants.dart';
import '../../../../core/models/filmcase_models.dart';

/// دسترسی به API ژانرها و صفحات عنوان‌های یک ژانر.
@lazySingleton
class GenreCatalogue {
  const GenreCatalogue(this.api);
  final ApiClient api;
  Future<List<Genre>> genres() async {
    final res=await api.getRaw(ApiConstants.endpointGenres);
    if(!res.isSuccessful)throw StateError('genres');
    dynamic data=jsonDecode(res.rawBody);
    for(var i=0;i<3&&data is Map;i++){data=data['data']??data['genres']??data['items'];}
    if(data is! List)throw const FormatException('genres');
    final unique=<String,Genre>{};
    for(final item in data.whereType<Map>()){
      final g=Genre.fromJson(Map<String,dynamic>.from(item));
      if(g.name.isNotEmpty&&(g.id>0||g.slug?.isNotEmpty==true))unique[key(g)]=g;
    }
    return unique.values.toList();
  }
  static String key(Genre genre)=>genre.slug?.isNotEmpty==true?genre.slug!:genre.id.toString();
  Future<PaginatedTitles> page(Genre genre,{String type='',String? next}) async {
    final res=next==null?await api.getRaw(ApiConstants.endpointTitles,queryParams:{'genre':key(genre),'sort':'updated',if(type.isNotEmpty)'type':type}):await api.getRaw(next);
    if(!res.isSuccessful)throw StateError('titles');
    final page=PaginatedTitles.fromJson(jsonDecode(res.rawBody));
    if(page.nextPageUrl==null&&page.page!=null&&page.lastPage!=null&&page.page!<page.lastPage!){
      final url=Uri.parse(ApiConstants.baseApiUrl+'/titles').replace(queryParameters:{'genre':key(genre),'sort':'updated',if(type.isNotEmpty)'type':type,'page':(page.page!+1).toString()});
      return PaginatedTitles(items:page.items,nextPageUrl:url.toString(),page:page.page,total:page.total,lastPage:page.lastPage);
    }
    return page;
  }
  static String? nextUrl(String? raw){
    if(raw==null||raw.isEmpty)return null;
    final base=Uri.parse(ApiConstants.baseApiUrl+'/titles');
    final resolved=base.resolve(raw);
    if(resolved.origin!=base.origin||resolved.path!=base.path||resolved.userInfo.isNotEmpty)return null;
    return resolved.toString();
  }
  static bool matches(MediaTitle t,Genre g)=>t.genres.isEmpty||t.genres.any((v)=>(g.id>0&&v.id==g.id)||(g.slug!=null&&v.slug==g.slug)||v.name.trim()==g.name);
}

