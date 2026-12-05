import {writeFile} from 'node:fs/promises';
const url=process.env.SUPABASE_URL||'', key=process.env.SUPABASE_PUBLISHABLE_KEY||'';
if(!/^https:\/\/[a-z0-9-]+\.supabase\.co$/.test(url)||!key)throw Error('Set SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY in Netlify build environment.');
await writeFile(new URL('../web/config.js',import.meta.url),`window.SALIK_CONFIG = ${JSON.stringify({supabaseUrl:url,anonKey:key})};\n`);
console.log('Generated browser configuration with publishable key.');
