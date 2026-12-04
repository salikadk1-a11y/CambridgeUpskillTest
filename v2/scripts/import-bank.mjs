import {readFile} from 'node:fs/promises';
const url=process.env.SUPABASE_URL, key=process.env.SUPABASE_SERVICE_ROLE_KEY;
if(!url||!key)throw Error('Set SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY in your shell. Never put the service role key in the browser or repository.');
const questions=JSON.parse(await readFile(new URL('../data/questions.json',import.meta.url)));
const answers=JSON.parse(await readFile(new URL('../data/answer-key.private.json',import.meta.url)));
if(questions.length!==answers.length||questions.some((q,i)=>q.id!==answers[i].id))throw Error('Question and key IDs do not match');
async function upload(table,records){for(let i=0;i<records.length;i+=100){const batch=records.slice(i,i+100);const res=await fetch(`${url}/rest/v1/${table}?on_conflict=${table==='questions'?'id':'question_id'}`,{method:'POST',headers:{apikey:key,Authorization:`Bearer ${key}`,'Content-Type':'application/json',Prefer:'resolution=merge-duplicates,return=minimal'},body:JSON.stringify(batch)});if(!res.ok)throw Error(`${table} batch ${i}: ${res.status} ${await res.text()}`);process.stdout.write(`${table}: ${Math.min(i+100,records.length)}/${records.length}\r`)}process.stdout.write('\n')}
await upload('questions',questions.map(x=>({id:x.id,part_id:x.part_id,section:x.section,set_no:x.set_no,item_no:x.item_no,task_type:x.task_type,context:x.context,content:x.content,published:false})));
await upload('private_question_keys',answers.map(x=>({question_id:x.id,answer:x.answer,model:x.model,keywords:x.keywords})));
console.log('Import complete. Review content and rights; publish selected items separately.');
