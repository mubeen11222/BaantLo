// npm install --prefix .dart_tool/qa --ignore-scripts @electric-sql/pglite@0.6.4
// node test/marketplace_db.mjs
// Disposable PostgreSQL instance. Never reads credentials or opens a remote DB.
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
import { readdirSync, readFileSync } from 'node:fs';
const require = createRequire(new URL('../.dart_tool/qa/package.json', import.meta.url));
const { PGlite } = require('@electric-sql/pglite');
const { btree_gist } = require('@electric-sql/pglite/contrib/btree_gist');
const db = new PGlite({extensions:{btree_gist}});
const sql = text => db.exec(text);
const scalar = async text => Object.values((await db.query(text)).rows[0])[0];
const id = n => '00000000-0000-4000-8000-00000000000' + n;
const actor = n => sql("SET ROLE authenticated; SET app.actor = '" + id(n) + "'");
const remove = "SELECT public.remove_listing('" + id(4) + "')";
const book = "INSERT INTO bookings(item_id, renter_id, start_date,end_date) VALUES ('" + id(4) + "',auth.uid(),current_date+2,current_date+4)";
try {
  await sql(`
    CREATE ROLE anon; CREATE ROLE authenticated;
    CREATE SCHEMA auth; CREATE SCHEMA storage;
    GRANT USAGE ON SCHEMA auth TO authenticated,anon;
    CREATE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE AS
      $$ SELECT nullif(current_setting('app.actor',true),'')::uuid $$;
    CREATE FUNCTION auth.role() RETURNS text LANGUAGE sql AS $$ SELECT current_user::text $$;
    CREATE TABLE auth.users(id uuid PRIMARY KEY,email text,raw_user_meta_data jsonb);
    CREATE TABLE storage.buckets(id text PRIMARY KEY,name text,public boolean);
    CREATE TABLE storage.objects(bucket_id text,name text);
    CREATE FUNCTION storage.foldername(text) RETURNS text[] LANGUAGE sql AS $$ SELECT string_to_array($1,'/') $$;
    CREATE PUBLICATION supabase_realtime;
  `);
  const dir = new URL('../supabase/migrations/',import.meta.url);
  const files = readdirSync(dir).filter(name=>/^00[1-6].*sql$/.test(name)).sort();
  assert.equal(files.length,6);
  for (const name of [...files,files.at(-1)]) {
    await sql(readFileSync(new URL(name,dir),'utf8'));
    console.log('Applied',name);
  }
  await sql(`INSERT INTO auth.users(id) VALUES ('${id(1)}'),('${id(2)}'),('${id(3)}');
    INSERT INTO items(id,owner_id,title,category,price) VALUES ('${id(4)}','${id(1)}','Drill','tools',200);
    SET ROLE anon;`);
  assert.equal(await scalar('SELECT count(id)::int FROM profiles'),3);
  await sql('SELECT full_name FROM profiles');
  for (const column of ['email','phone']) await assert.rejects(sql('SELECT '+column+' FROM profiles'),/permission denied/);
  await assert.rejects(sql(remove),/permission denied/);
  await actor(1);
  await assert.rejects(sql(book),/Invalid renter/);
  await sql('UPDATE items SET is_available=false');
  await actor(2);
  await assert.rejects(sql(book),/no longer available/);
  await assert.rejects(sql(remove),/not owned/);
  await actor(1);
  await sql('UPDATE items SET is_available=true');
  await actor(2);
  await sql(book);
  assert.equal(await scalar('SELECT total_price FROM bookings'),600);
  await assert.rejects(sql("UPDATE bookings SET status='accepted'"),/not allowed/);
  await actor(3);
  await assert.rejects(sql(book), e=>e.code==='23P01');
  await actor(1);
  await assert.rejects(sql(remove),/active bookings/);
  await assert.rejects(sql('DELETE FROM items'),/bookings_item_id_fkey/);
  await sql("UPDATE bookings SET status='accepted'");
  await assert.rejects(sql(remove),/active bookings/);
  await sql("UPDATE bookings SET status='completed'");
  await assert.rejects(sql("UPDATE bookings SET status='accepted'"),/not allowed/);
  await actor(2);
  await sql(book);
  await sql("UPDATE bookings SET status='cancelled' WHERE status='pending'");
  await sql(`INSERT INTO chats(item_id,renter_id,owner_id) VALUES ('${id(4)}',auth.uid(),'${id(1)}');
    INSERT INTO messages(chat_id,sender_id,content) SELECT id,auth.uid(),'Hi' FROM chats;`);
  await actor(1);
  assert.equal(await scalar(remove),'archived');
  assert.equal(await scalar('SELECT count(*)::int FROM items WHERE is_available'),0);
  await actor(2);
  assert.equal(await scalar('SELECT count(*)::int FROM bookings'),2);
  assert.equal(await scalar('SELECT content FROM messages'),'Hi');
  assert.equal(await scalar('SELECT title FROM items'),'Drill');
  await actor(1);
  await sql(`INSERT INTO items(id,owner_id,title,category,price) VALUES ('${id(5)}',auth.uid(),'Saw','tools',500)`);
  assert.equal(await scalar(remove.replace(id(4),id(5))),'deleted');
  console.log('Passed role, pricing, overlap, transition, deletion and history checks');
} catch(e) {
  console.error(e.message,e.detail,e.where,e.position);
  process.exitCode=1;
} finally { await db.close(); }
