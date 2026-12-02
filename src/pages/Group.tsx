import { useEffect, useMemo, useState } from 'react'
import type { Api } from '../api'
import { TaskCard } from '../components/Task'
import { Empty, Loading, Progress, ROLE_NAMES, Section, daysBetween, fmtDate } from '../ui'

export function useBoard(api: Api, groupId: number, reloadKey: number, toast: (m: string, e?: boolean) => void) {
  const [b, setB] = useState<any>(null)
  const load = () => api.call('group_board', { p_group_id: groupId }).then(setB).catch((e) => toast(e.message, true))
  useEffect(() => { load() }, [groupId, reloadKey])
  return { b, load }
}

export function GroupPage({ api, groupId, onOpen, reloadKey, toast, onChanged }: {
  api: Api; groupId: number; onOpen: (id: number) => void; reloadKey: number; toast: (m: string, e?: boolean) => void; onChanged: () => void
}) {
  const { b, load } = useBoard(api, groupId, reloadKey, toast)
  const [busy, setBusy] = useState(false)
  if (!b) return <Loading />
  const canManage = b.is_leader || b.is_lecturer
  const queue = b.tasks.filter((t: any) => t.status === 'submitted' && (t.reviewer === 'leader' || (t.reviewer === 'lecturer' && b.is_lecturer)))

  const toggleRole = async (m: any, code: string) => {
    const roles = m.roles.includes(code) ? m.roles.filter((r: string) => r !== code) : [...m.roles, code]
    try { await api.call('set_member', { p_group_id: groupId, p_user_id: m.user_id, p_roles: roles }); load() } catch (e: any) { toast(e.message, true) }
  }
  const gen = async () => {
    setBusy(true)
    try {
      const r = await api.call('generate_tasks', { p_group_id: groupId })
      toast(`Đã sinh ${r.created} việc mới, chuyển ${r.reassigned} việc theo vai trò`)
      load(); onChanged()
    } catch (e: any) { toast(e.message, true) } finally { setBusy(false) }
  }

  return (
    <div>
      <div className="card-hi mb-5 p-5">
        <div className="flex flex-wrap items-start justify-between gap-3">
          <div>
            <div className="text-xs font-semibold uppercase text-mute">{b.group.class_code} · Tuần {b.week}</div>
            <h1 className="h-title text-2xl">{b.group.name}</h1>
            <div className="text-sm text-mute">{b.group.topic}</div>
            <div className="mt-1 text-xs text-mute">Buổi gặp GV tuần 1: {fmtDate(b.group.start_date, true)} · GV hướng dẫn: {b.group.lecturer || 'chưa có'}</div>
          </div>
          <div className="rounded-xl bg-accent/15 px-4 py-2 text-center">
            <div className="text-[11px] font-semibold uppercase text-accent">Mã mời vào nhóm</div>
            <div className="font-mono text-2xl font-semibold tracking-widest text-accent">{b.group.invite_code}</div>
          </div>
        </div>
      </div>

      {queue.length > 0 && (
        <Section title={`Chờ bạn duyệt (${queue.length})`}>
          <div className="space-y-2">{queue.map((t: any) => <TaskCard key={t.id} t={t} today={b.today} onOpen={onOpen} showAssignee />)}</div>
        </Section>
      )}

      <Section title="Thành viên và vai trò" right={canManage && (
        <button className="btn-primary py-1.5" disabled={busy} onClick={gen}>{busy ? 'Đang sinh…' : 'Sinh / cập nhật việc từ khung ASM'}</button>
      )}>
        <div className="space-y-2">
          {b.members.map((m: any) => {
            const pct = m.total ? Math.round((100 * m.done) / m.total) : 0
            const exp = m.total ? Math.round((100 * m.due) / m.total) : 0
            const idle = m.last_active ? daysBetween(m.last_active, b.today) : null
            return (
              <div key={m.user_id} className="card p-4">
                <div className="flex flex-wrap items-center justify-between gap-2">
                  <div>
                    <div className="font-semibold">{m.name} {m.is_leader && <span className="chip ml-1 bg-info/15 text-info">Trưởng nhóm</span>}</div>
                    <div className="text-xs text-mute">{m.student_code || m.email}</div>
                  </div>
                  <div className="text-right text-xs">
                    {m.overdue > 0 ? <span className="chip bg-bad/15 text-bad">{m.overdue} việc trễ</span> : <span className="chip bg-ok/15 text-ok">Đúng hạn</span>}
                    <div className={`mt-1 ${idle !== null && idle >= 3 ? 'font-semibold text-bad' : 'text-mute'}`}>
                      {idle === null ? 'Chưa hoạt động' : idle === 0 ? 'Hoạt động hôm nay' : `Im lặng ${idle} ngày`}
                    </div>
                  </div>
                </div>
                <div className="mt-2 flex flex-wrap gap-1.5">
                  {b.roles.filter((r: any) => r.code !== 'TN').map((r: any) => {
                    const on = m.roles.includes(r.code)
                    return canManage ? (
                      <button key={r.code} onClick={() => toggleRole(m, r.code)}
                        className={`chip border ${on ? 'border-accent bg-accent text-accent-ink' : 'border-line bg-panel2 text-mute hover:border-accent'}`}>{r.name}</button>
                    ) : on ? <span key={r.code} className="chip bg-accent/15 text-accent">{r.name}</span> : null
                  })}
                </div>
                <div className="mt-3"><Progress value={pct} expected={exp} /></div>
                <div className="mt-1 flex justify-between text-xs text-mute"><span>Xong {m.done}/{m.total}</span><span>Kế hoạch đến hôm nay: {exp}%</span></div>
                {m.checkin && (
                  <div className="mt-2 rounded-xl bg-panel p-2 text-xs text-mute">
                    <b>Check-in {fmtDate(m.checkin.day)}:</b> {m.checkin.today}
                    {m.checkin.blockers && <span className="ml-1 font-semibold text-bad">· Vướng: {m.checkin.blockers}</span>}
                  </div>
                )}
              </div>
            )
          })}
        </div>
        {canManage && <p className="mt-2 text-xs text-mute">Bấm vào vai trò để gán hoặc bỏ. Đổi vai xong, bấm "Sinh / cập nhật việc" để chuyển các việc chưa làm sang người mới. Kênh chưa có ai giữ thì việc rơi về trưởng nhóm.</p>}
      </Section>
    </div>
  )
}

export function RoadmapPage({ api, groupId, me, onOpen, reloadKey, toast }: {
  api: Api; groupId: number; me: string; onOpen: (id: number) => void; reloadKey: number; toast: (m: string, e?: boolean) => void
}) {
  const { b } = useBoard(api, groupId, reloadKey, toast)
  const [mine, setMine] = useState(true)
  const weeks = useMemo(() => {
    if (!b) return []
    const list = b.tasks.filter((t: any) => !mine || t.assignee_id === me)
    const by = new Map<number, any[]>()
    list.forEach((t: any) => { const w = t.week ?? 0; by.set(w, [...(by.get(w) || []), t]) })
    return [...by.entries()].sort((a, b) => a[0] - b[0])
  }, [b, mine, me])
  if (!b) return <Loading />
  const phaseOf = (w: number) => b.phases.find((p: any) => w >= p.start_week && w <= p.end_week)

  return (
    <div>
      <div className="mb-4 flex items-center justify-between">
        <h1 className="h-title text-2xl">Lộ trình 10 tuần</h1>
        <div className="flex rounded-lg border border-line bg-panel2 p-0.5 text-sm">
          <button className={`rounded-md px-3 py-1 ${mine ? 'bg-accent text-accent-ink' : ''}`} onClick={() => setMine(true)}>Của tôi</button>
          <button className={`rounded-md px-3 py-1 ${!mine ? 'bg-accent text-accent-ink' : ''}`} onClick={() => setMine(false)}>Cả nhóm</button>
        </div>
      </div>
      <div className="mb-5 grid grid-cols-2 gap-2 sm:grid-cols-4">
        {b.phases.map((p: any) => (
          <div key={p.code} className={`rounded-xl border p-3 text-xs ${b.week >= p.start_week && b.week <= p.end_week ? 'border-accent bg-accent/15' : 'border-line2 bg-panel2'}`}>
            <div className="font-semibold">{p.name}</div>
            <div className="mt-1 text-mute">Tuần {p.start_week}–{p.end_week}{p.weight && ` · chốt tuần ${p.gate_week} (${p.weight})`}</div>
          </div>
        ))}
      </div>
      {weeks.length === 0 && <Empty>Chưa có việc. Trưởng nhóm vào tab Nhóm để sinh việc từ khung ASM.</Empty>}
      {weeks.map(([w, ts]) => {
        const done = ts.filter((t: any) => t.status === 'done').length
        return (
          <details key={w} open={w === b.week || w === b.week + 1} className="mb-3 rounded-xl border border-line2 bg-panel2">
            <summary className="flex cursor-pointer items-center justify-between px-4 py-3">
              <span><b>Tuần {w || '–'}</b> <span className="text-sm text-mute">· {phaseOf(w)?.name?.split('·')[0]}{w === b.week && ' · tuần này'}</span></span>
              <span className="text-sm text-mute">{done}/{ts.length} xong</span>
            </summary>
            <div className="space-y-2 px-3 pb-3">
              {ts.map((t: any) => <TaskCard key={t.id} t={t} today={b.today} onOpen={onOpen} showAssignee={!mine} />)}
            </div>
          </details>
        )
      })}
      <p className="mt-4 text-xs text-mute">Vai trò: {Object.entries(ROLE_NAMES).map(([k, v]) => `${k} = ${v}`).join(' · ')}</p>
    </div>
  )
}
