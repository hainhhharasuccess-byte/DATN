import { useEffect, useState } from 'react'
import type { Api } from '../api'
import { KindTag, Loading, Modal, ROLE_NAMES, StatusChip, fmtDate, taskTone } from '../ui'

export function TaskCard({ t, today, onOpen, showAssignee }: { t: any; today?: string; onOpen: (id: number) => void; showAssignee?: boolean }) {
  return (
    <button
      onClick={() => onOpen(t.id)}
      className={`card flex w-full items-start gap-3 px-4 py-3 text-left transition hover:border-line hover:bg-panel focus:outline-none focus-visible:ring-2 focus-visible:ring-accent/60 ${t.status === 'done' ? 'opacity-60' : ''}`}
    >
      <span className={`mt-1.5 h-2.5 w-2.5 shrink-0 rounded-full ${taskTone(t, today)}`} aria-hidden="true" />
      <span className="min-w-0 flex-1">
        <span className="flex items-center justify-between gap-2">
          <KindTag kind={t.kind} />
          <span className="text-[11px] text-mute">Tuần {t.week ?? '–'}</span>
        </span>
        <span className="mt-0.5 block text-[15px] font-medium leading-snug text-fg">{t.title}</span>
        <span className="mt-2 flex flex-wrap items-center gap-x-2 gap-y-1">
          <StatusChip t={t} today={today} />
          {t.output_hint && <span className="text-xs text-mute">Nộp: {t.output_hint}</span>}
          {showAssignee && t.assignee_name && <span className="text-xs font-medium text-fg/80">· {t.assignee_name}</span>}
        </span>
      </span>
    </button>
  )
}

export function TaskModal({
  api, taskId, onClose, onChanged, toast, members,
}: {
  api: Api; taskId: number | null; onClose: () => void; onChanged: () => void
  toast: (m: string, err?: boolean) => void; members?: any[]
}) {
  const [t, setT] = useState<any>(null)
  const [url, setUrl] = useState('')
  const [note, setNote] = useState('')
  const [comment, setComment] = useState('')
  const [reviewNote, setReviewNote] = useState('')
  const [busy, setBusy] = useState(false)

  const load = () => taskId && api.call('task_detail', { p_task_id: taskId }).then(setT).catch((e) => toast(e.message, true))
  useEffect(() => { setT(null); setUrl(''); setNote(''); setComment(''); setReviewNote(''); load() }, [taskId])

  const run = async (fn: () => Promise<any>, ok: string) => {
    setBusy(true)
    try { await fn(); toast(ok); await load(); onChanged() } catch (e: any) { toast(e.message, true) } finally { setBusy(false) }
  }

  return (
    <Modal open={taskId !== null} onClose={onClose}>
      {!t ? <Loading /> : (
        <div>
          <div className="flex items-start justify-between gap-3">
            <div>
              <KindTag kind={t.kind} />
              <h3 className="h-title mt-1 text-xl leading-snug">{t.title}</h3>
            </div>
            <button onClick={onClose} className="grid h-10 w-10 shrink-0 place-items-center rounded-xl text-2xl leading-none text-mute hover:bg-panel hover:text-fg" aria-label="Đóng">×</button>
          </div>
          <div className="mt-4 grid grid-cols-2 gap-3 rounded-2xl border border-line2 bg-ink/60 p-4 text-sm">
            <div><div className="label">Người làm</div>{t.assignee_name || '—'}</div>
            <div><div className="label">Trạng thái</div><StatusChip t={t} /></div>
            <div><div className="label">Thời gian</div>{fmtDate(t.start_date, true)} → {fmtDate(t.due_date, true)}</div>
            <div><div className="label">Duyệt bởi</div>{t.reviewer === 'lecturer' ? 'Giảng viên' : t.reviewer === 'leader' ? 'Trưởng nhóm' : 'Không cần duyệt'}</div>
            {t.template_role && <div><div className="label">Vai trò khung</div>{ROLE_NAMES[t.template_role] || t.template_role}</div>}
            {t.output_hint && <div><div className="label">Kết quả cần nộp</div>{t.output_hint}</div>}
          </div>
          {t.description && <p className="mt-3 rounded-2xl border border-accent/30 bg-accent/10 p-3.5 text-sm leading-relaxed text-fg"><b>Cần có:</b> {t.description}</p>}
          {t.source_note && !(t.description && t.source_note.includes(t.description)) && <p className="mt-2 text-xs text-mute">Nguồn: {t.source_note}</p>}

          {t.can_review && (
            <div className="mt-4 rounded-2xl border border-info/40 bg-info/10 p-4">
              <div className="mb-2 text-sm font-semibold text-info">Duyệt bài nộp</div>
              <textarea className="input" rows={2} placeholder="Nhận xét (bắt buộc khi yêu cầu sửa)" value={reviewNote} onChange={(e) => setReviewNote(e.target.value)} />
              <div className="mt-2 flex gap-2">
                <button disabled={busy} className="btn-primary" onClick={() => run(() => api.call('review_task', { p_task_id: t.id, p_decision: 'approved', p_comment: reviewNote }), 'Đã duyệt Đạt')}>Đạt</button>
                <button disabled={busy} className="btn-ghost" onClick={() => run(() => api.call('review_task', { p_task_id: t.id, p_decision: 'changes', p_comment: reviewNote }), 'Đã trả lại để sửa')}>Cần sửa</button>
              </div>
            </div>
          )}

          {t.can_submit && t.status !== 'done' && t.status !== 'submitted' && (
            <div className="mt-4 rounded-2xl border border-line bg-panel p-4">
              <div className="mb-2 text-sm font-semibold">{t.reviewer === 'none' ? 'Đánh dấu hoàn thành' : 'Nộp kết quả'}</div>
              {t.reviewer !== 'none' && (
                <input className="input mb-2" placeholder="Link kết quả (Google Docs, Canva, website, bài đăng…)" value={url} onChange={(e) => setUrl(e.target.value)} />
              )}
              <textarea className="input" rows={2} placeholder="Đã làm gì? (1–2 dòng)" value={note} onChange={(e) => setNote(e.target.value)} />
              <button disabled={busy} className="btn-primary mt-2 w-full sm:w-auto" onClick={() => run(() => api.call('submit_task', { p_task_id: t.id, p_url: url, p_note: note }), t.reviewer === 'none' ? 'Đã hoàn thành' : 'Đã nộp, chờ duyệt')}>
                {t.reviewer === 'none' ? 'Xong' : 'Nộp'}
              </button>
            </div>
          )}

          {members && members.length > 0 && t.status !== 'done' && (
            <div className="mt-4 flex items-center gap-2 text-sm">
              <span className="text-mute">Chuyển cho:</span>
              <select className="input w-auto" value={t.assignee_id || ''} onChange={(e) => run(() => api.call('reassign_task', { p_task_id: t.id, p_assignee: e.target.value }), 'Đã chuyển việc')}>
                {members.map((m) => <option key={m.user_id} value={m.user_id}>{m.name}</option>)}
              </select>
            </div>
          )}

          {(t.submissions.length > 0 || t.reviews.length > 0) && (
            <div className="mt-5">
              <div className="label">Lịch sử nộp và duyệt</div>
              <ul className="space-y-2">
                {[...t.submissions.map((s: any) => ({ ...s, type: 's' })), ...t.reviews.map((r: any) => ({ ...r, type: 'r' }))]
                  .sort((a, b) => (a.created_at < b.created_at ? 1 : -1))
                  .map((x: any, i: number) => (
                    <li key={i} className="rounded-xl bg-panel p-3 text-sm">
                      <div className="text-xs text-mute">{x.by} · {new Date(x.created_at).toLocaleString('vi-VN')}</div>
                      {x.type === 's' ? (
                        <div>
                          <b>Nộp:</b> {x.note}{' '}
                          {x.url && <a className="font-semibold text-accent underline underline-offset-2" href={x.url} target="_blank" rel="noreferrer">Mở link</a>}
                        </div>
                      ) : (
                        <div><b className={x.decision === 'approved' ? 'text-ok' : 'text-warn'}>{x.decision === 'approved' ? 'Đạt' : 'Cần sửa'}:</b> {x.comment}</div>
                      )}
                    </li>
                  ))}
              </ul>
            </div>
          )}

          <div className="mt-5">
            <div className="label">Bình luận</div>
            <ul className="mb-2 space-y-1.5">
              {t.comments.map((c: any, i: number) => (
                <li key={i} className="text-sm"><b>{c.by}:</b> {c.body}</li>
              ))}
            </ul>
            <div className="flex gap-2">
              <input className="input" placeholder="Viết bình luận…" value={comment} onChange={(e) => setComment(e.target.value)} />
              <button disabled={busy || !comment.trim()} className="btn-ghost" onClick={() => run(async () => { await api.call('add_comment', { p_task_id: t.id, p_body: comment }); setComment('') }, 'Đã gửi')}>Gửi</button>
            </div>
          </div>
        </div>
      )}
    </Modal>
  )
}

export function AddTaskModal({
  api, open, onClose, groupId, members, me, isLeader, onDone, toast,
}: {
  api: Api; open: boolean; onClose: () => void; groupId: number; members: any[]; me: string; isLeader: boolean
  onDone: () => void; toast: (m: string, err?: boolean) => void
}) {
  const [title, setTitle] = useState('')
  const [desc, setDesc] = useState('')
  const [who, setWho] = useState(me)
  const [due, setDue] = useState(new Date(Date.now() + 2 * 864e5).toISOString().slice(0, 10))
  const [rev, setRev] = useState('leader')
  useEffect(() => { if (open) { setTitle(''); setDesc(''); setWho(me) } }, [open, me])
  return (
    <Modal open={open} onClose={onClose}>
      <h3 className="h-title mb-4 text-xl">Thêm việc</h3>
      <label className="label">Tên việc</label>
      <input className="input mb-3" value={title} onChange={(e) => setTitle(e.target.value)} placeholder="Ví dụ: Sửa caption theo góp ý GV" />
      <label className="label">Mô tả</label>
      <textarea className="input mb-3" rows={2} value={desc} onChange={(e) => setDesc(e.target.value)} />
      <div className="grid grid-cols-2 gap-3">
        <div>
          <label className="label">Giao cho</label>
          <select className="input" value={who} onChange={(e) => setWho(e.target.value)} disabled={!isLeader}>
            {members.map((m) => <option key={m.user_id} value={m.user_id}>{m.name}</option>)}
          </select>
        </div>
        <div>
          <label className="label">Hạn</label>
          <input type="date" className="input" value={due} onChange={(e) => setDue(e.target.value)} />
        </div>
        <div className="col-span-2">
          <label className="label">Duyệt bởi</label>
          <select className="input" value={rev} onChange={(e) => setRev(e.target.value)}>
            <option value="leader">Trưởng nhóm</option>
            <option value="lecturer">Giảng viên</option>
            <option value="none">Không cần duyệt</option>
          </select>
        </div>
      </div>
      <div className="mt-4 flex justify-end gap-2">
        <button className="btn-ghost" onClick={onClose}>Hủy</button>
        <button className="btn-primary" disabled={!title.trim()} onClick={async () => {
          try {
            await api.call('add_task', { p_group_id: groupId, p_title: title, p_description: desc, p_assignee: who, p_due_date: due, p_reviewer: rev })
            toast('Đã thêm việc'); onClose(); onDone()
          } catch (e: any) { toast(e.message, true) }
        }}>Thêm</button>
      </div>
    </Modal>
  )
}
