(() => {
  'use strict';
  const $ = id => document.getElementById(id);
  const app=$('app'), modal=$('overlay'), message=$('toast'), live=$('announce');
  const {day,add,date,dateLabel,valid,timeOK,clean,screenFor,groups}=Tasks;
  const storageName='moi-zadachi.v1';
  const icon='{{ICON}}';
  const movie='{{MOVIE}}';
  const art=$('art').innerHTML;
  const esc=s=>String(s).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'})[c]);
  const short=s=>s.length>52?s.slice(0,48)+'…':s;
  const b=(act,txt,classes='',attr='')=>`<button type="button" class="${classes}" data-act="${act}" ${attr}>${txt}</button>`;
  const a11y=text=>'aria-label="'+esc(text)+'"';
  const cap=s=>s.charAt(0).toLocaleUpperCase('ru')+s.slice(1);
  let today=day(), list=[], mode='today', view='list', chosen=null;
  let draft=null, dates=null, original=null, fromView='list', prevFocus=null, modalKind='';
  let timer, remedy=null, writing=false, unsaved=false, locked=false, armed=false, busyBack=false;
  let listTop=0, sourceButton='', conflict=false, movedId=null;
  const labels={today:'Сегодня',all:'Все задачи',done:'Выполненные'};
  const getTask=id=>list.find(t=>t.id===id);
  const pretty=(s,full=false)=>dateLabel(s,today,full);
  const weekDate=()=>cap(date(today).toLocaleDateString('ru-RU',{weekday:'long',day:'numeric',month:'long'}));
  const displayTime=(s,when,detail=false)=>{
    if(!s)return 'Без напоминания';
    const y=s.slice(0,10), hm=s.slice(11);
    return ((detail||when!==y)?pretty(y)+', ':'')+hm;
  };
  function loadList(){
    let raw=null;
    try{raw=localStorage.getItem(storageName);}
    catch{unsaved=true;}
    if(raw===null){
      list=Tasks.sample(today);
      if(!unsaved)try{localStorage.setItem(storageName,JSON.stringify(list));}catch{unsaved=true;}
    }else{
      try{list=Tasks.read(raw);const fresh=Tasks.rollExamples(list,today);if(fresh!==list)store(fresh);}
      catch{locked=true;list=[];}
    }
  }
  function store(next){
    if(locked){notice('Не удалось прочитать прежние данные. Список защищён от перезаписи.');return false;}
    if(!unsaved){
      try{localStorage.setItem(storageName,JSON.stringify(next));}
      catch{notice('Не удалось сохранить. Проверьте свободное место или настройки браузера.');return false;}
    }
    list=next;return true;
  }
  function speak(s){live.textContent='';requestAnimationFrame(()=>{live.textContent=s;});}
  function clearNotice(){clearTimeout(timer);message.hidden=true;message.innerHTML='';remedy=null;}
  function notice(s,label='',onClick=null){
    clearNotice();remedy=onClick;
    message.className=view==='list'?'':'solo';
    message.innerHTML=`<span>${esc(s)}</span>`+(label?b('remedy',esc(label)):b('dismiss',ico('close',18),'dismiss',a11y('Закрыть сообщение')));
    message.hidden=false;speak(s+(label?' '+label:''));
    timer=setTimeout(clearNotice,label?8200:4800);
  }
  function syncBack(){
    if(busyBack)return;
    const deep=view!=='list'||!modal.hidden;
    try{
      if(deep&&!armed){
        history.pushState({taskPane:true},'');armed=true;
      }else if(!deep&&armed){
        armed=false;busyBack=true;history.back();
      }
    }catch{}
  }
  addEventListener('popstate',()=>{
    if(busyBack){busyBack=false;syncBack();return;}
    if(!armed){syncBack();return;}
    armed=false;
    if(!modal.hidden)closeModal();
    else back();
    syncBack();
  });
  function focusWhere(id){
    const el=id&&$(id);
    if(el)el.focus({preventScroll:true});
    else app.querySelector('[data-heading]')?.focus({preventScroll:true});
  }
  function drawContent(html,focus='',scrollTop=0){
    clearNotice();
    app.innerHTML='<div class="view">'+html+'</div>';
    app.querySelector('.scroll').scrollTop=scrollTop;
    if(focus!==false)focusWhere(focus);
    app.querySelector('[aria-current]')?.removeAttribute('tabindex');
    syncBack();
  }
  function top(title,right='',cancel='Назад'){
    return `<div class="head">${b('back',ico('back',19,2.3)+cancel,'back')}`+
      `<h2 tabindex="-1" data-heading>${title}</h2>${right||'<span class="blank"></span>'}</div>`;
  }
  function line(t){
    const id=esc(t.id), late=!t.done&&t.due&&t.due<today;
    const when=t.done?'Выполнено · '+pretty(t.done):(t.due?(late?'Просрочено · ':'')+pretty(t.due):'Без срока');
    let info=`<span class="due">${esc(when)}</span>`;
    if(!t.done&&t.reminder)info+=`<span class="alarm">${ico('bell',15)}<span class="sr">Напоминание </span>${displayTime(t.reminder,t.due)}</span>`;
    return `<div class="row">
      ${b('toggle','<span class="roundmark">'+ico('check',15,3)+'</span>','donebtn',a11y((t.done?'Вернуть в работу: ':'Выполнить: ')+t.title)+' data-id="'+id+'"')}
      ${b('detail','<span class="itemtext"><span class="label">'+esc(t.title)+'</span><span class="meta">'+info+'</span></span><span class="chev">'+ico('next',17,2)+'</span>','item','id="task-'+id+'" data-id="'+id+'"')}
    </div>`;
  }
  function main(focus='',topY=0){
    view='list';chosen=null;draft=dates=original=null;writing=false;conflict=false;today=day();
    const data=groups(list,mode,today).filter(g=>g.rows.length>0);
    const subtitles={today:'Срок — сегодня или раньше',all:'Все активные дела',done:'История завершённых дел'};
    const empty={today:['На сегодня всё!','Здесь появятся дела на сегодня и те, у которых уже истёк срок.'],all:['Нет активных задач','Добавьте первое дело. Срок можно указать позже.'],done:['Пока нет выполненных задач','Нажмите на кружок рядом с делом, чтобы отметить выполнение.']};
    const header=`<header class="topline"><div class="mini-brand"><img width="30" height="30" alt="" src="${icon}">Мои задачи</div>
      <div class="tools">${b('menu',ico('more',23),'more','id="more" '+a11y('Меню'))}
      ${mode==='done'?'':b('new',ico('plus',26,2.15),'plus','id="add" '+a11y('Новая задача'))}</div></header>`;
    const hero=`<div class="hero ${mode!=='today'?'other':''}">
      <div class="illustration">${art}</div>
      <span class="cal">${weekDate()}</span>
      <h2 class="${mode==='done'?'long':''}" tabindex="-1" data-heading>${labels[mode]}</h2>
      <p>${subtitles[mode]}</p></div>`;
    let body=data.map(g=>`<section class="group ${g.id==='complete'?'isdone':g.id}"><h3>${g.title}<span class="counter">${g.rows.length}</span></h3>${g.rows.map(line).join('')}</section>`).join('');
    if(!body)body=`<div class="emptystate"><span class="emptyicon">${ico(mode==='done'?'done':'calendar',31)}</span><strong>${empty[mode][0]}</strong><p>${empty[mode][1]}</p>${mode==='done'?b('all','Открыть все задачи','textbutton'):b('new',ico('plus',19)+'Добавить задачу','textbutton')}</div>`;
    const moved=getTask(movedId);
    if(mode==='today'&&moved&&!moved.done&&moved.due&&moved.due>today){
      body='<div class="move-tip"><div>Задача «'+esc(short(moved.title))+'» перенесена на '+pretty(moved.due)+'.'+
        b('show-moved','Открыть «Все задачи»','textbutton')+'</div>'+b('hide-moved',ico('close',18),'tiny',a11y('Скрыть подсказку'))+'</div>'+body;
    }
    if(locked)body='<p class="tip">Данные на устройстве не удалось прочитать. Чтобы не потерять их, запись приостановлена. Откройте прототип в другом браузере.</p>';
    if(unsaved)body='<p class="tip">Браузер отключил хранилище. Изменения будут видны до закрытия этой страницы.</p>'+body;
    const tabs=['today','all','done'].map((key,i)=>b('tab','<span class="tabmark">'+ico(['calendar','list','done'][i],23)+'</span>'+labels[key],'','id="tab-'+key+'" data-mode="'+key+'" '+(key===mode?'aria-current="page"':''))).join('');
    drawContent(header+`<div class="scroll">${hero}<div class="content">${body}</div></div><nav class="tabbar" aria-label="Списки задач">${tabs}</nav>`,focus,topY);
  }
  function jump(key,focus=true){mode=key;listTop=0;main(focus?'tab-'+key:false);}
  function reveal(t){
    mode=screenFor(t,today);main('task-'+t.id);
    const el=$('task-'+t.id);
    if(el){const r=el.getBoundingClientRect(),p=app.querySelector('.scroll').getBoundingClientRect();
      if(r.bottom>p.bottom-78){
        const scroll=app.querySelector('.scroll');
        const heroHeight=app.querySelector('.hero').getBoundingClientRect().height;
        scroll.scrollTop=heroHeight;
        if(el.getBoundingClientRect().bottom>p.bottom-78)scroll.scrollTop+=el.getBoundingClientRect().bottom-p.bottom+106;
      }}
  }
  function captureList(){if(view==='list')listTop=app.querySelector('.scroll').scrollTop;}
  function prop(sym,label,val,action='',id=''){
    const html=`<span class="symbol">${ico(sym,21)}</span><span class="proptext"><strong>${label}</strong><span>${esc(val)}</span></span>`;
    return action?b(action,html+'<span class="chev">'+ico('next',19)+'</span>','prop','id="'+id+'"'):`<div class="prop">${html}</div>`;
  }
  function details(id,focus=''){
    const t=getTask(id);if(!t)return main();
    captureList();view='detail';chosen=id;
    const status=t.done?'Выполнено':t.due&&t.due<today?'Просрочено':'К выполнению';
    drawContent(top('Задача',t.done?'':b('edit','Изменить','save','id="edit"'))+
     `<div class="scroll inside">
        <h3 class="detail-title">${esc(t.title)}</h3>
        <span class="flag ${t.done?'done':status==='Просрочено'?'expired':''}">${ico(t.done?'done':'clock',17)}${status}</span>
        <div class="summary below">
        ${prop('calendar','Срок',t.due?pretty(t.due,true):'Без срока')}
        ${prop('bell','Напоминание',displayTime(t.reminder,t.due,true))}
        ${t.done?prop('done','Выполнено',pretty(t.done,true)):''}</div>
        ${t.reminder&&!t.done?'<p class="subcopy sm-gap">Время сохранено в карточке. Веб-прототип не отправляет системное уведомление.</p>':''}
        ${b('toggle',ico(t.done?'undo':'check',21,2.3)+(t.done?'Вернуть в работу':'Отметить выполненной'),'main-action big-gap','data-id="'+esc(id)+'"')}
        ${b('delete',ico('trash',18)+'Удалить задачу','flat-danger')}
      </div>`,focus);
  }
  function startForm(id){
    captureList();fromView=view;
    const task=id?getTask(id):null;
    if(id&&!task)return main();
    draft={id:task?.id||null,title:task?.title||'',due:task?.due||null,reminder:task?.reminder||null};
    original={...draft};conflict=false;
    form('title');
  }
  const dirty=()=>draft&&['title','due','reminder'].some(k=>draft[k]!==original[k]);
  function form(focus=''){
    view='form';dates=null;
    const isEdit=!!draft.id, isValid=!!clean(draft.title);
    drawContent(top(isEdit?'Изменить':'Новая задача',b('save','Сохранить','save','id="save" '+(isValid?'':'disabled')))+
     `<div class="scroll inside">
        <label for="title" class="field">Название</label>
        <textarea id="title" class="area" autocomplete="off" rows="2" maxlength="240" spellcheck="false" required aria-describedby="titlehelp" placeholder="Например, сдать эссе">${esc(draft.title)}</textarea>
        <p id="titlehelp" class="subcopy sm-gap">${isValid?'Можно указать только название.':'Введите название, чтобы сохранить задачу.'}</p>
        <div class="summary below">
          ${prop('calendar','Срок',draft.due?pretty(draft.due,true):'Не задан','due','due')}
          ${prop('bell','Напоминание',displayTime(draft.reminder,draft.due,true),'reminder','reminder')}
        </div>
        <p class="subcopy below" id="pending">${dirty()?'Изменения ещё не сохранены. Нажмите «Сохранить» вверху.':'Срок сдачи и время напоминания можно выбрать отдельно.'}</p>
        ${draft.reminder?'<div class="setting-info below">'+ico('info',18)+'В демо время видно в карточке. Системное уведомление не придёт.</div>':''}
      </div>`,focus);
    if(focus==='title'&&isEdit)$('title').setSelectionRange(draft.title.length,draft.title.length);
    const fitTitle=()=>{
      const area=$('title');
      area.style.height='auto';
      area.style.height=Math.min(178,Math.max(78,area.scrollHeight+4))+'px';
    };
    fitTitle();
    $('title').addEventListener('input',e=>{
      fitTitle();
      draft.title=e.currentTarget.value;
      const ok=!!clean(draft.title);
      $('save').disabled=!ok;
      $('titlehelp').textContent=ok?'Можно указать только название.':'Введите название, чтобы сохранить задачу.';
      $('pending').textContent=dirty()?'Изменения ещё не сохранены. Нажмите «Сохранить» вверху.':'Срок сдачи и время напоминания можно выбрать отдельно.';
    });
  }
  function leaveForm(){
    const id=draft?.id;
    draft=original=null;
    if(fromView==='detail'&&id)details(id,'edit');
    else main('add',listTop);
  }
  function chooseDates(source){
    sourceButton=source;view='dates';
    const date0=draft.reminder?.slice(0,10)||draft.due||today;
    dates={due:draft.due,on:!!draft.reminder||source==='reminder',rday:date0,hm:draft.reminder?.slice(11)||'18:00'};
    dateForm();
  }
  function dateForm(focus=null){
    const tomorrow=add(today,1);
    const quick=[[today,'Сегодня'],[tomorrow,'Завтра'],['','Без срока']].map(([v,t])=>b('quick',t,'','id="quick-'+v+'" data-val="'+v+'" aria-pressed="'+((dates.due||'')===v)+'"')).join('');
    drawContent(top('Срок и время',b('apply','Применить','save','id="apply"'))+
      `<div class="scroll inside">
        <label for="due-date" class="field">Срок задачи</label><div class="compact">${quick}</div>
        <label class="timefield">Дата сдачи<input aria-label="Дата сдачи" type="date" min="1000-01-01" max="9999-12-31" id="due-date" value="${dates.due||''}"></label>
        <div class="sep"></div>
        <div class="fieldhead"><strong id="rem-label">Напомнить о задаче</strong>${b('switch','<span></span>','switch','id="switch" role="switch" aria-checked="'+dates.on+'" aria-labelledby="rem-label"')}</div>
        <div id="rem-fields" ${dates.on?'':'hidden'}>
          <label class="timefield">Дата напоминания<input type="date" required min="1000-01-01" max="9999-12-31" id="rem-date" value="${dates.rday}"></label>
          <label class="timefield">Время<input type="time" required id="rem-time" value="${dates.hm}"></label>
          <div class="setting-info below">${ico('info',19)}<span>Время останется в карточке. В веб-прототипе системные уведомления отключены.</span></div>
        </div>
        <p class="subcopy below">«Применить» вернёт значения в форму. Затем сохраните задачу.</p>
      </div>`,focus||'');
    $('due-date').addEventListener('input',e=>{
      dates.due=e.target.value||null;
      for(const el of app.querySelectorAll('[data-val]'))el.setAttribute('aria-pressed',String(el.dataset.val===(dates.due||'')));
    });
    $('rem-date').addEventListener('input',e=>dates.rday=e.target.value);
    $('rem-time').addEventListener('input',e=>dates.hm=e.target.value);
  }
  function apply(){
    const value=$('due-date').value||null;
    if(!$('due-date').checkValidity()||value&&!valid(value)){notice('Укажите корректный срок.');return;}
    dates.rday=$('rem-date').value;dates.hm=$('rem-time').value;
    if(dates.on&&(!valid(dates.rday)||!timeOK(dates.hm))){notice('Проверьте дату и время напоминания.');return;}
    draft.due=value;
    draft.reminder=dates.on?dates.rday+'T'+dates.hm:null;
    form(sourceButton);
  }
  function save(){
    if(!draft||!clean(draft.title)||writing)return;
    if(conflict){notice('Задача изменилась в другом окне. Откройте её заново.');return;}
    writing=true;
    try{
      const {rows,entry}=Tasks.put(list,draft), created=!draft.id, changed=draft.due!==original.due;
      if(!store(rows))return;
      if(!created&&changed&&entry.due>today)movedId=entry.id;
      reveal(entry);
      if(!entry.due||entry.due>today){
        notice((created?'Сохранено':changed?'Новый срок':'Сохранено')+' · '+(entry.due?pretty(entry.due):'без срока')+'. Вы во «Всех задачах».');
      }else notice(created?'Задача сохранена':'Изменения сохранены');
    }catch(e){notice(e.message);}finally{writing=false;}
  }
  function complete(id){
    if(id===movedId)movedId=null;
    const t=getTask(id);if(!t)return main();
    const changed=Tasks.toggle(t,today);
    if(!store(list.map(x=>x.id===id?changed:x)))return;
    reveal(changed);
    notice(t.done?'Задача снова в работе':'Задача выполнена','Отменить',()=>{
      if(!getTask(id))return;
      if(store(list.map(x=>x.id===id?t:x)))reveal(t);
    });
  }
  function doRemove(){
    const t=getTask(chosen);if(!t)return main();
    if(!store(list.filter(x=>x.id!==t.id)))return;
    main('more',listTop);
    notice('Задача удалена','Вернуть',()=>{if(!getTask(t.id)&&store([...list,t]))reveal(t);});
  }
  function back(){
    if(view==='dates')return form(sourceButton);
    if(view==='form'){if(dirty())return sheet('discard');return leaveForm();}
    if(view==='detail')return main('task-'+chosen,listTop);
  }
  /*SHEETS*/
})();
