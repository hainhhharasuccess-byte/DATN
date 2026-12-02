import { useEffect, useState } from 'react'
import type { Api } from '../api'
import { TaskCard } from '../components/Task'
import { Empty, Loading, Ring, Section, daysBetween, fmtDate } from '../ui'

export function TodayPage({ api, groupId, onOpen, onAdd, reloadKey, toast }: {
  api: Api; groupId: number; onOpen: (id: number) => void; onAdd: () => void; reloadKey: number; toast: (m: string, e?: boolean) => void
}) {
  const [v, setV] = useState<any>(null)
  const [ci, setCi] = useState({ yesterday: '', today: '', blockers: '' })
  const [ciOpen, setCiOpen] = useState(false)

  const load = () => api.call('today_view', { p_group_id: groupId }).then((x) => {
    setV(x)
    if (x.checkin) setCi(x.checkin)
  }).catch((e) => toast(e.message, true))
  useEffect(() => { load() }, [groupId, reloadKey])

  if (!v) return <Loading />

  const byDue = (a: any, b: any) => (a.due_date < b.due_date ? -1 : a.due_date > b.due_date ? 1 : 0)
  const urgent = v.tasks.filter((t: any) => t.status === 'changes' || t.overdue_days > 0).sort(byDue)
  const open = v.tasks.filter((t: any) => !(t.status === 'changes' || t.overdue_days > 0) && t.status !== 'submitted').sort(byDue)
  const waiting = v.tasks.filter((t: any) => t.status === 'submitted')
  const focus = urgent[0] || open[0] || null
  const rest = urgent.filter((t: any) => t !== focus)
  const now = open.filter((t: any) => t !== focus)
  const p = v.my_progress
  const pct = p.total ? Math.round((100 * p.done) / p.total) : 0
  const exp = p.total ? Math.round((100 * p.due) / p.total) : 0
  const behind = Math.max(0, (p.due || 0) - (p.done_due ?? p.done ?? 0))
  const gateIn = v.phase?.gate_date ? daysBetween(v.today, v.phase.gate_date) : null

  return (
    <div className="space-y-4">
      <section className="card-hi flex items-center gap-4 p-4 sm:gap-6 sm:p-5">
        <Ring value={pct} label={`Bạn đã xong ${pct}%, kế hoạch ${exp}%`} />
        <div className="min-w-0 flex-1">
          <div className="text-xs text-mute">{fmtDate(v.today, true)}</div>
          <div className="h-title mt-0.5 text-lg">Tuần {v.week ?? '–'} · {v.phase?.name?.split('·')[0]?.trim() || 'Ngoài lịch DATN'}</div>
          <div className="mt-1 text-sm leading-relaxed text-mute">
            Xong {p.done}/{p.total} việc. Kế hoạch đến hôm nay {exp}%.{' '}
            {behind > 0 ? <span className="font-semibold text-warn">Bạn đang chậm {behind} việc.</span> : <span className="font-semibold text-ok">Bạn đang đúng nhịp.</span>}
          </div>
          {gateIn !== null && gateIn >= 0 && (
            <div className="mt-2 inline-flex flex-wrap items-center gap-1.5 rounded-full bg-accent/15 px-3 py-1 text-xs font-semibold text-accent">
              Chốt {v.phase.weight ? `ASM ${v.phase.code} (${v.phase.weight})` : 'giai đoạn'} sau {gateIn} ngày · {fmtDate(v.phase.gate_date, true)}
            </div>
          )}
        </div>
      </section>

      {focus && (
        <section className="rounded-[20px] bg-accent p-4 text-accent-ink sm:p-5">
          <div className="flex items-center justify-between gap-2 text-xs font-bold uppercase tracking-wider">
            <span>{urgent.length ? 'Xử lý ngay' : 'Việc nên làm trước'}</span>
            <span className="rounded-full bg-accent-ink/10 px-2.5 py-0.5 normal-case tracking-normal">
              {focus.status === 'changes' ? 'Cần sửa theo góp ý' : focus.overdue_days > 0 ? `Quá hạn ${focus.overdue_days} ngày` : focus.due_date === v.today ? 'Hạn hôm nay' : `Hạn ${fmtDate(focus.due_date, true)}`}
            </span>
          </div>
          <div className="h-title mt-2 text-lg leading-snug sm:text-xl">{focus.title}</div>
          {focus.output_hint && <div className="mt-1 text-sm">Nộp: {focus.output_hint} · {focus.reviewer === 'lecturer' ? 'GV duyệt' : focus.reviewer === 'leader' ? 'Trưởng nhóm duyệt' : 'Tự đánh dấu xong'}</div>}
          <div className="mt-3 flex gap-2">
            <button className="btn-dark min-h-[44px] flex-1 sm:flex-none" onClick={() => onOpen(focus.id)}>{focus.reviewer === 'none' ? 'Mở và đánh dấu xong' : 'Mở và nộp kết quả'}</button>
          </div>
        </section>
      )}

      <section className="card flex flex-col gap-3 p-4">
        <div className="flex items-center justify-between gap-3">
          <div>
            <div className="font-semibold">Check-in hôm nay</div>
            <div className="text-sm text-mute">{v.checkin ? 'Đã check-in. Bấm Sửa nếu cần.' : 'Hôm qua, hôm nay, vướng gì. Khoảng 1 phút.'}</div>
          </div>
          <button className={`${v.checkin ? 'btn-ghost' : 'btn-primary'} shrink-0 whitespace-nowrap`} onClick={() => setCiOpen(!ciOpen)} aria-expanded={ciOpen}>{v.checkin ? 'Sửa' : 'Check-in'}</button>
        </div>
        {ciOpen && (
          <div className="grid gap-2">
            <label className="label" htmlFor="ci-y">Hôm qua làm gì?</label>
            <input id="ci-y" className="input" value={ci.yesterday} onChange={(e) => setCi({ ...ci, yesterday: e.target.value })} />
            <label className="label" htmlFor="ci-t">Hôm nay làm gì?</label>
            <input id="ci-t" className="input" value={ci.today} onChange={(e) => setCi({ ...ci, today: e.target.value })} />
            <label className="label" htmlFor="ci-b">Vướng gì? (để trống nếu không)</label>
            <input id="ci-b" className="input" value={ci.blockers} onChange={(e) => setCi({ ...ci, blockers: e.target.value })} />
            <button className="btn-primary mt-1" onClick={async () => {
              try { await api.call('save_checkin', { p_group_id: groupId, p_yesterday: ci.yesterday, p_today: ci.today, p_blockers: ci.blockers }); toast('Đã check-in'); setCiOpen(false); load() } catch (e: any) { toast(e.message, true) }
            }}>Lưu check-in</button>
          </div>
        )}
      </section>

      {v.to_review > 0 && (
        <div className="rounded-2xl border border-info/40 bg-info/10 px-4 py-3 text-sm text-fg">
          Có <b className="text-info">{v.to_review}</b> bài thành viên nộp đang chờ bạn duyệt. Xem ở tab Nhóm.
        </div>
      )}

      {v.agenda && (
        <details className="card group p-4">
          <summary className="flex cursor-pointer list-none items-center justify-between gap-2">
            <span>
              <span className="block text-xs text-mute">Buổi gặp GV tiếp theo · {fmtDate(v.next_meeting, true)}</span>
              <span className="font-semibold">Tuần {v.agenda.week}{v.agenda.gate_note ? ` · ${v.agenda.gate_note}` : ''}</span>
            </span>
            <span className="text-xs font-semibold text-accent group-open:hidden">Xem nội dung</span>
          </summary>
          <pre className="mt-3 whitespace-pre-wrap font-sans text-sm leading-relaxed text-mute">{v.agenda.agenda}</pre>
        </details>
      )}

      <div className="pt-2">
        {rest.length > 0 && (
          <Section title={`Cần xử lý (${rest.length})`}>
            <div className="space-y-2">{rest.map((t: any) => <TaskCard key={t.id} t={t} today={v.today} onOpen={onOpen} />)}</div>
          </Section>
        )}
        <Section title={`Còn lại hôm nay (${now.length})`} right={<button className="btn-ghost min-h-[36px] py-1.5" onClick={onAdd}>+ Thêm việc</button>}>
          {now.length ? <div className="space-y-2">{now.map((t: any) => <TaskCard key={t.id} t={t} today={v.today} onOpen={onOpen} />)}</div>
            : <Empty>{focus ? 'Chỉ còn việc ở trên.' : 'Không còn việc nào cho hôm nay.'} {v.done_today > 0 && `Bạn đã xong ${v.done_today} việc hôm nay.`}</Empty>}
        </Section>
        {waiting.length > 0 && (
          <Section title={`Đã nộp, chờ duyệt (${waiting.length})`}>
            <div className="space-y-2">{waiting.map((t: any) => <TaskCard key={t.id} t={t} today={v.today} onOpen={onOpen} />)}</div>
          </Section>
        )}
        <Section title={`7 ngày tới (${v.upcoming.length})`}>
          {v.upcoming.length ? <div className="space-y-2">{v.upcoming.map((t: any) => <TaskCard key={t.id} t={t} today={v.today} onOpen={onOpen} />)}</div>
            : <Empty>Chưa có việc mới trong 7 ngày tới.</Empty>}
        </Section>
      </div>
    </div>
  )
}
