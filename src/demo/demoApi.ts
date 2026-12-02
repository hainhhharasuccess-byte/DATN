import { PGlite } from '@electric-sql/pglite'
import type { Api, Persona } from '../api'
import stub from '../../supabase/local/00_stub_auth.sql?raw'
import m1 from '../../supabase/migrations/001_schema.sql?raw'
import m2 from '../../supabase/migrations/002_functions.sql?raw'
import m3 from '../../supabase/migrations/003_seed_framework.sql?raw'
import demoSeed from './demo_seed.sql?raw'

const PERSONAS: Persona[] = [
  { id: '00000000-0000-4000-8000-000000000001', name: 'Lan', hint: 'Trưởng nhóm · Nhóm 3' },
  { id: '00000000-0000-4000-8000-000000000002', name: 'Minh', hint: 'Website & SEO, Shopee · Nhóm 3' },
  { id: '00000000-0000-4000-8000-000000000003', name: 'Hà', hint: 'Fanpage & MXH · Nhóm 3' },
  { id: '00000000-0000-4000-8000-000000000004', name: 'Tuấn', hint: 'TikTok · Nhóm 3' },
  { id: '00000000-0000-4000-8000-000000000009', name: 'GV hướng dẫn', hint: 'Giảng viên · 2 nhóm' },
]
const KEY = 'polytrack-demo-persona'

function readPersona(): string | null {
  try { return localStorage.getItem(KEY) } catch { return null }
}
function savePersona(v: string) {
  try { localStorage.setItem(KEY, v) } catch { /* trình duyệt chặn lưu trữ */ }
}

// Bản demo chạy CSDL Postgres ngay trong trình duyệt (PGlite), dữ liệu nằm trong bộ nhớ tab.
async function freshDb(): Promise<PGlite> {
  const db = new PGlite()
  await db.waitReady
  await db.exec(stub)
  await db.exec(m1)
  await db.exec(m2)
  await db.exec(m3)
  await db.exec(demoSeed)
  return db
}

export async function createDemoApi(): Promise<Api> {
  let db = await freshDb()
  let persona = readPersona() || PERSONAS[0].id
  if (!PERSONAS.some((p) => p.id === persona)) persona = PERSONAS[0].id
  const listeners = new Set<() => void>()
  const notify = () => listeners.forEach((f) => f())

  const api: Api = {
    mode: 'demo',
    async call(fn, args = {}) {
      const names = Object.keys(args)
      const params = names.map((n) => {
        const v = (args as any)[n]
        return Array.isArray(v) ? `{${v.join(',')}}` : v
      })
      const sql = `select polytrack.${fn}(${names.map((n, i) => `${n} => $${i + 1}`).join(', ')}) as r`
      try {
        return await db.transaction(async (tx) => {
          await tx.query(`select set_config('request.jwt.claim.sub', $1, true)`, [persona])
          await tx.exec('set local role authenticated')
          const res = await tx.query<{ r: any }>(sql, params)
          return res.rows[0]?.r
        })
      } catch (e: any) {
        throw new Error(String(e?.message || e))
      }
    },
    async currentUserId() { return persona },
    async signOut() {},
    onAuthChange(cb) { listeners.add(cb); return () => { listeners.delete(cb) } },
    personas: () => PERSONAS,
    async setPersona(id) { persona = id; savePersona(id); notify() },
    async resetDemo() {
      await db.close()
      db = await freshDb()
      notify()
    },
  }
  return api
}
