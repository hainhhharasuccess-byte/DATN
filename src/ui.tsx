import { useEffect, useState, type ReactNode } from 'react'

export const ROLE_NAMES: Record<string, string> = {
  TN: 'Trưởng nhóm',
  WEB: 'Website & SEO',
  FB: 'Fanpage & MXH',
  SAN: 'Shopee',
  TT: 'TikTok + TikTok Shop',
  ALL: 'Mọi thành viên',
  NHOM: 'Việc chung',
}

const WD = ['CN', 'T2', 'T3', 'T4', 'T5', 'T6', 'T7']
export function fmtDate(iso?: string | null, withWd = false) {
  if (!iso) return ''
  const [y, m, d] = iso.slice(0, 10).split('-').map(Number)
  const dt = new Date(Date.UTC(y, m - 1, d))
  const s = `${String(d).padStart(2, '0')}/${String(m).padStart(2, '0')}`
  return withWd ? `${WD[dt.getUTCDay()]}, ${s}` : s
}
export function daysBetween(a: string, b: string) {
  return Math.round((Date.parse(b.slice(0, 10)) - Date.parse(a.slice(0, 10))) / 864e5)
}

export function StatusChip({ t, today }: { t: any; today?: string }) {
  if (t.status === 'done') return <span className="chip bg-ok/15 text-ok">Xong</span>
  if (t.status === 'submitted') return <span className="chip bg-info/15 text-info">Chờ {t.reviewer === 'lecturer' ? 'GV' : 'trưởng nhóm'} duyệt</span>
  if (t.status === 'changes') return <span className="chip bg-warn/15 text-warn">Cần sửa</span>
  if (t.overdue_days > 0) return <span className="chip bg-bad/15 text-bad">Quá hạn {t.overdue_days} ngày</span>
  if (today && t.due_date === today) return <span className="chip bg-accent/15 text-accent">Hạn hôm nay</span>
  return <span className="chip bg-line text-mute">Hạn {fmtDate(t.due_date, true)}</span>
}

export function taskTone(t: any, today?: string) {
  if (t.status === 'done') return 'bg-okbg'
  if (t.status === 'changes' || t.overdue_days > 0) return 'bg-bad'
  if (t.status === 'submitted') return 'bg-info'
  if (today && t.due_date === today) return 'bg-accent'
  return 'bg-mute/60'
}

export function KindTag({ kind }: { kind: string }) {
  const map: Record<string, [string, string]> = {
    write: ['Viết ASM', 'text-info'],
    home: ['Làm kênh', 'text-accent'],
    custom: ['Thêm tay', 'text-mute'],
  }
  const [label, cls] = map[kind] || ['Việc', 'text-mute']
  return <span className={`text-[11px] font-semibold uppercase tracking-wider ${cls}`}>{label}</span>
}

export function Progress({ value, expected, tone = 'bg-accent' }: { value: number; expected?: number; tone?: string }) {
  return (
    <div className="relative h-2 w-full rounded-full bg-line">
      <div className={`h-2 rounded-full ${tone}`} style={{ width: `${Math.min(100, value)}%` }} />
      {expected !== undefined && (
        <div className="absolute -top-1 h-4 w-0.5 rounded bg-fg" style={{ left: `${Math.min(100, expected)}%` }} title="Kế hoạch đến hôm nay" />
      )}
    </div>
  )
}

export function Ring({ value, size = 92, label }: { value: number; size?: number; label?: string }) {
  const r = size / 2 - 8
  const c = 2 * Math.PI * r
  const v = Math.max(0, Math.min(100, value))
  return (
    <svg width={size} height={size} viewBox={`0 0 ${size} ${size}`} role="img" aria-label={label || `${v}%`} className="shrink-0">
      <circle cx={size / 2} cy={size / 2} r={r} fill="none" stroke="#24365F" strokeWidth="10" />
      <circle cx={size / 2} cy={size / 2} r={r} fill="none" stroke="#FF8A3D" strokeWidth="10" strokeLinecap="round"
        strokeDasharray={`${(c * v) / 100} ${c}`} transform={`rotate(-90 ${size / 2} ${size / 2})`} />
      <text x="50%" y="50%" dy="0.35em" textAnchor="middle" fill="#E9EEF8" className="font-display" fontSize={size / 4.6} fontWeight="600">{v}%</text>
    </svg>
  )
}

export function Modal({ open, onClose, children, wide }: { open: boolean; onClose: () => void; children: ReactNode; wide?: boolean }) {
  useEffect(() => {
    const k = (e: KeyboardEvent) => e.key === 'Escape' && onClose()
    window.addEventListener('keydown', k)
    return () => window.removeEventListener('keydown', k)
  }, [onClose])
  if (!open) return null
  return (
    <div className="fixed inset-0 z-50 flex items-end justify-center bg-black/60 backdrop-blur-sm sm:items-center sm:p-4" onClick={onClose}>
      <div
        className={`max-h-[92vh] w-full overflow-y-auto rounded-t-3xl border border-line bg-panel2 p-5 shadow-2xl sm:rounded-3xl sm:p-6 ${wide ? 'sm:max-w-3xl' : 'sm:max-w-xl'}`}
        onClick={(e) => e.stopPropagation()}
      >
        {children}
      </div>
    </div>
  )
}

export function useToast() {
  const [msg, setMsg] = useState<{ text: string; err?: boolean } | null>(null)
  useEffect(() => {
    if (!msg) return
    const t = setTimeout(() => setMsg(null), 3500)
    return () => clearTimeout(t)
  }, [msg])
  const node = msg ? (
    <div role="status" className={`fixed bottom-24 left-1/2 z-[60] -translate-x-1/2 rounded-xl px-4 py-2.5 text-sm font-semibold shadow-2xl sm:bottom-6 ${msg.err ? 'bg-badbg text-white' : 'bg-fg text-ink'}`}>
      {msg.text}
    </div>
  ) : null
  return { show: (text: string, err = false) => setMsg({ text, err }), node }
}

export function Empty({ children }: { children: ReactNode }) {
  return <div className="rounded-2xl border border-dashed border-line p-6 text-center text-sm text-mute">{children}</div>
}

export function Loading() {
  return <div className="p-10 text-center text-sm text-mute">Đang tải…</div>
}

export function Section({ title, right, children }: { title: string; right?: ReactNode; children: ReactNode }) {
  return (
    <section className="mb-6">
      <div className="mb-2.5 flex items-center justify-between gap-2">
        <h2 className="h-title text-[15px]">{title}</h2>
        {right}
      </div>
      {children}
    </section>
  )
}
