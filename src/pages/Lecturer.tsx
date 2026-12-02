import { useEffect, useState } from 'react'
import type { Api } from '../api'
import { TaskCard } from '../components/Task'
import { Empty, Loading, Progress, Section, fmtDate } from '../ui'

const RISK = [
  { label: 'Rủi ro cao', chip: 'bg-bad/15 text-bad', bar: 'bg-badbg' },
  { label: 'Cần theo dõi', chip: 'bg-warn/15 text-warn', bar: 'bg-warnbg' },
  { label: 'Đúng tiến độ', chip: 'bg-ok/15 text-ok', bar: 'bg-okbg' },
]

function cellOf(w: any, week: number, cur: number) {
  if (!w || !w.total) return { cls: 'bg-panel text-mute/50', label: '' }
  if (week === cur) {
    const pct = Math.round((100 * w.done) / w.total)
    return { cls: 'border-2 border-dashed border-accent text-fg', label: `${pct}%` }
  }
  if (week > cur) return { cls: 'bg-panel text-mute/70', label: String(w.total) }
  if (w.late === 0) return { cls: 'bg-okbg text-white', label: `${w.done}/${w.total}` }
  if (w.late <= 2) return { cls: 'bg-warnbg text-white', label: `thiếu ${w.late}` }
  return { cls: 'bg-badbg text-white', label: `thiếu ${w.late}` }
}

export function LecturerPage({ api, onOpenGroup, onOpenTask, reloadKey, toast }: {
  api: Api; onOpenGroup: (id: number) => void; onOpenTask: (id: number) => void; reloadKey: number; toast: (m: string, e?: boolean) => void
}) {
  const [v, setV] = useState<any>(null)
  const [code, setCode] = useState('')
  const load = () => api.call('lecturer_overview').then(setV).catch((e) => toast(e.message, true))
  useEffect(() => { load() }, [reloadKey])
  if (!v) return <Loading />

  const groups: any[] = v.groups
  const classes = [...new Set(groups.map((g) => g.class_code).filter(Boolean))]
  const students = groups.reduce((s, g) => s + Number(g.members || 0), 0)
  const checked = groups.reduce((s, g) => s + Number(g.checked_today || 0), 0)
  const high = groups.filter((g) => Number(g.risk_rank) === 0)
  const overdue = groups.reduce((s, g) => s + Number(g.overdue || 0), 0)
  const nWeeks = Math.max(10, ...groups.map((g) => Number(g.n_weeks || 0)))
  const weekNums = Array.from({ length: nWeeks }, (_, i) => i + 1)
  const curWeek = groups[0]?.week ?? 0

  const alerts: { level: 'bad' | 'warn' | 'info'; text: string; gid: number }[] = []
  groups.forEach((g) => {
    if (g.overdue_3 > 0) alerts.push({ level: 'bad', gid: g.id, text: `${g.name}: ${g.overdue_3} việc trễ quá 3 ngày` })
    if (g.silent > 0) alerts.push({ level: g.silent >= 2 ? 'bad' : 'warn', gid: g.id, text: `${g.name}: ${g.silent} người im lặng từ 3 ngày` })
    ;(g.blockers || []).forEach((b: any) => alerts.push({ level: 'warn', gid: g.id, text: `${g.name} · ${b.name} báo vướng: ${b.text}` }))
    if (g.overdue > 0 && !g.overdue_3) alerts.push({ level: 'warn', gid: g.id, text: `${g.name}: ${g.overdue} việc trễ hạn` })
  })
  const dot = { bad: 'bg-bad', warn: 'bg-warn', info: 'bg-info' }

  const kpis = [
    { label: 'Nhóm phụ trách', value: groups.length, sub: `${classes.length} lớp · ${students} sinh viên`, cls: 'text-fg' },
    { label: 'Chờ thầy duyệt', value: v.reviews.length, sub: v.reviews.length ? 'bấm vào bài để duyệt' : 'không có bài chờ', cls: 'text-info' },
    { label: 'Nhóm rủi ro cao', value: high.length, sub: high.length ? high.map((g) => g.name.split('·')[0].trim()).join(', ') : 'không có', cls: high.length ? 'text-bad' : 'text-ok' },
    { label: 'Check-in hôm nay', value: `${checked}/${students}`, sub: `${overdue} việc đang trễ hạn`, cls: 'text-fg' },
  ]

  return (
    <div className="space-y-5">
      <div className="flex flex-wrap items-end justify-between gap-3">
        <div>
          <div className="text-sm text-mute">{fmtDate(v.today, true)}{curWeek ? ` · Tuần ${curWeek}` : ''}</div>
          <h1 className="h-title text-2xl">Bảng điều khiển giảng viên</h1>
        </div>
        <div className="flex gap-2">
          <label htmlFor="join-code" className="sr-only">Mã mời nhóm</label>
          <input id="join-code" className="input w-36 font-mono uppercase" placeholder="Mã nhóm" value={code} onChange={(e) => setCode(e.target.value)} />
          <button className="btn-ghost" disabled={!code.trim()} onClick={async () => {
            try { await api.call('join_group', { p_code: code }); toast('Đã nhận hướng dẫn nhóm'); setCode(''); load() } catch (e: any) { toast(e.message, true) }
          }}>Nhận nhóm</button>
        </div>
      </div>

      <div className="grid grid-cols-2 gap-3 lg:grid-cols-4">
        {kpis.map((k) => (
          <div key={k.label} className="card-hi flex flex-col gap-1 p-4">
            <span className="text-xs text-mute">{k.label}</span>
            <span className={`font-display text-3xl font-semibold ${k.cls}`}>{k.value}</span>
            <span className="truncate text-xs text-mute">{k.sub}</span>
          </div>
        ))}
      </div>

      {groups.length === 0 ? (
        <Empty>Chưa có nhóm. Nhập mã mời của nhóm ở ô phía trên để nhận hướng dẫn.</Empty>
      ) : (
        <div className="grid gap-4 lg:grid-cols-[minmax(0,1fr)_340px]">
          <section className="card min-w-0 p-4 sm:p-5">
            <div className="mb-4 flex flex-wrap items-center justify-between gap-3">
              <h2 className="h-title text-base">Bản đồ tiến độ · {nWeeks} tuần</h2>
              <div className="flex flex-wrap gap-3 text-[11px] text-mute">
                <span className="flex items-center gap-1.5"><span className="h-3 w-3 rounded bg-okbg" />Đủ việc</span>
                <span className="flex items-center gap-1.5"><span className="h-3 w-3 rounded bg-warnbg" />Thiếu 1–2</span>
                <span className="flex items-center gap-1.5"><span className="h-3 w-3 rounded bg-badbg" />Thiếu nhiều</span>
                <span className="flex items-center gap-1.5"><span className="h-3 w-3 rounded border-2 border-dashed border-accent" />Tuần này</span>
              </div>
            </div>
            <div className="overflow-x-auto">
              <div className="min-w-[680px]">
                <div className="grid gap-1.5 text-[11px] text-mute" style={{ gridTemplateColumns: `190px repeat(${nWeeks}, minmax(0, 1fr))` }}>
                  <span />
                  {weekNums.map((n) => <span key={n} className={`text-center ${n === curWeek ? 'font-bold text-accent' : ''}`}>T{n}</span>)}
                </div>
                {groups.map((g) => {
                  const r = RISK[Number(g.risk_rank)]
                  return (
                    <button key={g.id} onClick={() => onOpenGroup(g.id)} className="mt-1.5 grid w-full items-center gap-1.5 rounded-xl text-left hover:bg-panel/60 focus:outline-none focus-visible:ring-2 focus-visible:ring-accent/60"
                      style={{ gridTemplateColumns: `190px repeat(${nWeeks}, minmax(0, 1fr))` }}>
                      <span className="min-w-0 pr-2">
                        <span className="block truncate text-sm font-semibold">{g.name}</span>
                        <span className="flex items-center gap-1.5 text-[11px] text-mute">{g.class_code} <span className={`chip px-1.5 py-0 text-[10px] ${r.chip}`}>{r.label}</span></span>
                      </span>
                      {weekNums.map((n) => {
                        const c = cellOf((g.weeks || []).find((w: any) => w.w === n), n, Number(g.week))
                        return <span key={n} className={`grid h-9 place-items-center rounded-lg text-[11px] font-semibold ${c.cls}`}>{c.label}</span>
                      })}
                    </button>
                  )
                })}
              </div>
            </div>
            <p className="mt-3 text-xs text-mute">Ô đã qua: số việc xong trên tổng, hoặc số việc còn thiếu. Ô tuần này: tỷ lệ đã xong. Ô sắp tới: số việc theo khung.</p>
          </section>

          <section className="card flex min-w-0 flex-col gap-2.5 p-4 sm:p-5">
            <h2 className="h-title text-base">Cảnh báo ({alerts.length})</h2>
            {alerts.length === 0 && <p className="text-sm text-mute">Các nhóm đang ổn.</p>}
            {alerts.slice(0, 8).map((a, i) => (
              <button key={i} onClick={() => onOpenGroup(a.gid)} className="flex items-start gap-2.5 rounded-xl bg-panel px-3 py-2.5 text-left text-sm leading-snug hover:bg-line/60">
                <span className={`mt-1.5 h-2 w-2 shrink-0 rounded-full ${dot[a.level]}`} aria-hidden="true" />
                <span>{a.text}</span>
              </button>
            ))}
          </section>
        </div>
      )}

      <Section title={`Chờ thầy duyệt (${v.reviews.length})`}>
        {v.reviews.length ? (
          <div className="grid gap-2 md:grid-cols-2">{v.reviews.map((t: any) => (
            <div key={t.id}>
              <div className="mb-1 text-xs font-semibold text-mute">{t.group_name}</div>
              <TaskCard t={t} today={v.today} onOpen={onOpenTask} showAssignee />
            </div>
          ))}</div>
        ) : <Empty>Không có bài nào chờ duyệt.</Empty>}
      </Section>

      {groups.length > 0 && (
        <Section title="Chi tiết từng nhóm">
          <div className="grid gap-3 md:grid-cols-2">
            {groups.map((g) => {
              const r = RISK[Number(g.risk_rank)]
              return (
                <button key={g.id} onClick={() => onOpenGroup(g.id)} className="card w-full p-4 text-left transition hover:border-line hover:bg-panel">
                  <div className="flex items-start justify-between gap-2">
                    <div className="min-w-0">
                      <div className="truncate font-semibold">{g.name}</div>
                      <div className="mt-0.5 text-xs text-mute">{g.class_code} · Tuần {g.week} · {g.members} thành viên</div>
                    </div>
                    <span className={`chip shrink-0 ${r.chip}`}>{r.label}</span>
                  </div>
                  <div className="mt-3"><Progress value={Number(g.done_pct)} expected={Number(g.expected_pct)} tone={r.bar} /></div>
                  <div className="mt-1.5 flex justify-between text-xs text-mute">
                    <span>Xong {g.done}/{g.total} ({g.done_pct}%)</span>
                    <span>Kế hoạch {g.expected_pct}%</span>
                  </div>
                  <div className="mt-2 flex flex-wrap gap-1.5">
                    {g.overdue > 0 && <span className="chip bg-bad/15 text-bad">{g.overdue} việc trễ</span>}
                    {g.silent > 0 && <span className="chip bg-warn/15 text-warn">{g.silent} người im lặng</span>}
                    {g.pending_review > 0 && <span className="chip bg-info/15 text-info">{g.pending_review} chờ duyệt</span>}
                    <span className="chip bg-line text-mute">Check-in hôm nay {g.checked_today}</span>
                  </div>
                </button>
              )
            })}
          </div>
          <p className="mt-2 text-xs text-mute">Rủi ro cao: có việc trễ quá 3 ngày hoặc chậm hơn kế hoạch trên 20 điểm. Cần theo dõi: có việc trễ hoặc chậm trên 10 điểm.</p>
        </Section>
      )}
    </div>
  )
}
