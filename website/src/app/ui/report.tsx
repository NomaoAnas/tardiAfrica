import { useState } from 'react';
import { api, type ReportReason, type ReportTarget } from '../api/client';
import { useToast } from './toast';
import { Button, Dialog, ErrorNote, Select, Textarea } from './ui';

const REASONS: { value: ReportReason; label: string }[] = [
  { value: 'fraud', label: 'Arnaque ou tentative de fraude' },
  { value: 'prohibited_item', label: 'Objet interdit' },
  { value: 'harassment', label: 'Harcèlement ou propos déplacés' },
  { value: 'no_show', label: 'Absent au rendez-vous' },
  { value: 'damaged_package', label: 'Colis abîmé ou perdu' },
  { value: 'fake_profile', label: 'Faux profil' },
  { value: 'other', label: 'Autre chose' },
];

export function ReportDialog({ open, onClose, target, id, what }: { open: boolean; onClose: () => void; target: ReportTarget; id: string; what: string }) {
  const toast = useToast();
  const [reason, setReason] = useState<ReportReason>('fraud');
  const [details, setDetails] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const send = async () => {
    setBusy(true);
    setError(null);
    try {
      await api.reports.create(target, id, reason, details.trim());
      toast('Signalement envoyé. L’équipe va regarder.', 'success');
      setDetails('');
      onClose();
    } catch (e) {
      setError((e as Error).message);
    } finally {
      setBusy(false);
    }
  };

  return (
    <Dialog
      open={open}
      onClose={onClose}
      title={`Signaler ${what}`}
      footer={
        <>
          <Button variant="ghost" onClick={onClose}>
            Annuler
          </Button>
          <Button variant="danger" icon="flag" loading={busy} onClick={send}>
            Envoyer
          </Button>
        </>
      }
    >
      <div className="form">
        <p className="muted small" style={{ margin: 0 }}>
          Le signalement reste confidentiel : la personne n’est pas prévenue.
        </p>
        <Select label="Motif" value={reason} onChange={(e) => setReason(e.target.value as ReportReason)}>
          {REASONS.map((r) => (
            <option key={r.value} value={r.value}>
              {r.label}
            </option>
          ))}
        </Select>
        <Textarea label="Ce qui s’est passé" optional maxLength={1000} value={details} onChange={(e) => setDetails(e.target.value)} />
        {error && <ErrorNote error={error} />}
      </div>
    </Dialog>
  );
}
