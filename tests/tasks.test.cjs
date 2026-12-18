'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const Model = require('../web/src/model.js');

const now = '2026-10-26';
const seed = () => Model.sample(now);
const essay = {title:'  Сдать эссе по маркетингу   ',due:now,reminder:now+'T18:00'};
const create = () => Model.put(seed(),essay,1793034000000);
const ids = (rows,tab) => Model.groups(rows,tab,now).flatMap(g=>g.rows.map(t=>t.id));

test('Текущий день определяется местным календарём', () => {
  assert.equal(Model.day(new Date(2026,9,26,0,1)),now);
  assert.equal(Model.day(new Date(2026,9,26,23,59)),now);
});
test('Граница года, високосный февраль, обратный переход', () => {
  assert.equal(Model.add('2026-12-31',1),'2027-01-01');
  assert.equal(Model.add('2028-02-28',1),'2028-02-29');
  assert.equal(Model.add('2028-03-01',-1),'2028-02-29');
  assert.equal(Model.add('2026-03-01',-1),'2026-02-28');
});
test('Некорректная дата или время не сохраняются', () => {
  for (const bad of ['2026-02-29','2026-13-01','2026-04-31','invalid','2025-00-00']) {
    assert.equal(Model.valid(bad),false);
    assert.throws(()=>Model.put(seed(),{...essay,due:bad}));
  }
  for (const bad of ['12:99','24:00','12:1','18.15']) {
    assert.throws(()=>Model.put(seed(),{...essay,reminder:now+'T'+bad}));
  }
  assert.equal(Model.timeOK('00:00'),true);
});
test('Пустые и пробельные названия блокируются', () => {
  for (const name of ['', '    ','\t \n ','\u00a0']) assert.throws(()=>Model.put([],{title:name}));
});
test('Узнаваемые демонстрационные состояния и отсутствие дубликатов', () => {
  const rows=seed();
  assert.equal(rows.length,7);
  assert.equal(new Set(rows.map(t=>t.id)).size,7);
  assert.deepEqual(Model.groups(rows,'today',now).map(g=>g.rows.length),[1,3]);
  assert.deepEqual(Model.groups(rows,'all',now).map(g=>g.rows.length),[1,3,1,1]);
  assert.equal(ids(rows,'done').length,1);
});
test('S1. Одно сохранение добавляет одну запись, ввод очищается по краям', () => {
  const {entry,rows}=create();
  assert.equal(entry.title,'Сдать эссе по маркетингу');
  assert.equal(rows.length,8);
  assert.equal(rows.filter(t=>t.id===entry.id).length,1);
  assert.ok(ids(rows,'today').includes(entry.id));
  assert.equal(entry.sample,false);
});
test('S1. Русский и казахский текст, одинаковые названия и разные ключи',()=>{
  let {rows,entry}=Model.put([],{title:'Семинарға дайындалу'});
  const second=Model.put(rows,{title:'Семинарға дайындалу'});
  assert.notEqual(second.entry.id,entry.id);
  assert.ok(second.rows.every(t=>t.title==='Семинарға дайындалу'));
});
test('Без срока запись остаётся в общем списке',()=>{
  const {rows,entry}=Model.put([],{title:'Прочитать главу'});
  assert.deepEqual(ids(rows,'today'),[]);
  assert.deepEqual(ids(rows,'all'),[entry.id]);
  assert.equal(Model.screenFor(entry,now),'all');
  assert.equal(entry.reminder,null);
});
test('S2. Перенос с 26 на 28 октября сохраняет идентификатор и время',()=>{
  const {rows,entry}=create();
  const after=Model.put(rows,{...entry,due:'2026-10-28'});
  assert.equal(after.rows.length,rows.length);
  assert.equal(after.entry.reminder,'2026-10-26T18:00');
  assert.equal(after.entry.id,entry.id);
  assert.ok(!ids(after.rows,'today').includes(entry.id));
  assert.ok(ids(after.rows,'all').includes(entry.id));
  assert.equal(entry.due,now);
  assert.equal(Model.screenFor(after.entry,now),'all');
});
test('S3. Перенесённая задача сама попадает в нужный день, затем в просроченные',()=>{
  const {entry}=create();
  assert.equal(Model.screenFor(entry,'2026-10-25'),'all');
  assert.equal(Model.screenFor(entry,now),'today');
  assert.equal(Model.groups([entry],'today','2026-10-27')[0].rows.length,1);
});
test('S4. Отключение напоминания не меняет срок',()=>{
  const {rows,entry}=create();
  const after=Model.put(rows,{...entry,reminder:null});
  assert.equal(after.entry.reminder,null);
  assert.equal(after.entry.due,now);
});
test('S5–S6. Выполнение, отдельная история и возврат в активные',()=>{
  const {entry}=create();
  const checked=Model.toggle(entry,now);
  assert.deepEqual(ids([checked],'today'),[]);
  assert.deepEqual(ids([checked],'all'),[]);
  assert.deepEqual(ids([checked],'done'),[entry.id]);
  assert.equal(Model.screenFor(checked,now),'done');
  const again=Model.toggle(checked,now);
  assert.equal(again.done,null);
  assert.equal(again.due,entry.due);
  assert.equal(again.reminder,null);
});
test('Сохранение и повторное чтение не подмешивают примеры',()=>{
  const {rows}=create();
  const reread=Model.read(JSON.stringify(rows));
  assert.deepEqual(reread,rows);
  assert.deepEqual(Model.read('[]'),[]);
});
test('При сбросе примеров собственные записи сохраняются',()=>{
  const {rows,entry}=create();
  const kept=rows.filter(t=>!t.sample);
  assert.deepEqual(kept,[entry]);
  const refreshed=kept.concat(Model.sample('2027-01-01'));
  assert.equal(refreshed.length,8);
  assert.ok(refreshed.some(t=>t.id===entry.id));
  assert.deepEqual(Model.read(JSON.stringify(refreshed)),refreshed);
});
test('Повреждённые данные и повторные идентификаторы не принимаются',()=>{
  const sample=seed()[0];
  for(const raw of ['null','abc','[{}]',JSON.stringify([sample,sample])]) assert.throws(()=>Model.read(raw));
});
test('Попытка изменить пропавшую задачу не создаёт новую',()=>{
  const {entry}=create();assert.throws(()=>Model.put([],entry));
});
test('Календарь примеров меняется без правок пользователя',()=>{
  const {rows,entry}=create();
  const next=Model.rollExamples(rows,'2026-10-27');
  assert.equal(next.find(t=>t.id===entry.id).due,now);
  assert.equal(next.find(t=>t.id==='sample-0').due,now);
  const altered=Model.put(rows,{...rows[1],title:'Другой пример'});
  assert.deepEqual(Model.rollExamples(altered.rows,'2026-10-27'),altered.rows);
  assert.deepEqual(Model.rollExamples([],now),[]);
});
test('Отображение даты сохраняет год, если он отличается',()=>{
  assert.match(Model.dateLabel('2027-01-01',now),/2027/);
  assert.equal(Model.dateLabel(now,now),'26 октября');
});

