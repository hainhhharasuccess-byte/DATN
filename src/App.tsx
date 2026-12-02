import { useCallback, useEffect, useState } from 'react'
import { getApi, type Api } from './api'
import { AddTaskModal, TaskModal } from './components/Task'
import { GroupPage, RoadmapPage, useBoard } from './pages/Group'
import { LecturerPage } from './pages/Lecturer'
import { AccountModalBody, LoginPage, OnboardPage } from './pages/Start'
import { TodayPage } from './pages/Today'
import { Modal, useToast } from './ui'

type Tab = 'today' | 'roadmap' | 'group' | 'lecturer'

export default function App() {
  const [api, setApi] = useState<Api | null>(null)
  const [err, setErr] = useState('')
  useEffect(() => { getApi().then(setApi).catch((e) => setErr(String(e?.message || e))) }, [])
  if (err) return <div className="p-10 text-center text-bad">Không khởi động được: {err}</div>
  if (!api) return <Splash />
  return <Shell api={api} />
}

function Splash() {
  return (
    <div className="flex h-screen flex-col items-center justify-center gap-3">
      <div className="grid h-12 w-12 place-items-center rounded-2xl bg-accent font-display text-lg font-bold text-accent-ink">PT</div>
      <div className="h-title text-2xl">PolyTrack DATN</div>
      <div className="text-sm text-mute">Đang khởi động…</div>
    </div>
  )
}

function Shell({ api }: { api: Api }) {
  const toast = useToast()
  const [uid, setUid] = useState<string | null | undefined>(undefined)
  const [me, setMe] = useState<any>(null)
  const [groupId, setGroupId] = useState<number | null>(null)
  const [tab, setTab] = useState<Tab>('today')
  const [lecGroup, setLecGroup] = useState<number | null>(null)
  const [openTask, setOpenTask] = useState<number | null>(null)
  const [addOpen, setAddOpen] = useState(false)
  const [alerts, setAlerts] = useState<any[]>([])
  const [alertOpen, setAlertOpen] = useState(false)
  const [accountOpen, setAccountOpen] = useState(false)
  const [reloadKey, setReloadKey] = useState(0)
  const bump = useCallback(() => setReloadKey((k) => k + 1), [])

  const refreshMe = useCallback(async () => {
    const id = await api.currentUserId()
    setUid(id)
    if (!id) { setMe(null); return }
    const m = await api.call('me')
    setMe(m)
    const lecturer = m.profile.app_role !== 'student'
    setGroupId((g) => (g && m.groups.some((x: any) => x.id === g) ? g : m.groups[0]?.id ?? null))
    if (lecturer) { setTab('lecturer'); setLecGroup(null) } else setTab((t) => (t === 'lecturer' ? 'today' : t))
    api.call('my_alerts').then(setAlerts).catch(() => setAlerts([]))
  }, [api])

  useEffect(() => { refreshMe().catch((e) => toast.show(e.message, true)) }, [refreshMe])
  useEffect(() => api.onAuthChange(() => { setMe(null); refreshMe().then(bump).catch((e) => toast.show(e.message, true)) }), [api, refreshMe, bump])
  useEffect(() => { if (uid) api.call('my_alerts').then(setAlerts).catch(() => {}) }, [reloadKey])

  if (uid === undefined) return <Splash />
  if (!uid) return <>{<LoginPage api={api} toast={toast.show} />}{toast.node}</>
  if (!me) return <Splash />

  const lecturer = me.profile.app_role !== 'student'
  const activeGroup = lecturer ? lecGroup : groupId
  const myGroup = me.groups.find((g: any) => g.id === groupId)

  const tabs: { key: Tab; label: string; on: boolean; go: () => void }[] = []
  if (lecturer) tabs.push({ key: 'lecturer', label: 'Điều khiển', on: tab === 'lecturer' && !lecGroup, go: () => { setTab('lecturer'); setLecGroup(null) } })
  if (!lecturer && activeGroup) tabs.push({ key: 'today', label: 'Hôm nay', on: tab === 'today', go: () => setTab('today') })
  if (activeGroup) tabs.push({ key: 'roadmap', label: 'Lộ trình', on: tab === 'roadmap', go: () => setTab('roadmap') })
  if (activeGroup) tabs.push({ key: 'group', label: lecturer ? 'Chi tiết nhóm' : 'Nhóm', on: tab === 'group', go: () => setTab('group') })
  const initial = (me.profile.full_name || '?').trim().split(/\s+/).pop()?.[0]?.toUpperCase() || '?'

  return (
    <div className={`min-h-screen ${tabs.length ? 'pb-28 sm:pb-12' : 'pb-12'}`}>
      {api.mode === 'demo' && <DemoBar api={api} uid={uid} />}
      <header className="sticky top-0 z-30 border-b border-line2 bg-ink/90 backdrop-blur">
        <div className={`mx-auto flex ${lecturer ? 'max-w-6xl' : 'max-w-3xl'} items-center justify-between gap-3 px-4 py-3`}>
          <div className="flex min-w-0 items-center gap-3">
            <div className="grid h-9 w-9 shrink-0 place-items-center rounded-xl bg-accent font-display text-sm font-bold text-accent-ink">PT</div>
            <div className="min-w-0">
              <div className="truncate font-display text-[15px] font-semibold leading-tight">PolyTrack DATN</div>
              <div className="truncate text-xs text-mute">{myGroup && !lecturer ? myGroup.name : lecturer ? 'Giảng viên hướng dẫn' : 'FPT Polytechnic'}</div>
            </div>
            {tabs.length > 0 && (
              <nav className="ml-4 hidden gap-1 sm:flex" aria-label="Điều hướng chính">
                {tabs.map((t) => (
                  <button key={t.key} onClick={t.go} aria-current={t.on ? 'page' : undefined}
                    className={`rounded-lg px-3 py-2 text-sm font-semibold transition ${t.on ? 'bg-panel text-fg' : 'text-mute hover:text-fg'}`}>{t.label}</button>
                ))}
              </nav>
            )}
          </div>
          <div className="flex shrink-0 items-center gap-1.5">
            {!lecturer && me.groups.length > 1 && (
              <select aria-label="Chọn nhóm" className="input w-auto py-1.5 text-xs" value={groupId ?? ''} onChange={(e) => setGroupId(Number(e.target.value))}>
                {me.groups.map((g: any) => <option key={g.id} value={g.id}>{g.name}</option>)}
              </select>
            )}
            <button className="relative grid h-10 w-10 place-items-center rounded-xl border border-line text-fg hover:bg-panel" onClick={() => setAlertOpen(true)} aria-label={`Cảnh báo (${alerts.length})`}>
              <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden="true"><path d="M18 8a6 6 0 0 0-12 0c0 7-3 9-3 9h18s-3-2-3-9" /><path d="M13.7 21a2 2 0 0 1-3.4 0" /></svg>
              {alerts.length > 0 && <span className="absolute -right-1 -top-1 grid h-5 min-w-5 place-items-center rounded-full bg-badbg px-1 text-[10px] font-bold text-white">{alerts.length}</span>}
            </button>
            <button className="grid h-10 w-10 place-items-center rounded-full border border-line bg-panel font-display text-sm font-semibold hover:border-accent" title={me.profile.full_name} aria-label="Tài khoản" onClick={() => setAccountOpen(true)}>{initial}</button>
          </div>
        </div>
      </header>

      {tabs.length > 0 && (
        <nav className="fixed inset-x-3 bottom-3 z-30 grid h-[60px] rounded-[18px] border border-line bg-panel/95 p-1.5 shadow-2xl backdrop-blur sm:hidden" style={{ gridTemplateColumns: `repeat(${tabs.length}, minmax(0, 1fr))` }} aria-label="Điều hướng">
          {tabs.map((t) => (
            <button key={t.key} onClick={t.go} aria-current={t.on ? 'page' : undefined}
              className={`rounded-[14px] text-xs font-semibold transition ${t.on ? 'bg-fg text-ink' : 'text-mute'}`}>{t.label}</button>
          ))}
        </nav>
      )}

      <main className={`mx-auto ${lecturer ? 'max-w-6xl' : 'max-w-3xl'} px-4 py-5`}>
        {!lecturer && !groupId && <OnboardPage api={api} me={me} onDone={() => { refreshMe(); bump() }} toast={toast.show} />}
        {!lecturer && groupId && tab === 'today' && (
          <TodayPage api={api} groupId={groupId} onOpen={setOpenTask} onAdd={() => setAddOpen(true)} reloadKey={reloadKey} toast={toast.show} />
        )}
        {lecturer && tab === 'lecturer' && !lecGroup && (
          <LecturerPage api={api} reloadKey={reloadKey} toast={toast.show} onOpenTask={setOpenTask}
            onOpenGroup={(id) => { setLecGroup(id); setTab('group') }} />
        )}
        {activeGroup && tab === 'roadmap' && <RoadmapPage api={api} groupId={activeGroup} me={uid} onOpen={setOpenTask} reloadKey={reloadKey} toast={toast.show} />}
        {activeGroup && tab === 'group' && <GroupPage api={api} groupId={activeGroup} onOpen={setOpenTask} reloadKey={reloadKey} toast={toast.show} onChanged={bump} />}
      </main>

      <TaskHost api={api} groupId={activeGroup} taskId={openTask} onClose={() => setOpenTask(null)} onChanged={bump} toast={toast.show} uid={uid} reloadKey={reloadKey} />
      {groupId && myGroup && (
        <AddHost api={api} open={addOpen} onClose={() => setAddOpen(false)} groupId={groupId} me={uid} isLeader={myGroup.is_leader} onDone={bump} toast={toast.show} reloadKey={reloadKey} />
      )}

      <Modal open={alertOpen} onClose={() => setAlertOpen(false)}>
        <div className="mb-3 flex items-center justify-between">
          <h3 className="h-title text-xl">Cảnh báo ({alerts.length})</h3>
          <button onClick={() => setAlertOpen(false)} className="grid h-10 w-10 place-items-center rounded-xl text-2xl text-mute hover:bg-panel hover:text-fg" aria-label="Đóng">×</button>
        </div>
        {alerts.length === 0 && <p className="text-sm text-mute">Không có cảnh báo nào.</p>}
        <ul className="space-y-2">
          {alerts.map((a, i) => (
            <li key={i}>
              <button className="flex w-full items-start gap-2.5 rounded-xl bg-panel px-3 py-2.5 text-left text-sm leading-snug hover:bg-line/60"
                onClick={() => { if (a.task_id) { setAlertOpen(false); setOpenTask(a.task_id) } }}>
                <span className={`mt-1.5 h-2 w-2 shrink-0 rounded-full ${a.level === 'red' ? 'bg-bad' : a.level === 'yellow' ? 'bg-warn' : 'bg-info'}`} />
                <span>{a.text}</span>
              </button>
            </li>
          ))}
        </ul>
      </Modal>
      <Modal open={accountOpen} onClose={() => setAccountOpen(false)}>
        <AccountModalBody api={api} me={me} onClose={() => setAccountOpen(false)} toast={toast.show} />
      </Modal>
      {toast.node}
    </div>
  )
}

function TaskHost({ api, groupId, taskId, onClose, onChanged, toast, uid, reloadKey }: any) {
  const { b } = useBoard(api, groupId ?? 0, groupId ? reloadKey : -1, () => {})
  const canMove = b && (b.is_leader || b.is_lecturer)
  return <TaskModal api={api} taskId={taskId} onClose={onClose} onChanged={onChanged} toast={toast} members={canMove ? b.members : undefined} />
}

function AddHost({ api, open, onClose, groupId, me, isLeader, onDone, toast, reloadKey }: any) {
  const { b } = useBoard(api, groupId, reloadKey, () => {})
  return <AddTaskModal api={api} open={open} onClose={onClose} groupId={groupId} members={b?.members || []} me={me} isLeader={isLeader} onDone={onDone} toast={toast} />
}

function DemoBar({ api, uid }: { api: Api; uid: string }) {
  return (
    <div className="border-b border-line2 bg-panel2 px-4 py-2 text-xs text-mute">
      <div className="mx-auto flex max-w-6xl flex-wrap items-center gap-2">
        <span className="rounded-full bg-accent/15 px-2 py-0.5 font-semibold text-accent">Demo</span>
        <label htmlFor="persona">Dữ liệu giả lập · xem với vai</label>
        <select id="persona" className="rounded-lg border border-line bg-panel px-2 py-1 text-fg" value={uid} onChange={(e) => api.setPersona!(e.target.value)}>
          {api.personas!().map((p) => <option key={p.id} value={p.id}>{p.name} ({p.hint})</option>)}
        </select>
        <button className="ml-auto rounded-lg border border-line px-2.5 py-1 text-fg hover:bg-panel" onClick={() => api.resetDemo!()}>Làm lại từ đầu</button>
      </div>
    </div>
  )
}
