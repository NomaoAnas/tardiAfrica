import { createContext, useCallback, useContext, useEffect, useMemo, useState, type ReactNode } from 'react';
import { api, transport, type Account, type Profile } from '../api/client';

interface SessionValue {
  ready: boolean;
  account: Account | null;
  profile: Profile | null;
  unreadMessages: number;
  unreadNotifications: number;
  refresh: () => Promise<void>;
  refreshCounts: () => Promise<void>;
  setProfile: (p: Profile) => void;
  signOut: () => Promise<void>;
}

const Ctx = createContext<SessionValue | null>(null);

export function SessionProvider({ children }: { children: ReactNode }) {
  const [ready, setReady] = useState(false);
  const [account, setAccount] = useState<Account | null>(null);
  const [profile, setProfile] = useState<Profile | null>(null);
  const [unreadMessages, setUnreadMessages] = useState(0);
  const [unreadNotifications, setUnreadNotifications] = useState(0);

  const refreshCounts = useCallback(async () => {
    if (!api.auth.hasSession()) return;
    const [m, n] = await Promise.all([api.chat.unread().catch(() => 0), api.notifications.unread().catch(() => 0)]);
    setUnreadMessages(m);
    setUnreadNotifications(n);
  }, []);

  const refresh = useCallback(async () => {
    if (!api.auth.hasSession()) {
      setAccount(null);
      setProfile(null);
      setReady(true);
      return;
    }
    try {
      const me = await api.auth.me();
      setAccount(me.user);
      setProfile(me.profile);
      void refreshCounts();
    } catch {
      setAccount(null);
      setProfile(null);
    } finally {
      setReady(true);
    }
  }, [refreshCounts]);

  useEffect(() => {
    void refresh();
  }, [refresh]);

  // Les compteurs suivent le temps réel : nouveau message, nouvelle notification.
  useEffect(() => {
    if (!account) return;
    const offs = [
      transport.on('conversation:updated', () => void refreshCounts()),
      transport.on('notification:new', () => setUnreadNotifications((n) => n + 1)),
      transport.on('notification:read', () => void refreshCounts()),
    ];
    return () => offs.forEach((off) => off());
  }, [account, refreshCounts]);

  const signOut = useCallback(async () => {
    await api.auth.signOut();
    setAccount(null);
    setProfile(null);
  }, []);

  const value = useMemo(
    () => ({ ready, account, profile, unreadMessages, unreadNotifications, refresh, refreshCounts, setProfile, signOut }),
    [ready, account, profile, unreadMessages, unreadNotifications, refresh, refreshCounts, signOut],
  );
  return <Ctx.Provider value={value}>{children}</Ctx.Provider>;
}

export function useSession() {
  const v = useContext(Ctx);
  if (!v) throw new Error('SessionProvider manquant');
  return v;
}
