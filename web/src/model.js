/* Pure data rules. Calendar days use local YYYY-MM-DD strings, never UTC conversion. */
const Tasks = (() => {
  'use strict';
  const pad = n => String(n).padStart(2, '0');
  const day = (now = new Date()) => [now.getFullYear(), pad(now.getMonth()+1), pad(now.getDate())].join('-');
  const date = s => { const [y,m,d] = s.split('-').map(Number); const t = new Date(y,m-1,d,12); t.setFullYear(y); return t; };
  const add = (s,delta) => { const t=date(s); t.setDate(t.getDate()+delta); return day(t); };
  const valid = s => typeof s==='string' && /^[1-9]\d{3}-\d\d-\d\d$/.test(s) && day(date(s))===s;
  const timeOK = s => /^([01]\d|2[0-3]):[0-5]\d$/.test(s);
  const uid = () => globalThis.crypto?.randomUUID?.() || Date.now().toString(36)+'-'+Math.random().toString(36).slice(2);
  const clean = s => s.trim().replace(/[\r\n\t]+/g,' ');
  const dateLabel = (s,now=day(),year=false) => date(s).toLocaleDateString('ru-RU',{
    day:'numeric',month:'long',...(year || s.slice(0,4)!==now.slice(0,4) ? {year:'numeric'} : {})});
  const compare = (a,b) => ((a.due||'~').localeCompare(b.due||'~') || b.created-a.created || a.id.localeCompare(b.id));
  const sample = (today=day()) => {
    const yesterday=add(today,-1), tomorrow=add(today,1);
    const rows=[
      ['Сдать лабораторную',yesterday],
      ['Повторить тему по Swift',today,today+'T18:00'],
      ['Подготовить слайды',today],
      ['Забрать книги из библиотеки',today,today+'T16:30'],
      ['Семинарға дайындалу',tomorrow],
      ['Прочитать главу 4',null],
      ['Отправить макет',yesterday,null,true]
    ];
    return rows.map(([title,due,reminder,done],i)=>({
      id:'sample-'+i,title,due,reminder:reminder||null,done:done?yesterday:null,
      created:date(yesterday).getTime()-i,finished:done?date(yesterday).getTime():null,sample:true
    }));
  };
  function isEntry(t) {
    return t && typeof t.id==='string' && !!t.id && typeof t.title==='string' && clean(t.title).length>0 &&
      Number.isFinite(t.created) && (t.due===null||valid(t.due)) &&
      (t.done===null||valid(t.done)) && (t.finished===null||Number.isFinite(t.finished)) &&
      (t.reminder===null || (typeof t.reminder==='string' && t.reminder.length===16 &&
        valid(t.reminder.slice(0,10)) && t.reminder[10]==='T' && timeOK(t.reminder.slice(11))));
  }
  function read(raw) {
    const rows=JSON.parse(raw);
    if (!Array.isArray(rows) || !rows.every(isEntry) || new Set(rows.map(t=>t.id)).size!==rows.length)
      throw new Error('Invalid local data');
    return rows;
  }
  function groups(rows,mode,today=day()) {
    if (mode==='done') return [{id:'complete',title:'Завершённые дела',rows:rows.filter(t=>t.done).sort((a,b)=>b.finished-a.finished)}];
    const active=rows.filter(t=>!t.done).sort(compare);
    const g=[{id:'late',title:'Просроченные',rows:active.filter(t=>t.due&&t.due<today)},
      {id:'due',title:'Срок сегодня',rows:active.filter(t=>t.due===today)}];
    if(mode==='all') g.push({id:'later',title:'Предстоящие',rows:active.filter(t=>t.due&&t.due>today)},
      {id:'undated',title:'Без срока',rows:active.filter(t=>!t.due)});
    return g;
  }
  function rollExamples(rows,today=day()) {
    // Only untouched sample sets roll over. User-created tasks never change dates.
    const examples=rows.filter(t=>t.sample);
    const first=examples.find(t=>t.id==='sample-0');
    if(!first?.due)return rows;
    const seedDay=add(first.due,1);
    if(seedDay===today)return rows;
    const old=sample(seedDay);
    if(examples.length!==old.length||examples.some((t,i)=>JSON.stringify(t)!==JSON.stringify(old[i])))return rows;
    return [...rows.filter(t=>!t.sample),...sample(today)];
  }
  function put(rows,draft,now=Date.now()) {
    const deltas={title:clean(draft.title),due:draft.due||null,reminder:draft.reminder||null};
    let entry=draft.id ? rows.find(t=>t.id===draft.id) : {id:uid(),done:null,finished:null,created:now,sample:false};
    if(!entry)throw new Error('Запись не найдена.');
    entry={...entry,...deltas};
    if (!isEntry(entry)) throw new Error('Проверьте название и даты.');
    return {entry,rows:draft.id ? rows.map(t=>t.id===entry.id?entry:t) : [entry,...rows]};
  }
  function toggle(t,today=day(),now=Date.now()){
    return t.done ? {...t,done:null,finished:null,reminder:null} : {...t,done:today,finished:now};
  }
  const screenFor=(task,today=day())=>task.done?'done':task.due&&task.due<=today?'today':'all';
  return {day,add,date,dateLabel,valid,timeOK,clean,sample,rollExamples,put,toggle,screenFor,read,groups};
})();
if(typeof module!=='undefined'&&module.exports) module.exports=Tasks;
