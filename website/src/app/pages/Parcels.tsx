import { useSearchParams } from 'react-router';
import { api, type PackageRequest } from '../api/client';
import { useAsync, useTitle } from '../lib/hooks';
import { Button, Empty, ErrorNote, PageHead, RequestRow, Segmented, Skeleton } from '../ui/ui';

const OPEN = ['pending', 'accepted', 'in_transit'];

export default function ParcelsPage() {
  useTitle('Mes colis');
  const [params, setParams] = useSearchParams();
  const side = params.get('vue') === 'recus' ? 'traveler' : 'sender';
  const sent = useAsync(() => api.requests.sent(), []);
  const received = useAsync(() => api.requests.received(), []);
  const res = side === 'sender' ? sent : received;
  const pendingReceived = (received.data ?? []).filter((r) => r.status === 'pending').length;

  const groups: [string, PackageRequest[]][] = res.data
    ? [
        ['En cours', res.data.filter((r) => OPEN.includes(r.status))],
        ['Terminés', res.data.filter((r) => !OPEN.includes(r.status))],
      ]
    : [];

  return (
    <>
      <PageHead title="Mes colis" sub="Ce que vous envoyez, et ce que les autres vous confient." />
      <div style={{ marginBottom: 20 }}>
        <Segmented
          label="Côté"
          value={side}
          onChange={(v) => setParams(v === 'traveler' ? { vue: 'recus' } : {})}
          options={[
            { value: 'sender', label: 'Envoyés' },
            { value: 'traveler', label: 'Qu’on me confie', count: pendingReceived },
          ]}
        />
      </div>
      {res.error ? (
        <ErrorNote error={res.error} onRetry={res.reload} />
      ) : !res.data ? (
        <div className="req-list">
          {[0, 1, 2].map((i) => (
            <div key={i} className="req-row">
              <Skeleton h={42} w={42} r={12} />
              <span className="req-row-main" style={{ gap: 6 }}>
                <Skeleton h={14} w="45%" />
                <Skeleton h={12} w="65%" />
              </span>
            </div>
          ))}
        </div>
      ) : res.data.length === 0 ? (
        <Empty
          icon="box"
          title={side === 'sender' ? 'Aucun envoi pour l’instant' : 'Personne ne vous a encore confié de colis'}
          text={side === 'sender' ? 'Trouvez un voyageur sur votre route et envoyez votre demande en deux minutes.' : 'Publiez votre prochain voyage pour recevoir des demandes.'}
          action={
            side === 'sender' ? (
              <Button to="/explorer" variant="primary" icon="search">
                Trouver un voyageur
              </Button>
            ) : (
              <Button to="/publier" variant="primary" icon="plus">
                Publier un voyage
              </Button>
            )
          }
        />
      ) : (
        groups
          .filter(([, xs]) => xs.length)
          .map(([title, xs]) => (
            <section key={title}>
              <div className="section-title" style={{ marginTop: 8 }}>
                <h2>{title}</h2>
              </div>
              <div className="req-list" style={{ marginBottom: 28 }}>
                {xs.map((r) => (
                  <RequestRow key={r.id} request={r} side={side} to={`/colis/${r.id}`} />
                ))}
              </div>
            </section>
          ))
      )}
    </>
  );
}
