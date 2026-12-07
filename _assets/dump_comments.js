(function(){
  function path(el){ var out=[]; while(el && el!==document.body && out.length<9){ var s=el.tagName.toLowerCase(); if(el.id) s+='#'+el.id; if(el.className && typeof el.className==='string') s+='.'+el.className.trim().split(/\s+/).slice(0,3).join('.'); ['section-identifier','data-content-type','panel-target-id','target-id'].forEach(function(a){ if(el.getAttribute && el.getAttribute(a)) s+='['+a+'='+el.getAttribute(a)+']'; }); out.push(s); el=el.parentElement; } return out.join(' < '); }
  var res=[];
  var all=document.querySelectorAll('*');
  for (var i=0;i<all.length;i++){ var e=all[i]; if(e.children.length===0 && /^\s*Comments\s*$/.test(e.textContent||'')) res.push('COMMENTS: '+path(e)); if(e.children.length===0 && /Open App/.test(e.textContent||'')) res.push('OPENAPP: '+path(e)); }
  var p=document.querySelector('ytm-pivot-bar-renderer'); if(p){ var r=p.getBoundingClientRect(); res.push('PIVOT rect top='+r.top+' h='+r.height+' inner='+innerHeight+' display='+getComputedStyle(p).display); res.push('PIVOT path '+path(p)); }
  var h=document.querySelector('ytm-mobile-topbar-renderer, header'); if(h){ var r2=h.getBoundingClientRect(); res.push('HEADER '+h.tagName+' bottom='+r2.bottom); }
  var o=document.getElementById('feedom-discover'); res.push('OVERLAY '+(o? ('top='+o.style.top+' bottom='+o.style.bottom+' rect='+JSON.stringify(o.getBoundingClientRect())) : 'missing'));
  res.push('STATE '+JSON.stringify(window.__feedom ? {mode: window.__feedom.state().mode} : 'no feedom'));
  var pl=document.getElementById('movie_player'); res.push('PLAYER '+(pl? (typeof pl.getOption)+' tracks='+JSON.stringify((function(){try{pl.loadModule('captions');return pl.getOption('captions','tracklist')}catch(e){return String(e)}})()) : 'none'));
  return res.join('\n');
})()
