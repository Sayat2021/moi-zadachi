function sheet(kind){
    clearNotice();
    if(modal.hidden)prevFocus=document.activeElement;
    modalKind=kind;
    const open=s=>'<p class="sheet-copy">'+s+'</p>';
    let title='',body='';
    if(kind==='menu'){
      title='Мои задачи';
      body=open(unsaved?'Изменения доступны до закрытия страницы.':'Список хранится только в этом браузере. Данные задач не отправляются на сервер.')+
        '<div class="options">'+b('help',ico('help')+'Как пользоваться')+
        (movie?b('movie',ico('play')+'Посмотреть короткий показ'):'')+
        b('reset',ico('undo')+'Восстановить примеры')+
        (list.some(t=>t.sample)?b('clear',ico('trash')+'Убрать примеры','danger'):'')+'</div>';
    }else if(kind==='help'){
      title='Как пользоваться';
      body=`<ol class="how">
        <li>Нажмите <b>+</b> и введите, например, «Сдать эссе по маркетингу».</li>
        <li>Откройте <b>Срок</b>, выберите сегодня. Если нужно, включите напоминание и укажите время.</li>
        <li>Нажмите <b>Применить</b>, затем <b>Сохранить</b>. Откройте задачу, чтобы сверить даты.</li>
        <li>Выберите <b>Изменить</b>, перенесите срок на завтра. Запись останется во <b>Всех задачах</b>.</li>
        <li>Нажмите на кружок или завершите дело в карточке. Оно попадёт в <b>Выполненные</b>.</li>
      </ol>`+open('Прототип хранит выбранное время, но не отправляет системные уведомления.')+b('ack','Понятно','main-action');
    }else if(kind==='clear'||kind==='reset'){
      title=kind==='clear'?'Убрать примеры?':'Восстановить примеры?';
      body=open((kind==='clear'?'Демонстрационные дела, включая изменения в них, исчезнут из списка.':'Демонстрационные дела вернутся к исходному виду с актуальными датами.')+' Созданные вами задачи останутся.')+
        b('confirm',kind==='clear'?'Убрать примеры':'Восстановить',kind==='clear'?'danger-action':'main-action')+b('cancel','Отмена','second-action sm-gap');
    }else if(kind==='delete'){
      title='Удалить задачу?';
      body=open('«'+esc(short(getTask(chosen)?.title||''))+'» исчезнет из списка.')+b('confirm','Удалить','danger-action')+b('cancel','Отмена','second-action sm-gap');
    }else if(kind==='discard'){
      title='Выйти без сохранения?';
      body=open('Изменения в форме будут потеряны.')+b('confirm','Выйти без сохранения','danger-action')+b('cancel','Продолжить ввод','second-action sm-gap');
    }else if(kind==='movie'&&movie){
      title='Короткий показ';
      body='<video controls muted autoplay playsinline preload="auto" aria-label="Сценарий с эссе, 46 секунд" src="'+movie+'"></video>';
    }else return;
    modal.innerHTML='<section role="dialog" aria-modal="true" aria-labelledby="modal-title" class="sheet"><div class="sheet-head"><h2 id="modal-title">'+title+'</h2>'+b('cancel',ico('close',20),'close',a11y('Закрыть'))+'</div>'+body+'</section>';
    if(kind==='movie'){
      document.body.appendChild(modal);
      modal.classList.add('movie');
      const video=modal.querySelector('video');
      video?.addEventListener('error',async()=>{
        if(!video.isConnected)return;
        try{
          const response=await fetch(movie);
          if(!response.ok)throw Error('video');
          const data=await response.blob();
          if(!video.isConnected)return;
          const url=URL.createObjectURL(data);
          video.dataset.temporary=url;video.src=url;
        } catch {
          if(video.isConnected)video.outerHTML='<p class="sheet-copy">Для видео нужен интернет. Сам список задач доступен без сети.</p>';
        }
      },{once:true});
    }
    modal.hidden=false;app.inert=true;document.querySelector('.intro').inert=true;
    modal.querySelector('.close').focus({preventScroll:true});syncBack();
  }
  function closeModal(focus=true){
    const clip=modal.querySelector('video');
    if(clip){clip.pause();if(clip.dataset.temporary)URL.revokeObjectURL(clip.dataset.temporary);}
    app.inert=false;document.querySelector('.intro').inert=false;modal.hidden=true;modal.innerHTML='';modalKind='';
    modal.classList.remove('movie');
    if(modal.parentElement===document.body)app.after(modal);
    if(focus&&prevFocus?.isConnected)prevFocus.focus({preventScroll:true});
    syncBack();
  }
  function confirmChange(){
    const kind=modalKind;
    closeModal(false);
    if(kind==='delete')return doRemove();
    if(kind==='discard')return leaveForm();
    if(kind==='clear'||kind==='reset'){
      const own=list.filter(t=>!t.sample);
      const next=kind==='clear'?own:own.concat(Tasks.sample(day()));
      if(!store(next))return;
      movedId=null;jump('today');notice(kind==='clear'?'Примеры убраны':'Примеры восстановлены');
    }
  }
  document.addEventListener('click',e=>{
    if(e.target===modal){closeModal();return;}
    const btn=e.target.closest('button[data-act]');
    if(!btn||btn.disabled)return;
    const {act,id}=btn.dataset;
    if(!modal.hidden&&!modal.contains(btn))return;
    switch(act){
      case 'tab':jump(btn.dataset.mode);break;
      case 'all':jump('all');break;
      case 'hide-moved':movedId=null;main();break;
      case 'show-moved':{const t=getTask(movedId);movedId=null;if(t)reveal(t);else jump('all');break;}
      case 'detail':details(id);break;
      case 'toggle':complete(id);break;
      case 'edit':startForm(chosen);break;
      case 'new':startForm(null);break;
      case 'due':case 'reminder':chooseDates(act);break;
      case 'quick':{
        const v=btn.dataset.val||null;
        dates.due=v;
        if(!dates.on&&v)dates.rday=v;
        dateForm(btn.id);break;
      }
      case 'switch':
        dates.on=!dates.on;
        btn.setAttribute('aria-checked',String(dates.on));
        $('rem-fields').hidden=!dates.on;
        if(dates.on&&!dates.rday){dates.rday=dates.due||today;$('rem-date').value=dates.rday;}
        break;
      case 'apply':apply();break;
      case 'save':save();break;
      case 'back':back();break;
      case 'cancel':case 'ack':closeModal();break;
      case 'confirm':confirmChange();break;
      case 'dismiss':clearNotice();break;
      case 'remedy':{const fn=remedy;clearNotice();fn?.();break;}
      case 'menu':case 'help':case 'clear':case 'reset':case 'delete':case 'movie':sheet(act);break;
    }
  });
  document.addEventListener('keydown',e=>{
    if(e.key==='Escape'){e.preventDefault();if(!modal.hidden)closeModal();else if(!message.hidden)clearNotice();else back();}
    if(e.key==='Enter'&&view==='form'&&(e.metaKey||e.ctrlKey)&&modal.hidden){e.preventDefault();save();}
    if(e.key==='Tab'&&!modal.hidden){
      const focusable=[...modal.querySelectorAll('button:not([disabled]),a,video')];
      if(e.shiftKey&&document.activeElement===focusable[0]){e.preventDefault();focusable.at(-1)?.focus();}
      else if(!e.shiftKey&&document.activeElement===focusable.at(-1)){e.preventDefault();focusable[0]?.focus();}
    }
  });
  function checkDate(){
    if(day()!==today){today=day();if(view==='list'&&modal.hidden)main(false);}
  }
  setInterval(checkDate,30000);
  document.addEventListener('visibilitychange',()=>{if(!document.hidden)checkDate();});
  window.addEventListener('pageshow',checkDate);
  window.addEventListener('storage',event=>{
    if(event.key!==storageName&&event.key!==null)return;
    try{
      const rows=event.newValue===null?[]:Tasks.read(event.newValue);
      if(draft?.id)conflict=JSON.stringify(getTask(draft.id))!==JSON.stringify(rows.find(t=>t.id===draft.id));
      list=rows;
      if(!modal.hidden)closeModal(false);
      if(view==='list')main(false,app.querySelector('.scroll').scrollTop);
      else if(view==='detail')details(chosen);
    }catch{locked=true;notice('Данные из другого окна не удалось прочитать.');}
  });
  loadList();main(false);

