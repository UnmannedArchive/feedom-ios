(function(){ var out=[]; for (var i=0;i<localStorage.length;i++){ var k=localStorage.key(i); if(/capt|sticky|subtit|autonav|autoplay/i.test(k)) out.push(k+' = '+localStorage.getItem(k).slice(0,200)); } 
var p=document.getElementById('movie_player'); var segs=document.querySelectorAll('.ytp-caption-segment').length; var win=document.querySelectorAll('.caption-window').length;
return out.join('\n')+'\nsegments='+segs+' windows='+win+' cookies='+document.cookie.split(';').filter(function(c){return /PREF/.test(c)}).join(';'); })()
