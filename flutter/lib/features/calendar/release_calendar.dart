import '../../core/models/filmcase_models.dart';

DateTime calendarDay(DateTime date)=>DateTime(date.year,date.month,date.day);
String calendarDateLabel(DateTime date)=>date.year.toString()+'/'+date.month.toString().padLeft(2,'0')+'/'+date.day.toString().padLeft(2,'0');

class EpisodeRelease{
  const EpisodeRelease(this.title,this.season,this.episode,this.date);
  final MediaTitle title;
  final MediaSeason season;
  final MediaEpisode episode;
  final DateTime date;
  bool get available=>episode.streams.any((s)=>(s['url']?.toString()??'').isNotEmpty&&s['playable']!=false&&s['access_mode']!='paid');
}

List<EpisodeRelease> catalogueReleases(Iterable<MediaTitle> titles,DateTime start,DateTime end){
  final first=calendarDay(start), last=calendarDay(end);
  final found=<String,EpisodeRelease>{};
  for(final title in titles){
    if(title.slug==null||title.slug!.isEmpty)continue;
    for(final season in title.seasons){
      for(final episode in season.episodes){
        final published=episode.publishedAt;
        if(published==null)continue;
        final day=calendarDay(published);
        if(day.isBefore(first)||day.isAfter(last))continue;
        final key=[title.slug,season.id,season.number,episode.id,episode.number].join(':');
        found.putIfAbsent(key,()=>EpisodeRelease(title,season,episode,day));
      }
    }
  }
  return found.values.toList()..sort((a,b)=>a.date.compareTo(b.date));
}
