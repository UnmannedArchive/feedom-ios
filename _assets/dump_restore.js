(function(){ var p=document.getElementById('movie_player'); var t=null; try{t=p.getOption('captions','track')}catch(e){}
 return 'mode='+(window.__feedom&&window.__feedom.state().mode)+' track='+JSON.stringify(t)+' restore='+localStorage.getItem('feedom.restore'); })()
