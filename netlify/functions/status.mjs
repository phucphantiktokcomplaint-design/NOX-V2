import { neon } from '@neondatabase/serverless';
const sql = neon(process.env.DATABASE_URL);
async function init(){ await sql`CREATE TABLE IF NOT EXISTS app_settings (key TEXT PRIMARY KEY, value JSONB NOT NULL, updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW())`; await sql`INSERT INTO app_settings(key,value) VALUES ('maintenance', 'false'::jsonb) ON CONFLICT(key) DO NOTHING`; }
export default async () => { try { await init(); const rows=await sql`SELECT value FROM app_settings WHERE key='maintenance'`; return new Response(JSON.stringify({maintenance: rows[0]?.value === true}),{headers:{'content-type':'application/json'}}) } catch(e){ return new Response(JSON.stringify({error:'status unavailable'}),{status:500,headers:{'content-type':'application/json'}}) } };
