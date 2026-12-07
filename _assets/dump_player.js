(function(){
  var res=[];
  var p=document.getElementById('movie_player');
  res.push('mode='+(window.__feedom&&window.__feedom.state().mode));
  if(p){ try{ res.push('tracklist='+JSON.stringify((p.getOption('captions','tracklist')||[]).map(function(t){return t.languageCode+':'+(t.kind||'')}))); }catch(e){res.push('tl err '+e);} 
         try{ res.push('track='+JSON.stringify(p.getOption('captions','track'))); }catch(e){res.push('tr err '+e);} 
         try{ res.push('state='+p.getPlayerState()); }catch(e){} }
  var segs=document.querySelectorAll('.ytp-caption-segment'); res.push('segments='+segs.length+(segs[0]?' size='+getComputedStyle(segs[0]).fontSize+' text='+segs[0].textContent.slice(0,40):''));
  var a=document.querySelectorAll('[aria-label*="utoplay"], .ytm-autonav-toggle-button-container'); res.push('autoplay els='+a.length);
  a.forEach(function(e){ res.push('  '+e.tagName+'.'+(typeof e.className==='string'?e.className:'')+' pressed='+e.getAttribute('aria-pressed')+' checked='+e.getAttribute('aria-checked')+' label='+e.getAttribute('aria-label')); });
  var cc=document.querySelectorAll('[aria-label*="aption"], [class*="aption"]'); res.push('cc els='+cc.length); for(var i=0;i<Math.min(cc.length,6);i++){ var e=cc[i]; res.push('  '+e.tagName+'.'+(typeof e.className==='string'?e.className.slice(0,80):'')+' label='+e.getAttribute('aria-label')+' pressed='+e.getAttribute('aria-pressed')); }
  res.push('restore='+localStorage.getItem('feedom.restore'));
  return res.join('\n');
})()
