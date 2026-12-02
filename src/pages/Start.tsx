import { useState } from 'react'
import type { Api } from '../api'

export function LoginPage({ api, toast }: { api: Api; toast: (m: string, e?: boolean) => void }) {
  const [email, setEmail] = useState('')
  const [sent, setSent] = useState(false)
  const [code, setCode] = useState('')
  return (
    <div className="mx-auto mt-16 max-w-sm px-4">
      <div className="mb-6 text-center">
        <div className="h-title text-3xl text-accent">PolyTrack DATN</div>
        <div className="mt-1 text-sm text-mute">Quản lý tiến độ Dự án tốt nghiệp · FPT Polytechnic</div>
      </div>
      <div className="card-hi p-5">
        {!sent ? (
          <>
            <label className="label">Email</label>
            <input className="input mb-3" type="email" placeholder="ban@fpt.edu.vn" value={email} onChange={(e) => setEmail(e.target.value)} />
            <button className="btn-primary w-full" disabled={!email.includes('@')} onClick={async () => {
              try { await api.signInWithEmail!(email.trim()); setSent(true) } catch (e: any) { toast(e.message, true) }
            }}>Gửi mã đăng nhập</button>
          </>
        ) : (
          <>
            <p className="mb-3 text-sm text-mute">Đã gửi email tới <b>{email}</b>. Bấm link trong email, hoặc nhập mã 6 số:</p>
            <input className="input mb-3 text-center font-mono text-lg tracking-widest" maxLength={6} value={code} onChange={(e) => setCode(e.target.value)} />
            <button className="btn-primary w-full" disabled={code.length < 6} onClick={async () => {
              try { await api.verifyOtp!(email.trim(), code.trim()) } catch (e: any) { toast(e.message, true) }
            }}>Đăng nhập</button>
            <button className="mt-2 w-full text-sm text-mute" onClick={() => setSent(false)}>Đổi email</button>
          </>
        )}
      </div>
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
