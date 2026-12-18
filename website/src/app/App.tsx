import { useEffect, type ReactNode } from 'react';
import { BrowserRouter, Link, NavLink, Navigate, Outlet, Route, Routes, useLocation } from 'react-router';
import { isDemo } from './api/client';
import { SessionProvider, useSession } from './lib/session';
import { ToastProvider } from './ui/toast';
import { Icon, Logo, type IconName } from './ui/icons';
import { Avatar, Button, IconButton } from './ui/ui';
import AuthPage from './pages/Auth';
import HomePage from './pages/Home';
import ExplorePage from './pages/Explore';
import TripPage from './pages/Trip';
import TripFormPage from './pages/TripForm';
import MyTripsPage from './pages/MyTrips';
import ParcelsPage from './pages/Parcels';
import RequestPage from './pages/Request';
import MessagesPage from './pages/Messages';
import NotificationsPage from './pages/Notifications';
import ProfilePage from './pages/Profile';
import MemberPage from './pages/Member';
import './app.css';

const NAV: { to: string; label: string; icon: IconName; badge?: 'messages' | 'notifications' }[] = [
  { to: '/', label: 'Accueil', icon: 'home' },
  { to: '/explorer', label: 'Explorer', icon: 'search' },
  { to: '/voyages', label: 'Mes voyages', icon: 'plane' },
  { to: '/colis', label: 'Mes colis', icon: 'box' },
  { to: '/messages', label: 'Messages', icon: 'chat', badge: 'messages' },
  { to: '/notifications', label: 'Notifications', icon: 'bell', badge: 'notifications' },
];

function Shell() {
  const { profile, unreadMessages, unreadNotifications } = useSession();
  const { pathname } = useLocation();
  const count = (b?: 'messages' | 'notifications') => (b === 'messages' ? unreadMessages : b === 'notifications' ? unreadNotifications : 0);
  const isChat = pathname.startsWith('/messages');

  useEffect(() => {
    if (!isChat) window.scrollTo(0, 0);
  }, [pathname, isChat]);

  return (
    <div className={`shell${isChat ? ' is-chat' : ''}`}>
      <aside className="side">
        <Link to="/" className="side-brand">
          <Logo size={28} />
          TardiAfrica
        </Link>
        <Button to="/publier" variant="primary" icon="plus" className="side-cta">
          Publier un voyage
        </Button>
        <nav aria-label="Navigation principale">
          {NAV.map((n) => (
            <NavLink key={n.to} to={n.to} end={n.to === '/'} className={({ isActive }) => `nav-item${isActive ? ' active' : ''}`}>
              <Icon name={n.icon} size={19} />
              {n.label}
              {count(n.badge) > 0 && <span className="nav-count num">{count(n.badge)}</span>}
            </NavLink>
          ))}
        </nav>
        <div className="side-foot">
          {isDemo && (
            <p className="demo-flag">
              <strong>Mode démonstration</strong>
              Les données restent dans ce navigateur.
            </p>
          )}
          {profile && (
            <NavLink to="/profil" className={({ isActive }) => `side-me${isActive ? ' nav-item active' : ''}`}>
              <Avatar name={profile.fullName} url={profile.avatarUrl} size={36} verified={profile.verificationStatus === 'approved'} />
              <span>
                <span className="side-me-name">{profile.fullName}</span>
                <br />
                <span className="side-me-sub">@{profile.publicId}</span>
              </span>
            </NavLink>
          )}
        </div>
      </aside>

      <main className="main">
        <header className="topbar">
          <Link to="/" className="topbar-brand">
            <Logo size={26} />
            TardiAfrica
          </Link>
          <div className="topbar-actions">
            <IconButton icon="bell" label="Notifications" to="/notifications" badge={unreadNotifications} />
            <IconButton icon="box" label="Mes colis" to="/colis" />
          </div>
        </header>
        <div className="main-inner">
          <Outlet />
        </div>
      </main>

      <nav className="tabbar" aria-label="Navigation">
        <Tab to="/" icon="home" label="Accueil" end />
        <Tab to="/explorer" icon="search" label="Explorer" />
        <NavLink to="/publier" className="tab tab-publish">
          <span className="tab-plus">
            <Icon name="plus" size={20} />
          </span>
          Publier
        </NavLink>
        <Tab to="/messages" icon="chat" label="Messages" badge={unreadMessages} />
        <Tab to="/profil" icon="user" label="Profil" />
      </nav>
    </div>
  );
}

function Tab({ to, icon, label, badge, end }: { to: string; icon: IconName; label: string; badge?: number; end?: boolean }) {
  return (
    <NavLink to={to} end={end} className={({ isActive }) => `tab${isActive ? ' active' : ''}`}>
      {({ isActive }) => (
        <>
          <Icon name={icon} size={23} filled={isActive && (icon === 'home' || icon === 'chat' || icon === 'user')} />
          {label}
          {badge ? <span className="dot-badge num">{badge > 9 ? '9+' : badge}</span> : null}
        </>
      )}
    </NavLink>
  );
}

function RequireAuth({ children }: { children: ReactNode }) {
  const { ready, account } = useSession();
  const { pathname, search } = useLocation();
  if (!ready)
    return (
      <div className="center-spinner" style={{ minHeight: '100dvh' }}>
        <span className="spinner" />
      </div>
    );
  if (!account) return <Navigate to={`/connexion?suite=${encodeURIComponent(pathname + search)}`} replace />;
  return <>{children}</>;
}

export default function App() {
  useEffect(() => {
    document.body.classList.add('app');
  }, []);
  return (
    <BrowserRouter basename="/app">
      <ToastProvider>
        <SessionProvider>
          <Routes>
            <Route path="/connexion" element={<AuthPage mode="signin" />} />
            <Route path="/inscription" element={<AuthPage mode="signup" />} />
            <Route
              element={
                <RequireAuth>
                  <Shell />
                </RequireAuth>
              }
            >
              <Route index element={<HomePage />} />
              <Route path="explorer" element={<ExplorePage />} />
              <Route path="voyage/:id" element={<TripPage />} />
              <Route path="voyage/:id/modifier" element={<TripFormPage />} />
              <Route path="publier" element={<TripFormPage />} />
              <Route path="voyages" element={<MyTripsPage />} />
              <Route path="colis" element={<ParcelsPage />} />
              <Route path="colis/:id" element={<RequestPage />} />
              <Route path="messages" element={<MessagesPage />} />
              <Route path="messages/:id" element={<MessagesPage />} />
              <Route path="notifications" element={<NotificationsPage />} />
              <Route path="profil" element={<ProfilePage />} />
              <Route path="u/:publicId" element={<MemberPage />} />
              <Route path="*" element={<Navigate to="/" replace />} />
            </Route>
          </Routes>
        </SessionProvider>
      </ToastProvider>
    </BrowserRouter>
  );
}
