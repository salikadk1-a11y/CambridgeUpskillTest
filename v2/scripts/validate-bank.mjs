import {readFile} from 'node:fs/promises';
const base=new URL('../data/',import.meta.url);
const parts=JSON.parse(await readFile(new URL('parts.json',base))),questions=JSON.parse(await readFile(new URL('questions.json',base))),keys=JSON.parse(await readFile(new URL('answer-key.private.json',base)));
if(parts.length!==17||questions.length!==5712||keys.length!==5712)throw Error('Unexpected content inventory');
const ids=new Set(questions.map(x=>x.id));if(ids.size!==questions.length||keys.some(x=>!ids.has(x.id)))throw Error('Duplicate or unmatched question ID');
for(const p of parts){let found=questions.filter(x=>x.part_id===p.part_id);if(found.length!==p.items||new Set(found.map(x=>x.set_no)).size!==p.sets)throw Error(`Count mismatch ${p.part_id}`)}
console.log('Validated 17 parts, 1,712 sets and 5,712 unique linked items.');
