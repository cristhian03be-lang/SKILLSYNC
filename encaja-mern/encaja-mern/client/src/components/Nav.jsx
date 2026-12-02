import { NavLink, useNavigate } from 'react-router-dom';
import { useAuth } from '../auth.jsx';

// Entorno del build (VITE_ENTORNO): en desarrollo se muestra una etiqueta para no confundirlo con producción.
const ENTORNO = import.meta.env.VITE_ENTORNO || (import.meta.env.PROD ? 'produccion' : 'desarrollo');

export default function Nav() {
  const { usuario, salir } = useAuth();
  const nav = useNavigate();
  return (
    <header className="nav">
      <div className="wrap nav-in">
        <NavLink to="/" className="logo"><i>E</i>Encaja{ENTORNO !== 'produccion' && <span className="chip entorno">{ENTORNO}</span>}</NavLink>
        {usuario && (
          <nav className="links">
            <NavLink to="/" end>Portal</NavLink>
            {usuario.rol === 'admin' && <NavLink to="/admin">Panel administrativo</NavLink>}
            {usuario.rol === 'admin' && <NavLink to="/scraping">Scraping</NavLink>}
            <span className="quien">{usuario.nombre}</span>
            <button className="btn ghost sm" onClick={() => { salir(); nav('/acceso'); }}>Salir</button>
          </nav>
        )}
      </div>
    </header>
  );
}
