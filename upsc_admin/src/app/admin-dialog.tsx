'use client';

import { createContext, useCallback, useContext, useEffect, useId, useRef, useState } from 'react';
import type { ReactNode } from 'react';

type ModalProps = {
  title: string;
  children: ReactNode;
  onCancel: () => void;
  busy?: boolean;
};

/** Native dialog element, styled as an in-app modal (not browser alerts). */
export function AdminModal({ title, children, onCancel, busy = false }: ModalProps) {
  const ref = useRef<HTMLDialogElement>(null);
  const titleId = useId();

  useEffect(() => {
    const element = ref.current;
    if (element && !element.open) element.showModal();
    return () => { if (element?.open) element.close(); };
  }, []);

  return <dialog ref={ref} className="admin-dialog" aria-labelledby={titleId}
    onCancel={event => { event.preventDefault(); if (!busy) onCancel(); }}>
    <div className="admin-dialog-heading">
      <h2 id={titleId}>{title}</h2>
      <button type="button" className="admin-dialog-close" aria-label="Close dialog"
        disabled={busy} onClick={onCancel}>×</button>
    </div>
    {children}
  </dialog>;
}

type ConfirmOptions = {
  title?: string;
  message: string;
  confirmLabel?: string;
  danger?: boolean;
};
type Confirm = (options: ConfirmOptions) => Promise<boolean>;
const ConfirmContext = createContext<Confirm | null>(null);

export function AdminDialogProvider({ children }: { children: ReactNode }) {
  const [request, setRequest] = useState<ConfirmOptions | null>(null);
  const pending = useRef<((result: boolean) => void) | null>(null);

  const confirm = useCallback<Confirm>(options => new Promise(resolve => {
    if (pending.current) { resolve(false); return; }
    pending.current = resolve;
    setRequest(options);
  }), []);

  function finish(approved: boolean) {
    const resolve = pending.current;
    pending.current = null;
    setRequest(null);
    resolve?.(approved);
  }

  useEffect(() => () => {
    pending.current?.(false);
    pending.current = null;
  }, []);

  return <ConfirmContext.Provider value={confirm}>
    {children}
    {request && <AdminModal title={request.title ?? 'Confirm action'} onCancel={() => finish(false)}>
      <p className="admin-dialog-description">{request.message}</p>
      <div className="admin-dialog-actions">
        <button type="button" className="secondary" autoFocus onClick={() => finish(false)}>Cancel</button>
        <button type="button" className={request.danger ? 'admin-dialog-danger' : ''}
          onClick={() => finish(true)}>{request.confirmLabel ?? 'Confirm'}</button>
      </div>
    </AdminModal>}
  </ConfirmContext.Provider>;
}

export function useAdminConfirm() {
  const confirm = useContext(ConfirmContext);
  if (!confirm) throw new Error('AdminDialogProvider is missing');
  return confirm;
}
