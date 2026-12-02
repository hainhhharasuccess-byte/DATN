import { useEffect, useState } from 'react'
import type { Api } from '../api'

export function LoginPage({ api, toast }: { api: Api; toast: (m: string, e?: boolean) => void }) {
  const [mode, setMode] = useState<'password' | 'code'>(api.signInWithPassword ? 'password' : 'code')
  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')
  const [sent, setSent] = useState(false)
  const [code, setCode] = useState('')
  const [busy, setBusy] = useState(false)
  const run = async (f: () => Promise<void>) => {
    setBusy(true)
    try { await f() } catch (e: any) { toast(e.message, true) } finally { setBusy(false) }
  }
  const okEmail = email.includes('@')
  return (
    <div className="mx-auto mt-16 max-w-sm px-4">
      <div className="mb-6 text-center">
        <div className="h-title text-3xl text-accent">PolyTrack DATN</div>
        <div className="mt-1 text-sm text-mute">Quản lý tiến độ Dự án tốt nghiệp · FPT Polytechnic</div>
      </div>
      <div className="card-hi p-5">
        {api.signInWithGoogle && !sent && (
          <>
            <button className="flex min-h-[44px] w-full items-center justify-center gap-2.5 rounded-xl bg-white px-4 text-sm font-semibold text-[#1F1F1F] hover:bg-[#F2F2F2] disabled:opacity-60" disabled={busy}
              onClick={() => run(() => api.signInWithGoogle!())}>
              <svg width="18" height="18" viewBox="0 0 48 48" aria-hidden="true"><path fill="#FFC107" d="M43.6 20.5H42V20H24v8h11.3C33.7 32.7 29.2 36 24 36c-6.6 0-12-5.4-12-12s5.4-12 12-12c3.1 0 5.8 1.2 7.9 3.1l5.7-5.7C34 6.1 29.3 4 24 4 12.9 4 4 12.9 4 24s8.9 20 20 20 20-8.9 20-20c0-1.3-.1-2.4-.4-3.5z"/><path fill="#FF3D00" d="m6.3 14.7 6.6 4.8C14.7 15.1 19 12 24 12c3.1 0 5.8 1.2 7.9 3.1l5.7-5.7C34 6.1 29.3 4 24 4 16.3 4 9.7 8.3 6.3 14.7z"/><path fill="#4CAF50" d="M24 44c5.2 0 9.9-2 13.4-5.2l-6.2-5.2C29.2 35.1 26.7 36 24 36c-5.2 0-9.6-3.3-11.3-7.9l-6.5 5C9.5 39.6 16.2 44 24 44z"/><path fill="#1976D2" d="M43.6 20.5H42V20H24v8h11.3c-.8 2.2-2.2 4.2-4.1 5.6l6.2 5.2C37 39.2 44 34 44 24c0-1.3-.1-2.4-.4-3.5z"/></svg>
              Đăng nhập bằng Google
            </button>
            <div className="my-4 flex items-center gap-3 text-xs text-mute"><span className="h-px flex-1 bg-line" />hoặc<span className="h-px flex-1 bg-line" /></div>
          </>
        )}
        {api.signInWithPassword && !sent && (
          <div className="mb-4 grid grid-cols-2 gap-1 rounded-xl bg-ink p-1 text-sm" role="tablist">
            {([['password', 'Mật khẩu'], ['code', 'Mã qua email']] as const).map(([k, l]) => (
              <button key={k} role="tab" aria-selected={mode === k} onClick={() => setMode(k)}
                className={`min-h-[40px] rounded-lg font-semibold ${mode === k ? 'bg-panel text-fg' : 'text-mute hover:text-fg'}`}>{l}</button>
            ))}
          </div>
        )}
        {mode === 'password' ? (
          <form onSubmit={(e) => { e.preventDefault(); run(() => api.signInWithPassword!(email.trim(), password)) }}>
            <label className="label" htmlFor="lg-email">Email</label>
            <input id="lg-email" className="input mb-3" type="email" autoComplete="username" placeholder="ban@fpt.edu.vn" value={email} onChange={(e) => setEmail(e.target.value)} />
            <label className="label" htmlFor="lg-pw">Mật khẩu</label>
            <input id="lg-pw" className="input mb-3" type="password" autoComplete="current-password" value={password} onChange={(e) => setPassword(e.target.value)} />
            <button type="submit" className="btn-primary w-full" disabled={busy || !okEmail || password.length < 6}>Đăng nhập</button>
            <p className="mt-3 text-xs leading-relaxed text-mute">Lần đầu vào hoặc quên mật khẩu: chọn <button type="button" className="font-semibold text-accent" onClick={() => setMode('code')}>Mã qua email</button>, vào app rồi bấm vào ảnh đại diện để đặt mật khẩu.</p>
          </form>
        ) : !sent ? (
          <>
            <label className="label" htmlFor="lg-email2">Email</label>
            <input id="lg-email2" className="input mb-3" type="email" placeholder="ban@fpt.edu.vn" value={email} onChange={(e) => setEmail(e.target.value)} />
            <button className="btn-primary w-full" disabled={busy || !okEmail} onClick={() => run(async () => { await api.signInWithEmail!(email.trim()); setSent(true) })}>Gửi mã đăng nhập</button>
          </>
        ) : (
          <>
            <p className="mb-3 text-sm text-mute">Đã gửi email tới <b>{email}</b>. Bấm link trong email, hoặc nhập mã 6 số:</p>
            <input className="input mb-3 text-center font-mono text-lg tracking-widest" inputMode="numeric" maxLength={6} aria-label="Mã 6 số" value={code} onChange={(e) => setCode(e.target.value)} />
            <button className="btn-primary w-full" disabled={busy || code.length < 6} onClick={() => run(() => api.verifyOtp!(email.trim(), code.trim()))}>Đăng nhập</button>
            <button className="mt-2 w-full text-sm text-mute" onClick={() => setSent(false)}>Đổi email</button>
          </>
        )}
      </div>
    </div>
  )
}

export function AccountModalBody({ api, me, onClose, toast }: { api: Api; me: any; onClose: () => void; toast: (m: string, e?: boolean) => void }) {
  const [email, setEmail] = useState<string | null>(null)
  const [pw, setPw] = useState('')
  const [pw2, setPw2] = useState('')
  const [busy, setBusy] = useState(false)
  useEffect(() => { api.currentEmail?.().then(setEmail) }, [])
  const role = { student: 'Sinh viên', lecturer: 'Giảng viên', admin: 'Quản trị' }[me.profile.app_role as string] || me.profile.app_role
  const err = pw && pw.length < 8 ? 'Tối thiểu 8 ký tự' : pw2 && pw !== pw2 ? 'Hai lần nhập chưa khớp' : ''
  return (
    <div>
      <div className="mb-4 flex items-center justify-between">
        <h3 className="h-title text-xl">Tài khoản</h3>
        <button onClick={onClose} className="grid h-10 w-10 place-items-center rounded-xl text-2xl text-mute hover:bg-panel hover:text-fg" aria-label="Đóng">×</button>
      </div>
      <div className="mb-5 rounded-xl bg-panel px-4 py-3 text-sm">
        <div className="font-semibold">{me.profile.full_name || 'Chưa có tên'}</div>
        <div className="text-mute">{email || me.profile.email} · {role}</div>
      </div>
      {api.setPassword && (
        <form className="mb-5" onSubmit={async (e) => {
          e.preventDefault(); setBusy(true)
          try { await api.setPassword!(pw); toast('Đã đặt mật khẩu. Lần sau đăng nhập bằng email + mật khẩu.'); setPw(''); setPw2('') } catch (e: any) { toast(e.message, true) } finally { setBusy(false) }
        }}>
          <div className="mb-2 font-semibold">Đặt / đổi mật khẩu</div>
          <input type="text" autoComplete="username" value={email || ''} readOnly hidden />
          <label className="label" htmlFor="ac-pw">Mật khẩu mới</label>
          <input id="ac-pw" className="input mb-3" type="password" autoComplete="new-password" value={pw} onChange={(e) => setPw(e.target.value)} />
          <label className="label" htmlFor="ac-pw2">Nhập lại</label>
          <input id="ac-pw2" className="input mb-2" type="password" autoComplete="new-password" value={pw2} onChange={(e) => setPw2(e.target.value)} />
          <p className="mb-3 min-h-[1.25rem] text-xs text-bad">{err}</p>
          <button type="submit" className="btn-primary w-full" disabled={busy || !!err || pw.length < 8 || pw !== pw2}>Lưu mật khẩu</button>
        </form>
      )}
      <button className="btn-ghost w-full" onClick={() => api.signOut()}>Đăng xuất</button>
    </div>
  )
}

export function OnboardPage({ api, me, onDone, toast }: { api: Api; me: any; onDone: () => void; toast: (m: string, e?: boolean) => void }) {
  const [name, setName] = useState(me.profile.full_name || '')
  const [mssv, setMssv] = useState(me.profile.student_code || '')
  const [code, setCode] = useState('')
  const [g, setG] = useState({ name: '', topic: '', cls: '', start: new Date().toISOString().slice(0, 10) })
  const lecturer = me.profile.app_role !== 'student'

  const saveProfile = () => api.call('update_profile', { p_full_name: name, p_student_code: mssv })

  return (
    <div className="mx-auto max-w-xl">
      <h1 className="mb-1 h-title text-2xl">Chào {name || 'bạn'}!</h1>
      <p className="mb-5 text-sm text-mute">{lecturer ? 'Nhập mã mời của nhóm để nhận hướng dẫn.' : 'Bạn chưa thuộc nhóm nào. Vào nhóm bằng mã mời, hoặc trưởng nhóm tạo nhóm mới.'}</p>
      <div className="card mb-4 grid grid-cols-2 gap-3 p-4">
        <div className="col-span-2 sm:col-span-1"><label className="label">Họ tên</label><input className="input" value={name} onChange={(e) => setName(e.target.value)} /></div>
        {!lecturer && <div className="col-span-2 sm:col-span-1"><label className="label">MSSV</label><input className="input" value={mssv} onChange={(e) => setMssv(e.target.value)} /></div>}
      </div>
      <div className="card mb-4 p-4">
        <div className="mb-2 font-semibold">Vào nhóm bằng mã mời</div>
        <div className="flex gap-2">
          <input className="input font-mono uppercase" placeholder="VD: 4F9A2C" value={code} onChange={(e) => setCode(e.target.value)} />
          <button className="btn-primary" disabled={!code.trim() || !name.trim()} onClick={async () => {
            try { await saveProfile(); await api.call('join_group', { p_code: code }); onDone() } catch (e: any) { toast(e.message, true) }
          }}>Vào nhóm</button>
        </div>
      </div>
      {!lecturer && (
        <div className="card p-4">
          <div className="mb-2 font-semibold">Tôi là trưởng nhóm, tạo nhóm mới</div>
          <div className="grid gap-3 sm:grid-cols-2">
            <div className="sm:col-span-2"><label className="label">Tên nhóm / thương hiệu</label><input className="input" value={g.name} onChange={(e) => setG({ ...g, name: e.target.value })} placeholder="Nhóm 3 · Pijama House" /></div>
            <div className="sm:col-span-2"><label className="label">Đề tài</label><input className="input" value={g.topic} onChange={(e) => setG({ ...g, topic: e.target.value })} /></div>
            <div><label className="label">Lớp</label><input className="input" value={g.cls} onChange={(e) => setG({ ...g, cls: e.target.value })} placeholder="DM21342" /></div>
            <div><label className="label">Ngày gặp GV tuần 1</label><input type="date" className="input" value={g.start} onChange={(e) => setG({ ...g, start: e.target.value })} /></div>
          </div>
          <button className="btn-primary mt-3 w-full" disabled={!g.name.trim() || !name.trim()} onClick={async () => {
            try {
              await saveProfile()
              const r = await api.call('create_group', { p_name: g.name, p_topic: g.topic, p_class_code: g.cls, p_start_date: g.start })
              await api.call('generate_tasks', { p_group_id: r.id })
              toast(`Đã tạo nhóm. Mã mời: ${r.invite_code}`)
              onDone()
            } catch (e: any) { toast(e.message, true) }
          }}>Tạo nhóm</button>
        </div>
      )}
    </div>
  )
}
