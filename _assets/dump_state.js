(function(){ var p=document.getElementById('movie_player'); var t=null,f=null; try{t=p.getOption('captions','track'); f=p.getOption('captions','fontSize')}catch(e){}
 var cards=document.querySelectorAll('[data-feedom-hidden]').length; var st=document.getElementById('feedom-style');
 return 'mode='+(window.__feedom&&window.__feedom.state().mode)+' captionsOn='+!!(t&&t.languageCode)+' size='+f+' hiddenCards='+cards+' style='+(st?'yes':'no')+' restore='+localStorage.getItem('feedom.restore'); })()
