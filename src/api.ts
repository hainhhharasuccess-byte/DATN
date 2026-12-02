import { createClient, type SupabaseClient } from '@supabase/supabase-js'

export type Json = any

export interface Persona { id: string; name: string; hint: string }

export interface Api {
  mode: 'supabase' | 'demo'
  call<T = Json>(fn: string, args?: Record<string, unknown>): Promise<T>
  currentUserId(): Promise<string | null>
  signInWithEmail?(email: string): Promise<void>
  verifyOtp?(email: string, token: string): Promise<void>
  signInWithPassword?(email: string, password: string): Promise<void>
  setPassword?(password: string): Promise<void>
  signInWithGoogle?(): Promise<void>
  currentEmail?(): Promise<string | null>
  signOut(): Promise<void>
  onAuthChange(cb: () => void): () => void
  personas?(): Persona[]
  setPersona?(id: string): Promise<void>
  resetDemo?(): Promise<void>
}

const SUPABASE_URL = import.meta.env.VITE_SUPABASE_URL as string | undefined
const SUPABASE_KEY = import.meta.env.VITE_SUPABASE_ANON_KEY as string | undefined

class SupabaseApi implements Api {
  mode = 'supabase' as const
  sb: SupabaseClient
  constructor() {
    this.sb = createClient(SUPABASE_URL!, SUPABASE_KEY!)
  }
  async call<T>(fn: string, args: Record<string, unknown> = {}) {
    const { data, error } = await this.sb.schema('polytrack').rpc(fn, args)
    if (error) throw new Error(error.message)
    return data as T
  }
  async currentUserId() {
    const { data } = await this.sb.auth.getSession()
    return data.session?.user.id ?? null
  }
  async signInWithEmail(email: string) {
    const { error } = await this.sb.auth.signInWithOtp({ email, options: { emailRedirectTo: location.href.split('#')[0] } })
    if (error) throw new Error(error.message)
  }
  async verifyOtp(email: string, token: string) {
    const { error } = await this.sb.auth.verifyOtp({ email, token, type: 'email' })
    if (error) throw new Error(error.message)
  }
  async signInWithPassword(email: string, password: string) {
    const { error } = await this.sb.auth.signInWithPassword({ email, password })
    if (error) throw new Error(error.message === 'Invalid login credentials' ? 'Sai email hoặc mật khẩu. Chưa đặt mật khẩu thì đăng nhập bằng mã qua email trước.' : error.message)
  }
  async signInWithGoogle() {
    const { error } = await this.sb.auth.signInWithOAuth({ provider: 'google', options: { redirectTo: location.href.split('#')[0].split('?')[0] } })
    if (error) throw new Error(/not enabled|Unsupported provider/i.test(error.message) ? 'Đăng nhập Google chưa được bật trên máy chủ.' : error.message)
  }
  async setPassword(password: string) {
    const { error } = await this.sb.auth.updateUser({ password })
    if (error) throw new Error(error.message)
  }
  async currentEmail() {
    const { data } = await this.sb.auth.getSession()
    return data.session?.user.email ?? null
  }
  async signOut() { await this.sb.auth.signOut() }
  onAuthChange(cb: () => void) {
    const { data } = this.sb.auth.onAuthStateChange(() => cb())
    return () => data.subscription.unsubscribe()
  }
}

let apiPromise: Promise<Api> | null = null
export function getApi(): Promise<Api> {
  if (!apiPromise) {
    apiPromise = SUPABASE_URL && SUPABASE_KEY && import.meta.env.MODE !== 'demo'
      ? Promise.resolve(new SupabaseApi())
      : import('./demo/demoApi').then((m) => m.createDemoApi())
  }
  return apiPromise
}
