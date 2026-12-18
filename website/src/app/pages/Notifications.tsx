import { useEffect } from 'react';
import { Link } from 'react-router';
import { api, transport, type Notification } from '../api/client';
import { ago } from '../lib/format';
import { useAsync, useTitle } from '../lib/hooks';
import { useSession } from '../lib/session';
import { Icon, type IconName } from '../ui/icons';
import { Button, Card, Empty, ErrorNote, PageHead } from '../ui/ui';

const ICON: Record<string, IconName> = {
  request_new: 'box',
  request_accepted: 'check',
  request_rejected: 'x',
  request_cancelled: 'x',
  request_in_transit: 'plane',
  request_delivered: 'check',
  review_received: 'star',
  verification_approved: 'shield',
  verification_rejected: 'shield',
  security_alert: 'lock',
};

function target(n: Notification) {
  if (n.data.requestId) return `/colis/${n.data.requestId}`;
  if (n.data.tripId) return `/voyage/${n.data.tripId}`;
  if (n.data.conversationId) return `/messages/${n.data.conversationId}`;
  return '/profil';
}

export default function NotificationsPage() {
  useTitle('Notifications');
  const { refreshCounts } = useSession();
  const list = useAsync(() => api.notifications.list(), []);

  useEffect(() => transport.on('notification:new', (n) => list.setData((xs) => [n as Notification, ...(xs ?? [])])), [list.setData]);

  const open = (n: Notification) => {
    if (n.isRead) return;
    list.setData((xs) => xs?.map((x) => (x.id === n.id ? { ...x, isRead: true } : x)));
    void api.notifications.markRead(n.id).then(refreshCounts);
  };
  const readAll = async () => {
    await api.notifications.markAllRead();
    list.setData((xs) => xs?.map((x) => ({ ...x, isRead: true })));
    void refreshCounts();
  };
  const unread = (list.data ?? []).filter((n) => !n.isRead).length;

  return (
    <>
      <PageHead
        title="Notifications"
        sub={unread ? (unread === 1 ? '1 nouvelle' : `${unread} nouvelles`) : 'Vous êtes à jour.'}
        actions={
          unread > 0 && (
            <Button variant="secondary" icon="check" onClick={readAll}>
              Tout marquer comme lu
            </Button>
          )
        }
      />
      {list.error ? (
        <ErrorNote error={list.error} onRetry={list.reload} />
      ) : !list.data ? (
        <div className="center-spinner">
          <span className="spinner" />
        </div>
      ) : list.data.length === 0 ? (
        <Empty icon="bell" title="Rien de neuf" text="Les réponses à vos demandes, les nouveaux colis et les avis arriveront ici." />
      ) : (
        <Card className="" >
          <div className="list" style={{ margin: '-22px' }}>
            {list.data.map((n) => (
              <Link key={n.id} to={target(n)} className={`notif${n.isRead ? '' : ' unread'}`} onClick={() => open(n)}>
                <span className="notif-icon">
                  <Icon name={ICON[n.type] ?? 'bell'} size={18} />
                </span>
                <span style={{ flex: 1, minWidth: 0 }}>
                  <div className="notif-title">{n.title}</div>
                  <div className="notif-body">{n.body}</div>
                  <div className="notif-time">{ago(n.createdAt)}</div>
                </span>
              </Link>
            ))}
          </div>
        </Card>
      )}
    </>
  );
}
