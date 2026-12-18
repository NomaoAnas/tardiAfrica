import { Fragment, useEffect, useLayoutEffect, useRef, useState } from 'react';
import { Link, useNavigate, useParams } from 'react-router';
import { api, transport, type Conversation, type Message } from '../api/client';
import { ago, clock, longDate } from '../lib/format';
import { useAsync, useMedia, useTitle } from '../lib/hooks';
import { useSession } from '../lib/session';
import { Icon } from '../ui/icons';
import { useToast } from '../ui/toast';
import { Avatar, Button, Empty, ErrorNote, IconButton } from '../ui/ui';

export default function MessagesPage() {
  useTitle('Messages');
  const { id } = useParams();
  const { account } = useSession();
  const list = useAsync(() => api.chat.conversations(), []);

  // La liste suit le temps réel : dernier message, compteur de non-lus, ordre.
  useEffect(
    () =>
      transport.on('conversation:updated', (c) => {
        const conv = c as Conversation;
        list.setData((xs) => {
          const rest = (xs ?? []).filter((x) => x.id !== conv.id);
          return [{ ...conv, unreadCount: conv.id === id ? 0 : conv.unreadCount }, ...rest];
        });
      }),
    // eslint-disable-next-line react-hooks/exhaustive-deps
    [id],
  );

  const current = list.data?.find((c) => c.id === id);
  const otherOf = (c: Conversation) => c.participants.find((p) => p.id !== account?.id) ?? c.participants[0];

  return (
    <div className={`chat${id ? ' has-thread' : ''}`}>
      <aside className="chat-list">
        <div className="chat-list-head">
          <h1>Messages</h1>
        </div>
        {list.error ? (
          <div style={{ padding: 16 }}>
            <ErrorNote error={list.error} onRetry={list.reload} />
          </div>
        ) : !list.data ? (
          <div className="center-spinner">
            <span className="spinner" />
          </div>
        ) : list.data.length === 0 ? (
          <p className="muted small" style={{ padding: '0 18px' }}>
            Vos échanges avec les voyageurs et les expéditeurs s’afficheront ici.
          </p>
        ) : (
          list.data.map((c) => {
            const o = otherOf(c);
            const unread = c.unreadCount > 0 && c.id !== id;
            return (
              <Link key={c.id} to={`/messages/${c.id}`} className={`conv${c.id === id ? ' active' : ''}${unread ? ' unread' : ''}`}>
                <Avatar name={o?.fullName ?? '?'} url={o?.avatarUrl} size={46} verified={o?.verificationStatus === 'approved'} />
                <span className="conv-main">
                  <span className="conv-top">
                    <span className="conv-name">{o?.fullName}</span>
                    {c.lastMessageAt && <span className="conv-time">{ago(c.lastMessageAt)}</span>}
                  </span>
                  <span className="conv-last">
                    {c.lastSenderId === account?.id && 'Vous : '}
                    {c.lastMessage ?? 'Nouvelle conversation'}
                  </span>
                </span>
                {unread && <span className="conv-unread" aria-label="Non lu" />}
              </Link>
            );
          })
        )}
      </aside>

      <section className="thread">
        {id && current ? (
          <Thread key={id} conversation={current} other={otherOf(current)} onRead={() => list.setData((xs) => xs?.map((x) => (x.id === id ? { ...x, unreadCount: 0 } : x)))} />
        ) : id && list.data ? (
          <div className="thread-empty">
            <Empty icon="chat" title="Conversation introuvable" action={<Button to="/messages">Retour aux messages</Button>} />
          </div>
        ) : (
          <div className="thread-empty">
            <span className="stack" style={{ justifyItems: 'center' }}>
              <Icon name="chat" size={40} />
              Choisissez une conversation
            </span>
          </div>
        )}
      </section>
    </div>
  );
}

function Thread({ conversation, other, onRead }: { conversation: Conversation; other: Conversation['participants'][number] | undefined; onRead: () => void }) {
  const { account, refreshCounts } = useSession();
  const navigate = useNavigate();
  const toast = useToast();
  const narrow = useMedia('(max-width: 900px)');
  const [messages, setMessages] = useState<Message[] | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [text, setText] = useState('');
  const [typing, setTyping] = useState(false);
  const [sending, setSending] = useState(false);
  const body = useRef<HTMLDivElement>(null);
  const typingSent = useRef(false);
  const cid = conversation.id;

  useEffect(() => {
    let live = true;
    api.chat.messages(cid).then(
      (r) => live && setMessages(r.messages),
      (e: Error) => live && setError(e.message),
    );
    void api.chat.markRead(cid).then(() => {
      onRead();
      void refreshCounts();
    });
    transport.emit('conversation:join', cid);
    const offs = [
      transport.on('message:new', (m) => {
        const msg = m as Message;
        if (msg.conversationId !== cid) return;
        setMessages((xs) => (xs?.some((x) => x.id === msg.id) ? xs : [...(xs ?? []), msg]));
        if (msg.senderId !== account?.id) {
          setTyping(false);
          void api.chat.markRead(cid).then(() => void refreshCounts());
        }
      }),
      transport.on('typing', (p) => {
        const t = p as { conversationId: string; userId: string; isTyping: boolean };
        if (t.conversationId === cid && t.userId !== account?.id) setTyping(t.isTyping);
      }),
      transport.on('message:read', (p) => {
        const r = p as { conversationId: string; readerId: string };
        if (r.conversationId === cid && r.readerId !== account?.id) setMessages((xs) => xs?.map((x) => (x.senderId === account?.id ? { ...x, isRead: true } : x)) ?? null);
      }),
    ];
    return () => {
      live = false;
      offs.forEach((off) => off());
      transport.emit('conversation:leave', cid);
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [cid]);

  useLayoutEffect(() => {
    const el = body.current;
    if (el) el.scrollTop = el.scrollHeight;
  }, [messages, typing]);

  const setTypingState = (on: boolean) => {
    if (typingSent.current === on) return;
    typingSent.current = on;
    transport.emit('typing', { conversationId: cid, isTyping: on });
  };

  const send = async () => {
    const content = text.trim();
    if (!content || sending) return;
    setSending(true);
    setText('');
    setTypingState(false);
    try {
      const m = await api.chat.send(cid, content);
      setMessages((xs) => (xs?.some((x) => x.id === m.id) ? xs : [...(xs ?? []), m]));
    } catch (e) {
      setText(content);
      toast((e as Error).message, 'danger');
    } finally {
      setSending(false);
    }
  };

  const mine = (m: Message) => m.senderId === account?.id;
  const lastMine = messages ? [...messages].reverse().find(mine) : undefined;

  return (
    <>
      <header className="thread-head">
        {narrow && <IconButton icon="arrowLeft" label="Retour" onClick={() => navigate('/messages')} />}
        {other && (
          <Link to={`/u/${other.publicId}`} className="person" style={{ flex: 1 }}>
            <Avatar name={other.fullName} url={other.avatarUrl} size={38} verified={other.verificationStatus === 'approved'} />
            <span className="person-text">
              <span className="person-name">{other.fullName}</span>
              <span className="person-sub">{typing ? 'écrit…' : `@${other.publicId}`}</span>
            </span>
          </Link>
        )}
        {conversation.tripId && (
          <Button size="sm" variant="secondary" icon="plane" to={`/voyage/${conversation.tripId}`}>
            Voyage
          </Button>
        )}
      </header>

      <div className="thread-body" ref={body}>
        {error && <ErrorNote error={error} />}
        {!messages && !error && (
          <div className="center-spinner">
            <span className="spinner" />
          </div>
        )}
        {messages?.length === 0 && <p className="day-sep">Dites bonjour à {other?.fullName.split(' ')[0]}.</p>}
        {messages?.map((m, i) => {
          const prev = messages[i - 1];
          const newDay = !prev || prev.createdAt.slice(0, 10) !== m.createdAt.slice(0, 10);
          const gap = !prev || prev.senderId !== m.senderId || new Date(m.createdAt).getTime() - new Date(prev.createdAt).getTime() > 5 * 60_000;
          return (
            <Fragment key={m.id}>
              {newDay && <div className="day-sep">{longDate(m.createdAt)}</div>}
              <div className={`bubble${mine(m) ? ' mine' : ''}${gap && !newDay ? ' gap' : ''}`} title={clock(m.createdAt)}>
                {m.content}
              </div>
              {m === lastMine && <span className="bubble-meta">{m.isRead ? `Lu · ${clock(m.createdAt)}` : `Envoyé · ${clock(m.createdAt)}`}</span>}
            </Fragment>
          );
        })}
        {typing && (
          <div className="typing" aria-label="En train d’écrire">
            <span />
            <span />
            <span />
          </div>
        )}
      </div>

      <form
        className="composer"
        onSubmit={(e) => {
          e.preventDefault();
          void send();
        }}
      >
        <textarea
          className="input textarea"
          rows={1}
          placeholder="Message"
          aria-label="Message"
          maxLength={2000}
          value={text}
          onChange={(e) => {
            setText(e.target.value);
            setTypingState(Boolean(e.target.value.trim()));
          }}
          onBlur={() => setTypingState(false)}
          onKeyDown={(e) => {
            if (e.key === 'Enter' && !e.shiftKey && !narrow) {
              e.preventDefault();
              void send();
            }
          }}
        />
        <Button type="submit" variant="primary" icon="send" aria-label="Envoyer" disabled={!text.trim()} loading={sending} />
      </form>
    </>
  );
}
